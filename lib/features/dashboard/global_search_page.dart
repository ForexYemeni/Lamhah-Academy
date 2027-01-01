import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_core.dart';
import '../../core/typography_service.dart';
import '../admin/user_management_page.dart';
import '../calculators/clinical_calculators_page.dart';
import '../categories/categories_page.dart';
import '../certificates/verify_certificate_page.dart';
import '../clinical_cases/clinical_cases_simulator_page.dart';
import '../community/community_page.dart';
import '../courses/courses_pages.dart';
import '../drugs/drug_guide_page.dart';
import '../emergency_center/emergency_center_page.dart';
import '../icu_simulation/icu_simulation_center_page.dart';
import '../instructor_application/instructor_application_page.dart';
import '../library/library_page.dart';
import '../live/live_sessions_page.dart';
import '../../core/deferred_page_loader.dart';
import '../payments/admin_unified_payments_page.dart' deferred as admin_payments_lib;
import '../virtual_hospital/lamhah_virtual_hospital_page.dart';

/// Real, database-backed Global Search across Lamhah Academy:
/// - Everyone: Published Courses + Simulations + Drug Guide + Calculators + Services
/// - Admins Only: ALL Courses + Real Users & Instructors (by Name, Email, or Phone)
///   + Admin Management Modules — tapping any result opens the exact destination immediately.
class LamhahGlobalSearchPage extends StatefulWidget {
  final bool isAdmin;

  const LamhahGlobalSearchPage({super.key, this.isAdmin = false});

  @override
  State<LamhahGlobalSearchPage> createState() => _LamhahGlobalSearchPageState();
}

class _LamhahGlobalSearchPageState extends State<LamhahGlobalSearchPage> {
  static const Color _navy = Color(0xFF0A1D3D);
  static const Color _gold = Color(0xFFC9A227);
  static const Color _bg = Color(0xFFF4F6FA);

  final _queryCtrl = TextEditingController();
  Timer? _debounce;
  bool _searching = false;
  String _query = '';

  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _users = [];
  List<_QuickShortcut> _matchedShortcuts = [];

  late final List<_QuickShortcut> _allShortcuts;

  @override
  void initState() {
    super.initState();
    _allShortcuts = [
      _QuickShortcut(
        title: 'تصفّح الدورات التدريبية',
        subtitle: 'جميع الدورات الطبية والأكاديمية',
        keywords: 'دورات كورس كورسات تعليم تدريب courses',
        icon: Icons.auto_stories_rounded,
        color: const Color(0xFF1D4ED8),
        builder: () => const CoursesCatalogPage(),
      ),
      _QuickShortcut(
        title: 'مستشفى لمحة التفاعلي المتكامل',
        subtitle: 'محاكاة سريرية متقدمة للأطباء والطلاب',
        keywords: 'مستشفى محاكاة افتراضي سريري virtual hospital simulation',
        icon: Icons.local_hospital_rounded,
        color: const Color(0xFF0D9488),
        builder: () => const LamhahVirtualHospitalPage(),
      ),
      _QuickShortcut(
        title: 'مركز الطوارئ والإنعاش',
        subtitle: 'حالات الطوارئ الحرجة والتعامل الفوري',
        keywords: 'طوارئ انعاش emergency er trauma',
        icon: Icons.emergency_rounded,
        color: const Color(0xFFDC2626),
        builder: () => const LamhahEmergencyCenterPage(),
      ),
      _QuickShortcut(
        title: 'محاكي العناية المركزة ICU',
        subtitle: 'إدارة مرضى العناية المركزة والأجهزة',
        keywords: 'عناية مركزة icu ventilator',
        icon: Icons.monitor_heart_rounded,
        color: const Color(0xFF7C3AED),
        builder: () => const LamhahIcuSimulationCenterPage(),
      ),
      _QuickShortcut(
        title: 'محاكي الحالات السريرية',
        subtitle: 'بنك الحالات السريرية التفاعلي',
        keywords: 'حالات سريرية تشخيص clinical cases',
        icon: Icons.medical_information_rounded,
        color: const Color(0xFF0284C7),
        builder: () => const ClinicalCasesSimulatorPage(),
      ),
      _QuickShortcut(
        title: 'دليل الأدوية السريري',
        subtitle: 'الجرعات والتفاعلات الدوائية والاستطبابات',
        keywords: 'ادوية دواء صيدلة جرعات drugs pharmacology',
        icon: Icons.medication_rounded,
        color: const Color(0xFF059669),
        builder: () => const DrugGuidePage(),
      ),
      _QuickShortcut(
        title: 'الحاسبات السريرية والطبية',
        subtitle: 'حساب الجرعات والمؤشرات الطبية بدقة',
        keywords: 'حاسبات طبية معادلات calculators bmi gfr',
        icon: Icons.calculate_rounded,
        color: const Color(0xFF0891B2),
        builder: () => const ClinicalCalculatorsPage(),
      ),
      _QuickShortcut(
        title: 'المجتمع الطبي',
        subtitle: 'النقاشات الطبية وتبادل الخبرات',
        keywords: 'مجتمع منشورات نقاش community',
        icon: Icons.forum_rounded,
        color: const Color(0xFF2563EB),
        builder: () => const CommunityPage(),
      ),
      _QuickShortcut(
        title: 'البث المباشر والجلسات الحية',
        subtitle: 'المحاضرات التفاعلية المباشرة',
        keywords: 'بث مباشر محاضرات حية live sessions',
        icon: Icons.live_tv_rounded,
        color: const Color(0xFFE11D48),
        builder: () => const LiveSessionsPage(),
      ),
      _QuickShortcut(
        title: 'المكتبة الرقمية والمراجع',
        subtitle: 'الكتب والملفات والمراجع العلمية',
        keywords: 'مكتبة كتب مراجع pdf library',
        icon: Icons.menu_book_rounded,
        color: const Color(0xFFB45309),
        builder: () => const LibraryPage(),
      ),
      _QuickShortcut(
        title: 'التحقق من الشهادات',
        subtitle: 'فحص صحة الشهادات الصادرة عن الأكاديمية',
        keywords: 'شهادة شهادات تحقق verify certificate',
        icon: Icons.workspace_premium_rounded,
        color: const Color(0xFF0D9488),
        builder: () => const VerifyCertificatePage(),
      ),
      if (widget.isAdmin) ...[
        _QuickShortcut(
          title: 'مركز المدفوعات والمالية الموحّد',
          subtitle: 'الطلبات، وسائل الدفع، أسعار الصرف، الاتفاقية، المحافظ',
          keywords: 'مدفوعات مالية صرف اتفاقية محافظ ايصالات payments finance',
          icon: Icons.payments_rounded,
          color: const Color(0xFF059669),
          isAdminOnly: true,
          builder: () => DeferredPageLoader(
            title: 'جاري تحميل مركز المدفوعات...',
            loadLibrary: admin_payments_lib.loadLibrary,
            builder: () => admin_payments_lib.AdminUnifiedPaymentsHubPage(),
          ),
        ),
        _QuickShortcut(
          title: 'إدارة المستخدمين والمدربين',
          subtitle: 'إدارة الحسابات والأدوار والصلاحيات',
          keywords: 'مستخدمين مدربين طلاب حسابات صلاحيات users instructors',
          icon: Icons.manage_accounts_rounded,
          color: const Color(0xFF1D4ED8),
          isAdminOnly: true,
          builder: () => const UserManagementPage(),
        ),
        _QuickShortcut(
          title: 'طلبات انضمام المدربين',
          subtitle: 'مراجعة واعتماد المدربين الجدد',
          keywords: 'طلبات مدربين انضمام applications',
          icon: Icons.verified_user_rounded,
          color: const Color(0xFF7C3AED),
          isAdminOnly: true,
          builder: () => const AdminApplicationsPage(),
        ),
        _QuickShortcut(
          title: 'التصنيفات الأكاديمية',
          subtitle: 'إدارة أقسام وتصنيفات الدورات',
          keywords: 'تصنيفات اقسام categories',
          icon: Icons.category_rounded,
          color: const Color(0xFF0EA5E9),
          isAdminOnly: true,
          builder: () => const CategoriesPage(),
        ),
        _QuickShortcut(
          title: 'الخطوط العربية للموقع',
          subtitle: 'تغيير الخط الرسمي للأكاديمية',
          keywords: 'خطوط عربي تصميم typography fonts',
          icon: Icons.font_download_rounded,
          color: const Color(0xFFB45309),
          isAdminOnly: true,
          builder: () => const AdminArabicTypographyPage(),
        ),
      ],
    ];
    _matchedShortcuts = _allShortcuts;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _queryCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String val) {
    final q = val.trim();
    setState(() => _query = q);

    // Filter local shortcuts immediately
    final low = q.toLowerCase();
    setState(() {
      _matchedShortcuts = low.isEmpty
          ? _allShortcuts
          : _allShortcuts
              .where((s) =>
                  s.title.toLowerCase().contains(low) ||
                  s.subtitle.toLowerCase().contains(low) ||
                  s.keywords.toLowerCase().contains(low))
              .toList();
    });

    _debounce?.cancel();
    if (q.length < 2) {
      setState(() {
        _courses = [];
        _users = [];
        _searching = false;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 260), () => _runDbSearch(q));
  }

  Future<void> _runDbSearch(String q) async {
    setState(() => _searching = true);
    final safe = q.replaceAll(',', ' ').replaceAll('%', '');
    List<Map<String, dynamic>> foundCourses = [];
    List<Map<String, dynamic>> foundUsers = [];

    await Future.wait([
      // 1. Search courses
      () async {
        try {
          var req = supabase
              .from('courses')
              .select(
                'id, instructor_id, category_id, title, slug, short_description, level, '
                'language, cover_path, price, currency, is_free, status, created_at, '
                'original_price, discount_label',
              )
              .or('title.ilike.%$safe%,description.ilike.%$safe%');
          if (!widget.isAdmin) {
            req = req.eq('status', 'published');
          }
          final rows = await req.order('created_at', ascending: false).limit(20);
          foundCourses = List<Map<String, dynamic>>.from(rows);
        } catch (_) {}
      }(),

      // 2. Search users & instructors (ADMIN ONLY) via RPC joining profiles + auth.users
      if (widget.isAdmin)
        () async {
          try {
            final rows = await supabase.rpc(
              'admin_search_users',
              params: {'p_query': safe},
            );
            foundUsers = List<Map<String, dynamic>>.from(rows as List);
          } catch (_) {}
        }(),
    ]);

    if (!mounted) return;
    setState(() {
      _courses = foundCourses;
      _users = foundUsers;
      _searching = false;
    });
  }

  String _roleLabel(String? role) {
    switch ((role ?? 'student').toLowerCase()) {
      case 'super_admin':
      case 'owner':
        return 'سوبر أدمن';
      case 'admin':
        return 'إدارة';
      case 'instructor':
        return 'مدرب';
      case 'staff':
        return 'موظف';
      default:
        return 'طالب';
    }
  }

  Color _roleColor(String? role) {
    switch ((role ?? 'student').toLowerCase()) {
      case 'super_admin':
      case 'owner':
      case 'admin':
        return const Color(0xFFDC2626);
      case 'instructor':
        return const Color(0xFF7C3AED);
      case 'staff':
        return const Color(0xFF0891B2);
      default:
        return const Color(0xFF059669);
    }
  }

  void _openUserDetails(Map<String, dynamic> u) {
    final name = (u['full_name'] ?? 'مستخدم').toString();
    final email = (u['email'] ?? '').toString();
    final phone = (u['phone'] ?? '').toString();
    final role = _roleLabel(u['role']?.toString());
    final status = (u['account_status'] ?? 'active').toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: _navy,
                    child: Text(
                      name.isNotEmpty ? name.characters.first : 'م',
                      style: const TextStyle(
                        color: _gold,
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: _navy,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: _roleColor(u['role']?.toString())
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                role,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: _roleColor(u['role']?.toString()),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              status == 'active' ? 'حساب نشط' : 'الحالة: $status',
                              style: TextStyle(
                                fontSize: 12,
                                color: status == 'active'
                                    ? const Color(0xFF059669)
                                    : Colors.red,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (email.isNotEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.email_outlined, color: _navy),
                  title: Text(email, style: const TextStyle(fontSize: 13.5)),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: email));
                      showMessage(context, 'تم نسخ البريد الإلكتروني');
                    },
                  ),
                ),
              if (phone.isNotEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.phone_outlined, color: _navy),
                  title: Text(phone, style: const TextStyle(fontSize: 13.5)),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: phone));
                      showMessage(context, 'تم نسخ رقم الهاتف');
                    },
                  ),
                ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const UserManagementPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.manage_accounts_rounded),
                  label: const Text('فتح في إدارة المستخدمين والمدربين'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hint = widget.isAdmin
        ? 'ابحث باسم مستخدم، مدرب، بريد، رقم، دورة، أو قسم...'
        : 'ابحث عن دورة، محاكاة طبية، دواء، أو قسم...';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          title: const Text('البحث الشامل في الأكاديمية'),
        ),
        body: Column(
          children: [
            // Luxury Search Input Header
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
              decoration: const BoxDecoration(
                color: _navy,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: TextField(
                controller: _queryCtrl,
                autofocus: true,
                onChanged: _onQueryChanged,
                style: const TextStyle(color: _navy, fontWeight: FontWeight.w700),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  prefixIcon: const Icon(Icons.search_rounded, color: _navy),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.grey),
                          onPressed: () {
                            _queryCtrl.clear();
                            _onQueryChanged('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            if (_searching) const LinearProgressIndicator(minHeight: 2.5, color: _gold),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                children: [
                  // 1. ADMIN ONLY: Users & Instructors Results
                  if (widget.isAdmin && _users.isNotEmpty) ...[
                    _sectionTitle('المستخدمون والمدربون (${_users.length})',
                        Icons.people_alt_rounded),
                    const SizedBox(height: 8),
                    ..._users.map((u) {
                      final name = (u['full_name'] ?? 'مستخدم').toString();
                      final sub = [
                        if ((u['email'] ?? '').toString().isNotEmpty) u['email'],
                        if ((u['phone'] ?? '').toString().isNotEmpty) u['phone'],
                      ].join('  •  ');
                      final rColor = _roleColor(u['role']?.toString());
                      return Card(
                        child: ListTile(
                          onTap: () => _openUserDetails(u),
                          leading: CircleAvatar(
                            backgroundColor: rColor.withValues(alpha: 0.14),
                            child: Text(
                              name.isNotEmpty ? name.characters.first : 'م',
                              style: TextStyle(
                                color: rColor,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          title: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _navy,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            sub.isNotEmpty ? sub : 'اضغط لعرض التفاصيل',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: rColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _roleLabel(u['role']?.toString()),
                              style: TextStyle(
                                color: rColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                  ],

                  // 2. Courses Results
                  if (_courses.isNotEmpty) ...[
                    _sectionTitle(
                        'الدورات التدريبية (${_courses.length})', Icons.school_rounded),
                    const SizedBox(height: 8),
                    ..._courses.map((c) {
                      final title = (c['title'] ?? 'دورة تدريبية').toString();
                      final desc = (c['description'] ?? '').toString();
                      return Card(
                        child: ListTile(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CourseDetailPage(
                                  course: c,
                                  instructorName:
                                      (c['instructor_name'] ?? 'مدرب أكاديمية لمحة')
                                          .toString(),
                                ),
                              ),
                            );
                          },
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: _navy.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.play_lesson_rounded, color: _navy),
                          ),
                          title: Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _navy,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: desc.isNotEmpty
                              ? Text(desc,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12))
                              : null,
                          trailing: const Icon(Icons.chevron_left_rounded, color: _navy),
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                  ],

                  // 3. Sections & Services Shortcuts
                  if (_matchedShortcuts.isNotEmpty) ...[
                    _sectionTitle('الأقسام والخدمات (${_matchedShortcuts.length})',
                        Icons.grid_view_rounded),
                    const SizedBox(height: 8),
                    ..._matchedShortcuts.map((s) => Card(
                          child: ListTile(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => s.builder()),
                              );
                            },
                            leading: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: s.color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(s.icon, color: s.color),
                            ),
                            title: Text(
                              s.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: _navy,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              s.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: const Icon(Icons.chevron_left_rounded, color: _navy),
                          ),
                        )),
                  ],

                  if (!_searching &&
                      _query.length >= 2 &&
                      _users.isEmpty &&
                      _courses.isEmpty &&
                      _matchedShortcuts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Column(
                        children: [
                          Icon(Icons.search_off_rounded, size: 54, color: Colors.black26),
                          SizedBox(height: 10),
                          Text(
                            'لا توجد نتائج مطابقة لبحثك',
                            style: TextStyle(
                              color: Colors.black54,
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _gold),
        const SizedBox(width: 7),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 14.5,
            color: _navy,
          ),
        ),
      ],
    );
  }
}

class _QuickShortcut {
  final String title;
  final String subtitle;
  final String keywords;
  final IconData icon;
  final Color color;
  final bool isAdminOnly;
  final Widget Function() builder;

  const _QuickShortcut({
    required this.title,
    required this.subtitle,
    required this.keywords,
    required this.icon,
    required this.color,
    this.isAdminOnly = false,
    required this.builder,
  });
}
