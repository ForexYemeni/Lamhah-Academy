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
  final goldDark = PdfColor.fromInt(0xFFB8860B);
  final blue = PdfColor.fromInt(kCertBlue);
  final cream = PdfColor.fromInt(0xFFFDF6E3);
  final muted = PdfColor.fromInt(0xFF5A6B82);
  final subtle = PdfColor.fromInt(0xFF9AA5B5);

  /// Bulletproof QR rendering: high-res bitmap embedded in a white card with
  /// golden border — matches the on-screen desktop certificate design.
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
        bmp.setPixelRgba(x, y, dark ? 15 : 255, dark ? 42 : 255,
            dark ? 67 : 255, 255);
      }
    }
    final png = im.encodePng(bmp);
    return pw.Container(
      padding: const pw.EdgeInsets.all(5),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: gold, width: 1.5),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Image(
        pw.MemoryImage(png, dpi: dim / 104 * 72),
        width: 104,
        height: 104,
      ),
    );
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

  pw.Widget metaItem(String label, String value) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(label, style: t(size: 9.5, color: muted)),
          pw.SizedBox(height: 2),
          pw.Text(value, style: t(size: 11.5, bold: true, color: navy)),
        ],
      );

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: pw.EdgeInsets.zero,
      theme: pw.ThemeData.withFont(base: font, bold: fontBold),
      build: (context) => pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Container(
          color: cream,
          padding: const pw.EdgeInsets.all(14),
          child: pw.Container(
            decoration: pw.BoxDecoration(
              color: cream,
              border: pw.Border.all(color: gold, width: 4),
              borderRadius: pw.BorderRadius.circular(12),
            ),
            padding: const pw.EdgeInsets.all(6),
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: navy, width: 1),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 38, vertical: 24),
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  // ---- Top Header ----
                  pw.Column(
                    children: [
                      pw.Text(academyName, style: t(size: 28, bold: true)),
                      pw.SizedBox(height: 2),
                      pw.Text('تعلّم اليوم… واصنع مستقبلك',
                          style: t(size: 12, color: goldDark, bold: true)),
                      pw.SizedBox(height: 10),
                      // Ornamental golden divider
                      pw.Row(
                        children: [
                          pw.Expanded(child: pw.Container(height: 1, color: gold)),
                          pw.Container(
                            width: 7,
                            height: 7,
                            margin: const pw.EdgeInsets.symmetric(horizontal: 10),
                            decoration: pw.BoxDecoration(
                              color: gold,
                              shape: pw.BoxShape.circle,
                            ),
                          ),
                          pw.Expanded(child: pw.Container(height: 1, color: gold)),
                        ],
                      ),
                      pw.SizedBox(height: 14),
                      // Dark navy pill badge
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                            horizontal: 24, vertical: 7),
                        decoration: pw.BoxDecoration(
                          color: navy,
                          borderRadius: pw.BorderRadius.circular(20),
                        ),
                        child: pw.Text(
                          'شهادة إتمام دورة تدريبية',
                          style: t(size: 13.5, color: PdfColors.white, bold: true),
                        ),
                      ),
                    ],
                  ),

                  // ---- Center Recipient & Course ----
                  pw.Column(
                    children: [
                      pw.Text('تشهد أكاديمية لمحة بأن المتدرب(ة)',
                          style: t(size: 12, color: muted)),
                      pw.SizedBox(height: 6),
                      pw.Text(studentName, style: t(size: 24, bold: true)),
                      pw.SizedBox(height: 4),
                      pw.Container(width: 200, height: 1, color: gold),
                      pw.SizedBox(height: 8),
                      pw.Text('قد أتمّ(ت) بنجاح متطلبات الدورة التدريبية',
                          style: t(size: 12, color: muted)),
                      pw.SizedBox(height: 4),
                      pw.Text(courseTitle,
                          style: t(size: 18, color: blue, bold: true)),
                      if (creditHours != null && creditHours > 0) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                            'بعدد (${fmtHours(creditHours)}) ساعات تدريبية موثقة',
                            style: t(size: 11, color: muted)),
                      ],
                    ],
                  ),

                  // ---- Bottom 3-Column Band (matches Desktop Reference 100%) ----
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      // Right (RTL): Certificate Number + Issue Date
                      pw.Expanded(
                        child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.center,
                          children: [
                            metaItem('رقم الشهادة', certificateNumber),
                            pw.SizedBox(height: 10),
                            metaItem('تاريخ الإصدار', issuedAtAr),
                          ],
                        ),
                      ),
                      // Center: QR Code + Scan label
                      pw.Column(
                        mainAxisSize: pw.MainAxisSize.min,
                        children: [
                          qrWidget(),
                          pw.SizedBox(height: 5),
                          pw.Text('امسح للتحقق المباشر',
                              style: t(size: 9.5, color: muted, bold: true)),
                        ],
                      ),
                      // Left (RTL): Signatory
                      pw.Expanded(
                        child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.center,
                          children: [
                            pw.Container(width: 130, height: 1, color: navy),
                            pw.SizedBox(height: 6),
                            pw.Text(signatoryName,
                                style: t(size: 12, bold: true)),
                            pw.SizedBox(height: 2),
                            pw.Text(signatoryRole,
                                style: t(size: 10, color: muted)),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // ---- Footer: Verification Code + Disclaimer ----
                  pw.Column(
                    children: [
                      pw.Text('رمز التحقق: $verificationCode',
                          style: t(size: 10.5, color: muted, bold: true)),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'شهادة إتمام ذاتي قابلة للتحقق برمز فريد — ليست ترخيصاً مهنياً أو اعتماداً حكومياً.',
                        style: t(size: 8.5, color: subtle),
                        textAlign: pw.TextAlign.center,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  return doc.save();
}
