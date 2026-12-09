import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lamhah_academy/main.dart';

class AppEntry extends StatelessWidget {
  const AppEntry({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: db.auth.onAuthStateChange,
    builder: (context, snap) =>
        db.auth.currentUser == null ? const HomePage() : const AcademyShell(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> cats = [];
  List<Map<String, dynamic>> courses = [];
  String? role;
  bool busy = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final c = await db.from('categories').select().eq('is_active', true).order('sort_order');
      final co = await db.from('courses')
          .select()
          .eq('status', 'published')
          .order('created_at', ascending: false)
          .limit(8);
      final uid = db.auth.currentUser?.id;
      String? r;
      if (uid != null) {
        final p = await db.from('profiles').select('role').eq('id', uid).maybeSingle();
        r = p?['role'];
      }
      if (mounted) {
        setState(() {
          cats = c.map((e) => Map<String, dynamic>.from(e)).toList();
          courses = co.map((e) => Map<String, dynamic>.from(e)).toList();
          role = r;
          busy = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => busy = false);
    }
  }

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final loggedIn = db.auth.currentUser != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('أكاديمية لمحة'),
        centerTitle: true,
        actions: [
          if (!loggedIn)
            TextButton(
              onPressed: () => _open(const AuthPage()),
              child: const Text('تسجيل الدخول', style: TextStyle(color: navy)),
            )
          else
            IconButton(
              onPressed: () async {
                await db.auth.signOut();
                if (mounted) setState(() {});
              },
              icon: const Icon(Icons.logout),
              tooltip: 'تسجيل الخروج',
            )
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_stories, color: navy, size: 42),
                  SizedBox(height: 8),
                  Text('أكاديمية لمحة', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy)),
                ],
              ),
            ),
            ListTile(leading: const Icon(Icons.home), title: const Text('الرئيسية'), onTap: () { Navigator.pop(context); }),
            ListTile(leading: const Icon(Icons.explore), title: const Text('الدورات'), onTap: () { Navigator.pop(context); _open(const CatalogPage()); }),
            ListTile(leading: const Icon(Icons.person), title: const Text('حسابي'), onTap: () { Navigator.pop(context); _open(loggedIn ? const AccountPage() : const AuthPage()); }),
            ListTile(leading: const Icon(Icons.school), title: const Text('كن مدرباً'), onTap: () { Navigator.pop(context); _open(const InstructorApplicationPage()); }),
            if (role == 'admin')
              ListTile(leading: const Icon(Icons.category), title: const Text('إدارة التصنيفات'), onTap: () { Navigator.pop(context); _open(const CategoriesPage()); }),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(22)),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('تعلّم اليوم… واصنع مستقبلك', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('مساحة معرفية تجمعك بدورات وخبرات تصنع مستقبلك.', style: TextStyle(color: Colors.white)),
                  SizedBox(height: 14),
                  Icon(Icons.auto_stories, color: gold, size: 40),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _open(const CatalogPage()),
              icon: const Icon(Icons.search),
              label: const Text('تصفّح الدورات'),
            ),
            const SizedBox(height: 18),
            if (cats.isNotEmpty) ...[
              const Text('التخصصات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: cats.map((c) => ActionChip(
                  label: Text(c['name'] ?? ''),
                  onPressed: () => _open(const CatalogPage()),
                )).toList(),
              ),
              const SizedBox(height: 18),
            ],
            const Text('دورات مميزة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
            const SizedBox(height: 10),
            if (busy)
              const Center(child: CircularProgressIndicator())
            else if (courses.isEmpty)
              const Padding(padding: EdgeInsets.all(20), child: Text('لا توجد دورات منشورة حالياً.'))
            else
              ...courses.map((r) => CourseCard(
                    row: r,
                    onTap: () => _open(CourseDetailPage(course: r)),
                  )),
            const SizedBox(height: 22),
            const Text('لماذا أكاديمية لمحة؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
            const SizedBox(height: 10),
            ...[
              'محتوى عربي أصيل بإشراف نخبة من المدربين.',
              'تعلّم بأسلوب عملي مع تتبّع لتقدّمك.',
              'شهادات معتمدة عند إكمال الدورات بنجاح.',
              'دفع آمن ووسائل دفع محلية متاحة في اليمن.',
            ].map((t) => ListTile(leading: const Icon(Icons.check_circle, color: blue), title: Text(t))),
            const SizedBox(height: 18),
            const Text('تواصل معنا', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
            const SizedBox(height: 8),
            const Text('البريد: info@lamhah.academy\nللاستفسارات والشراكات الأكاديمية.'),
            const SizedBox(height: 20),
            const Divider(),
            const Center(child: Text('© أكاديمية لمحة — جميع الحقوق محفوظة', style: TextStyle(color: Colors.grey))),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
