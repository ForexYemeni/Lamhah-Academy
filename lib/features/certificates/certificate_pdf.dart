import 'dart:typed_data';

import 'package:image/image.dart' as im;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr/qr.dart';

import 'certificate_font_loader.dart';

// ======================================================
// LAMHAH ACADEMY 2.1 — Certificate PDF generator
// Luxury A4-landscape certificate in the academy identity
// (navy / blue / white / gold), with a scannable QR code
// pointing at the public verification URL.
//
// Arabic fix (root cause): the pdf package's default font
// (Helvetica) contains NO Arabic glyphs — every Arabic string
// rendered as boxes. We now load the Tajawal Arabic font (full
// Arabic coverage + GSUB shaping tables, fetched at runtime with
// in-memory caching) and render the whole page with
// pw.Directionality(rtl) so letters join and the layout flows
// right-to-left exactly like the on-screen design.
// ======================================================

const int kCertNavy = 0xFF0F2A43;
const int kCertBlue = 0xFF2563EB;
const int kCertGold = 0xFFD4AF37;

/// Public verification URL — uses the CURRENT web origin when running in a
/// browser (so QR codes and copied links work on preview channels too) and
/// falls back to the production domain on mobile / non-http contexts.
String publicVerifyUrl(String code) {
  var base = 'https://lamhaacademy.web.app';
  final uri = Uri.base;
  if (uri.scheme == 'http' || uri.scheme == 'https') {
    final port = (uri.port == 0 || uri.port == 80 || uri.port == 443)
        ? ''
        : ':${uri.port}';
    base = '${uri.scheme}://${uri.host}$port';
  }
  return '$base/verify?code=${Uri.encodeComponent(code)}';
}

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

pw.Font? _fontRegular;
pw.Font? _fontBold;

Future<void> _loadArabicFonts() async {
  if (_fontRegular != null && _fontBold != null) return;
  // Tajawal is fetched at runtime (cached in memory) from pinned CDN URLs —
  // identical bytes on web/mobile without bloating the Dart source.
  final reg = await LamhahCertificateFonts.regularBytes();
  final bold = await LamhahCertificateFonts.boldBytes();
  _fontRegular = pw.Font.ttf(ByteData.sublistView(reg));
  _fontBold = pw.Font.ttf(ByteData.sublistView(bold));
}

Future<Uint8List> buildCertificatePdf({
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
  await _loadArabicFonts();
  final font = _fontRegular!;
  final fontBold = _fontBold!;

  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: font, bold: fontBold),
  );
  final matrix = buildQrMatrix(publicVerifyUrl(verificationCode));

  final navy = PdfColor.fromInt(kCertNavy);
  final gold = PdfColor.fromInt(kCertGold);
  final blue = PdfColor.fromInt(kCertBlue);

  /// Bulletproof QR rendering: build a bitmap (package:image, already a
  /// transitive dependency of pdf) and embed it — no table-cell geometry
  /// issues, crisp modules, guaranteed scannability.
  pw.Widget qrWidget() {
    final n = matrix.length;
    const scale = 8; // px per module
    const quiet = 2; // quiet-zone modules inside the bitmap
    final dim = (n + quiet * 2) * scale;
    final bmp = im.Image(width: dim, height: dim);
    for (var y = 0; y < dim; y++) {
      for (var x = 0; x < dim; x++) {
        final mx = x ~/ scale - quiet;
        final my = y ~/ scale - quiet;
        final inside = mx >= 0 && my >= 0 && mx < n && my < n;
        final dark = inside && matrix[my][mx];
        // White quiet zone + navy modules = maximum scanner contrast;
        // the gold frame around keeps the academy identity.
        bmp.setPixelRgba(x, y, dark ? 15 : 255, dark ? 42 : 255,
            dark ? 67 : 255, 255);
      }
    }
    final png = im.encodePng(bmp);
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        color: gold,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Image(
        pw.MemoryImage(png, dpi: dim / 132 * 72),
        width: 132,
        height: 132,
      ),
    );
  }

  pw.Widget _pdfLabel(String label, String value) {
    return pw.Row(children: [
      pw.Text('$label: ',
          style: pw.TextStyle(
              fontSize: 10, color: navy, fontWeight: pw.FontWeight.bold)),
      pw.Text(value, style: pw.TextStyle(fontSize: 10, color: navy)),
    ]);
  }

  pw.TextStyle t({
    double size = 11,
    PdfColor? color,
    bool bold = false,
  }) =>
      pw.TextStyle(
        font: bold ? fontBold : font,
        fontSize: size,
        color: color ?? navy,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      );

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: pw.EdgeInsets.zero,
      // RTL: whole certificate flows right-to-left with joined letters.
      theme: pw.ThemeData.withFont(base: font, bold: fontBold),
      build: (context) => pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: gold, width: 6),
          ),
          padding: const pw.EdgeInsets.all(10),
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: navy, width: 1.2),
            ),
            padding:
                const pw.EdgeInsets.symmetric(horizontal: 34, vertical: 22),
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
                          style: t(size: 9, bold: true)),
                      pw.Text(verificationCode, style: t(size: 10, color: blue)),
                      pw.SizedBox(height: 6),
                      pw.Text('التحقق العام بدون تسجيل دخول:',
                          style: t(size: 7.5)),
                      pw.Text('lamhaacademy.web.app/verify',
                          style: t(size: 8, color: blue)),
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
                          style: t(size: 26, bold: true)),
                      pw.Text('تعلّم اليوم… واصنع مستقبلك',
                          style: t(size: 10, color: blue)),
                      pw.SizedBox(height: 10),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: gold, width: 1),
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Text('شهادة إتمام دورة تدريبية',
                            style: t(size: 14, bold: true)),
                      ),
                      pw.SizedBox(height: 14),
                      pw.Text('تشهد أكاديمية لمحة بأن المتدرب(ة)',
                          style: t(size: 11)),
                      pw.Text(studentName,
                          style: t(size: 20, bold: true)),
                      pw.SizedBox(height: 6),
                      pw.Text('قد أتمّ(ت) بنجاح متطلبات الدورة التدريبية',
                          style: t(size: 11)),
                      pw.Text(courseTitle,
                          style: t(size: 16, color: blue, bold: true)),
                      if (creditHours != null && creditHours > 0)
                        pw.Text('بعدد (${fmtHours(creditHours)}) ساعات تدريبية موثقة',
                            style: t(size: 10.5)),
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
                                  child:
                                      pw.Container(height: 1, color: navy)),
                              pw.SizedBox(height: 3),
                              pw.Text(signatoryName,
                                  style: t(size: 11, bold: true)),
                              pw.Text(signatoryRole,
                                  style: t(size: 9)),
                            ],
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 8),
                      pw.Text(
                        'هذه الشهادة إتمام ذاتي قابل للتحقق برمز فريد من أكاديمية لمحة، '
                        'ولا تُعد ترخيصاً مهنياً أو اعتماداً حكومياً.',
                        style: t(size: 7.5),
                        textAlign: pw.TextAlign.right,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  return doc.save();
}
