import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../../core/app_updater.dart';
import '../categories/categories_page.dart';
import '../staff/staff_pages.dart' show StaffDashboardPage, StaffAdminPage;
import '../certificates/verify_certificate_page.dart';
import '../courses/courses_pages.dart';
import '../courses/learning_stats_page.dart';
import '../admin/super_admin_page.dart'
    show AdminOverviewTab, SystemTogglesTab, GeneralSettingsTab, AuditLogTab, SiteManagementTab;
import '../admin/user_management_page.dart' show UserManagementPage;
import '../community/community_page.dart';
import '../instructor_application/instructor_application_page.dart';
import '../library/library_page.dart';
import '../live/live_sessions_page.dart';
import '../ai/ai_pages.dart';
import '../medical/medical_atlas_page.dart';
import '../medical/medical_cases_page.dart';
import '../notifications/notifications_and_profile_page.dart';
import '../payments/payments_and_wallet_page.dart';
import '../quizzes/quizzes_and_assignments_page.dart';
import '../auth/auth_pages.dart' show BannedAccountPage;

class UserDashboard extends StatefulWidget {
  const UserDashboard({super.key});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  Map<String, dynamic>? profile;
  Map<String, dynamic>? application;
  Map<String, dynamic> stats = {};
  List<Map<String, dynamic>> announcements = [];
  int unreadNotifications = 0;
  bool isStaff = false;

  // Admin drill-in: when set, the main admin grid is swapped for the
  // embedded section (الموظفون / المستخدمون / ...) rendered in place.
  String? _adminDetail;

  bool loading = true;
  String? error;
  Timer? _statusCheckTimer;
  RealtimeChannel? _profileChannel;
  AppVersionInfo? _updateInfo;
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
    _checkForUpdate();
    // Periodic check every 20 seconds for account status (in case admin suspends while user is online)
    _statusCheckTimer = Timer.periodic(const Duration(seconds: 20), (_) => _checkAccountStatus());
    // Realtime subscription to my own profile for instant logout
    final uid = supabase.auth.currentUser?.id;
    if (uid != null) {
      try {
        _profileChannel = supabase.channel('profile:${uid}')
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'profiles',
            filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: uid),
            callback: (payload) async {
              final newRow = payload.newRecord;
              if (newRow != null && newRow['account_status'] != 'active') {
                final st = newRow['account_status']?.toString() ?? 'suspended';
                var reason = '';
                try { reason = newRow['status_reason']?.toString() ?? ''; } catch (_) {}
                if (mounted) {
                  Navigator.of(context).pushReplacement(MaterialPageRoute(
                    builder: (_) => BannedAccountPage(status: st, reason: reason),
                  ));
                }
              }
            },
          )
          .subscribe();
      } catch (_) { /* ignore if realtime not available */ }
    }
  }

  @override
  void dispose() {
    _statusCheckTimer?.cancel();
    if (_profileChannel != null) {
      try { supabase.removeChannel(_profileChannel!); } catch (_) {}
    }
    super.dispose();
  }

  Future<void> _checkAccountStatus() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;
      final row = await supabase.from('profiles')
          .select('account_status')
          .eq('id', user.id)
          .maybeSingle();
      if (row != null && row['account_status'] != 'active') {
        final st = row['account_status']?.toString() ?? 'suspended';
        var reason = '';
        try {
          final rr = await supabase.from('profiles').select('status_reason').eq('id', user.id).maybeSingle();
          reason = rr?['status_reason']?.toString() ?? '';
        } catch (_) {}
        if (mounted) {
          Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => BannedAccountPage(status: st, reason: reason),
          ));
        }
        return;
      }
    } catch (_) {}
  }

  Future<void> _checkForUpdate() async {
    if (_checkingUpdate) return;
    _checkingUpdate = true;
    try {
      final info = await AppUpdater.fetchLatest();
      if (info == null || !mounted) return;
      final (cur, _) = await AppUpdater.checkNeedsUpdate();
      if (mounted) setState(() { _updateInfo = (info.buildNumber > cur) ? info : null; });
    } catch (_) {}
    finally { _checkingUpdate = false; }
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
        final st = result['account_status']?.toString() ?? 'suspended';
        var reason = '';
        try {
          final rr = await supabase.from('profiles').select('status_reason').eq('id', user.id).maybeSingle();
          reason = rr?['status_reason']?.toString() ?? '';
        } catch (_) {}
        if (mounted) {
          Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => BannedAccountPage(status: st, reason: reason),
          ));
        }
        return;
      }

      // Check if user is an active staff member
      bool staffActive = false;
      try {
        final st = await supabase.from('staff_members')
            .select('id, is_active')
            .eq('user_id', user.id)
            .eq('is_active', true)
            .maybeSingle();
        staffActive = st != null;
      } catch (_) {}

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

      Map<String, dynamic> loadedStats = {};
      try {
        final rpcRes = await supabase.rpc('get_dashboard_stats');
        if (rpcRes is Map) {
          loadedStats = Map<String, dynamic>.from(rpcRes);
        }
      } catch (_) {}

      if (!mounted) return;

      setState(() {
        profile = result;
        application = app;
        unreadNotifications = unreadCount;
        announcements = annList;
        stats = loadedStats;
        isStaff = staffActive;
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

  Future<void> _openAndRefresh(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    loadProfile();
  }

  void _openAdminSection(_AdminSection section) {
    if (section.embedded) {
      setState(() => _adminDetail = section.id);
      return;
    }
    _openAndRefresh(section.pageWidget);
  }

  void _closeAdminDetail() {
    setState(() => _adminDetail = null);
    loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading(label: 'جاري تجهيز بوابتك الأكاديمية...');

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
    final name = (profile!['full_name'] ?? '').toString().trim();

    final roleBadge = switch (role) {
      'admin' => 'الإدارة العليا للمنصة',
      'instructor' => 'عضو هيئة التدريس المعتمد',
      _ => 'متعلم أكاديمية لمحة',
    };

    final roleSubtitle = switch (role) {
      'admin' => 'مركز القيادة المتكامل لإدارة الدورات، المدفوعات، والاعتمادات',
      'instructor' =>
        'استوديو صناعة المحتوى التعليمي ومتابعة المتدربين والأرباح',
      _ => 'بوابتك نحو إتقان المهارات الحديثة والحصول على شهادات معتمدة',
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0C274C),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [LamhahColors.gold, Color(0xFFD4AF37)],
                ),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.school_rounded,
                color: Color(0xFF0C274C),
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'أكاديمية لمحة',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'LAMHAH ACADEMY',
                  style: TextStyle(
                    fontSize: 9.5,
                    letterSpacing: 1.4,
                    color: LamhahColors.gold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          const CurrencySelectorAction(darkBackground: true),
          IconButton(
            tooltip: 'مركز الإشعارات',
            onPressed: () => _openAndRefresh(const NotificationsPage()),
            icon: Badge(
              backgroundColor: LamhahColors.gold,
              textColor: const Color(0xFF0C274C),
              isLabelVisible: unreadNotifications > 0,
              label: Text(
                '$unreadNotifications',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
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
          if (_updateInfo != null)
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  tooltip: 'يتوفر تحديث جديد',
                  onPressed: () => AppUpdater.showUpdateDialog(context, _updateInfo!),
                  icon: const Icon(Icons.download_rounded, color: LamhahColors.gold),
                ),
                const Positioned(
                  top: 6, right: 6,
                  child: SizedBox(width:8, height:8, child: DecoratedBox(
                    decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                    child: SizedBox.expand(),
                  )),
                ),
              ],
            ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: role == 'admin' && _adminDetail != null
          ? _buildAdminDetailBody()
          : RefreshIndicator(
              onRefresh: loadProfile,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // Royal Executive Hero Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF0C274C),
                    LamhahColors.navy,
                    Color(0xFF1D5D9B),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: LamhahColors.gold,
                                width: 2,
                              ),
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                            child: Text(
                              name.isNotEmpty ? name.substring(0, 1) : 'ل',
                              style: const TextStyle(
                                color: LamhahColors.gold,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: LamhahColors.gold
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: LamhahColors.gold
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Text(
                                    roleBadge,
                                    style: const TextStyle(
                                      color: LamhahColors.gold,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'أهلاً بك، ${name.isEmpty ? 'ضيفنا الكريم' : name}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  roleSubtitle,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      _buildKpiStrip(role),
                      const SizedBox(height: 14),
                      // Live exchange rate & commission split indicator
                      ListenableBuilder(
                        listenable: PlatformConfig.instance,
                        builder: (context, _) {
                          final cfg = PlatformConfig.instance;
                          final yer = cfg.currencyByCode('YER');
                          final sar = cfg.currencyByCode('SAR');
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: LamhahColors.gold
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Wrap(
                              spacing: 14,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.currency_exchange_rounded,
                                      size: 16,
                                      color: LamhahColors.gold,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '1\$ = ${cfg.formatNumberSmart(yer.exchangeRate)} ${yer.symbol}  •  ${cfg.formatNumberSmart(sar.exchangeRate)} ${sar.symbol}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.handshake_rounded,
                                      size: 16,
                                      color: LamhahColors.gold,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'حصة المدرب ${cfg.formatNumberSmart(cfg.instructorShareRate)}% • الأكاديمية ${cfg.formatNumberSmart(cfg.defaultAcademyCommissionRate)}%',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Body Content
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Announcements Ribbon
                      if (announcements.isNotEmpty) ...[
                        ...announcements.map(
                          (ann) => Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF59E0B)
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.campaign_rounded,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ann['title'].toString(),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: Color(0xFF78350F),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        ann['body'].toString(),
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          color: Color(0xFF92400E),
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],

                      if (role == 'student' && application != null) ...[
                        ApplicationStatusCard(application: application!),
                        const SizedBox(height: 14),
                      ],

                      // Staff Dashboard entry (appears for active staff regardless of role)
                      if (isStaff) ...[
                        _StaffDashboardCard(),
                        const SizedBox(height: 14),
                      ],

                      // Role-specific Luxury Action Grid
                      if (role == 'admin')
                        _buildAdminSuite()
                      else if (role == 'instructor')
                        _buildInstructorSuite()
                      else
                        _buildStudentSuite(),

                      const SizedBox(height: 28),
                      Center(
                        child: Column(
                          children: [
                            Text(
                              'أكاديمية لمحة للتعليم والتدريب الإلكتروني',
                              style: TextStyle(
                                color: LamhahColors.navy.withValues(alpha: 0.6),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'تعلّم اليوم… واصنع مستقبلك © جميع الحقوق محفوظة',
                              style: TextStyle(
                                color: Colors.black38,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
                ],
              ),
            ),
    );
  }

  Widget _buildKpiStrip(String role) {
    final items = <_KpiItem>[];

    if (role == 'admin') {
      final pendingPays = int.tryParse('${stats['pending_payments']}') ?? 0;
      final pendingApps = int.tryParse('${stats['pending_applications']}') ?? 0;
      final pendingCourses = int.tryParse('${stats['pending_courses']}') ?? 0;
      items.addAll([
        _KpiItem(
          'إجمالي الأعضاء',
          '${stats['total_users'] ?? 0}',
          Icons.groups_rounded,
        ),
        _KpiItem(
          pendingCourses > 0 ? 'دورات بانتظار النشر' : 'دورات منشورة',
          pendingCourses > 0 ? '${stats['pending_courses'] ?? 0}' : '${stats['published_courses'] ?? 0}',
          pendingCourses > 0 ? Icons.hourglass_top_rounded : Icons.ondemand_video_rounded,
          highlight: pendingCourses > 0,
          badge: pendingCourses > 0 ? pendingCourses : null,
        ),
        _KpiItem(
          pendingPays > 0 ? 'مدفوعات معلّقة' : 'مدفوعات للمراجعة',
          '$pendingPays',
          Icons.receipt_long_rounded,
          highlight: pendingPays > 0,
          badge: pendingPays > 0 ? pendingPays : null,
        ),
        _KpiItem(
          pendingApps > 0 ? 'طلبات مدربين جدد' : 'إيرادات معتمدة',
          pendingApps > 0 ? '$pendingApps' : '\$${stats['total_revenue'] ?? 0}',
          pendingApps > 0 ? Icons.person_add_rounded : Icons.trending_up_rounded,
          highlight: pendingApps > 0,
          badge: pendingApps > 0 ? pendingApps : null,
        ),
      ]);
    } else if (role == 'instructor') {
      items.addAll([
        _KpiItem(
          'دوراتي التدريبية',
          '${stats['my_courses'] ?? 0}',
          Icons.video_library_rounded,
        ),
        _KpiItem(
          'طلابي المشتركون',
          '${stats['total_students'] ?? 0}',
          Icons.school_rounded,
        ),
        _KpiItem(
          'الرصيد المتاح',
          '\$${stats['available_balance'] ?? 0}',
          Icons.account_balance_wallet_rounded,
          highlight: true,
        ),
        _KpiItem(
          'إجمالي الأرباح',
          '\$${stats['total_earned'] ?? 0}',
          Icons.monetization_on_rounded,
        ),
      ]);
    } else {
      items.addAll([
        _KpiItem(
          'دوراتي النشطة',
          '${stats['enrolled_courses'] ?? 0}',
          Icons.local_library_rounded,
        ),
        _KpiItem(
          'دروس منجزة',
          '${stats['completed_lessons'] ?? 0}',
          Icons.task_alt_rounded,
        ),
        _KpiItem(
          'اختبارات مجتازة',
          '${stats['passed_quizzes'] ?? 0}',
          Icons.quiz_rounded,
        ),
        _KpiItem(
          'شهادات معتمدة',
          '${stats['certificates_count'] ?? 0}',
          Icons.workspace_premium_rounded,
          highlight: true,
        ),
      ]);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 620;
        final width = isWide
            ? (constraints.maxWidth - 36) / 4
            : (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items.map((k) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
              Container(
              width: width,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: k.highlight
                    ? (k.badge != null ? Colors.red.shade50 : LamhahColors.gold.withValues(alpha: 0.18))
                    : Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: k.highlight
                      ? (k.badge != null ? Colors.red.shade400 : LamhahColors.gold.withValues(alpha: 0.6))
                      : Colors.white.withValues(alpha: 0.14),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      k.icon,
                      color: k.badge != null && k.highlight ? Colors.red.shade700 : LamhahColors.gold,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          k.value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: k.badge != null && k.highlight ? Colors.red.shade100 : Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          k.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: k.badge != null && k.highlight ? Colors.red.shade200 : Colors.white70,
                            fontSize: 11.5,
                            fontWeight: k.badge != null && k.highlight ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (k.badge != null && k.badge! > 0)
              Positioned(top: -8, right: -6, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.shade600,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0,2))],
                ),
                child: Text('${k.badge}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
              )),
            ]);
          }).toList(),
        );
      },
    );
  }

  // ─── UNIFIED ADMIN SURFACE ───
  // One premium, fully-integrated admin surface: 7 themed visual groups, each
  // containing large premium vertical cards. Every card opens its existing
  // implementation (embedded in-place for the shared sections, pushed page
  // otherwise) — no feature replication, no data loss, no permission loss.

  List<_AdminGroup> _adminGroups() {
    final pendingApps = int.tryParse('${stats['pending_applications']}') ?? 0;
    final pendingPays = int.tryParse('${stats['pending_payments']}') ?? 0;
    final pendingCourses = int.tryParse('${stats['pending_courses']}') ?? 0;
    final pendingPayouts = int.tryParse('${stats['pending_payouts']}') ?? 0;
    final staffCount = int.tryParse('${stats['staff_count']}') ?? 0;
    final totalUsers = int.tryParse('${stats['total_users']}') ?? 0;
    final communityReports = int.tryParse('${stats['community_reports']}') ?? 0;
    final medicalCases = int.tryParse('${stats['medical_cases']}') ?? 0;
    final atlasOrgans = int.tryParse('${stats['atlas_organs']}') ?? 0;
    final libraryItems = int.tryParse('${stats['library_items']}') ?? 0;
    final liveSessions = int.tryParse('${stats['live_sessions']}') ?? 0;
    final aiSubs = int.tryParse('${stats['ai_subscriptions']}') ?? 0;

    return [
      _AdminGroup(
        id: 'leadership',
        title: 'القيادة والإدارة المركزية',
        subtitle: 'الإحصاءات الكلية، المستخدمون، الموظفون، الصلاحيات، سجل التدقيق، وإدارة الموقع',
        icon: Icons.admin_panel_settings_rounded,
        accent: const Color(0xFF0C274C),
        deep: const Color(0xFF1D5D9B),
        sections: [
          _AdminSection(
            id: 'overview',
            title: 'نظرة عامة وإحصاءات',
            subtitle: 'مركز القيادة: جميع مؤشرات الأكاديمية الحيّة والتحضير اليومي',
            icon: Icons.dashboard_rounded,
            accent: const Color(0xFF0C274C),
            embedded: true,
            pageWidget: const AdminOverviewTab(),
          ),
          _AdminSection(
            id: 'users',
            title: 'المستخدمون والمتابعة',
            subtitle: 'إدارة حسابات الأعضاء والطلاب والمدربين والمديرين — فلترة وحالات ومتابعة',
            icon: Icons.groups_rounded,
            accent: const Color(0xFF1D4ED8),
            embedded: true,
            countLabel: '$totalUsers مستخدم',
            pageWidget: const UserManagementPage(),
          ),
          _AdminSection(
            id: 'staff',
            title: 'الموظفون',
            subtitle: 'إدارة الموظفات والموظفين — تعيينات تفعيل الحسابات والرواتب',
            icon: Icons.badge_rounded,
            accent: const Color(0xFF0D9488),
            embedded: true,
            countLabel: '$staffCount موظف',
            pageWidget: const StaffAdminPage(embedded: true, initialTab: 0),
          ),
          _AdminSection(
            id: 'roles',
            title: 'الصلاحيات والأدوار',
            subtitle: 'إنشاء الأدوار وتحديد الصلاحيات لكل دور في منظومة الموظفين',
            icon: Icons.shield_rounded,
            accent: const Color(0xFF7C3AED),
            embedded: true,
            pageWidget: const StaffAdminPage(embedded: true, initialTab: 1),
          ),
          _AdminSection(
            id: 'audit',
            title: 'سجل التدقيق والمراجعة',
            subtitle: 'سجل جميع العمليات الإدارية والاعتمادات والتعديلات — مرجعية كاملة',
            icon: Icons.fact_check_rounded,
            accent: const Color(0xFF0D9488),
            embedded: true,
            pageWidget: const AuditLogTab(),
          ),
          _AdminSection(
            id: 'site',
            title: 'إدارة الموقع',
            subtitle: 'هوية الموقع والتواصل والصفحات الثابتة',
            icon: Icons.web_rounded,
            accent: const Color(0xFF1D5D9B),
            embedded: true,
            pageWidget: const SiteManagementTab(includeAnnouncements: false),
          ),
        ],
      ),
      _AdminGroup(
        id: 'education',
        title: 'الإدارة التعليمية',
        subtitle: 'الدورات والدرس والمحتوى، التصنيفات، طلبات انضمام المدربين، الشهادات والتحقق',
        icon: Icons.school_rounded,
        accent: const Color(0xFF1D4ED8),
        deep: const Color(0xFF0C274C),
        sections: [
          _AdminSection(
            id: 'courses',
            title: 'الدورات والدروس والمحتوى واعتمادها',
            subtitle: 'إنشاء الدورات واعتمادها ومراجعة محتوى المدربين واعتماد النشر — إدارة الوحدات والدروس',
            icon: Icons.ondemand_video_rounded,
            accent: const Color(0xFF1D4ED8),
            pendingCount: pendingCourses,
            pendingLabel: 'بانتظار النشر',
            pageWidget: const ManageCoursesPage(isAdmin: true),
          ),
          _AdminSection(
            id: 'categories',
            title: 'التصنيفات والمجالات',
            subtitle: 'تنظيم الأقسام والأقسام التخصصية وترتيب عرضها للطلاب',
            icon: Icons.category_rounded,
            accent: const Color(0xFF0EA5E9),
            pageWidget: const CategoriesPage(),
          ),
          _AdminSection(
            id: 'applications',
            title: 'طلبات انضمام المدربين',
            subtitle: 'فحص طلبات المدربين الجدد واعتمادهم تلقائياً في المنصة',
            icon: Icons.verified_user_rounded,
            accent: const Color(0xFF7C3AED),
            pendingCount: pendingApps,
            pendingLabel: 'طلب جديد',
            pageWidget: const AdminApplicationsPage(),
          ),
          _AdminSection(
            id: 'certificates',
            title: 'الشهادات والتحقق',
            subtitle: 'فحص ومطابقة رموز الشهادات الصادرة عن الأكاديمية',
            icon: Icons.workspace_premium_rounded,
            accent: const Color(0xFF0D9488),
            pageWidget: const VerifyCertificatePage(),
          ),
        ],
      ),
      _AdminGroup(
        id: 'finance',
        title: 'الإدارة المالية',
        subtitle: 'المدفوعات ووسائلها، المحافظ والأرصدة، أسعار الصرف، الاتفاقيات',
        icon: Icons.payments_rounded,
        accent: const Color(0xFF059669),
        deep: const Color(0xFF0C274C),
        sections: [
          _AdminSection(
            id: 'payments',
            title: 'المدفوعات وتفعيل الاشتراكات',
            subtitle: 'مراجعة إيصالات الحوالات وإدارة طلبات الدفع واعتمادها وتفعيل الاشتراكات',
            icon: Icons.payments_rounded,
            accent: const Color(0xFF059669),
            pendingCount: pendingPays,
            pendingLabel: 'إيصال معلّق',
            pageWidget: const AdminPaymentsPage(initialTab: 0),
          ),
          _AdminSection(
            id: 'methods',
            title: 'وسائل الدفع والحسابات',
            subtitle: 'إدارة الحسابات البنكية ووسائل الدفع الآمنة المعتمدة على المنصة',
            icon: Icons.account_balance_rounded,
            accent: const Color(0xFF0D9488),
            pageWidget: const AdminPaymentsPage(initialTab: 1),
          ),
          _AdminSection(
            id: 'wallets',
            title: 'المحافظ والأرصدة',
            subtitle: 'محافظ أرباح المدربين ومراجعة طلبات السحب وسحوها واعتمادها',
            icon: Icons.account_balance_wallet_rounded,
            accent: const Color(0xFFB45309),
            embedded: true,
            pendingCount: pendingPayouts,
            pendingLabel: 'طلب سحب',
            pageWidget: const AdminWalletsSection(),
          ),
          _AdminSection(
            id: 'rates',
            title: 'أسعار الصرف والعملات',
            subtitle: 'التحكم بسعر صرف الدولار مقابل العملات المدعومة وإضافة عملات جديدة',
            icon: Icons.currency_exchange_rounded,
            accent: const Color(0xFF0D9488),
            pageWidget: const AdminPaymentsPage(initialTab: 2),
          ),
          _AdminSection(
            id: 'agreements',
            title: 'اتفاقيات نسب المدربين',
            subtitle: 'تحديد نسبة عمولة الأكاديمية وتحرير بنود اتفاقية الشراكة المالية مع المدربين',
            icon: Icons.handshake_rounded,
            accent: const Color(0xFFB45309),
            pageWidget: const AdminPaymentsPage(initialTab: 3),
          ),
        ],
      ),
      _AdminGroup(
        id: 'community',
        title: 'إدارة المجتمع',
        subtitle: 'المنشورات والتعليقات والبلاغات والأعضاء والإشراف والإعلانات',
        icon: Icons.forum_rounded,
        accent: const Color(0xFF0891B2),
        deep: const Color(0xFF0C274C),
        sections: [
          _AdminSection(
            id: 'moderation',
            title: 'المنشورات والبلاغات والإشراف',
            subtitle: 'مراجعة المنشورات والتعليقات والبلاغات — حذف وإخفاء المحتوى والإشراف عليه',
            icon: Icons.flag_rounded,
            accent: const Color(0xFF0891B2),
            pendingCount: communityReports,
            pendingLabel: 'بلاغ معلّق',
            pageWidget: const CommunityAdminPage(),
          ),
          _AdminSection(
            id: 'announcements',
            title: 'الإعلانات',
            subtitle: 'نشر وإدارة الإعلانات العامة على المنصة للطلاب والمدربين والإداريين',
            icon: Icons.campaign_rounded,
            accent: const Color(0xFFF59E0B),
            embedded: true,
            pageWidget: const AdminAnnouncementsSection(),
          ),
        ],
      ),
      _AdminGroup(
        id: 'medical',
        title: 'الإدارة الطبية',
        subtitle: 'حالات الأكاديمية اليومية، الأطلس الطبي، ونشر المحتوى الطبي',
        icon: Icons.medical_services_rounded,
        accent: const Color(0xFF0F766E),
        deep: const Color(0xFF0C274C),
        sections: [
          _AdminSection(
            id: 'medical_cases',
            title: 'الحالات الطبية واعتمادها',
            subtitle: 'اعتماد ونشر الحالات الطبية اليومية، تعيين حالة اليوم، تثبيت الحالات',
            icon: Icons.medical_services_rounded,
            accent: const Color(0xFF0F766E),
            countLabel: '$medicalCases حالة منشورة',
            pageWidget: const MedicalCasesAdminPage(),
          ),
          _AdminSection(
            id: 'atlas',
            title: 'الأطلس الطبي',
            subtitle: 'استعراض ومعاينة أطلس التشريح الكامل والبحث في 42 عضواً',
            icon: Icons.personal_injury_rounded,
            accent: const Color(0xFF4F46E5),
            countLabel: '$atlasOrgans عضواً',
            pageWidget: const MedicalAtlasPage(),
          ),
        ],
      ),
      _AdminGroup(
        id: 'services',
        title: 'الخدمات التعليمية والإعلامية',
        subtitle: 'المكتبة والكتب والملفات، الجلسات المباشرة واعتمادها',
        icon: Icons.library_books_rounded,
        accent: const Color(0xFF7C3AED),
        deep: const Color(0xFF0C274C),
        sections: [
          _AdminSection(
            id: 'library',
            title: 'المكتبة والكتب والملفات',
            subtitle: 'إدارة الكتب والتصنيفات والملفات، مراجعة المشتريات واعتماد الدفع',
            icon: Icons.menu_book_rounded,
            accent: const Color(0xFF7C3AED),
            countLabel: '$libraryItems مادة',
            pageWidget: const LibraryAdminPage(),
          ),
          _AdminSection(
            id: 'live',
            title: 'الجلسات المباشرة واعتمادها',
            subtitle: 'اعتماد الجلسات، مراقبة البث، صلاحيات المدربين، إعدادات مزود البث',
            icon: Icons.live_tv_rounded,
            accent: const Color(0xFFDC2626),
            countLabel: '$liveSessions جلسة',
            pageWidget: const LiveAdminPage(),
          ),
        ],
      ),
      _AdminGroup(
        id: 'systems',
        title: 'الذكاء الاصطناعي والأنظمة',
        subtitle: 'الذكاء الاصطناعي ومفاتيح التشغيل والإعدادات العامة',
        icon: Icons.smart_toy_rounded,
        accent: const Color(0xFF4F46E5),
        deep: const Color(0xFF0C274C),
        sections: [
          _AdminSection(
            id: 'ai',
            title: 'إدارة الذكاء الاصطناعي',
            subtitle: 'ربط مفتاح AI وضبط النموذج وإعدادات الردود وإدارة الباقات والحصص واختبار الاتصال',
            icon: Icons.smart_toy_rounded,
            accent: const Color(0xFF4F46E5),
            countLabel: '$aiSubs اشتراك',
            embedded: true,
            pageWidget: const AiAdminPage(embedded: true),
          ),
          _AdminSection(
            id: 'toggles',
            title: 'مفاتيح التشغيل',
            subtitle: 'مفاتيح التشغيل والتحكم بنظم الأكاديمية فوراً دون نشر إصدار جديد',
            icon: Icons.tune_rounded,
            accent: const Color(0xFF0D9488),
            embedded: true,
            pageWidget: const SystemTogglesTab(),
          ),
          _AdminSection(
            id: 'settings',
            title: 'الإعدادات العامة',
            subtitle: 'الإعدادات العامة للأكاديمية وهويتها المؤسسية والاتصال',
            icon: Icons.settings_rounded,
            accent: const Color(0xFF1D5D9B),
            embedded: true,
            pageWidget: const GeneralSettingsTab(),
          ),
        ],
      ),
    ];
  }

  Widget _buildAdminSuite() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          'منظومة الإدارة الكلية',
          'جميع أقسام الإدارة والاعتماد الأكاديمي في بوابة واحدة — مركّزة وموحّدة',
        ),
        const SizedBox(height: 16),
        for (final group in _adminGroups()) ...[
          _buildAdminGroup(group),
          const SizedBox(height: 18),
        ],
      ],
    );
  }

  Widget _buildAdminGroup(_AdminGroup group) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF0C274C).withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [group.accent, group.deep],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: group.accent.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(group.icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0C274C),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      group.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.4),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: LamhahColors.gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.4)),
                ),
                child: Text(
                  '${group.sections.length} أقسام',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF8A6D1D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final section in group.sections) ...[
            _buildAdminCard(section),
            if (section != group.sections.last) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _buildAdminCard(_AdminSection section) {
    final pending = section.pendingCount > 0;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: pending
              ? const Color(0xFFEA580C).withValues(alpha: 0.28)
              : const Color(0xFF0C274C).withValues(alpha: 0.07),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0C274C).withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openAdminSection(section),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [section.accent.withValues(alpha: 0.18), section.accent.withValues(alpha: 0.06)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: section.accent.withValues(alpha: 0.22)),
                ),
                child: Icon(section.icon, color: section.accent, size: 27),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0C274C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      section.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.4),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _statusPill(pending ? '${section.pendingCount} ${section.pendingLabel}' : 'نشط',
                            pending ? const Color(0xFFEA580C) : const Color(0xFF059669),
                            pending ? const Color(0xFFFFF7ED) : const Color(0xFFECFDF5)),
                        if (section.countLabel != null) ...[
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: LamhahColors.gold.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              section.countLabel!,
                              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF8A6D1D)),
                            ),
                          ),
                        ],
                        const Spacer(),
                        _enterButton(),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusPill(String text, Color dotColor, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: dotColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: dotColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _enterButton() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0C274C), Color(0xFF1D5D9B)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Color(0x140C274C), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Text('ادخل', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold)),
          SizedBox(width: 5),
          Icon(Icons.chevron_left_rounded, color: Color(0xFFD4AF37), size: 17),
        ],
      ),
    );
  }

  // ─── Detail view (embedded sections rendered in place, no new page) ───
  Widget _buildAdminDetailBody() {
    final group = _adminGroups().firstWhere(
      (g) => g.sections.any((section) => section.id == _adminDetail),
    );
    final section = group.sections.firstWhere((section) => section.id == _adminDetail);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [group.accent, group.deep],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(26),
              bottomRight: Radius.circular(26),
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x330C274C), blurRadius: 16, offset: Offset(0, 6)),
            ],
          ),
          child: Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: _closeAdminDetail,
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(10),
                    child: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 22),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(section.icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${group.title}  •  الإدارة الكلية للمنصة',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: section.pageWidget,
        ),
      ],
    );
  }

  Widget _buildInstructorSuite() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          'استوديو المدرّب المحترف',
          'أنشئ دوراتك وارفع دروسك المرئية والصوتية وتابع طلابك وأرباحك',
        ),
        const SizedBox(height: 14),
        _luxuryGrid([
          _LuxuryTileData(
            icon: Icons.cloud_upload_rounded,
            accent: const Color(0xFF1D4ED8),
            title: 'إدارة دوراتي ورفع الدروس',
            subtitle:
                'إنشاء الدورات ورفع الفيديو والصوت والـ PDF والاختبارات والواجبات',
            badge: 'استوديو المحتوى',
            onTap: () =>
                _openAndRefresh(const ManageCoursesPage(isAdmin: false)),
          ),
          _LuxuryTileData(
            icon: Icons.people_alt_rounded,
            accent: const Color(0xFF0D9488),
            title: 'طلابي المشتركون',
            subtitle: 'قائمة الطلاب المسجلين في دوراتك التدريبية وتواريخ التحاقهم',
            onTap: () => _openAndRefresh(const InstructorStudentsPage()),
          ),
          _LuxuryTileData(
            icon: Icons.account_balance_wallet_rounded,
            accent: const Color(0xFFD97706),
            title: 'محفظة الأرباح والسحب',
            subtitle:
                'كشف تفصيلي بعوائد المبيعات وطلب تحويل الرصيد المتاح لحسابك',
            onTap: () => _openAndRefresh(const InstructorWalletPage()),
          ),
          _LuxuryTileData(
            icon: Icons.handshake_rounded,
            accent: const Color(0xFFB45309),
            title: 'اتفاقية الشراكة ونسبة الأرباح',
            subtitle:
                'قراءة بنود اتفاقية الشراكة المالية وتقسيم العوائد بينك وبين الأكاديمية',
            badge: 'حصة المدرب 80%',
            onTap: () => showDialog(
              context: context,
              builder: (_) => PartnershipAgreementSheet(
                academyRate:
                    PlatformConfig.instance.defaultAcademyCommissionRate,
              ),
            ),
          ),
          _LuxuryTileData(
            icon: Icons.explore_rounded,
            accent: const Color(0xFF7C3AED),
            title: 'استعراض كتالوج الأكاديمية',
            subtitle: 'معاينة الدورات المنشورة في المنصة كما تظهر للطلاب',
            onTap: () => _openAndRefresh(const CoursesCatalogPage()),
          ),
          if (PlatformConfig.instance.isSystemEnabled('live_enabled'))
            _LuxuryTileData(
              icon: Icons.live_tv_rounded,
              accent: const Color(0xFFDC2626),
              title: 'جلساتي المباشرة',
              subtitle: 'إنشاء جلسات مباشرة وجدولتها وإدارتها ومتابعة الحضور والتسجيلات',
              onTap: () => _openAndRefresh(const InstructorLivePage()),
            ),
          if (PlatformConfig.instance.isSystemEnabled('medical_cases_enabled'))
            _LuxuryTileData(
              icon: Icons.medical_services_rounded,
              accent: const Color(0xFF0F766E),
              title: 'إضافة حالة طبية يومية',
              subtitle: 'المساهمة بحالات سريرية تعليمية تُراجع من الإدارة قبل النشر',
              onTap: () => _openAndRefresh(const MedicalCasesPage()),
            ),
          if (PlatformConfig.instance.isSystemEnabled('library_enabled'))
            _LuxuryTileData(
              icon: Icons.menu_book_rounded,
              accent: const Color(0xFF7C3AED),
              title: 'مكتبتي ومراجعي',
              subtitle: 'الوصول للكتب والمراجع التي اشتريتها أو المتاحة مجاناً',
              onTap: () => _openAndRefresh(const LibraryPage()),
            ),
          _LuxuryTileData(
            icon: Icons.forum_rounded,
            accent: const Color(0xFF0891B2),
            title: 'مجتمع الأكاديمية',
            subtitle: 'التفاعل مع زملائك المدربين والطلاب ومناقشة المواضيع التعليمية',
            onTap: () => _openAndRefresh(const CommunityPage()),
          ),
          if (PlatformConfig.instance.isSystemEnabled('ai_enabled'))
            _LuxuryTileData(
              icon: Icons.smart_toy_rounded,
              accent: const Color(0xFF4F46E5),
              title: 'مساعد لمحة الذكي',
              subtitle: 'مساعدك في إعداد خطط الدروس، الأسئلة، وتصحيح الواجبات',
              onTap: () => _openAndRefresh(const AiAssistantPage()),
            ),
        ]),
      ],
    );
  }

  Widget _buildStudentSuite() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Featured Quick-Resume Banner
        InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () =>
              _openAndRefresh(const CoursesCatalogPage(myLibraryOnly: true)),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0D9488).withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.play_circle_fill_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'واصل رحلتك التعليمية الآن',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'انتقل مباشرةً إلى مكتبتك لمتابعة الدروس وإتمام متطلبات الشهادة',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        _sectionHeader(
          'البوابة التعليمية للطالب',
          'تصفّح الدورات، شاهد الدروس، اختبر مستواك، واستلم شهاداتك',
        ),
        const SizedBox(height: 14),
        _luxuryGrid([
          _LuxuryTileData(
            icon: Icons.auto_stories_rounded,
            accent: const Color(0xFF1D4ED8),
            title: 'تصفّح الدورات التدريبية',
            subtitle: 'استكشف أحدث الدورات المجانية والاحترافية في جميع المجالات',
            badge: 'الكتالوج الشامل',
            onTap: () => _openAndRefresh(const CoursesCatalogPage()),
          ),
          _LuxuryTileData(
            icon: Icons.video_library_rounded,
            accent: const Color(0xFF059669),
            title: 'مكتبتي ودروسي',
            subtitle: 'شاهد دروس الفيديو والصوت والـ PDF للدورات المشترك بها',
            onTap: () =>
                _openAndRefresh(const CoursesCatalogPage(myLibraryOnly: true)),
          ),
          _LuxuryTileData(
            icon: Icons.quiz_rounded,
            accent: const Color(0xFF7C3AED),
            title: 'الاختبارات التقييمية',
            subtitle: 'خُض الاختبارات التفاعلية وتعرّف على نتيجتك الفورية',
            onTap: () => _openAndRefresh(const StudentQuizzesHubPage()),
          ),
          _LuxuryTileData(
            icon: Icons.insights_rounded,
            accent: const Color(0xFF0891B2),
            title: 'إحصائيات التعلم',
            subtitle: 'تابع تقدمك في الدورات ونتائج الاختبارات والدروس التي تحتاج مراجعة',
            onTap: () => _openAndRefresh(const LearningStatsPage()),
          ),
          _LuxuryTileData(
            icon: Icons.workspace_premium_rounded,
            accent: const Color(0xFFD97706),
            title: 'شهاداتي المعتمدة',
            subtitle: 'استعرض شهادات إتمام الدورات وانسخ رموز التحقق الرسمية',
            onTap: () => _openAndRefresh(const StudentCertificatesPage()),
          ),
          if (application == null ||
              application!['status'] == 'rejected' ||
              application!['status'] == 'needs_more_info')
            _LuxuryTileData(
              icon: Icons.co_present_rounded,
              accent: const Color(0xFF0EA5E9),
              title: 'الانضمام كمدرب في الأكاديمية',
              subtitle: 'شارك خبرتك المهنية وابدأ بتقديم دوراتك وتحقيق الدخل',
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
        ]),

        // ===== NEW ULTIMATE SYSTEMS (gated by toggles) =====
        if (PlatformConfig.instance.isSystemEnabled('community_enabled') ||
            PlatformConfig.instance.isSystemEnabled('live_enabled') ||
            PlatformConfig.instance.isSystemEnabled('library_enabled')) ...[
          const SizedBox(height: 22),
          _sectionHeader(
            'الأنظمة التفاعلية',
            'التواصل والجلسات المباشرة والمكتبة المعرفية وفق إعدادات الإدارة',
          ),
          const SizedBox(height: 14),
          _luxuryGrid([
            if (PlatformConfig.instance.isSystemEnabled('community_enabled'))
              _LuxuryTileData(
                icon: Icons.people_alt_rounded,
                accent: const Color(0xFF0891B2),
                title: 'مجتمع لمحة',
                subtitle: 'انضم إلى النقاشات وشارك خبرتك وتفاعل مع الطلاب والمدربين',
                onTap: () => _openAndRefresh(const CommunityPage()),
              ),
            if (PlatformConfig.instance.isSystemEnabled('live_enabled'))
              _LuxuryTileData(
                icon: Icons.live_tv_rounded,
                accent: const Color(0xFFDC2626),
                title: 'الجلسات المباشرة',
                subtitle: 'احضر جلسات مباشرة تفاعلية مع المدربين وسجّل مسبقاً',
                onTap: () => _openAndRefresh(const LiveSessionsPage()),
              ),
            if (PlatformConfig.instance.isSystemEnabled('library_enabled'))
              _LuxuryTileData(
                icon: Icons.menu_book_rounded,
                accent: const Color(0xFF7C3AED),
                title: 'مكتبة المعرفة',
                subtitle: 'كتب ومراجع طبية وأدلة وملخصات مجانية ومدفوعة',
                onTap: () => _openAndRefresh(const LibraryPage()),
              ),
          ]),
        ],

        // ===== AI (separate section) =====
        if (PlatformConfig.instance.isSystemEnabled('ai_enabled') ||
            PlatformConfig.instance.isSystemEnabled('medical_cases_enabled')) ...[
          const SizedBox(height: 22),
          _sectionHeader(
            'التعلم الذكي',
            'مساعد ذكي للإجابة عن أسئلتك وشرح المفاهيم الطبية',
          ),
          const SizedBox(height: 14),
          _luxuryGrid([
            if (PlatformConfig.instance.isSystemEnabled('ai_enabled'))
              _LuxuryTileData(
                icon: Icons.smart_toy_rounded,
                accent: const Color(0xFF7C3AED),
                title: 'مساعد لمحة الذكي',
                subtitle: 'اشرح درساً، اشرح مصطلحاً، أنشئ أسئلة، أو راجع حالة طبية بمساعدة الذكاء الاصطناعي',
                onTap: () => _openAndRefresh(const AiAssistantPage()),
              ),
            if (PlatformConfig.instance.isSystemEnabled('medical_cases_enabled'))
              _LuxuryTileData(
                icon: Icons.medical_information_rounded,
                accent: const Color(0xFF0F766E),
                title: 'الحالات الطبية',
                subtitle: 'حالات سريرية تعليمية لاختبار مهاراتك التشخيصية',
                onTap: () => _openAndRefresh(const MedicalCasesPage()),
              ),
            if (PlatformConfig.instance.isSystemEnabled('atlas_enabled'))
              _LuxuryTileData(
                icon: Icons.personal_injury_rounded,
                accent: const Color(0xFF4F46E5),
                title: 'الأطلس الطبي',
                subtitle: 'مرجع تشريحي تعليمي شامل',
                onTap: () => _openAndRefresh(const MedicalAtlasPage()),
              ),
          ]),
        ],
      ],
    );
  }

  Widget _sectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0C274C),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 13, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _luxuryGrid(List<_LuxuryTileData> tiles) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth > 640 ? 2 : 1;
        final tileWidth =
            cols == 2 ? (constraints.maxWidth - 14) / 2 : constraints.maxWidth;

        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: tiles.map((t) {
            return SizedBox(
              width: tileWidth,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                elevation: 2,
                shadowColor: Colors.black.withValues(alpha: 0.08),
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: t.onTap,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                t.accent.withValues(alpha: 0.18),
                                t.accent.withValues(alpha: 0.08),
                              ],
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: t.accent.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Icon(t.icon, color: t.accent, size: 28),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (t.badge != null) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: t.accent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    t.badge!,
                                    style: TextStyle(
                                      color: t.accent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                              ],
                              Text(
                                t.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0C274C),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                t.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.8,
                                  color: Colors.black54,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F6FB),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: LamhahColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}


class _AdminSection {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final int pendingCount;
  final String pendingLabel;
  final String? countLabel;
  final bool embedded;
  final Widget pageWidget;

  const _AdminSection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    this.pendingCount = 0,
    this.pendingLabel = '',
    this.countLabel,
    this.embedded = false,
    required this.pageWidget,
  });
}

class _AdminGroup {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color deep;
  final List<_AdminSection> sections;

  const _AdminGroup({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.deep,
    required this.sections,
  });
}

class _KpiItem {

  final String label;
  final String value;
  final IconData icon;
  final bool highlight;
  final int? badge;

  const _KpiItem(
    this.label,
    this.value,
    this.icon, {
    this.highlight = false,
    this.badge,
  });
}

class _LuxuryTileData {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;

  const _LuxuryTileData({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    this.badge,
    required this.onTap,
  });
}

class _StaffDashboardCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shadowColor: LamhahColors.navy.withValues(alpha: 0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => const StaffDashboardPage(),
          ));
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              colors: [const Color(0xFF4A148C), const Color(0xFF6A1B9A), const Color(0xFF8E24AA)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 30),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('لوحة الموظفين',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
                SizedBox(height: 4),
                Text('المهام، الإحصائيات، الرواتب، والصلاحيات الموكلة إليك',
                    style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
              ]),
            ),
            const Icon(Icons.arrow_forward_rounded, color: Colors.white),
          ]),
        ),
      ),
    );
  }
}
