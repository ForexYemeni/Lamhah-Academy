import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lamhah_academy/core/academy_brand.dart';
import 'package:lamhah_academy/core/academy_ui_strings.dart';
import 'package:lamhah_academy/core/translation_and_settings_service.dart';
import 'package:lamhah_academy/features/dashboard/premium_panels.dart';
import 'package:lamhah_academy/features/certificates/verify_certificate_page.dart';

void main() {
  final service = AcademyTranslationService.instance;

  setUp(() {
    service.multilingualEnabled.value = false;
    service.locale.value = const Locale('ar');
  });

  tearDown(() {
    service.multilingualEnabled.value = false;
    service.locale.value = const Locale('ar');
  });

  test('dashboard and certificate UI have deterministic English translations', () {
    expect(translateAcademyUi('مركز التعلم والإنجازات', english: true),
        'Learning & Achievements Center');
    expect(translateAcademyUi('تقدم التعلم', english: true), 'Learning Progress');
    expect(translateAcademyUi('تحميل كصورة (PNG)', english: true), 'Download Image (PNG)');
    expect(translateAcademyUi('بوابة التحقق من الشهادات', english: true),
        'Certificate Verification Portal');
    expect(translateAcademyUi('2 دورة مسجّلة', english: true), '2 enrolled courses');
    expect(translateAcademyUi('1 شهادة', english: true), '1 certificate');
    expect(translateAcademyUi('0 مكتملة', english: true), '0 completed');
    expect(translateAcademyUi('3 محاولة / 2 ناجح', english: true), '3 attempts / 2 passed');
    expect(translateAcademyUi('60% تدريب • 40% أكاديمية', english: true),
        '60% instructor • 40% academy');
    expect(translateAcademyUi('1,250 ر.ي', english: true), '1,250 YER');
    expect(translateAcademyUi('إجمالي الشهادات: 4', english: true), 'Total certificates: 4');
    expect(translateAcademyUi('محتوى مخصص من المستخدم', english: true),
        'محتوى مخصص من المستخدم');
    expect(translateAcademyUi('مركز التعلم والإنجازات', english: false),
        'مركز التعلم والإنجازات');
    expect(translateAcademyUi('نص ديناميكي', english: true, override: 'Dynamic text'),
        'Dynamic text');
  });

  testWidgets('locale builder reacts immediately to toggling and disabling', (tester) async {
    service.multilingualEnabled.value = true;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AcademyLocaleBuilder(
          builder: (_) => Column(
            children: [
              const AcademyLanguageToggleButton(),
              Text(academyUi('مركز التعلم والإنجازات')),
            ],
          ),
        ),
      ),
    ));

    expect(find.text('مركز التعلم والإنجازات'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pump();
    expect(find.text('Learning & Achievements Center'), findsOneWidget);
    expect(find.text('مركز التعلم والإنجازات'), findsNothing);
    expect(find.text('ع'), findsOneWidget);

    await tester.tap(find.text('ع'));
    await tester.pump();
    expect(find.text('مركز التعلم والإنجازات'), findsOneWidget);

    service.locale.value = const Locale('en');
    await tester.pump();
    expect(find.text('Learning & Achievements Center'), findsOneWidget);
    service.multilingualEnabled.value = false;
    await tester.pump();
    expect(find.text('مركز التعلم والإنجازات'), findsOneWidget);
  });

  testWidgets('premium dashboard cards translate titles, counts and status', (tester) async {
    service.multilingualEnabled.value = true;
    service.locale.value = const Locale('en');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AcademyLocaleBuilder(
          builder: (_) => SingleChildScrollView(
            child: PremiumGroupShell(
              group: PremiumGroupData(
                id: 'learning',
                title: 'مكتبتي التعليمية',
                subtitle: 'دوراتي، الدروس، متابعة التقدم، والمواد المجانية والمدفوعة',
                icon: Icons.school,
                accent: const Color(0xFF1D4ED8),
                deep: const Color(0xFF0C274C),
                sections: [
                  PremiumSectionData(
                    id: 'catalog',
                    title: 'تصفّح الدورات التدريبية',
                    subtitle: 'استكشف أحدث الدورات المجانية والاحترافية في جميع المجالات',
                    icon: Icons.book,
                    accent: const Color(0xFF1D4ED8),
                    countLabel: '2 دورة مسجّلة',
                    onTap: () {},
                  ),
                ],
              ),
              onSectionTap: (_) {},
            ),
          ),
        ),
      ),
    ));

    expect(find.text('My Learning Library'), findsOneWidget);
    expect(find.text('Browse Training Courses'), findsOneWidget);
    expect(find.text('2 enrolled courses'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('1 section'), findsOneWidget);
    expect(find.text('نشط'), findsNothing);
  });

  testWidgets('certificate verification UI translates without reloading', (tester) async {
    service.multilingualEnabled.value = true;
    service.locale.value = const Locale('en');
    await tester.pumpWidget(const MaterialApp(home: VerifyCertificatePage()));

    expect(find.text('Certificate Verification'), findsOneWidget);
    expect(find.text('Certificate Verification Portal'), findsOneWidget);
    expect(find.text('Verify Now'), findsOneWidget);
    expect(find.text('التحقق من الشهادات'), findsNothing);

    service.locale.value = const Locale('ar');
    await tester.pump();
    expect(find.text('التحقق من الشهادات'), findsOneWidget);
    expect(find.text('تحقق الآن'), findsOneWidget);
  });

  testWidgets('dashboard brand uses the official academy artwork', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Center(child: AcademyBrandMark())));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<AssetImage>());
    expect((image.image as AssetImage).assetName, academyLogoAsset);
    expect(tester.getSize(find.byType(AcademyBrandMark)), const Size(38, 38));
    expect(find.byIcon(Icons.school_rounded), findsNothing);
  });
}
