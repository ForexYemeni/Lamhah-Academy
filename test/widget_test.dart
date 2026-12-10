import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lamhah_academy/main.dart';

void main() {
  testWidgets('LamhahApp shows RTL configuration error screen when unconfigured',
      (WidgetTester tester) async {
    await tester.pumpWidget(const LamhahApp(configError: true));
    await tester.pumpAndSettle();

    expect(find.text('تعذر تهيئة الاتصال بقاعدة البيانات'), findsOneWidget);
    expect(
      Directionality.of(
        tester.element(find.text('تعذر تهيئة الاتصال بقاعدة البيانات')),
      ),
      TextDirection.rtl,
    );
  });
}
