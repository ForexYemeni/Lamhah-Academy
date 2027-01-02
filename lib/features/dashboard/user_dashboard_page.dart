import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../../core/app_updater.dart';
import '../../core/translation_and_settings_service.dart';
import '../../core/perf_cache.dart';
import '../../core/typography_service.dart';
import '../payments/student_my_requests_page.dart';
import '../../core/deferred_page_loader.dart';
import '../payments/admin_unified_payments_page.dart' deferred as admin_payments_lib;
import '../admin/admin_gift_access_page.dart';
import '../admin/admin_education_unified_hub_page.dart';
import '../admin/course_categories_admin_page.dart';
import '../admin/royal_luxury_tabbed_hub_page.dart';
import '../admin/telegram_channels_admin_page.dart';
import '../courses/courses_hub_page.dart';
import '../lesson_questions/lesson_questions_feature.dart';
import '../guest_mode/guest_mode_service_and_ui.dart';
import '../support/support_chat_feature.dart';
import '../academic_curricula/academic_curricula_feature.dart';
import 'global_search_page.dart';
import '../categories/categories_page.dart';
import '../staff/staff_pages.dart' deferred as staff_pages_lib show StaffDashboardPage, StaffAdminPage;
import '../certificates/admin_certificate_settings_page.dart';
import '../certificates/verify_certificate_page.dart';
import '../courses/courses_pages.dart';
import '../calculators/clinical_calculators_page.dart';
import '../interactive_courses/ecg_mastery_page.dart';
import '../interactive_courses/interactive_courses_admin_page.dart';
import '../career_tracks/career_tracks_pages.dart';
import '../career_tracks/career_tracks_admin_page.dart';
import '../simulations/lamhah_simulation_platform_page.dart';
import '../drugs/drug_guide_page.dart' deferred as drug_guide_lib;
import '../subscriptions/alt_system_page.dart';
import '../portfolio/medical_portfolio_cv_page.dart' deferred as portfolio_cv_lib;
import '../subscriptions/feature_subscriptions_page.dart';
import '../courses/learning_stats_page.dart';
import '../admin/super_admin_page.dart'
    show AdminOverviewTab, SystemTogglesTab, GeneralSettingsTab, AndroidLiteSettingsTab, AuditLogTab, SiteManagementTab;
import '../admin/user_management_page.dart' deferred as user_mgmt_lib show UserManagementPage;
import '../community/community_page.dart';
import '../instructor_application/instructor_application_page.dart';
import '../library/library_page.dart' deferred as library_lib;
import '../live/live_sessions_page.dart';
import '../ai/ai_pages.dart';
import '../medical/medical_atlas_page.dart' deferred as medical_atlas_lib;
import '../medical/medical_cases_page.dart' deferred as medical_cases_lib;
import '../notifications/notifications_and_profile_page.dart';
import '../payments/payments_and_wallet_page.dart';
import '../quizzes/quizzes_and_assignments_page.dart';
import '../auth/auth_pages.dart' show BannedAccountPage;
import 'premium_panels.dart';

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

  // Per-role real stats (instructor / student). Populated in loadProfile()
  // so the KPI strip and group counts always reflect live data, never placeholders.
  Map<String, dynamic> instructorStats = {};
  Map<String, dynamic> studentStats = {};

  // Admin drill-in: when set, the main admin grid is swapped for the
  // embedded section (الموظفون / المستخدمون / ...) rendered in place.
  String? _adminDetail;

  bool loading = true;
  String? error;
  Timer? _statusCheckTimer;
  RealtimeChannel? _profileChannel;
  AppVersionInfo? _updateInfo;
  bool _checkingUpdate = false;
  AltAccessResult _altAccess = const AltAccessResult(status: 'disabled');

  bool _sectionsGridMode = false;
  static const String _kSectionsGridModeKey = 'lamhah_home_sections_grid_mode';

  Future<void> _loadSectionsGridMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_kSectionsGridModeKey) ?? false;
      if (mounted && saved != _sectionsGridMode) {
        setState(() => _sectionsGridMode = saved);
      }
    } catch (_) {}
  }

  Future<void> _toggleSectionsGridMode() async {
    final next = !_sectionsGridMode;
    setState(() => _sectionsGridMode = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kSectionsGridModeKey, next);
    } catch (_) {}
  }

  FeatureAccessState? _featureAccess;

  bool _checkingAlt = false;

  Future<void> _checkAltSystem() async {
    // In-flight guard: never stack overlapping checks (timer + manual
    // refresh + expiry callbacks can otherwise pile up network requests).
    if (_checkingAlt) return;
    _checkingAlt = true;
    try {
      final results = await Future.wait<dynamic>([
        AltSystemService.checkAccess(),
        FeatureAccessService.load(),
      ]);
      if (!mounted) return;
      setState(() {
        _altAccess = results[0] as AltAccessResult;
        _featureAccess = results[1] as FeatureAccessState;
      });
    } finally {
      _checkingAlt = false;
    }
  }

  bool _giftDialogShown = false;

  Future<void> _checkPendingAdminGift() async {
    if (_giftDialogShown) return;
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final rows = await supabase
          .from('notifications')
          .select('id, title, body')
          .eq('recipient_id', uid)
          .eq('type', 'admin_gift')
          .eq('is_read', false)
          .order('created_at', ascending: false)
          .limit(1);
      final list = List<Map<String, dynamic>>.from(rows);
      if (list.isEmpty || !mounted) return;
      _giftDialogShown = true;
      final gift = list.first;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => StudentGiftFireworksDialog(
          title: (gift['title'] ?? '🎁 هدية خاصة من إدارة أكاديمية لمحة!').toString(),
          body: (gift['body'] ?? '').toString(),
          onClaim: () async {
            Navigator.pop(ctx);
            try {
              await supabase
                  .from('notifications')
                  .update({'is_read': true})
                  .eq('id', gift['id'].toString());
            } catch (_) {}
            loadProfile();
          },
        ),
      );
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _loadSectionsGridMode();
    loadProfile();
    _checkPendingAdminGift();
    _checkForUpdate();
    _checkAltSystem();
    // Periodic check every 60 seconds for account status & Alt System
    // trial/lock. Account suspension is also pushed instantly via the
    // Realtime profile channel below, so 60s polling is plenty — and it
    // cuts background network traffic by two-thirds vs. the old 20s tick.
    _statusCheckTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      _checkAccountStatus();
      _checkAltSystem();
    });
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

  // ─── Real per-role stats ───
  // Powers the instructor / student KPI strip and group counters.
  // Every value is read from live Supabase data — never fabricated.

  Future<Map<String, dynamic>> _loadInstructorStats(String uid) async {
    // Lamhah 2.0: server-side aggregation (one RPC, no N+1, no silent
    // multi-currency sums). Falls back to the legacy client computation if
    // the RPC is unavailable (e.g., migration not applied yet).
    try {
      final res = await supabase.rpc('get_instructor_dashboard_stats');
      if (res is Map) return Map<String, dynamic>.from(res);
    } catch (_) {}
    final res = <String, dynamic>{
      'total_courses': 0,
      'published_courses': 0,
      'pending_courses': 0,
      'total_students': 0,
      'sales_count': 0,
      'sales_amount': 0.0,
      'avg_rating': 0.0,
      'rating_count': 0,
      'available_balance': 0.0,
      'pending_balance': 0.0,
      'total_earned': 0.0,
      'pending_payouts': 0,
    };
    try {
      final courseRows = await supabase
          .from('courses')
          .select('id, status')
          .eq('instructor_id', uid);
      final courses = List<Map<String, dynamic>>.from(courseRows as List);
      res['total_courses'] = courses.length;
      res['published_courses'] =
          courses.where((c) => c['status'] == 'published').length;
      res['pending_courses'] = courses
          .where((c) => c['status'] != 'published' && c['status'] != 'archived')
          .length;

      final cids = courses.map((c) => c['id'].toString()).toList();

      // Unique students enrolled in my courses + payment sales
      int studentCount = 0;
      int salesCount = 0;
      double salesAmount = 0;
      if (cids.isNotEmpty) {
        try {
          final enrollRows = await supabase
              .from('enrollments')
              .select('student_id')
              .inFilter('course_id', cids);
          studentCount = (List<Map>.from(enrollRows as List))
              .map((e) => e['student_id']?.toString())
              .where((s) => s != null && s.isNotEmpty)
              .toSet()
              .length;
        } catch (_) {}
        try {
          final orderRows = await supabase
              .from('payment_orders')
              .select('id, amount, status')
              .inFilter('course_id', cids)
              .eq('status', 'paid');
          final orders = List<Map>.from(orderRows as List);
          salesCount = orders.length;
          salesAmount = orders.fold<double>(
              0, (sum, o) => sum + (num.tryParse(o['amount']?.toString() ?? '0') ?? 0).toDouble());
        } catch (_) {}
        try {
          final reviewRows = await supabase
              .from('course_reviews')
              .select('rating')
              .inFilter('course_id', cids);
          final reviews = List<Map>.from(reviewRows as List);
          final ratings = reviews
              .map((r) => num.tryParse(r['rating']?.toString() ?? '0') ?? 0)
              .where((r) => r > 0)
              .toList();
          if (ratings.isNotEmpty) {
            res['rating_count'] = reviews.length;
            res['avg_rating'] = ratings.reduce((a, b) => a + b) / ratings.length;
          }
        } catch (_) {}
      }
      res['total_students'] = studentCount;
      res['sales_count'] = salesCount;
      res['sales_amount'] = salesAmount;

      // Wallet balances
      try {
        final w = await supabase
            .from('instructor_wallets')
            .select('available_balance, pending_balance, total_earned')
            .eq('instructor_id', uid)
            .maybeSingle();
        if (w != null) {
          res['available_balance'] = num.tryParse(w['available_balance']?.toString() ?? '0') ?? 0.0;
          res['pending_balance'] = num.tryParse(w['pending_balance']?.toString() ?? '0') ?? 0.0;
          res['total_earned'] = num.tryParse(w['total_earned']?.toString() ?? '0') ?? 0.0;
        }
      } catch (_) {}

      // Pending payout requests
      try {
        final p = await supabase
            .from('payout_requests')
            .select('id')
            .eq('instructor_id', uid)
            .eq('status', 'pending');
        res['pending_payouts'] = (p as List).length;
      } catch (_) {}

      // Certificates issued for my courses
      try {
        if (cids.isNotEmpty) {
          final certRows = await supabase
              .from('certificates')
              .select('id')
              .inFilter('course_id', cids);
          res['certificates_issued'] = (certRows as List).length;
        }
      } catch (_) {}
    } catch (_) {
      // partial data is acceptable; UI must degrade to zero-safe values
    }
    return res;
  }

  Future<Map<String, dynamic>> _loadStudentStats(String uid) async {
    // Lamhah 2.0: server-side aggregation replaces the sequential N+1
    // queries. Legacy fallback kept for environments without the migration.
    try {
      final res = await supabase.rpc('get_student_dashboard_stats');
      if (res is Map) return Map<String, dynamic>.from(res);
    } catch (_) {}
    final res = <String, dynamic>{
      'enrolled_courses': 0,
      'completed_courses': 0,
      'completed_lessons': 0,
      'total_lessons': 0,
      'progress_pct': 0,
      'passed_quizzes': 0,
      'total_attempts': 0,
      'certificates_count': 0,
      'completed_course_titles': <String>[],
    };
    try {
      final enrollRaw = await supabase
          .from('enrollments')
          .select('id, status, course_id')
          .eq('student_id', uid);
      final enrollments = List<Map<String, dynamic>>.from(enrollRaw as List);
      final activeEnrolls = enrollments.where((e) => e['status'] == 'active' || e['status'] == 'completed').toList();
      res['enrolled_courses'] = activeEnrolls.length;
      res['completed_courses'] = activeEnrolls.where((e) => e['status'] == 'completed').length;

      final cids = activeEnrolls.map((e) => e['course_id']?.toString()).where((s) => s != null && s.isNotEmpty).toList();

      // Lessons completed
      final progRaw = await supabase
          .from('lesson_progress')
          .select('lesson_id, completed')
          .eq('student_id', uid);
      final prog = List<Map<String, dynamic>>.from(progRaw as List);
      final completedLessons = prog.where((p) => p['completed'] == true).length;
      res['completed_lessons'] = completedLessons;

      // Total lessons across enrolled courses
      int totalLessons = 0;
      if (cids.isNotEmpty) {
        try {
          final secRaw = await supabase
              .from('course_sections')
              .select('id')
              .inFilter('course_id', cids);
          final secIds = (secRaw as List).map((s) => s['id'].toString()).toList();
          if (secIds.isNotEmpty) {
            final lessonRaw = await supabase
                .from('lessons')
                .select('id')
                .inFilter('section_id', secIds);
            totalLessons = (lessonRaw as List).length;
          }
        } catch (_) {}
      }
      res['total_lessons'] = totalLessons;
      res['progress_pct'] = totalLessons > 0
          ? ((completedLessons / totalLessons) * 100).round()
          : 0;

      // Quiz attempts
      try {
        final quizRaw = await supabase
            .from('quiz_attempts')
            .select('id, passed')
            .eq('student_id', uid);
        final quizzes = List<Map<String, dynamic>>.from(quizRaw as List);
        res['total_attempts'] = quizzes.length;
        res['passed_quizzes'] = quizzes.where((q) => q['passed'] == true).length;
      } catch (_) {}

      // Certificates
      try {
        final certRaw = await supabase
            .from('certificates')
            .select('id')
            .eq('student_id', uid);
        res['certificates_count'] = (certRaw as List).length;
      } catch (_) {}
    } catch (_) {
      // partial data is acceptable; UI must degrade to zero-safe values
    }
    return res;
  }

  Future<void> loadProfile() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() {
            profile = {
              'full_name': 'زائر أكاديمية لمحة',
              'role': 'student',
              'account_status': 'active',
            };
            loading = false;
          });
        }
        return;
      }
      LamhahPerfCache.instance.ensureAuthBound(supabase);

      // Instant SWR render from user-scoped cache (0ms on repeat visits)
      final cached = LamhahPerfCache.instance.get<Map<String, dynamic>>(
        'dashboard_bundle',
        uid: user.id,
      );
      if (cached != null && mounted) {
        setState(() {
          profile = Map<String, dynamic>.from(cached['profile'] as Map);
          application = cached['application'] != null
              ? Map<String, dynamic>.from(cached['application'] as Map)
              : null;
          unreadNotifications = (cached['unread'] as int?) ?? 0;
          announcements = List<Map<String, dynamic>>.from(cached['announcements'] as List? ?? []);
          stats = Map<String, dynamic>.from(cached['stats'] as Map? ?? {});
          instructorStats = Map<String, dynamic>.from(cached['instructorStats'] as Map? ?? {});
          studentStats = Map<String, dynamic>.from(cached['studentStats'] as Map? ?? {});
          isStaff = (cached['isStaff'] as bool?) ?? false;
          loading = false;
          error = null;
        });
      }

      final result = await supabase
          .from('profiles')
          .select('id, full_name, phone, avatar_path, role, account_status')
          .eq('id', user.id)
          .single()
          .timeout(const Duration(seconds: 6));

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

      // Render dashboard immediately after core profile loads — never block UI on secondary queries.
      if (!mounted) return;
      setState(() {
        profile = result;
        loading = false;
        error = null;
      });

      final roleStr = result['role']?.toString() ?? 'student';
      bool staffActive = false;
      Map<String, dynamic>? app;
      int unreadCount = 0;
      List<Map<String, dynamic>> annList = [];
      Map<String, dynamic> loadedStats = {};
      Map<String, dynamic> loadedInstructorStats = {};
      Map<String, dynamic> loadedStudentStats = {};

      // Run all secondary queries in parallel in the background.
      await Future.wait([
        () async {
          try {
            final st = await supabase.from('staff_members')
                .select('id, is_active')
                .eq('user_id', user.id)
                .eq('is_active', true)
                .maybeSingle();
            staffActive = st != null;
          } catch (_) {}
        }(),
        () async {
          if (roleStr == 'student') {
            try {
              app = await supabase
                  .from('instructor_applications')
                  .select(
                    'id,status,admin_note,created_at,'
                    'specialty:expertise,experience_years',
                  )
                  .eq('user_id', user.id)
                  .maybeSingle();
            } catch (_) {}
          }
        }(),
        () async {
          try {
            final unreadRows = await supabase
                .from('notifications')
                .select('id')
                .eq('recipient_id', user.id)
                .eq('is_read', false);
            unreadCount = (unreadRows as List).length;
          } catch (_) {}
        }(),
        () async {
          try {
            final annRows = await supabase
                .from('announcements')
                .select('id, title, body, created_at')
                .eq('is_published', true)
                .order('created_at', ascending: false)
                .limit(3);
            annList = List<Map<String, dynamic>>.from(annRows);
          } catch (_) {}
        }(),
        () async {
          // Platform-wide stats are admin/staff-only (server-enforced).
          // Students and instructors have dedicated role stats (loaded in the
          // next block), so skip this call for them — it would always fail
          // and waste a network round-trip on every dashboard open.
          if (roleStr != 'student' && roleStr != 'instructor') {
            try {
              final rpcRes = await supabase.rpc('get_dashboard_stats');
              if (rpcRes is Map) {
                loadedStats = Map<String, dynamic>.from(rpcRes);
              }
            } catch (_) {}
          }
        }(),
        () async {
          try {
            if (roleStr == 'instructor') {
              loadedInstructorStats = await _loadInstructorStats(user.id);
            } else if (roleStr == 'student') {
              loadedStudentStats = await _loadStudentStats(user.id);
            }
          } catch (_) {}
        }(),
      ]);

      LamhahPerfCache.instance.set(
        'dashboard_bundle',
        {
          'profile': result,
          'application': app,
          'unread': unreadCount,
          'announcements': annList,
          'stats': loadedStats,
          'instructorStats': loadedInstructorStats,
          'studentStats': loadedStudentStats,
          'isStaff': staffActive,
        },
        uid: user.id,
      );

      if (!mounted) return;

      setState(() {
        application = app;
        unreadNotifications = unreadCount;
        announcements = annList;
        stats = loadedStats;
        instructorStats = loadedInstructorStats;
        studentStats = loadedStudentStats;
        isStaff = staffActive;
      });

      // #2 Smart Prefetching: silently warm Courses & Library cache in background
      // so tapping them opens in 0ms without blocking the dashboard.
      _prefetchCoursesAndLibrary(user.id);
    } on PostgrestException catch (e) {
      if (mounted && profile == null) {
        setState(() {
          error = 'تعذر تحميل بيانات الحساب (${e.message}).';
          loading = false;
        });
      }
    } catch (_) {
      if (mounted && profile == null) {
        setState(() {
          error = 'تعذر تحميل بيانات الحساب. تحقق من الاتصال والصلاحيات.';
          loading = false;
        });
      }
    }
  }

  Future<void> _prefetchCoursesAndLibrary(String uid) async {
    try {
      // Only prefetch if not already warm in cache
      if (LamhahPerfCache.instance.get<Map<String, dynamic>>('courses_catalog_false', uid: uid) == null) {
        List<dynamic> catRows = [];
        List<dynamic> cRows = [];
        final enrolledSet = <String>{};
        final favSet = <String>{};
        await Future.wait([
          () async {
            catRows = await supabase.from('categories').select('id, name').eq('is_active', true).order('sort_order', ascending: true);
          }(),
          () async {
            cRows = await supabase
                .from('courses')
                .select(
                  'id, instructor_id, category_id, title, slug, short_description, level, '
                  'language, cover_path, price, currency, is_free, status, published_at, '
                  'created_at, original_price, discount_label, categories(name)',
                )
                .eq('status', 'published')
                .order('created_at', ascending: false);
          }(),
          () async {
            final enrollRows = await supabase.from('enrollments').select('course_id').eq('student_id', uid).not('course_id', 'is', null).inFilter('status', ['active', 'completed']);
            for (final e in (enrollRows as List)) {
              final cid = e['course_id']?.toString();
              if (cid != null && cid.isNotEmpty && cid != 'null') enrolledSet.add(cid);
            }
          }(),
          () async {
            final favRows = await supabase.from('course_favorites').select('course_id').eq('student_id', uid);
            favSet.addAll((favRows as List).map((e) => e['course_id'].toString()));
          }(),
        ]);
        LamhahPerfCache.instance.set(
          'courses_catalog_false',
          {
            'categories': List<Map<String, dynamic>>.from(catRows),
            'courses': List<Map<String, dynamic>>.from(cRows),
            'enrolled': enrolledSet,
            'favorites': favSet,
            'instructors': <String, String>{},
            'avgRatings': <String, double>{},
            'reviewCounts': <String, int>{},
            'progress': <String, double>{},
            'totalLessons': <String, int>{},
          },
          uid: uid,
        );
      }
    } catch (_) {}
  }

  Future<void> logout() async {
    LamhahPerfCache.instance.clearAll();
    await supabase.auth.signOut();
  }

  String _instructorStatusText() {
    final status = (profile?['account_status'] ?? 'active').toString();
    final map = {
      'active': 'حساب نشط ومعتمد',
      'pending': 'بانتظار اعتماد الإدارة',
      'suspended': 'حساب معلّق',
      'inactive': 'حساب غير مفعّل',
    };
    final label = academyUi(map[status] ?? status);
    final id = (profile?['id'] ?? '').toString();
    final short = id.length >= 8 ? '${id.substring(0, 8)}' : id;
    return '$label • #$short';
  }

  Widget _studentActivityLine() {
    final isGroup = studentStats.isNotEmpty;
    final en = isGroup ? (int.tryParse('${studentStats['enrolled_courses']}') ?? 0) : 0;
    final done = isGroup ? (int.tryParse('${studentStats['completed_courses']}') ?? 0) : 0;
    final pct = isGroup ? (int.tryParse('${studentStats['progress_pct']}') ?? 0) : 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.auto_graph_rounded, color: LamhahColors.gold, size: 15),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            academyUi(
              'أنشطتك التعليمية: $en دورة نشطة • $done مكتملة • $pct% تقدّم',
              'Learning activity: $en active courses • $done completed • $pct% progress',
            ),
            style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // ─── Status / quote lines under the hero subtitle ───
  Widget _statusLine(String text, IconData icon) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: const Color(0xFF86EFAC), size: 13),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  text,
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _motivationalQuote() {
    const quotes = [
      'كل درس مكتمل هو خطوة إضافية نحو مستقبلك.',
      'التعلّم اليوم هو أساس النجاح الغد.',
      'أنت على الطريق الصحيح — استمر كما أنت.',
      'الأدوات التي تملكها اليوم تكتب مستقبلك.',
      'التدرّب اليوم هو النجاح غداً.',
      'أحلامك تُصنع بخطوة صغيرة كل يوم.',
      'المعرفة الجديدة تصنع العقل الحيّ.',
    ];
    final quote = quotes[DateTime.now().weekday % quotes.length];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.format_quote_rounded, color: LamhahColors.gold, size: 18),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            academyUi(quote),
            style: const TextStyle(
              color: Color(0xFFBFDBFE),
              fontSize: 12.5,
              fontStyle: FontStyle.italic,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  // ─── Avatar image (falls back to initial letter) ───
  Widget _avatarWidget(String name) {
    final path = (profile?['avatar_path'] ?? '').toString().trim();
    final letter = name.isNotEmpty ? name.substring(0, 1) : academyUi('ل', 'L');
    final deco = BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: LamhahColors.gold, width: 2),
      color: Colors.white.withValues(alpha: 0.14),
    );
    if (path.isNotEmpty) {
      try {
        final url = path.startsWith('http') ? path : publicStorageUrl('avatars', path);
        if (url != null && url.isNotEmpty) {
          return Container(
            width: 58,
            height: 58,
            decoration: deco,
            clipBehavior: Clip.antiAlias,
            child: Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Center(
                child: Text(
                  letter,
                  style: const TextStyle(color: LamhahColors.gold, fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          );
        }
      } catch (_) {}
    }
    return Container(
      width: 58,
      height: 58,
      alignment: Alignment.center,
      decoration: deco,
      child: Text(
        letter,
        style: const TextStyle(color: LamhahColors.gold, fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );
  }

  Future<void> _openAndRefresh(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    loadProfile();
  }

  void _openAndRefreshSync(Widget page) {
    // Fire-and-forget variant used by PremiumSectionData.onTap (a VoidCallback).
    _openAndRefresh(page);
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
  Widget build(BuildContext context) => AcademyLocaleBuilder(builder: _buildDashboard);

  Widget _buildDashboardSkeleton() {
    Widget block(double h, {double? w}) => Container(
          height: h,
          width: w,
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE3E9F3)),
          ),
        );
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1D3D),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const NeverScrollableScrollPhysics(),
          children: [
            block(120),
            Row(children: [
              Expanded(child: block(92)),
              const SizedBox(width: 12),
              Expanded(child: block(92)),
            ]),
            const SizedBox(height: 4),
            block(180),
            block(64, w: double.infinity),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context) {
    // No blocking loader: while the first profile fetch is in flight (only
    // on a truly cold start with no cache) we show an instant, empty
    // skeleton page instead of a "preparing" screen. Real data replaces it
    // as soon as it arrives. Access/security checks still run below.
    if (loading && profile == null && error == null) {
      return _buildDashboardSkeleton();
    }

    // "النظام الآخر" enforcement (Admins are always bypassed 100%)
    final roleStr = (profile?['role'] ?? 'student').toString();
    final isAdminRole = roleStr == 'admin' || roleStr == 'super_admin';
    if (!isAdminRole) {
      if (_altAccess.status == 'multi_account_blocked' ||
          _altAccess.status == 'blocked_device' ||
          _altAccess.status == 'different_device') {
        return Scaffold(
          backgroundColor: LamhahColors.scaffoldBg,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.security_rounded, size: 60, color: Colors.red),
                      const SizedBox(height: 14),
                      const Text(
                        'تنبيه أمني — الوصول مقيد',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: LamhahColors.navy),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _altAccess.message.isNotEmpty
                            ? _altAccess.message
                            : 'لا يمكن الوصول من هذا الجهاز حالياً. يرجى التواصل مع إدارة أكاديمية لمحة.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(height: 1.5),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => openAdminWhatsAppForAltSystem(
                            reason: _altAccess.message.isNotEmpty
                                ? _altAccess.message
                                : 'الحساب محظور / مقيد بجهاز آخر وأطلب مراجعة الإدارة',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.chat_rounded),
                          label: const Text(
                            'تواصل مع الإدارة عبر واتساب بضغطة واحدة',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async => await supabase.auth.signOut(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: LamhahColors.navy,
                            side: const BorderSide(color: LamhahColors.navy),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text(
                            'تسجيل الخروج والعودة لصفحة الدخول',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }
      if (_altAccess.status == 'trial_expired') {
        return const AltSubscriptionPaywallPage(isBlocking: true);
      }
    }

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
                  academyUi(error ?? 'تعذر تحميل الحساب'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton(
                      onPressed: loadProfile,
                      child: Text(academyUi('إعادة المحاولة')),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: logout,
                      child: Text(academyUi('تسجيل الخروج')),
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

    final roleBadge = academyUi(switch (role) {
      'admin' => 'الإدارة العليا للمنصة',
      'instructor' => 'عضو هيئة التدريس المعتمد',
      _ => 'متعلم أكاديمية لمحة',
    });

    final roleSubtitle = academyUi(switch (role) {
      'admin' => 'مركز القيادة المتكامل لإدارة الدورات، المدفوعات، والاعتمادات',
      'instructor' =>
        'استوديو صناعة المحتوى التعليمي ومتابعة المتدربين والأرباح',
      _ => 'بوابتك نحو إتقان المهارات الحديثة والحصول على شهادات معتمدة',
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
      floatingActionButton: (role != 'admin' && role != 'super_admin')
          ? SupportFloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SupportChatPage()),
              ),
            )
          : null,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1D3D),
        foregroundColor: Colors.white,
        actionsIconTheme: const IconThemeData(color: Colors.white, size: 22),
        elevation: 0,
        centerTitle: false,
        titleSpacing: 12,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: LamhahColors.gold.withValues(alpha: 0.75),
                  width: 1.3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/images/lamhah_logo.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.network(
                    '/lamhah_logo.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFF0A1D37),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.local_hospital_rounded,
                        color: Color(0xFFD4AF37),
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    academyUi('أكاديمية لمحة الطبية'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15.5,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    'LAMHAH MEDICAL ACADEMY',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 8.5,
                      letterSpacing: 1.2,
                      color: LamhahColors.gold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          const AcademyLanguageToggleButton(),
          const CurrencySelectorAction(darkBackground: true),
          IconButton(
            tooltip: academyUi('مركز الإشعارات'),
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
            tooltip: academyUi('إعدادات الحساب'),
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
                  tooltip: academyUi('يتوفر تحديث جديد'),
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
            tooltip: academyUi('تسجيل الخروج'),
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
                  if (!isAdminRole && _altAccess.status == 'trial_active')
                    AltTrialCountdownBanner(
                      trialEndsAt: _altAccess.trialEndsAt,
                      fallbackMinutes: _altAccess.remainingMinutes,
                      onExpired: _checkAltSystem,
                    ),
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
                          _avatarWidget(name),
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
                                  academyUi(
                                    'أهلاً بك، ${name.isEmpty ? 'ضيفنا الكريم' : name}',
                                    'Welcome, ${name.isEmpty ? 'our guest' : name}',
                                  ),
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
                                // Role-specific hero line: account status for
                                // instructors; motivational quote + progress summary
                                // for students.
                                const SizedBox(height: 12),
                                if (role == 'instructor')
                                  _statusLine(_instructorStatusText(), Icons.verified_user_rounded)
                                else if (role == 'student')
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _motivationalQuote(),
                                      const SizedBox(height: 8),
                                      _studentActivityLine(),
                                    ],
                                  )
                                else
                                  const SizedBox.shrink(),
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
                                      '1\$ = ${cfg.formatNumberSmart(yer.exchangeRate)} ${academyUi(yer.symbol)}  •  ${cfg.formatNumberSmart(sar.exchangeRate)} ${academyUi(sar.symbol)}',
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
                                      academyUi(
                                        'حصة المدرب ${cfg.formatNumberSmart(cfg.instructorShareRate)}% • الأكاديمية ${cfg.formatNumberSmart(cfg.defaultAcademyCommissionRate)}%',
                                        'Instructor share ${cfg.formatNumberSmart(cfg.instructorShareRate)}% • Academy ${cfg.formatNumberSmart(cfg.defaultAcademyCommissionRate)}%',
                                      ),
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
                              academyUi('أكاديمية لمحة للتعليم والتدريب الإلكتروني'),
                              style: TextStyle(
                                color: LamhahColors.navy.withValues(alpha: 0.6),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              academyUi('كل معرفة تبدأ بـــ لمحة © جميع الحقوق محفوظة'),
                              style: const TextStyle(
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
      final isGroup = instructorStats.isNotEmpty;
      final totalCourses = isGroup ? (int.tryParse('${instructorStats['total_courses']}') ?? 0) : 0;
      final published = isGroup ? (int.tryParse('${instructorStats['published_courses']}') ?? 0) : 0;
      final pending = isGroup ? (int.tryParse('${instructorStats['pending_courses']}') ?? 0) : 0;
      final totalStudents = isGroup ? (int.tryParse('${instructorStats['total_students']}') ?? 0) : 0;
      final salesCount = isGroup ? (int.tryParse('${instructorStats['sales_count']}') ?? 0) : 0;
      final salesAmount = isGroup ? (num.tryParse('${instructorStats['sales_amount']}') ?? 0).toDouble() : 0.0;
      final cfg = PlatformConfig.instance;
      final available = isGroup ? (num.tryParse('${instructorStats['available_balance']}') ?? 0).toDouble() : 0.0;
      final pendingBalance = isGroup ? (num.tryParse('${instructorStats['pending_balance']}') ?? 0).toDouble() : 0.0;
      final totalEarned = isGroup ? (num.tryParse('${instructorStats['total_earned']}') ?? 0).toDouble() : 0.0;
      final avgRating = isGroup ? (num.tryParse('${instructorStats['avg_rating']}') ?? 0).toDouble() : 0.0;
      final pendingPayouts = isGroup ? (int.tryParse('${instructorStats['pending_payouts']}') ?? 0) : 0;
      items.addAll([
        _KpiItem(
          'دوراتي التدريبية',
          '$totalCourses',
          Icons.video_library_rounded,
          highlight: pending > 0,
          badge: pending > 0 ? pending : null,
        ),
        _KpiItem(
          'دورات منشورة',
          '$published',
          Icons.ondemand_video_rounded,
        ),
        _KpiItem(
          'بانتظار المراجعة',
          '$pending',
          Icons.hourglass_top_rounded,
          highlight: pending > 0,
        ),
        _KpiItem(
          'طلابي المشتركون',
          '$totalStudents',
          Icons.school_rounded,
        ),
        _KpiItem(
          'إجمالي المبيعات',
          cfg.formatPriceUsd(salesAmount),
          Icons.sell_rounded,
          highlight: salesCount > 0,
          badge: salesCount > 0 ? salesCount : null,
        ),
        _KpiItem(
          'الرصيد المستحق',
          cfg.formatPriceUsd(available),
          Icons.account_balance_wallet_rounded,
          highlight: true,
        ),
        _KpiItem(
          'إجمالي الأرباح',
          cfg.formatPriceUsd(totalEarned),
          Icons.monetization_on_rounded,
        ),
        _KpiItem(
          'أرباح معلّقة',
          cfg.formatPriceUsd(pendingBalance),
          Icons.pending_actions_rounded,
          highlight: pendingBalance > 0,
        ),
        _KpiItem(
          'التقييم العام',
          avgRating > 0 ? '${avgRating.toStringAsFixed(1)} ★' : '—',
          Icons.star_rounded,
          highlight: pendingPayouts > 0,
          badge: pendingPayouts > 0 ? pendingPayouts : null,
        ),
      ]);
    } else {
      final isGroup = studentStats.isNotEmpty;
      final enrolled = isGroup ? (int.tryParse('${studentStats['enrolled_courses']}') ?? 0) : 0;
      final completed = isGroup ? (int.tryParse('${studentStats['completed_courses']}') ?? 0) : 0;
      final completedLessons = isGroup ? (int.tryParse('${studentStats['completed_lessons']}') ?? 0) : 0;
      final progressPct = isGroup ? (int.tryParse('${studentStats['progress_pct']}') ?? 0) : 0;
      final passed = isGroup ? (int.tryParse('${studentStats['passed_quizzes']}') ?? 0) : 0;
      final certs = isGroup ? (int.tryParse('${studentStats['certificates_count']}') ?? 0) : 0;
      final totalAttempts = isGroup ? (int.tryParse('${studentStats['total_attempts']}') ?? 0) : 0;
      items.addAll([
        _KpiItem(
          'دوراتي النشطة',
          '$enrolled',
          Icons.local_library_rounded,
        ),
        _KpiItem(
          'الدروس المكتملة',
          '$completedLessons',
          Icons.task_alt_rounded,
        ),
        _KpiItem(
          'تقدم التعلم',
          '$progressPct%',
          Icons.show_chart_rounded,
          highlight: true,
        ),
        _KpiItem(
          'شهادات معتمدة',
          '$certs',
          Icons.workspace_premium_rounded,
          highlight: true,
        ),
        _KpiItem(
          'دورات مكتملة',
          '$completed',
          Icons.verified_rounded,
        ),
        _KpiItem(
          'اختبارات مجتازة',
          '$passed',
          Icons.quiz_rounded,
        ),
        _KpiItem(
          'محاولات الاختبارات',
          '$totalAttempts',
          Icons.history_rounded,
        ),
        _KpiItem(
          'دورات قيد المتابعة',
          '${(enrolled - completed) < 0 ? 0 : enrolled - completed}',
          Icons.hourglass_top_rounded,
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
                          academyUi(k.value),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: k.badge != null && k.highlight ? Colors.red.shade100 : Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(
                          height: AcademyTranslationService.instance.isEnglish ? 28 : null,
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              academyUi(k.label),
                              maxLines: AcademyTranslationService.instance.isEnglish ? 2 : 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: k.badge != null && k.highlight ? Colors.red.shade200 : Colors.white70,
                                fontSize: 11.5,
                                fontWeight: k.badge != null && k.highlight ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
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
            pageWidget: DeferredPageLoader(
              loadLibrary: user_mgmt_lib.loadLibrary,
              builder: () => user_mgmt_lib.UserManagementPage(),
              title: 'جاري تحميل إدارة المستخدمين...',
            ),
          ),
          _AdminSection(
            id: 'staff_and_roles',
            title: 'الموظفون والصلاحيات والأدوار',
            subtitle: 'إدارة الموظفين والتعيينات والرواتب وإنشاء الأدوار وتحديد الصلاحيات في مركز واحد',
            icon: Icons.badge_rounded,
            accent: const Color(0xFF0D9488),
            countLabel: '$staffCount موظف',
            pageWidget: RoyalLuxuryTabbedHubPage(
              title: 'الموظفون والصلاحيات والأدوار',
              subtitle: 'إدارة فريق العمل والأدوار الوظيفية بصلاحيات دقيقة',
              tabs: [
                RoyalHubTab(
                  label: 'الموظفون',
                  icon: Icons.badge_rounded,
                  page: DeferredPageLoader(
                    title: 'جاري تحميل إدارة الطاقم...',
                    loadLibrary: staff_pages_lib.loadLibrary,
                    builder: () => staff_pages_lib.StaffAdminPage(embedded: true, initialTab: 0),
                  ),
                ),
                RoyalHubTab(
                  label: 'الصلاحيات والأدوار',
                  icon: Icons.shield_rounded,
                  page: DeferredPageLoader(
                    title: 'جاري تحميل إدارة الصلاحيات...',
                    loadLibrary: staff_pages_lib.loadLibrary,
                    builder: () => staff_pages_lib.StaffAdminPage(embedded: true, initialTab: 1),
                  ),
                ),
              ],
            ),
          ),
          _AdminSection(
            id: 'certificates_translation',
            title: 'إدارة الشهادات والترجمة',
            subtitle: 'تخصيص نصوص الشهادة بالعربية مع ترجمة تلقائية 100% + تفعيل/تعطيل تعدد اللغات',
            icon: Icons.workspace_premium_rounded,
            accent: const Color(0xFF6E0D19),
            embedded: false,
            pageWidget: const AdminCertificateSettingsPage(),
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
            id: 'site_and_typography',
            title: 'هوية وإعدادات الموقع والخطوط',
            subtitle: 'هوية الموقع والتواصل والصفحات الثابتة + الخطوط العربية (7 خطوط عالمية فاخرة)',
            icon: Icons.web_rounded,
            accent: const Color(0xFF1D5D9B),
            pageWidget: const RoyalLuxuryTabbedHubPage(
              title: 'هوية وإعدادات الموقع والخطوط',
              subtitle: 'التحكم الكامل بهوية الأكاديمية وخطوطها العربية',
              tabs: [
                RoyalHubTab(
                  label: 'إدارة الموقع',
                  icon: Icons.web_rounded,
                  page: SiteManagementTab(includeAnnouncements: false),
                ),
                RoyalHubTab(
                  label: 'الخطوط العربية',
                  icon: Icons.font_download_rounded,
                  page: AdminArabicTypographyPage(),
                ),
              ],
            ),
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
            id: 'education_unified_hub',
            title: 'مركز إدارة المحتوى التعليمي الشامل',
            subtitle: 'تحكم كلي من الألف إلى الياء: الدورات والدروس • الدورات التفاعلية • المحاكاة السريرية • الدبلومات',
            icon: Icons.auto_awesome_mosaic_rounded,
            accent: const Color(0xFF1D4ED8),
            pendingCount: pendingCourses,
            pendingLabel: 'بانتظار النشر',
            countLabel: '4 أقسام موحدة',
            pageWidget: const AdminEducationUnifiedHubPage(),
          ),
          _AdminSection(
            id: 'admin_student_questions',
            title: 'أسئلة الطلاب',
            subtitle: 'استعراض أسئلة الطلاب على الدروس والوحدات في جميع الدورات والرد عليها بإشعار فوري',
            icon: Icons.question_answer_rounded,
            accent: const Color(0xFF0F766E),
            pageWidget: const InstructorStudentQuestionsPage(isAdmin: true),
          ),
          _AdminSection(
            id: 'admin_guest_visitors',
            title: 'نظام الزوار والإحصائيات الحقيقية',
            subtitle: 'تشغيل وإيقاف التصفح كزائر والتحكم في تنبيه الـ 12 ساعة ومراقبة عدد الزوار الفريدين الحقيقيين 100%',
            icon: Icons.travel_explore_rounded,
            accent: const Color(0xFFB45309),
            pageWidget: const AdminGuestControlAndStatsPage(),
          ),
          _AdminSection(
            id: 'admin_support_inbox',
            title: 'تواصل معنا والدعم الفني 🎧',
            subtitle: 'المحادثات المباشرة مع الطلاب والمدربين والرد الفوري مع إشعارات تلقائية للطرفين',
            icon: Icons.support_agent_rounded,
            accent: const Color(0xFF0F2544),
            pageWidget: const AdminSupportInboxPage(),
          ),
          _AdminSection(
            id: 'admin_academic_curricula',
            title: 'إدارة كلية لمحة الطبية 🏛️',
            subtitle: 'إدارة التخصصات والمستويات والأترام والمواد الجامعية وإضافة المحاضرات والملخصات',
            icon: Icons.account_balance_rounded,
            accent: const Color(0xFF1D4ED8),
            pageWidget: const AdminAcademicCurriculaPage(),
          ),
          _AdminSection(
            id: 'career_tracks_admin',
            title: 'إدارة الدبلومات ومسارات التخصص',
            subtitle: 'إضافة وتعديل وحذف الدبلومات المعتمدة وتحديد دوراتها وأسعارها وخصوماتها',
            icon: Icons.workspace_premium_rounded,
            accent: const Color(0xFF0891B2),
            pageWidget: const CareerTracksAdminPage(),
          ),
          _AdminSection(
            id: 'course_categories_admin',
            title: 'إدارة أقسام وتخصصات الدورات',
            subtitle: 'إضافة أو تعديل أو حذف الأقسام الطبية (المختبرات، التمريض، العناية، القبالة...) للدورات العادية والتفاعلية',
            icon: Icons.category_rounded,
            accent: const Color(0xFF7C3AED),
            pageWidget: const CourseCategoriesAdminPage(),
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
        subtitle: 'المدفوعات، وسائل الدفع، أسعار الصرف، الاتفاقيات، المحافظ، ومنح الهدايا VIP',
        icon: Icons.payments_rounded,
        accent: const Color(0xFF059669),
        deep: const Color(0xFF0C274C),
        sections: [
          _AdminSection(
            id: 'payments',
            title: 'مركز المدفوعات والإدارة المالية الموحّد',
            subtitle: 'الطلبات (دورات • محاكاة • ذكاء • أدوية)، وسائل الدفع، أسعار الصرف، الاتفاقية والنسب، والمحافظ في صفحة واحدة',
            icon: Icons.payments_rounded,
            accent: const Color(0xFF059669),
            pendingCount: pendingPays + pendingPayouts,
            pendingLabel: 'طلب معلّق',
            pageWidget: DeferredPageLoader(
              title: 'جاري تحميل مركز المدفوعات...',
              loadLibrary: admin_payments_lib.loadLibrary,
              builder: () => admin_payments_lib.AdminUnifiedPaymentsHubPage(initialTab: 0),
            ),
          ),
          _AdminSection(
            id: 'admin_gifts',
            title: 'منح الهدايا وفتح الصلاحيات VIP 🎁',
            subtitle: 'اختر أي طالب وافتح له دورات مدفوعة ومحاكاة وأدوية وذكاء اصطناعي مع بطاقة هدية فاخرة وألعاب نارية',
            icon: Icons.card_giftcard_rounded,
            accent: const Color(0xFFC9A227),
            pageWidget: const AdminGiftAccessPage(),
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
            id: 'medical_packages_and_features',
            title: 'إدارة الباقات والميزات والوصول الشامل',
            subtitle: 'تحكم موحد: الميزات والباقات وPDF • الحاسبات الطبية • النظام الآخر (الوصول الشامل)',
            icon: Icons.workspace_premium_rounded,
            accent: const Color(0xFFB7791F),
            countLabel: '3 أنظمة موحدة',
            pageWidget: RoyalLuxuryTabbedHubPage(
              title: 'إدارة الباقات والميزات والوصول الشامل',
              subtitle: 'تحكم كلي بالميزات والباقات والحاسبات والوصول الشامل',
              tabs: [
                RoyalHubTab(
                  label: 'الميزات وPDF',
                  icon: Icons.workspace_premium_rounded,
                  page: AdminFeatureControlPage(),
                ),
                RoyalHubTab(
                  label: 'الحاسبات الطبية',
                  icon: Icons.calculate_rounded,
                  page: AdminClinicalCalculatorsPage(),
                ),
                RoyalHubTab(
                  label: 'الوصول الشامل',
                  icon: Icons.shield_rounded,
                  page: AdminAltSystemPage(),
                ),
                RoyalHubTab(
                  label: 'قوالب الـ CV والملفات المهنية',
                  icon: Icons.badge_rounded,
                  page: DeferredPageLoader(
                    title: 'جاري تحميل قوالب السيرة الذاتية...',
                    loadLibrary: portfolio_cv_lib.loadLibrary,
                    builder: () => portfolio_cv_lib.AdminCvTemplatesAndPortfoliosPage(),
                  ),
                ),
              ],
            ),
          ),
          _AdminSection(
            id: 'medical_content_unified',
            title: 'إدارة المحتوى الطبي الشامل',
            subtitle: 'دليل الأدوية السريري • الحالات الطبية واعتمادها ($medicalCases حالة) • الأطلس الطبي ($atlasOrgans عضواً)',
            icon: Icons.medical_services_rounded,
            accent: const Color(0xFF0F766E),
            countLabel: '3 مراجع طبية',
            pageWidget: RoyalLuxuryTabbedHubPage(
              title: 'إدارة المحتوى الطبي الشامل',
              subtitle: 'موسوعة الأدوية • الحالات السريرية • الأطلس الطبي',
              tabs: [
                RoyalHubTab(
                  label: 'دليل الأدوية',
                  icon: Icons.medication_rounded,
                  page: DeferredPageLoader(
                    loadLibrary: drug_guide_lib.loadLibrary,
                    builder: () => drug_guide_lib.DrugGuidePage(adminMode: true),
                    title: 'جاري تحميل دليل الأدوية...',
                  ),
                ),
                RoyalHubTab(
                  label: 'الحالات الطبية',
                  icon: Icons.medical_services_rounded,
                  page: DeferredPageLoader(
                    loadLibrary: medical_cases_lib.loadLibrary,
                    builder: () => medical_cases_lib.MedicalCasesAdminPage(),
                    title: 'جاري تحميل الحالات الطبية...',
                  ),
                ),
                RoyalHubTab(
                  label: 'الأطلس الطبي',
                  icon: Icons.personal_injury_rounded,
                  page: DeferredPageLoader(
                    loadLibrary: medical_atlas_lib.loadLibrary,
                    builder: () => medical_atlas_lib.MedicalAtlasPage(),
                    title: 'جاري تحميل الأطلس الطبي...',
                  ),
                ),
              ],
            ),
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
            pageWidget: DeferredPageLoader(
              loadLibrary: library_lib.loadLibrary,
              builder: () => library_lib.LibraryAdminPage(),
              title: 'جاري تحميل إدارة المكتبة...',
            ),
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
        subtitle: 'الذكاء الاصطناعي، سحابة قنوات تيليجرام (100 قناة)، مفاتيح التشغيل والإعدادات العامة',
        icon: Icons.smart_toy_rounded,
        accent: const Color(0xFF4F46E5),
        deep: const Color(0xFF0C274C),
        sections: [
          _AdminSection(
            id: 'telegram_channels_cloud',
            title: 'سحابة قنوات وبوتات تيليجرام (100 قناة)',
            subtitle: 'إضافة حتى 100 قناة وبوت، قفل القنوات القديمة مع حفظ ملفاتها 100%، وحذف نهائي بكلمة المرور',
            icon: Icons.cloud_sync_rounded,
            accent: const Color(0xFF0284C7),
            pageWidget: const TelegramChannelsAdminPage(),
          ),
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
            id: 'android_lite',
            title: 'إعدادات تطبيق Android Lite',
            subtitle: 'منع تصوير الشاشة، وضع الصيانة، والتحديث الذكي لتطبيق Lite',
            icon: Icons.phone_android_rounded,
            accent: const Color(0xFFB8892B),
            embedded: true,
            pageWidget: const AndroidLiteSettingsTab(),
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

  Widget _buildLayoutToggleBanner() {
    final r = (profile?['role'] ?? 'student').toString().toLowerCase();
    final canAdminSearch = r == 'admin' || r == 'super_admin' || r == 'owner';
    return Column(
      children: [
        // Luxury Home Global Search Bar (keeps AppBar 100% clean & uncrowded)
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => LamhahGlobalSearchPage(isAdmin: canAdminSearch),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: LamhahColors.gold.withValues(alpha: 0.45),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0A1D3D).withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A1D3D).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.search_rounded,
                      color: Color(0xFF0A1D3D), size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    canAdminSearch
                        ? 'ابحث عن مستخدم، مدرب، بريد، رقم، دورة، أو قسم...'
                        : 'ابحث عن دورة، محاكاة طبية، دواء، أو قسم...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.tune_rounded,
                    color: LamhahColors.gold, size: 18),
              ],
            ),
          ),
        ),
        // Layout Mode Switcher Banner
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0A1D3D), Color(0xFF15386B)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: LamhahColors.gold.withValues(alpha: 0.45),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0A1D3D).withValues(alpha: 0.16),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_mosaic_rounded,
                  color: LamhahColors.gold, size: 20),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'نمط عرض الأقسام',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _toggleSectionsGridMode,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [LamhahColors.gold, Color(0xFFD4AF37)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _sectionsGridMode
                            ? Icons.view_agenda_rounded
                            : Icons.grid_view_rounded,
                        size: 16,
                        color: const Color(0xFF0A1D3D),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _sectionsGridMode ? 'عرض قائمة' : 'مربعات فاخرة',
                        style: const TextStyle(
                          color: Color(0xFF0A1D3D),
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAdminSuite() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          'منظومة الإدارة الكلية',
          'جميع أقسام الإدارة والاعتماد الأكاديمي في بوابة واحدة — مركّزة وموحّدة',
        ),
        const SizedBox(height: 12),
        _buildLayoutToggleBanner(),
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
                      academyUi(group.title),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0C274C),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      academyUi(group.subtitle),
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
                  academyUi('${group.sections.length} أقسام'),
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
          if (_sectionsGridMode)
            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final cols = w >= 980 ? 4 : (w >= 620 ? 3 : 2);
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: group.sections.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: w >= 620 ? 1.02 : 0.94,
                  ),
                  itemBuilder: (_, idx) =>
                      _buildAdminLuxurySquareTile(group.sections[idx]),
                );
              },
            )
          else
            for (final section in group.sections) ...[
              _buildAdminCard(section),
              if (section != group.sections.last) const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Widget _buildAdminLuxurySquareTile(_AdminSection section) {
    final pending = section.pendingCount > 0;
    final badgeColor = pending ? const Color(0xFFD97706) : section.accent;
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFF8FAFE)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: pending
              ? const Color(0xFFD97706).withValues(alpha: 0.5)
              : LamhahColors.gold.withValues(alpha: 0.35),
          width: pending ? 1.5 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0C274C).withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _openAdminSection(section),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [section.accent, const Color(0xFF0C274C)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: section.accent.withValues(alpha: 0.32),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(section.icon, color: Colors.white, size: 26),
                    ),
                    if (pending)
                      Positioned(
                        top: -5,
                        left: -5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Text(
                            '${section.pendingCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  academyUi(section.title),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0C274C),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: badgeColor.withValues(alpha: 0.25)),
                  ),
                  child: Text(
                    pending
                        ? '${section.pendingCount} ${academyUi(section.pendingLabel ?? 'معلّق')}'
                        : academyUi('نشط'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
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
                      academyUi(section.title),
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
                      academyUi(section.subtitle),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.4),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _statusPill(pending ? '${section.pendingCount} ${academyUi(section.pendingLabel)}' : academyUi('نشط'),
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
                              academyUi(section.countLabel!),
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
        children: [
          Text(academyUi('ادخل'), style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold)),
          const SizedBox(width: 5),
          const Icon(Icons.chevron_left_rounded, color: Color(0xFFD4AF37), size: 17),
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
                      academyUi(section.title),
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
                      '${academyUi(group.title)}  •  ${academyUi('الإدارة الكلية للمنصة')}',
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

  // ════════════════════════════════════════════════════════
  // PREMIUM INSTRUCTOR SUITE — 3 premium vertical groups
  // إدارة التدريس والتعليم | الإدارة المالية | التواصل والمتابعة
  // Uses real live data only (no fabricated stats).
  // ════════════════════════════════════════════════════════
  Future<void> _openInstructorApplication() async {
    final submitted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const InstructorApplicationPage(),
      ),
    );
    if (submitted == true) loadProfile();
  }

  Future<void> _openNewCourseForInstructor() async {
    List<Map<String, dynamic>> categories = [];
    try {
      final rows = await supabase
          .from('categories')
          .select('id, name')
          .eq('is_active', true)
          .order('sort_order', ascending: true);
      categories = List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {}
    if (!mounted) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseEditorPage(
          course: null,
          categories: categories,
          isAdmin: false,
        ),
      ),
    );
    if (saved == true) loadProfile();
  }

  Widget _buildInstructorSuite() {
    final cfg = PlatformConfig.instance;
    final isGroup = instructorStats.isNotEmpty;
    final totalCourses = isGroup ? (int.tryParse('${instructorStats['total_courses']}') ?? 0) : 0;
    final published = isGroup ? (int.tryParse('${instructorStats['published_courses']}') ?? 0) : 0;
    final pending = isGroup ? (int.tryParse('${instructorStats['pending_courses']}') ?? 0) : 0;
    final totalStudents = isGroup ? (int.tryParse('${instructorStats['total_students']}') ?? 0) : 0;
    final salesCount = isGroup ? (int.tryParse('${instructorStats['sales_count']}') ?? 0) : 0;
    final available = isGroup ? (num.tryParse('${instructorStats['available_balance']}') ?? 0).toDouble() : 0.0;
    final pendingBalance = isGroup ? (num.tryParse('${instructorStats['pending_balance']}') ?? 0).toDouble() : 0.0;
    final totalEarned = isGroup ? (num.tryParse('${instructorStats['total_earned']}') ?? 0).toDouble() : 0.0;
    final avgRating = isGroup ? (num.tryParse('${instructorStats['avg_rating']}') ?? 0).toDouble() : 0.0;
    final ratingCount = isGroup ? (int.tryParse('${instructorStats['rating_count']}') ?? 0) : 0;
    final pendingPayouts = isGroup ? (int.tryParse('${instructorStats['pending_payouts']}') ?? 0) : 0;

    final sections = <PremiumGroupData>[
      PremiumGroupData(
        id: 'teaching',
        title: 'إدارة التدريس والتعليم',
        subtitle: 'دوراتك، وحداتك، دروسك، المحتوى، الاختبارات، ومتابعة المتدربين',
        icon: Icons.school_rounded,
        accent: const Color(0xFF0D9488),
        deep: const Color(0xFF1D4ED8),
        sections: [
          PremiumSectionData(
            id: 'my_courses',
            title: 'استوديو دوراتي ودروسي ومحتواي',
            subtitle: 'إدارة الدورات والوحدات والدروس ورفع الفيديو والملفات والاختبارات من مكان واحد',
            icon: Icons.video_library_rounded,
            accent: const Color(0xFF1D4ED8),
            countLabel: '$totalCourses دورة • $published منشور',
            statusText: pending > 0 ? '$pending بانتظار المراجعة' : 'نشط',
            highlightColor: pending > 0 ? const Color(0xFFEA580C) : null,
            onTap: () => _openAndRefreshSync(const ManageCoursesPage(isAdmin: false)),
          ),
          PremiumSectionData(
            id: 'new_course',
            title: 'إنشاء دورة جديدة',
            subtitle: 'ابدأ دورة جديدة وأرفق الغلاف والوصف والسعر وتحديد الفئة',
            icon: Icons.add_circle_rounded,
            accent: const Color(0xFF059669),
            countLabel: 'فوري',
            onTap: () => _openNewCourseForInstructor(),
          ),
          PremiumSectionData(
            id: 'certificates',
            title: 'شهادات دوراتي',
            subtitle: 'الشهادات تُصدر تلقائياً لطلاب دوراتك عند إكمال الدورة — راجع دوراتك من هنا',
            icon: Icons.workspace_premium_rounded,
            accent: const Color(0xFFD97706),
            countLabel: '${isGroup ? (int.tryParse('${instructorStats['certificates_issued']}') ?? 0) : 0} شهادة صادرة',
            onTap: () => _openAndRefreshSync(const ManageCoursesPage(isAdmin: false)),
          ),
        ],
      ),
      PremiumGroupData(
        id: 'financial',
        title: 'الإدارة المالية والدفع',
        subtitle: 'المحفظة والأرباح وسجلات المعاملات وطلبات السحب ونسبة الاتفاقية',
        icon: Icons.account_balance_wallet_rounded,
        accent: const Color(0xFFD97706),
        deep: const Color(0xFFB45309),
        sections: [
          PremiumSectionData(
            id: 'wallet',
            title: 'محفظة المدرب وأرباحي وطلبات السحب',
            subtitle: 'الرصيد المتاح والمعلّق، سجل المعاملات، وطلبات سحب الأرباح في صفحة واحدة',
            icon: Icons.account_balance_wallet_rounded,
            accent: const Color(0xFFD97706),
            countLabel: '${cfg.formatPriceUsd(available)} متاح • $salesCount معاملة',
            statusText: pendingPayouts > 0 ? '$pendingPayouts سحب معلّق' : 'نشط',
            highlightColor: pendingPayouts > 0 ? const Color(0xFFEA580C) : null,
            onTap: () => _openAndRefreshSync(const InstructorWalletPage()),
          ),
          PremiumSectionData(
            id: 'agreement',
            title: 'اتفاقية نسبة الأكاديمية',
            subtitle: 'قراءة بنود تقسيم العوائد بينك وبين الأكاديمية',
            icon: Icons.handshake_rounded,
            accent: const Color(0xFFB45309),
            countLabel: '${cfg.instructorShareRate}% تدريب • ${cfg.defaultAcademyCommissionRate}% أكاديمية',
            onTap: () => showDialog(
              context: context,
              builder: (_) => PartnershipAgreementSheet(
                academyRate: cfg.defaultAcademyCommissionRate,
              ),
            ),
          ),
        ],
      ),
      PremiumGroupData(
        id: 'communication',
        title: 'التواصل والمتابعة',
        subtitle: 'الطلاب والإشعارات والجلسات التقييمية والمراجعات',
        icon: Icons.forum_rounded,
        accent: const Color(0xFF7C3AED),
        deep: const Color(0xFF0891B2),
        sections: [
          PremiumSectionData(
            id: 'students',
            title: 'طلابي المشتركون',
            subtitle: 'قائمة الطلاب المسجلين في دوراتك وتفاصيل اشتراكاتهم',
            icon: Icons.people_alt_rounded,
            accent: const Color(0xFF0891B2),
            countLabel: '$totalStudents طالب',
            onTap: () => _openAndRefreshSync(const InstructorStudentsPage()),
          ),
          PremiumSectionData(
            id: 'instructor_student_questions',
            title: 'أسئلة الطلاب',
            subtitle: 'أسئلة طلابك على دروس ووحدات دوراتك مع الرد المباشر وإرسال إشعار فوري للطالب',
            icon: Icons.question_answer_rounded,
            accent: const Color(0xFF0F766E),
            countLabel: 'الرد المباشر',
            onTap: () => _openAndRefreshSync(
              const InstructorStudentQuestionsPage(isAdmin: false),
            ),
          ),
          PremiumSectionData(
            id: 'notifications',
            title: 'الرسائل والإشعارات',
            subtitle: 'إشعاراتك الخاصة بمحتواك والطلاب الذين تابعوا دوراتك',
            icon: Icons.notifications_rounded,
            accent: const Color(0xFF0D9488),
            countLabel: unreadNotifications > 0 ? '$unreadNotifications غير مقروء' : 'لا إشعارات جديدة',
            statusText: unreadNotifications > 0 ? 'غير مقروء' : 'نشط',
            highlightColor: unreadNotifications > 0 ? const Color(0xFF0D9488) : null,
            onTap: () => _openAndRefreshSync(const NotificationsPage()),
          ),
          if (PlatformConfig.instance.isSystemEnabled('live_enabled'))
            PremiumSectionData(
              id: 'live',
              title: 'جلساتي المباشرة',
              subtitle: 'إنشاء جلسات مباشرة وجدولتها ومتابعة الحضور',
              icon: Icons.live_tv_rounded,
              accent: const Color(0xFFDC2626),
              onTap: () => _openAndRefreshSync(const InstructorLivePage()),
            ),
          PremiumSectionData(
            id: 'ratings',
            title: 'التقييمات والمراجعات',
            subtitle: 'استعراض دوراتك بشعارات التقييم وآراء الطلاب',
            icon: Icons.rate_review_rounded,
            accent: const Color(0xFFB45309),
            countLabel: avgRating > 0 ? '★ ${avgRating.toStringAsFixed(1)} من $ratingCount تقييم' : null,
            onTap: () => _openAndRefreshSync(const CoursesHubPage()),
          ),
          if (PlatformConfig.instance.isSystemEnabled('ai_enabled'))
            PremiumSectionData(
              id: 'ai',
              title: 'مساعد لمحة الذكي',
              subtitle: 'إعداد الدروس والأسئلة وتصحيح الواجبات بمساعدة الذكاء الاصطناعي',
              icon: Icons.smart_toy_rounded,
              accent: const Color(0xFF4F46E5),
              onTap: () => _openAndRefreshSync(const AiAssistantPage()),
            ),
        ],
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PremiumSectionHeader(
          title: 'استوديو المدرّب المحترف',
          subtitle: 'أنشئ دوراتك وأدر دروسك وأرباحك ومتابعة طلابك — كل شيء من بوابة واحدة',
          badge: pending > 0 ? pending : null,
        ),
        const SizedBox(height: 12),
        _buildLayoutToggleBanner(),
        for (final group in sections) ...[
          PremiumGroupShell(
            group: group,
            gridMode: _sectionsGridMode,
            onSectionTap: (section) => section.onTap(),
          ),
          if (group != sections.last) const SizedBox(height: 18),
        ],
      ],
    );
  }

  // ════════════════════════════════════════════════════════
  // PREMIUM STUDENT SUITE — 4 premium vertical groups
  // مكتبتي التعليمية | الاختبارات والتقييم | الشهادات والإنجازات | الخدمات التعليمية
  // Uses real live data only (no fabricated stats).
  // ════════════════════════════════════════════════════════
  Widget _buildStudentSuite() {
    final isGroup = studentStats.isNotEmpty;
    final enrolled = isGroup ? (int.tryParse('${studentStats['enrolled_courses']}') ?? 0) : 0;
    final completed = isGroup ? (int.tryParse('${studentStats['completed_courses']}') ?? 0) : 0;
    final completedLessons = isGroup ? (int.tryParse('${studentStats['completed_lessons']}') ?? 0) : 0;
    final progressPct = isGroup ? (int.tryParse('${studentStats['progress_pct']}') ?? 0) : 0;
    final passed = isGroup ? (int.tryParse('${studentStats['passed_quizzes']}') ?? 0) : 0;
    final attempts = isGroup ? (int.tryParse('${studentStats['total_attempts']}') ?? 0) : 0;
    final certs = isGroup ? (int.tryParse('${studentStats['certificates_count']}') ?? 0) : 0;

    final sections = <PremiumGroupData>[
      PremiumGroupData(
        id: 'learning_library',
        title: 'مكتبتي التعليمية',
        subtitle: 'تصفّح الدورات العادية والتفاعلية والمحاكاة ومتابعة تعلمك من آخر نقطة',
        icon: Icons.local_library_rounded,
        accent: const Color(0xFF1D4ED8),
        deep: const Color(0xFF0C274C),
        sections: [
          PremiumSectionData(
            id: 'catalog',
            title: 'تصفّح الدورات (العادية • التفاعلية • المحاكاة)',
            subtitle: 'استكشف جميع الدورات المجانية والاحترافية والتفاعلية والمحاكاة السريرية في بوابة واحدة',
            icon: Icons.auto_stories_rounded,
            accent: const Color(0xFF1D4ED8),
            countLabel: '$enrolled دورة مسجّلة',
            onTap: () => _openAndRefreshSync(const CoursesHubPage()),
          ),
          PremiumSectionData(
            id: 'career_tracks_diplomas',
            title: '🎓 مسارات التخصص والدبلومات المعتمدة',
            subtitle: 'دبلوم الطوارئ • الصيدلة السريرية • التمريض • الأمومة — باقات بخصم 35% وشهادة دبلوم مجمّعة',
            icon: Icons.workspace_premium_rounded,
            accent: const Color(0xFF0891B2),
            countLabel: '4 دبلومات معتمدة',
            onTap: () => _openAndRefreshSync(const CareerTracksCatalogPage()),
          ),
          PremiumSectionData(
            id: 'my_library',
            title: 'متابعة التعلم من آخر نقطة ومراجعي',
            subtitle: 'واصل دروسك ووحداتك ومرفقات الـ PDF والفيديو من حيث توقفت',
            icon: Icons.play_circle_fill_rounded,
            accent: const Color(0xFF059669),
            countLabel: '$progressPct% • $completedLessons درساً',
            onTap: () => _openAndRefreshSync(const CoursesCatalogPage(myLibraryOnly: true)),
          ),
          if (application == null ||
              application!['status'] == 'rejected' ||
              application!['status'] == 'needs_more_info')
            PremiumSectionData(
              id: 'become_instructor',
              title: 'الانضمام كمدرب',
              subtitle: 'شارك خبرتك المهنية وابدأ بتقديم دوراتك وتحقيق الدخل',
              icon: Icons.co_present_rounded,
              accent: const Color(0xFF0EA5E9),
              onTap: () {
                _openInstructorApplication();
              },
            ),
        ],
      ),
      PremiumGroupData(
        id: 'assessments',
        title: 'الاختبارات والتقييم',
        subtitle: 'الاختبارات المتاحة وسجل المحاولات وإحصائيات التعلم في مركز واحد',
        icon: Icons.quiz_rounded,
        accent: const Color(0xFF7C3AED),
        deep: const Color(0xFF4F46E5),
        sections: [
          PremiumSectionData(
            id: 'assessments_unified',
            title: 'مركز الاختبارات والنتائج وإحصائياتي',
            subtitle: 'خُض الاختبارات المتاحة وتابع سجل محاولاتك وإحصائيات تقدمك في واجهة ملكية واحدة',
            icon: Icons.quiz_rounded,
            accent: const Color(0xFF7C3AED),
            countLabel: '$passed ناجح • $progressPct% تقدم',
            onTap: () => _openAndRefreshSync(
              const RoyalLuxuryTabbedHubPage(
                title: 'مركز الاختبارات والنتائج وإحصائياتي',
                subtitle: 'الاختبارات المتاحة • سجل المحاولات • إحصائيات التعلم',
                tabs: [
                  RoyalHubTab(
                    label: 'الاختبارات والمحاولات',
                    icon: Icons.quiz_rounded,
                    page: StudentQuizzesHubPage(),
                  ),
                  RoyalHubTab(
                    label: 'إحصائيات التعلم',
                    icon: Icons.insights_rounded,
                    page: LearningStatsPage(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      PremiumGroupData(
        id: 'certificates',
        title: 'الشهادات والإنجازات والمدفوعات',
        subtitle: 'شهاداتك الملكية والتحقق من الشهادات ومتابعة طلباتك ومدفوعاتك',
        icon: Icons.workspace_premium_rounded,
        accent: const Color(0xFFD97706),
        deep: const Color(0xFFB45309),
        sections: [
          PremiumSectionData(
            id: 'my_certs_unified',
            title: 'شهاداتي الملكية والتحقق',
            subtitle: 'عرض جميع شهاداتك وإنجازاتك والتحقق الرسمي من رموز الشهادات في مكان واحد',
            icon: Icons.workspace_premium_rounded,
            accent: const Color(0xFFD97706),
            countLabel: '$certs شهادة • $completed مكتملة',
            onTap: () => _openAndRefreshSync(
              const RoyalLuxuryTabbedHubPage(
                title: 'شهاداتي الملكية والتحقق',
                subtitle: 'شهادات الإتمام الرسمية • التحقق من رمز الشهادة',
                tabs: [
                  RoyalHubTab(
                    label: 'شهاداتي',
                    icon: Icons.workspace_premium_rounded,
                    page: StudentCertificatesPage(),
                  ),
                  RoyalHubTab(
                    label: 'التحقق من شهادة',
                    icon: Icons.verified_rounded,
                    page: VerifyCertificatePage(),
                  ),
                ],
              ),
            ),
          ),
          PremiumSectionData(
            id: 'student_my_requests',
            title: 'طلباتي ومدفوعاتي',
            subtitle: 'متابعة جميع طلبات الدورات، المحاكاة الطبية، الباقات الشاملة، الذكاء الاصطناعي، وحالة مدفوعاتك',
            icon: Icons.receipt_long_rounded,
            accent: const Color(0xFF123B70),
            countLabel: 'متابعة فورية',
            onTap: () => _openAndRefreshSync(const StudentMyRequestsPage()),
          ),
          PremiumSectionData(
            id: 'student_my_questions',
            title: 'أسئلتي',
            subtitle: 'جميع الأسئلة التي أرسلتها على دروس الدورات العادية والتفاعلية والمحاكيات وحالة الرد عليها',
            icon: Icons.question_answer_rounded,
            accent: const Color(0xFF0F766E),
            countLabel: 'متابعة الإجابات',
            onTap: () => _openAndRefreshSync(const StudentMyQuestionsPage()),
          ),
          PremiumSectionData(
            id: 'academic_curricula_portal',
            title: 'كلية لمحة الطبية 🏛️',
            subtitle: 'سجّل في تخصصك الطبي واجتز اختبار القبول واحصل على بطاقتك الجامعية — المستوى الأول مجاني 100%',
            icon: Icons.account_balance_rounded,
            accent: const Color(0xFF1D4ED8),
            countLabel: '5 تخصصات طبية',
            onTap: () => _openAndRefreshSync(const AcademicCurriculaPortalPage()),
          ),
        ],
      ),
      PremiumGroupData(
        id: 'services',
        title: 'الخدمات التعليمية',
        subtitle: 'المكتبة الطبية والأطلس والجلسات المباشرة والمساعد الذكي',
        icon: Icons.medical_services_rounded,
        accent: const Color(0xFF0F766E),
        deep: const Color(0xFF0D9488),
        sections: [
          PremiumSectionData(
            id: 'medical_portfolio_cv',
            title: 'ملفي المهني الموثّق وصانع الـ CV',
            subtitle: 'أنشئ سيرتك الذاتية الطبية الفاخرة وملفك الموثّق بشهادات لمحة ونزّلها PDF مع QR',
            icon: Icons.badge_rounded,
            accent: const Color(0xFF0F766E),
            onTap: () => _openAndRefreshSync(
              DeferredPageLoader(
                title: 'جاري تحميل السيرة الذاتية والملف الطبي...',
                loadLibrary: portfolio_cv_lib.loadLibrary,
                builder: () => portfolio_cv_lib.MedicalPortfolioCvHubPage(),
              ),
            ),
          ),
          if (_altAccess != null && _altAccess!.status != 'disabled')
            PremiumSectionData(
              id: 'alt_vip_system',
              title: 'الاشتراك الشامل VIP — الوصول الكامل',
              subtitle: 'باقات شاملة بخصومات حصرية تفتح الدورات ودليل الأدوية وPDF والمحاكيات',
              icon: Icons.diamond_rounded,
              accent: const Color(0xFF0891B2),
              onTap: () => _openAndRefreshSync(const AltSubscriptionPaywallPage(isBlocking: false)),
            ),
          if ((_altAccess == null || _altAccess!.status == 'disabled') &&
              _featureAccess != null &&
              (_featureAccess!.drugGuidePaid ||
                  _featureAccess!.pdfExportPaid ||
                  _featureAccess!.calculatorsPaid))
            PremiumSectionData(
              id: 'vip_plans',
              title: 'باقات العضوية المميزة وPDF',
              subtitle: 'اشترك للوصول الكامل لدليل الأدوية وميزة طباعة وحفظ البطاقات بصيغة PDF',
              icon: Icons.workspace_premium_rounded,
              accent: const Color(0xFFB7791F),
              onTap: () => _openAndRefreshSync(const SubscriptionPlansPage()),
            ),
          PremiumSectionData(
            id: 'drug_guide',
            title: 'دليل الأدوية السريري',
            subtitle: 'ابحث عن أي دواء علمي أو تجاري — الاستخدام والجرعات والموانع والأضرار (+10,000 دواء)',
            icon: Icons.medication_rounded,
            accent: const Color(0xFF0A224E),
            onTap: () => _openAndRefreshSync(
              DeferredPageLoader(
                loadLibrary: drug_guide_lib.loadLibrary,
                builder: () => drug_guide_lib.DrugGuidePage(),
                title: 'جاري تحميل دليل الأدوية...',
              ),
            ),
          ),
          PremiumSectionData(
            id: 'clinical_calculators',
            title: 'الحاسبات الطبية السريرية',
            subtitle: 'جرعة الأطفال بالوزن، التنقيط الوريدي IV، وظيفة الكلى CrCl، وBMI/BSA بدقة 100%',
            icon: Icons.calculate_rounded,
            accent: const Color(0xFF1D4ED8),
            onTap: () => _openAndRefreshSync(const ClinicalCalculatorsPage()),
          ),
          if (PlatformConfig.instance.isSystemEnabled('medical_cases_enabled'))
            PremiumSectionData(
              id: 'medical_cases',
              title: 'الحالات الطبية التعليمية',
              subtitle: 'حالات سريرية تعليمية لاختبار مهاراتك التشخيصية',
              icon: Icons.medical_information_rounded,
              accent: const Color(0xFF0F766E),
              onTap: () => _openAndRefreshSync(
                DeferredPageLoader(
                  loadLibrary: medical_cases_lib.loadLibrary,
                  builder: () => medical_cases_lib.MedicalCasesPage(),
                  title: 'جاري تحميل الحالات السريرية...',
                ),
              ),
            ),
          if (PlatformConfig.instance.isSystemEnabled('library_enabled'))
            PremiumSectionData(
              id: 'library',
              title: 'المكتبة الطبية',
              subtitle: 'كتب ومراجع طبية وأدلة مجانية ومدفوعة',
              icon: Icons.menu_book_rounded,
              accent: const Color(0xFF7C3AED),
              onTap: () => _openAndRefreshSync(
                DeferredPageLoader(
                  loadLibrary: library_lib.loadLibrary,
                  builder: () => library_lib.LibraryPage(),
                  title: 'جاري تحميل المكتبة الطبية...',
                ),
              ),
            ),
          if (PlatformConfig.instance.isSystemEnabled('atlas_enabled'))
            PremiumSectionData(
              id: 'atlas',
              title: 'الأطلس الطبي',
              subtitle: 'مرجع تشريحي تعليمي شامل',
              icon: Icons.personal_injury_rounded,
              accent: const Color(0xFF4F46E5),
              onTap: () => _openAndRefreshSync(
                DeferredPageLoader(
                  loadLibrary: medical_atlas_lib.loadLibrary,
                  builder: () => medical_atlas_lib.MedicalAtlasPage(),
                  title: 'جاري تحميل الأطلس الطبي...',
                ),
              ),
            ),
          if (PlatformConfig.instance.isSystemEnabled('live_enabled'))
            PremiumSectionData(
              id: 'live',
              title: 'الجلسات المباشرة',
              subtitle: 'احضر جلسات مباشرة تفاعلية وسجّل مسبقاً',
              icon: Icons.live_tv_rounded,
              accent: const Color(0xFFDC2626),
              onTap: () => _openAndRefreshSync(const LiveSessionsPage()),
            ),
          if (PlatformConfig.instance.isSystemEnabled('ai_enabled'))
            PremiumSectionData(
              id: 'ai',
              title: 'مساعد لمحة الذكي',
              subtitle: 'اشرح درساً أو مصطلحاً أو راجع حالة طبية بمساعدة الذكاء الاصطناعي',
              icon: Icons.smart_toy_rounded,
              accent: const Color(0xFF7C3AED),
              onTap: () => _openAndRefreshSync(const AiAssistantPage()),
            ),
          if (PlatformConfig.instance.isSystemEnabled('community_enabled'))
            PremiumSectionData(
              id: 'community',
              title: 'مجتمع لمحة',
              subtitle: 'انضم إلى النقاشات وتفاعل مع الطلاب والمدربين',
              icon: Icons.people_alt_rounded,
              accent: const Color(0xFF0891B2),
              onTap: () => _openAndRefreshSync(const CommunityPage()),
            ),
        ],
      ),
    ];

    final visibleSections = sections.where((g) => g.sections.isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PremiumSectionHeader(
          title: 'مركز التعلم والإنجازات',
          subtitle: 'أدوار تعلمك الكاملة — مكتبتك، اختباراتك، شهاداتك، وخدماتك التعليمية',
          badge: certs > 0 ? certs : null,
        ),
        const SizedBox(height: 12),
        _buildLayoutToggleBanner(),
        for (final group in visibleSections) ...[
          PremiumGroupShell(
            group: group,
            gridMode: _sectionsGridMode,
            onSectionTap: (section) => section.onTap(),
          ),
          if (group != visibleSections.last) const SizedBox(height: 18),
        ],
      ],
    );
  }

  Widget _sectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          academyUi(title),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0C274C),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          academyUi(subtitle),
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
            builder: (_) => DeferredPageLoader(
              title: 'جاري تحميل لوحة الطاقم...',
              loadLibrary: staff_pages_lib.loadLibrary,
              builder: () => staff_pages_lib.StaffDashboardPage(),
            ),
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
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(academyUi('لوحة الموظفين'),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
                const SizedBox(height: 4),
                Text(academyUi('المهام، الإحصائيات، الرواتب، والصلاحيات الموكلة إليك'),
                    style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
              ]),
            ),
            const Icon(Icons.arrow_forward_rounded, color: Colors.white),
          ]),
        ),
      ),
    );
  }
}
