import 'dart:io';

import 'lamhah_pdf_builder.dart';

/// Generates a real Arabic-branded Lamhah Academy PDF on Android/Mobile
/// and saves it directly to the Downloads folder (with temp fallback).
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
    final fileName = 'lamhah-${safe.isEmpty ? 'card' : safe}-${DateTime.now().millisecondsSinceEpoch}.pdf';

    Directory targetDir = Directory('/storage/emulated/0/Download');
    if (!await targetDir.exists()) {
      targetDir = Directory.systemTemp;
    }
    final file = File('${targetDir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return true;
  } catch (_) {
    return false;
  }
}
