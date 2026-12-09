import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  }
  runApp(const LamhahApp());
}

class LamhahApp extends StatelessWidget {
  const LamhahApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'أكاديمية لمحة',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF123B70)),
          scaffoldBackgroundColor: const Color(0xFFF6F8FC),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFF6F8FC),
            foregroundColor: Color(0xFF123B70),
            centerTitle: true,
          ),
        ),
        home: const HomePage(),
      );
}

class AcademySection {
  final IconData icon;
  final String title;
  final String subtitle;
  final String description;
  const AcademySection(this.icon, this.title, this.subtitle, this.description);
}

const sections = <AcademySection>[
  AcademySection(Icons.school_rounded, 'الدورات التعليمية', 'الدورات المجانية والمدفوعة',
      'ستظهر هنا الدورات التي تنشرها إدارة الأكاديمية. لا توجد دورات منشورة حالياً.'),
  AcademySection(Icons.video_library_rounded, 'المكتبة التعليمية', 'الفيديوهات والمواد التعليمية',
      'ستجد هنا المواد التعليمية والملفات والفيديوهات التي تضيفها الأكاديمية.'),
  AcademySection(Icons.quiz_rounded, 'الاختبارات', 'اختبر معلوماتك',
      'ستظهر هنا الاختبارات المرتبطة بالدورات بعد إضافتها إلى المنصة.'),
  AcademySection(Icons.workspace_premium_rounded, 'شهاداتي', 'شهاداتك وإنجازاتك',
      'بعد إكمال دورة واجتياز متطلباتها ستظهر شهادتك هنا.'),
];

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  void _open(BuildContext context, AcademySection section) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SectionPage(section: section),
    ));
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('أكاديمية لمحة', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          body: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [Color(0xFF2475B9), Color(0xFF123B70)],
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('مرحباً بك في لمحة', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.bold)),
                    SizedBox(height: 10),
                    Text('تعلّم اليوم… واصنع مستقبلك', style: TextStyle(color: Colors.white, fontSize: 17)),
                    SizedBox(height: 20),
                    Icon(Icons.auto_stories_rounded, color: Color(0xFFE7C77A), size: 48),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              for (final section in sections)
                Card(
                  margin: const EdgeInsets.only(bottom: 13),
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                    leading: CircleAvatar(
                      radius: 25,
                      backgroundColor: const Color(0xFFEAF1FA),
                      child: Icon(section.icon, color: const Color(0xFF123B70)),
                    ),
                    title: Text(section.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                    subtitle: Text(section.subtitle),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () => _open(context, section),
                  ),
                ),
            ],
          ),
        ),
      );
}

class SectionPage extends StatelessWidget {
  final AcademySection section;
  const SectionPage({super.key, required this.section});

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(title: Text(section.title, style: const TextStyle(fontWeight: FontWeight.bold))),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius:  forty,
                    backgroundColor: const Color(0xFFEAF1FA),
                    child: Icon(section.icon, size: 42, color: const Color(0xFF123B70)),
                  ),
                  const SizedBox(height: 22),
                  Text(section.title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  Text(section.description, style: const TextStyle(fontSize: 16, height: 1.8, color: Color(0xFF5D6675)), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: const Color(0xFFFFF6DF), borderRadius: BorderRadius.circular(14)),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: Color(0xFF9A6B13)),
                        SizedBox(width: 10),
                        Expanded(child: Text('هذه الصفحة أصبحت قابلة للفتح والتنقل. محتوى النظام الفعلي سيُفعّل في مرحلة ربط قاعدة البيانات ولوحات الإدارة.')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

const double forty = 40;
