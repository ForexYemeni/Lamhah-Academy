import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../certificates/certificate_font_loader.dart';

pw.Font? _drugFontRegular;
pw.Font? _drugFontBold;

Future<void> _ensureFonts() async {
  if (_drugFontRegular != null && _drugFontBold != null) return;
  final reg = await LamhahCertificateFonts.regularBytes();
  final bold = await LamhahCertificateFonts.boldBytes();
  _drugFontRegular = pw.Font.ttf(ByteData.sublistView(reg));
  _drugFontBold = pw.Font.ttf(ByteData.sublistView(bold));
}

Future<Uint8List> buildLamhahCardPdf({
  required String title,
  required String subtitle,
  required List<MapEntry<String, String>> sections,
  String footerNote = 'مرجع تعليمي سريري من أكاديمية لمحة — للتعليم والتدريب الطبي',
}) async {
  await _ensureFonts();
  final font = _drugFontRegular!;
  final fontBold = _drugFontBold!;

  final navy = PdfColor.fromInt(0xFF0D1B2A);
  final gold = PdfColor.fromInt(0xFFD4AF37);
  final softBg = PdfColor.fromInt(0xFFF8FAFC);
  final border = PdfColor.fromInt(0xFFE2E8F0);
  final muted = PdfColor.fromInt(0xFF475569);

  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: font, bold: fontBold),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(24),
      theme: pw.ThemeData.withFont(base: font, bold: fontBold),
      header: (ctx) => pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 14),
          padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: pw.BoxDecoration(
            color: navy,
            borderRadius: pw.BorderRadius.circular(10),
            border: pw.Border.all(color: gold, width: 1.5),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      title,
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 16,
                        color: PdfColors.white,
                      ),
                    ),
                    if (subtitle.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 3),
                      pw.Text(
                        subtitle,
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 10.5,
                          color: gold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'أكاديمية لمحة',
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 12,
                      color: gold,
                    ),
                  ),
                  pw.Text(
                    'Lamhah Academy',
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 9,
                      color: PdfColors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      footer: (ctx) => pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: border, width: 0.8)),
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
                'صفحة ${ctx.pageNumber} من ${ctx.pagesCount}',
                style: pw.TextStyle(font: fontBold, fontSize: 8.5, color: navy),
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
                      color: softBg,
                      borderRadius: pw.BorderRadius.circular(8),
                      border: pw.Border.all(color: border, width: 0.9),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          e.key,
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 11.5,
                            color: navy,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          e.value,
                          style: pw.TextStyle(
                            font: font,
                            fontSize: 10.5,
                            color: PdfColor.fromInt(0xFF1E293B),
                            lineSpacing: 3,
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
