import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../categories/categories_page.dart';
import '../certificates/verify_certificate_page.dart';
import '../courses/courses_pages.dart';
import '../instructor_application/instructor_application_page.dart';
import '../notifications/notifications_and_profile_page.dart';
import '../payments/payments_and_wallet_page.dart';
import '../quizzes/quizzes_and_assignments_page.dart';

class UserDashboard extends StatefulWidget {
  const UserDashboard({super.key});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  Map<String, dynamic>? profile;
  Map<String, dynamic>? application;
  List<Map<String, dynamic>> announcements = [];
  int unreadNotifications = 0;

  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final result = await supabase
          .from('profiles')
          .select('full_name, phone, role, account_status')
          .eq('id', user.id)
          .single();

      if (result['account_status'] != 'active') {
        await supabase.auth.signOut();
        return;
      }

      Map<String, dynamic>? app;
      if (result['role'] == 'student') {
        app = await supabase
            .from('instructor_applications')
            .select(
              'id,status,admin_note,created_at,'
              'specialty:expertise,experience_years',
            )
            .eq('user_id', user.id)
            .maybeSingle();
      }

      int unreadCount = 0;
      try {
        final unreadRows = await supabase
            .from('notifications')
            .select('id')
            .eq('recipient_id', user.id)
            .eq('is_read', false);
        unreadCount = (unreadRows as List).length;
      } catch (_) {}

      List<Map<String, dynamic>> annList = [];
      try {
        final annRows = await supabase
            .from('announcements')
            .select('id, title, body, created_at')
            .eq('is_published', true)
            .order('created_at', ascending: false)
            .limit(3);
        annList = List<Map<String, dynamic>>.from(annRows);
      } catch (_) {}

      if (!mounted) return;

      setState(() {
        profile = result;
        application = app;
        unreadNotifications = unreadCount;
        announcements = annList;
        loading = false;
        error = null;
      });
    } on PostgrestException catch (e) {
      if (mounted) {
        setState(() {
          error = 'تعذر تحميل بيانات الحساب (${e.message}).';
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'تعذر تحميل بيانات الحساب. تحقق من الاتصال والصلاحيات.';
          loading = false;
        });
      }
    }
  }

  Future<void> logout() async {
    await supabase.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading();

    if (error != null || profile == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(25),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 55, color: Colors.red),
                const SizedBox(height: 15),
                Text(
                  error ?? 'تعذر تحميل الحساب',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton(
                      onPressed: loadProfile,
                      child: const Text('إعادة المحاولة'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: logout,
                      child: const Text('تسجيل الخروج'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    final role = profile!['role'] as String;
    final name = (profile!['full_name'] ?? '').toString();

    final title = switch (role) {
      'admin' => 'لوحة المدير العام',
      'instructor' => 'لوحة المدرّس',
      _ => 'لوحة الطالب',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'أكاديمية لمحة',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'الإشعارات',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsPage()),
              );
              loadProfile();
            },
            icon: Badge(
              isLabelVisible: unreadNotifications > 0,
              label: Text('$unreadNotifications'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: 'إعدادات الحساب',
            onPressed: () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileSettingsPage(initialProfile: profile!),
                ),
              );
              if (changed == true) loadProfile();
            },
            icon: const Icon(Icons.manage_accounts_outlined),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadProfile,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [LamhahColors.blue, LamhahColors.navy],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'مرحباً ${name.isEmpty ? 'بك' : name}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'تعلّم اليوم… واصنع مستقبلك',
                    style: TextStyle(color: LamhahColors.gold),
                  ),
                ],
              ),
            ),
            if (announcements.isNotEmpty) ...[
              const SizedBox(height: 18),
              ...announcements.map(
                (ann) => Card(
                  color: const Color(0xFFFFFBEB),
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const Icon(
                      Icons.campaign_rounded,
                      color: Colors.amber,
                      size: 30,
                    ),
                    title: Text(
                      ann['title'].toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(ann['body'].toString()),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: LamhahColors.navy,
              ),
            ),
            const SizedBox(height: 15),
            if (role == 'admin') ...[
              dashboardItem(
                Icons.menu_book_rounded,
                'إدارة ومراجعة الدورات',
                'إضافة الدورات ومراجعة محتوى المدرّسين ونشرها',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ManageCoursesPage(isAdmin: true),
                  ),
                ),
              ),
              dashboardItem(
                Icons.category_rounded,
                'التصنيفات التعليمية',
                'إضافة وتنظيم المجالات التعليمية',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CategoriesPage()),
                ),
              ),
              dashboardItem(
                Icons.verified_user,
                'طلبات انضمام المدرّسين',
                'مراجعة الطلبات واتخاذ قرار القبول أو الاستكمال',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminApplicationsPage(),
                  ),
                ),
              ),
              dashboardItem(
                Icons.payments_rounded,
                'طلبات ووسائل الدفع',
                'مراجعة إيصالات الاشتراك وتفعيل الدورات للطلاب',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminPaymentsPage(),
                  ),
                ),
              ),
              dashboardItem(
                Icons.people_alt_rounded,
                'المستخدمون ومحافظ الأرباح والإعلانات',
                'إدارة الحسابات وتحرير أرباح المدرّسين ونشر الإعلانات',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminUsersAndFinancePage(),
                  ),
                ),
              ),
              dashboardItem(
                Icons.verified_outlined,
                'التحقق من الشهادات',
                'التأكد من صحة الشهادات الصادرة',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const VerifyCertificatePage(),
                  ),
                ),
              ),
            ] else if (role == 'instructor') ...[
              dashboardItem(
                Icons.menu_book_rounded,
                'دوراتي والمحتوى التعليمي',
                'إنشاء الدورات وإدارة الأقسام والدروس والاختبارات والواجبات',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ManageCoursesPage(isAdmin: false),
                  ),
                ),
              ),
              dashboardItem(
                Icons.people_alt_rounded,
                'طلابي المشتركون',
                'متابعة الطلاب المسجلين في دوراتك التدريبية',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const InstructorStudentsPage(),
                  ),
                ),
              ),
              dashboardItem(
                Icons.account_balance_wallet_rounded,
                'محفظة الأرباح وطلبات السحب',
                'متابعة إيرادات دوراتك وطلب سحب الرصيد المتاح',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const InstructorWalletPage(),
                  ),
                ),
              ),
              dashboardItem(
                Icons.school_rounded,
                'تصفح كتالوج الدورات',
                'استعراض جميع الدورات المنشورة في الأكاديمية',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CoursesCatalogPage(),
                  ),
                ),
              ),
            ] else ...[
              if (application != null)
                ApplicationStatusCard(application: application!),
              dashboardItem(
                Icons.school_rounded,
                'الدورات التعليمية',
                'اكتشف الدورات المتاحة واشترك فيها',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CoursesCatalogPage(),
                  ),
                ),
              ),
              dashboardItem(
                Icons.video_library_rounded,
                'مكتبتي التعليمية',
                'تابع الدورات المشترك بها وتقدمك في الدروس',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const CoursesCatalogPage(myLibraryOnly: true),
                  ),
                ),
              ),
              dashboardItem(
                Icons.quiz_rounded,
                'الاختبارات التقييمية',
                'أدِّ الاختبارات المنشورة لدوراتك واطّلع على درجاتك',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const StudentQuizzesHubPage(),
                  ),
                ),
              ),
              dashboardItem(
                Icons.workspace_premium_rounded,
                'شهاداتي',
                'شهاداتك المعتمدة ورموز التحقق الخاصة بها',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const StudentCertificatesPage(),
                  ),
                ),
              ),
              if (application == null ||
                  application!['status'] == 'rejected' ||
                  application!['status'] == 'needs_more_info')
                dashboardItem(
                  Icons.workspace_premium_outlined,
                  'التقديم كمدرّس',
                  'انضم إلى فريق مدرّسي أكاديمية لمحة',
                  onTap: () async {
                    final submitted = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const InstructorApplicationPage(),
                      ),
                    );
                    if (submitted == true) loadProfile();
                  },
                ),
            ],
            const SizedBox(height: 20),
            const Center(
              child: Text(
                'أكاديمية لمحة ©',
                style: TextStyle(color: Colors.black45),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget dashboardItem(
    IconData icon,
    String title,
    String subtitle, {
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: LamhahColors.softBlue,
          child: Icon(icon, color: LamhahColors.navy),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
