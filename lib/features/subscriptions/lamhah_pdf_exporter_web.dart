import '../../core/web_download.dart';
import 'lamhah_pdf_builder.dart';

/// Generates a real Arabic-branded Lamhah Academy PDF and downloads it on Web
/// (exact same flow as Certificate PDF).
Future<bool> exportLamhahPrintablePdf({
  required String title,
  required String subtitle,
  required List<MapEntry<String, String>> sections,
  String footerNote = 'مرجع تعليمي سريري من أكاديمية لمحة — للتعليم والتدريب الطبي',
}) async {
  try {
    final bytes = await buildLamhahCardPdf(
      title: title,
      subtitle: subtitle,
      sections: sections,
      footerNote: footerNote,
    );
    final safe = title
        .replaceAll(RegExp(r'[^\w\u0600-\u06FF-]+'), '-')
        .replaceAll(RegExp(r'-+'), '-');
    final fileName = 'lamhah-${safe.isEmpty ? 'card' : safe}.pdf';
    return await webDownloadBytes(bytes, fileName);
  } catch (_) {
    return false;
  }
}
