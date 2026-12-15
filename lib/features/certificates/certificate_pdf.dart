import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr/qr.dart';

// ======================================================
// LAMHAH ACADEMY 2.0 — Certificate PDF generator
// Luxury A4-landscape certificate in the academy identity
// (navy / blue / white / gold), with a scannable QR code
// pointing at the public verification URL.
// ======================================================

const int kCertNavy = 0xFF0F2A43;
const int kCertBlue = 0xFF2563EB;
const int kCertGold = 0xFFD4AF37;

String publicVerifyUrl(String code) =>
    'https://lamhaacademy.web.app/verify?code=${Uri.encodeComponent(code)}';

/// Builds the QR module matrix for [data]; square matrix of dark modules.
/// Pure-Dart via the `qr` package (already a qr_flutter dependency).
List<List<bool>> buildQrMatrix(String data) {
  final qr = QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M);
  final image = QrImage(qr);
  final n = image.moduleCount;
  return List.generate(n, (y) => List.generate(n, (x) => image.isDark(y, x)));
}

String fmtHours(double h) =>
    h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);

Future<Uint8List> buildCertificatePdf({
  // Load Arabic typeface for RTL / connected glyphs
  final arabicFont = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoNaskhArabic-Regular.ttf'));

  required String academyName,
  required String studentName,
  required String courseTitle,
  required String certificateNumber,
  required String verificationCode,
  required String issuedAtAr,
  required String signatoryName,
  required String signatoryRole,
  double? creditHours,
}) async {
  final doc = pw.Document();
  final matrix = buildQrMatrix(publicVerifyUrl(verificationCode));
  const qrSize = 110.0;

  final navy = PdfColor.fromInt(kCertNavy);
  final gold = PdfColor.fromInt(kCertGold);
  final blue = PdfColor.fromInt(kCertBlue);

  pw.Widget qrWidget() => pw.CustomPaint(
        size: PdfPoint(qrSize, qrSize),
        painter: (canvas, size) {
          final n = matrix.length;
          final cell = size.x / n;
          canvas.setFillColor(gold);
          canvas.drawRect(-4, -4, size.x + 8, size.y + 8);
          canvas.setFillColor(navy);
          for (var y = 0; y < n; y++) {
            for (var x = 0; x < n; x++) {
              if (matrix[y][x]) {
                canvas.drawRect(
                  x * cell,
                  size.y - (y + 1) * cell,
                  cell,
                  cell,
                );
              }
            }
          }
        },
      );

  pw.Widget _pdfLabel(String label, String value) {
    return pw.Row(children: [
      pw.Text('$label: ',
          style: pw.TextStyle(
              fontSize: 10, color: navy, fontWeight: pw.FontWeight.bold)),
      pw.Text(value, style: pw.TextStyle(font: arabicFont, fontSize: 10, color: navy)),
    ]);
  }

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: pw.EdgeInsets.zero,
      build: (context) => pw.Container(
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: gold, width: 6),
        ),
        padding: const pw.EdgeInsets.all(10),
        child: pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: navy, width: 1.2),
          ),
          padding: const pw.EdgeInsets.symmetric(horizontal: 34, vertical: 22),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              // ---- Right (RTL visual): QR + verification ----
              pw.SizedBox(
                width: 170,
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    qrWidget(),
                    pw.SizedBox(height: 8),
                    pw.Text('امسح للتحقق المباشر',
                        style: pw.TextStyle(
                            fontSize: 9,
                            color: navy,
                            fontWeight: pw.FontWeight.bold)),
                    pw.Text(verificationCode,
                        style: pw.TextStyle(font: arabicFont, fontSize: 10, color: blue)),
                    pw.SizedBox(height: 6),
                    pw.Text('التحقق العام بدون تسجيل دخول:',
                        style: pw.TextStyle(font: arabicFont, fontSize: 7.5, color: navy)),
                    pw.Text('lamhaacademy.web.app/verify',
                        style: pw.TextStyle(font: arabicFont, fontSize: 8, color: blue)),
                  ],
                ),
              ),
              pw.Container(
                  width: 1.2,
                  color: gold,
                  margin: const pw.EdgeInsets.symmetric(horizontal: 16)),
              // ---- Certificate body ----
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    pw.Text(academyName,
                        style: pw.TextStyle(
                            fontSize: 26,
                            color: navy,
                            fontWeight: pw.FontWeight.bold)),
                    pw.Text('تعلّم اليوم… واصنع مستقبلك',
                        style: pw.TextStyle(font: arabicFont, fontSize: 10, color: blue)),
                    pw.SizedBox(height: 10),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: gold, width: 1),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Text('شهادة إتمام دورة تدريبية',
                          style: pw.TextStyle(
                              fontSize: 14,
                              color: navy,
                              fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.SizedBox(height: 14),
                    pw.Text('تشهد أكاديمية لمحة بأن المتدرب(ة)',
                        style: pw.TextStyle(font: arabicFont, fontSize: 11, color: navy)),
                    pw.Text(studentName,
                        style: pw.TextStyle(
                            fontSize: 20,
                            color: navy,
                            fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 6),
                    pw.Text('قد أتمّ(ت) بنجاح متطلبات الدورة التدريبية',
                        style: pw.TextStyle(font: arabicFont, fontSize: 11, color: navy)),
                    pw.Text(courseTitle,
                        style: pw.TextStyle(
                            fontSize: 16,
                            color: blue,
                            fontWeight: pw.FontWeight.bold)),
                    if (creditHours != null && creditHours > 0)
                      pw.Text('بعدد (${fmtHours(creditHours)}) ساعات تدريبية موثقة',
                          style: pw.TextStyle(fontSize: 10.5, color: navy)),
                    pw.SizedBox(height: 14),
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              _pdfLabel('رقم الشهادة', certificateNumber),
                              pw.SizedBox(height: 4),
                              _pdfLabel('تاريخ الإصدار', issuedAtAr),
                            ],
                          ),
                        ),
                        pw.Container(width: 12),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [
                            pw.SizedBox(
                                width: 120,
                                child: pw.Container(height: 1, color: navy)),
                            pw.SizedBox(height: 3),
                            pw.Text(signatoryName,
                                style: pw.TextStyle(
                                    fontSize: 11,
                                    color: navy,
                                    fontWeight: pw.FontWeight.bold)),
                            pw.Text(signatoryRole,
                                style: pw.TextStyle(font: arabicFont, fontSize: 9, color: navy)),
                          ],
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'هذه الشهادة إتمام ذاتي قابل للتحقق برمز فريد من أكاديمية لمحة، '
                      'ولا تُعد ترخيصاً مهنياً أو اعتماداً حكومياً.',
                      style: pw.TextStyle(font: arabicFont, fontSize: 7.5, color: navy),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  return doc.save();
}
