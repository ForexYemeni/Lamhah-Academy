import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Loads the Arabic TTF fonts used by the certificate PDF generator at
/// runtime (web + mobile), from pinned CDN URLs, with in-memory caching.
///
/// Why runtime loading: embedding ~120KB of font binaries in Dart source is
/// unnecessary bloat; Google Fonts serves Tajawal with CORS enabled, so the
/// same loader works on Flutter Web and on mobile. Both weights come from the
/// official google/fonts repository, mirrored by jsDelivr's CDN.
class LamhahCertificateFonts {
  static final Map<String, Uint8List> _cache = <String, Uint8List>{};

  /// Tajawal Regular — Arabic + Latin coverage, GSUB shaping features
  /// (init/medi/fina/rlig) required by package:pdf for joined Arabic.
  static const String regularPrimary =
      'https://cdn.jsdelivr.net/gh/google/fonts@main/ofl/tajawal/Tajawal-Regular.ttf';
  static const String regularFallback =
      'https://raw.githubusercontent.com/google/fonts/main/ofl/tajawal/Tajawal-Regular.ttf';

  /// Tajawal Bold.
  static const String boldPrimary =
      'https://cdn.jsdelivr.net/gh/google/fonts@main/ofl/tajawal/Tajawal-Bold.ttf';
  static const String boldFallback =
      'https://raw.githubusercontent.com/google/fonts/main/ofl/tajawal/Tajawal-Bold.ttf';

  static Future<Uint8List> _fetch(Uint8List? Function() cacheGet,
      void Function(Uint8List) cachePut, String primary, String fallback) async {
    final cached = cacheGet();
    if (cached != null && cached.lengthInBytes > 1000) return cached;
    final client = http.Client();
    try {
      http.Response resp;
      try {
        resp = await client
            .get(Uri.parse(primary))
            .timeout(const Duration(seconds: 20));
      } catch (_) {
        resp = await client
            .get(Uri.parse(fallback))
            .timeout(const Duration(seconds: 20));
      }
      if (resp.statusCode != 200 || resp.bodyBytes.length < 1000) {
        resp = await client
            .get(Uri.parse(fallback))
            .timeout(const Duration(seconds: 20));
      }
      if (resp.statusCode != 200 || resp.bodyBytes.length < 1000) {
        throw Exception(
            'تعذر تحميل الخط العربي للشهادة (HTTP ${resp.statusCode}) — تحقق من الاتصال بالإنترنت');
      }
      cachePut(resp.bodyBytes);
      return resp.bodyBytes;
    } finally {
      client.close();
    }
  }

  static Uint8List? _regular;
  static Uint8List? _bold;

  static Future<Uint8List> regularBytes() => _fetch(
        () => _regular,
        (b) => _regular = b,
        regularPrimary,
        regularFallback,
      );

  static Future<Uint8List> boldBytes() => _fetch(
        () => _bold,
        (b) => _bold = b,
        boldPrimary,
        boldFallback,
      );
}
