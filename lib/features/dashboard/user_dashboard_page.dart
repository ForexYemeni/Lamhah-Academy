import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

// Stubs/imports that Stage 4 will expand seamlessly; Stage 3 already wires Core pages!
import '../categories/categories_page.dart';
import '../certificates/verify_certificate_page.dart';
import '../instructor_application/instructor_application_page.dart';
import '../notifications/notifications_and_profile_page.dart';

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

      final unreadRows = await supabase
          .from('notifications')
          .select('id')
          .eq('recipient_id', user.id)
          .eq('is_read', false);

      final annRows = await supabase
          .from('announcements')
          .select('id, title, body, created_at')
          .eq('is_published', true)
          .order('created_at', ascending: false)
          .limit(3);

      if (!mounted) return;

      setState(() {
        profile = result;
        application = app;
        unreadNotifications = (unreadRows as List).length;
        announcements = List<Map<String, dynamic>>.from(annRows);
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
      'admin' => 'لوحة المدير',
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
                Icons.category_rounded,
                'التصنيفات',
                'تنظيم المجالات التعليمية',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CategoriesPage()),
                ),
              ),
              dashboardItem(
                Icons.verified_user,
                'طلبات انضمام المدرّسين',
                'مراجعة الطلبات واتخاذ قرار القبول',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminApplicationsPage(),
                  ),
                ),
              ),
            ] else if (role == 'instructor') ...[
              dashboardItem(
                Icons.workspace_premium_rounded,
                'التحقق من الشهادات',
                'التحقق الفوري من صحة الشهادات',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const VerifyCertificatePage(),
                  ),
                ),
              ),
            ] else ...[
              if (application != null)
                ApplicationStatusCard(application: application!),
              dashboardItem(
                Icons.workspace_premium_rounded,
                'شهاداتي',
                'شهاداتك وإنجازاتك',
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
                  Icons.school,
                  'التقديم كمدرّس',
                  'انضم إلى فريق مدرّسي الأكاديمية',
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
    VoidCallback? onTap,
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
