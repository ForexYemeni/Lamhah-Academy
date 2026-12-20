import 'package:flutter/material.dart';

import '../../core/web_download.dart';
import 'lamhah_pdf_builder.dart';

/// Generates a real Arabic-branded Lamhah Academy PDF and downloads it on Web
/// (exact same flow as Certificate PDF).
Future<bool> exportLamhahPrintablePdf({
  required BuildContext context,
  required String title,
  required String subtitle,
  required List<MapEntry<String, String>> sections,
  String footerNote = 'مرجع تعليمي سريري من أكاديمية لمحة — للتعليم والتدريب الطبي',
}) async {
  try {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('جاري تجهيز ملف PDF بهوية أكاديمية لمحة...')),
    );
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
    final ok = await webDownloadBytes(bytes, fileName);
    if (ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تنزيل ملف PDF بنجاح ✓')),
      );
    }
    return ok;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر توليد ملف PDF: $e')),
      );
    }
    return false;
  }
}
