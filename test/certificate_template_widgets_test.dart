import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:lamhah_academy/features/certificates/certificate_template_widgets.dart';

void main() {
  testWidgets('editable certificate phrases render once in each language',
      (tester) async {
    const config = {
      'intro_ar': 'نص تقديم مخصص',
      'intro_en': 'Custom introduction',
      'completion_ar': 'نص اجتياز مخصص',
      'completion_en': 'Custom completion',
    };

    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 842,
            height: 595,
            child: CertificateTemplatePhrases(config: config),
          ),
        ),
      ),
    );

    for (final text in config.values) {
      expect(find.text(text), findsOneWidget);
      final widget = tester.widget<Text>(find.text(text));
      expect(widget.maxLines, 1);
      expect(widget.softWrap, isFalse);
    }

    final introEn = tester.getRect(find.text('Custom introduction'));
    final introAr = tester.getRect(find.text('نص تقديم مخصص'));
    final completionEn = tester.getRect(find.text('Custom completion'));
    final completionAr = tester.getRect(find.text('نص اجتياز مخصص'));
    expect(introEn.top, closeTo(introAr.top, 1));
    expect(completionEn.top, closeTo(completionAr.top, 1));
    expect(introEn.bottom, lessThan(completionEn.top));
    expect(Directionality.of(tester.element(find.text('نص تقديم مخصص'))),
        TextDirection.rtl);
    expect(Directionality.of(tester.element(find.text('Custom introduction'))),
        TextDirection.ltr);
  });

  testWidgets('certificate metadata keeps labels and values separate',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 130,
            height: 34,
            child: CertificateMetaPill(
              label: 'عدد الساعات التدريبية',
              value: 'معتمد',
              textDirection: TextDirection.rtl,
            ),
          ),
        ),
      ),
    );

    expect(find.text('عدد الساعات التدريبية'), findsOneWidget);
    expect(find.text('معتمد'), findsOneWidget);
    final label = tester.getRect(find.text('عدد الساعات التدريبية'));
    final value = tester.getRect(find.text('معتمد'));
    expect(label.bottom, lessThanOrEqualTo(value.top));
    expect(Directionality.of(tester.element(find.text('معتمد'))),
        TextDirection.rtl);
  });

  testWidgets('QR caption renders readable Arabic and English on separate lines',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 87,
            height: 25,
            child: CertificateQrCaption(),
          ),
        ),
      ),
    );

    final arabic = find.text('للتحقق من الشهادة');
    final english = find.text('SCAN TO VERIFY');
    expect(arabic, findsOneWidget);
    expect(english, findsOneWidget);
    expect(Directionality.of(tester.element(arabic)), TextDirection.rtl);
    expect(Directionality.of(tester.element(english)), TextDirection.ltr);
    final arabicRect = tester.getRect(arabic);
    final englishRect = tester.getRect(english);
    expect(arabicRect.bottom, lessThan(englishRect.top));
    expect(arabicRect.left, greaterThanOrEqualTo(tester.getRect(find.byType(CertificateQrCaption)).left));
    expect(englishRect.right, lessThanOrEqualTo(tester.getRect(find.byType(CertificateQrCaption)).right));
    expect(tester.widget<Text>(arabic).style!.color, Colors.white);
    expect(tester.widget<Text>(english).style!.color, const Color(0xFFF3D67B));
  });

  testWidgets('clean artwork has no baked-in editable certificate fields',
      (tester) async {
    final data = await rootBundle.load(certificateRoyalTemplateAsset);
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final artwork = img.decodePng(Uint8List.fromList(bytes));
    expect(artwork, isNotNull);
    expect(artwork!.width, 1264);
    expect(artwork.height, 843);

    const regions = <String, List<int>>{
      'intro English': [65, 260, 530, 305],
      'intro Arabic': [750, 260, 1195, 305],
      'completion English': [60, 365, 535, 405],
      'completion Arabic': [750, 365, 1195, 405],
      'hours English': [105, 468, 235, 503],
      'date English': [320, 468, 510, 503],
      'hours Arabic': [735, 468, 905, 503],
      'date Arabic': [1020, 468, 1175, 503],
      'serial': [1135, 730, 1200, 758],
      'duplicate header logo': [550, 20, 710, 140],
    };

    for (final entry in regions.entries) {
      final rect = entry.value;
      var darkPixels = 0;
      for (var y = rect[1]; y < rect[3]; y++) {
        for (var x = rect[0]; x < rect[2]; x++) {
          final pixel = artwork.getPixel(x, y);
          if (pixel.r < 140 && pixel.g < 140 && pixel.b < 140) {
            darkPixels++;
          }
        }
      }
      expect(darkPixels, 0, reason: '${entry.key} is still baked into the PNG');
    }

    var brightCaptionPixels = 0;
    for (var y = 698; y < 722; y++) {
      for (var x = 1115; x < 1213; x++) {
        final pixel = artwork.getPixel(x, y);
        if (pixel.r > 95 && pixel.g > 30 && pixel.b > 30) {
          brightCaptionPixels++;
        }
      }
    }
    expect(brightCaptionPixels, 0, reason: 'QR caption is still baked into the PNG');
  });
}
