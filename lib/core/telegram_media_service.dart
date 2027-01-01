import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'app_core.dart';

/// Uploads video/audio/PDF files to Lamhah's private Telegram channel via the
/// `telegram-media` Supabase Edge Function, automatically splitting any file
/// larger than 15 MB into sequential chunks and returning a seamless
/// Range-streamable URL.
class TelegramMediaService {
  /// 15 MB per chunk — safely under Telegram Bot API's 20 MB download limit.
  static const int chunkSize = 15 * 1024 * 1024;

  static Uri _endpoint(String action) => Uri.parse(
        '$supabaseUrl/functions/v1/telegram-media?action=$action',
      );

  static Map<String, String> _authHeaders() {
    final token = supabase.auth.currentSession?.accessToken ?? '';
    return {
      'apikey': supabaseKey,
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// Uploads [bytes] (splitting automatically if > 15 MB) and returns the
  /// streamable URL `https://.../functions/v1/telegram-media?id=<media_id>`.
  static Future<String> uploadMedia({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String mediaKind,
    String? lessonTitle,
    String? courseId,
    String? sectionId,
    void Function(double progress, String statusText)? onProgress,
  }) async {
    final totalSize = bytes.length;
    final totalChunks = (totalSize / chunkSize).ceil().clamp(1, 9999);

    onProgress?.call(0.02, 'جاري تهيئة الرفع السحابي...');

    // Resolve course & section titles for rich Telegram channel captions
    String courseTitle = '';
    String sectionTitle = '';
    try {
      if (courseId != null && courseId.isNotEmpty) {
        final cRow = await supabase
            .from('courses')
            .select('title')
            .eq('id', courseId)
            .maybeSingle();
        courseTitle = (cRow?['title'] ?? '').toString().trim();
      }
      if (sectionId != null && sectionId.isNotEmpty) {
        final sRow = await supabase
            .from('course_sections')
            .select('title')
            .eq('id', sectionId)
            .maybeSingle();
        sectionTitle = (sRow?['title'] ?? '').toString().trim();
      }
    } catch (_) {}

    // 1) Init media record
    final initResp = await http.post(
      _endpoint('init'),
      headers: {
        ..._authHeaders(),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'file_name': fileName,
        'mime_type': mimeType,
        'media_kind': mediaKind,
        'total_size': totalSize,
        'chunk_count': totalChunks,
      }),
    );

    if (initResp.statusCode < 200 || initResp.statusCode >= 300) {
      throw Exception('فشل تهيئة الرفع (${initResp.statusCode}): ${initResp.body}');
    }
    final initJson = jsonDecode(initResp.body) as Map<String, dynamic>;
    final mediaId = (initJson['media_id'] ?? '').toString();
    if (mediaId.isEmpty) {
      throw Exception('لم يتم استلام معرّف الملف من الخادم');
    }

    // 2) Upload chunks sequentially (15 MB each) with auto-rollback on failure
    try {
      for (int i = 0; i < totalChunks; i++) {
        final start = i * chunkSize;
        final endExclusive = (start + chunkSize > totalSize)
            ? totalSize
            : start + chunkSize;
        final endInclusive = endExclusive - 1;
        final slice = Uint8List.sublistView(bytes, start, endExclusive);

        final label = totalChunks == 1
            ? 'جاري رفع الملف إلى سحابة لمحة...'
            : 'جاري رفع الجزء ${i + 1} من $totalChunks...';
        onProgress?.call(
          0.05 + (i / totalChunks) * 0.88,
          label,
        );

        final req = http.MultipartRequest('POST', _endpoint('upload-chunk'))
          ..headers.addAll(_authHeaders())
          ..fields['media_id'] = mediaId
          ..fields['chunk_index'] = '$i'
          ..fields['total_chunks'] = '$totalChunks'
          ..fields['byte_start'] = '$start'
          ..fields['byte_end'] = '$endInclusive'
          ..fields['lesson_title'] = (lessonTitle ?? '').trim()
          ..fields['course_title'] = courseTitle
          ..fields['section_title'] = sectionTitle
          ..fields['display_file_name'] = fileName
          ..files.add(
            http.MultipartFile.fromBytes(
              'file',
              slice,
              filename: totalChunks <= 1 ? fileName : '${fileName}_part${i + 1}.bin',
            ),
          );

        final streamed = await req.send();
        final bodyStr = await streamed.stream.bytesToString();
        if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
          throw Exception(
            'فشل رفع الجزء ${i + 1} (${streamed.statusCode}): $bodyStr',
          );
        }
      }

      // 3) Finalize
      onProgress?.call(0.96, 'جاري إتمام الحفظ وتجهيز البث...');
      final doneResp = await http.post(
        _endpoint('complete'),
        headers: {
          ..._authHeaders(),
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'media_id': mediaId}),
      );
      if (doneResp.statusCode < 200 || doneResp.statusCode >= 300) {
        throw Exception('فشل تأكيد اكتمال الرفع: ${doneResp.body}');
      }
      final doneJson = jsonDecode(doneResp.body) as Map<String, dynamic>;
      final streamUrl = (doneJson['stream_url'] ?? '').toString();
      onProgress?.call(1.0, 'تم الرفع بنجاح!');
      return streamUrl;
    } catch (e) {
      // Auto-rollback: remove any partial chunks from Telegram channel & DB
      try {
        await http.post(
          _endpoint('abort'),
          headers: {
            ..._authHeaders(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'media_id': mediaId}),
        );
      } catch (_) {}
      rethrow;
    }
  }
}
