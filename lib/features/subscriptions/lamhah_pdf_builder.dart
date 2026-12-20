import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../certificates/certificate_font_loader.dart';

pw.Font? _drugFontRegular;
pw.Font? _drugFontBold;
pw.MemoryImage? _academyLogo;

Future<void> _ensureAssets() async {
  if (_drugFontRegular == null || _drugFontBold == null) {
    final reg = await LamhahCertificateFonts.regularBytes();
    final bold = await LamhahCertificateFonts.boldBytes();
    _drugFontRegular = pw.Font.ttf(ByteData.sublistView(reg));
    _drugFontBold = pw.Font.ttf(ByteData.sublistView(bold));
  }
  if (_academyLogo == null) {
    try {
      final data = await rootBundle.load('assets/images/lamhah_logo.jpg');
      _academyLogo = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      // Continue gracefully if logo asset cannot be read
    }
  }
}

Future<Uint8List> buildLamhahCardPdf({
  required String title,
  required String subtitle,
  required List<MapEntry<String, String>> sections,
  String footerNote = 'مرجع تعليمي سريري من أكاديمية لمحة — للتعليم والتدريب الطبي',
}) async {
  await _ensureAssets();
  final font = _drugFontRegular!;
  final fontBold = _drugFontBold!;

  // Luxury Lamhah Academy palette (exact match with Certificate PDF)
  final navy = PdfColor.fromInt(0xFF0F2A43);
  final gold = PdfColor.fromInt(0xFFD4AF37);
  final goldDark = PdfColor.fromInt(0xFFB8860B);
  final cream = PdfColor.fromInt(0xFFFDF6E3);
  final muted = PdfColor.fromInt(0xFF5A6B82);
  final cardBorder = PdfColor.fromInt(0xFFE6D5A7);

  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: font, bold: fontBold),
  );

  doc.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(26, 26, 26, 26),
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        buildBackground: (ctx) => pw.FullPage(
          ignoreMargins: true,
          child: pw.Container(
            color: cream,
            padding: const pw.EdgeInsets.all(10),
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: gold, width: 3),
                borderRadius: pw.BorderRadius.circular(10),
              ),
              padding: const pw.EdgeInsets.all(4),
              child: pw.Container(
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: navy, width: 0.9),
                  borderRadius: pw.BorderRadius.circular(7),
                ),
              ),
            ),
          ),
        ),
      ),
      header: (ctx) => pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Column(
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: pw.BoxDecoration(
                color: navy,
                borderRadius: pw.BorderRadius.circular(10),
                border: pw.Border.all(color: gold, width: 1.6),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (_academyLogo != null) ...[
                    pw.Container(
                      width: 46,
                      height: 46,
                      padding: const pw.EdgeInsets.all(2),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.white,
                        borderRadius: pw.BorderRadius.circular(8),
                        border: pw.Border.all(color: gold, width: 1.4),
                      ),
                      child: pw.ClipRRect(
                        horizontalRadius: 6,
                        verticalRadius: 6,
                        child: pw.Image(_academyLogo!, fit: pw.BoxFit.cover),
                      ),
                    ),
                    pw.SizedBox(width: 12),
                  ],
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          title,
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 15.5,
                            color: PdfColors.white,
                          ),
                        ),
                        if (subtitle.trim().isNotEmpty) ...[
                          pw.SizedBox(height: 3),
                          pw.Text(
                            subtitle,
                            style: pw.TextStyle(
                              font: font,
                              fontSize: 10,
                              color: gold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'أكاديمية لمحة',
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 12.5,
                          color: gold,
                        ),
                      ),
                      pw.Text(
                        'تعلّم اليوم… واصنع مستقبلك',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 8.5,
                          color: PdfColors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 10),
            // Ornamental golden divider
            pw.Row(
              children: [
                pw.Expanded(child: pw.Container(height: 1, color: gold)),
                pw.Container(
                  width: 6,
                  height: 6,
                  margin: const pw.EdgeInsets.symmetric(horizontal: 8),
                  decoration: pw.BoxDecoration(
                    color: gold,
                    shape: pw.BoxShape.circle,
                  ),
                ),
                pw.Expanded(child: pw.Container(height: 1, color: gold)),
              ],
            ),
            pw.SizedBox(height: 10),
          ],
        ),
      ),
      footer: (ctx) => pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: gold, width: 0.9)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  footerNote,
                  style: pw.TextStyle(font: font, fontSize: 8.5, color: muted),
                ),
              ),
              pw.Text(
                'أكاديمية لمحة • صفحة ${ctx.pageNumber} من ${ctx.pagesCount}',
                style: pw.TextStyle(font: fontBold, fontSize: 8.5, color: goldDark),
              ),
            ],
          ),
        ),
      ),
      build: (ctx) => [
        pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: sections
                .where((e) => e.value.trim().isNotEmpty)
                .map(
                  (e) => pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 10),
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius: pw.BorderRadius.circular(8),
                      border: pw.Border.all(color: cardBorder, width: 1.1),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: pw.BoxDecoration(
                            color: navy,
                            borderRadius: pw.BorderRadius.circular(6),
                          ),
                          child: pw.Text(
                            e.key,
                            style: pw.TextStyle(
                              font: fontBold,
                              fontSize: 10.5,
                              color: gold,
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        pw.Text(
                          e.value,
                          style: pw.TextStyle(
                            font: font,
                            fontSize: 10.5,
                            color: navy,
                            lineSpacing: 3.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    ),
  );

  return doc.save();
}
