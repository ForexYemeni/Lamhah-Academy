import 'package:flutter/material.dart';
import '../../core/app_core.dart';
import '../../core/deferred_page_loader.dart';
import '../../core/perf_cache.dart';
import '../../core/web_back_bridge.dart';
import '../clinical_cases/clinical_cases_simulator_page.dart' deferred as cc_sim_lib;
import '../emergency_center/emergency_center_page.dart' deferred as er_lib;
import '../icu_simulation/icu_simulation_center_page.dart' deferred as icu_lib;
import '../interactive_courses/deferred_course_router.dart';
import '../interactive_courses/admin_page_entry.dart';
import '../career_tracks/career_tracks_pages.dart';
import '../subscriptions/alt_system_page.dart';
import '../subscriptions/feature_subscriptions_page.dart';
import '../virtual_hospital/lamhah_virtual_hospital_page.dart' deferred as vh_lib;
import 'courses_pages.dart';

/// Luxury 3-Tab Courses Hub:
/// 1) الدورات العادية فقط (مع تصفية بالأقسام الطبية)
/// 2) الدورات التفاعلية (بطاقات ملكية فاخرة + بطاقة شرح واشتراك وإثبات دفع وموافقة الإدارة للمدفوعة)
/// 3) المحاكاة السريرية (مركز قيادة فاخر يفتح ويعرض المحاكاة مباشرة داخل نفس الصفحة)
class CoursesHubPage extends StatefulWidget {
  const CoursesHubPage({super.key});

  @override
  State<CoursesHubPage> createState() => _CoursesHubPageState();
}

class _CoursesHubPageState extends State<CoursesHubPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool loadingInteractive = true;
  FeatureAccessState _access = const FeatureAccessState();
  AltAccessResult? _altAccess;
  List<Map<String, dynamic>> categories = [];
  static final Map<String, Map<String, dynamic>> _hubCache = {};

  List<Map<String, dynamic>> interactiveCourses = [];
  String _interactiveSearchQuery = '';
  Map<String, String> _enrollStatus = {};
  String? selectedInteractiveCatId;
  int selectedSimIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    // Back-button bridge: while the hub is visible, a hardware back press
    // first restores its home tab (الدورات العادية) before leaving the app.
    registerBackHandler(_handleShellBack);
    final cacheKey = supabase.auth.currentUser?.id ?? 'guest';
    final cached = _hubCache[cacheKey];
    if (cached != null) {
      _access = cached['access'];
      categories = List<Map<String, dynamic>>.from(cached['categories'] as List);
      interactiveCourses = List<Map<String, dynamic>>.from(cached['courses'] as List);
      _enrollStatus = Map<String, String>.from(cached['enrollStatus'] as Map);
      loadingInteractive = false;
    }
    _loadInteractive();
    AltSystemService.checkAccess().then((r) {
      if (mounted) setState(() => _altAccess = r);
    });
  }

  void _showVipUpgradeDialog(String featureName) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.diamond_rounded, color: Color(0xFF0891B2)),
              SizedBox(width: 8),
              Expanded(
                child: Text('ميزة متاحة في الباقات الأعلى',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
            ],
          ),
          content: Text(
            'باقتك الشاملة الحالية لا تشمل قسم «$featureName».\nيمكنك الترقية الآن إلى الباقة الفصلية أو السنوية VIP لفتح الوصول الكامل فوراً.',
            style: const TextStyle(height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('لاحقاً'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AltSubscriptionPaywallPage(isBlocking: false),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: LamhahColors.navy,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.upgrade_rounded, color: LamhahColors.gold),
              label: const Text('ترقية باقتي الآن'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    unregisterBackHandler(_handleShellBack);
    _tabCtrl.dispose();
    super.dispose();
  }

  /// Owner-spec back step 2: no pushed route above the hub → reveal its home
  /// tab and consume the press; only the hub at its base lets the shell go on.
  bool _handleShellBack() {
    if (_tabCtrl.index != 0) {
      _tabCtrl.animateTo(0);
      return true;
    }
    return false;
  }

  Future<void> _loadInteractive() async {
    try {
      final uid = supabase.auth.currentUser?.id;
      final cacheKey = uid ?? 'guest';
      // Stale-while-revalidate: paint instantly from the global public cache
      // (warmed by the prefetcher or a previous load), then refresh silently.
      final cachedCats = LamhahPerfCache.instance.get<List>('ic_hub_cats_v1');
      final cachedCourses = LamhahPerfCache.instance.get<List>('ic_hub_courses_v1');
      if (cachedCats != null && cachedCourses != null) {
        try {
          setState(() {
            categories = List<Map<String, dynamic>>.from(cachedCats);
            interactiveCourses = List<Map<String, dynamic>>.from(cachedCourses);
            loadingInteractive = false;
          });
        } catch (_) {}
      }
      final results = await Future.wait<dynamic>([
        FeatureAccessService.load(),
        supabase
            .from('categories')
            .select('id, name, slug')
            .order('name', ascending: true),
        supabase
            .from('interactive_courses_light')
            .select('*')
            .eq('is_published', true)
            .order('sort_order', ascending: true)
            .order('created_at', ascending: true),
        uid != null
            ? supabase
                .from('interactive_course_enrollments')
                .select('course_id, status')
                .eq('user_id', uid)
            : Future.value(<dynamic>[]),
      ]);

      final acc = results[0];
      final cats = List<Map<String, dynamic>>.from(results[1] as List);
      final ic = List<Map<String, dynamic>>.from(results[2] as List);
      final enr = results[3] as List;

      // Ensure the free built-in Clinical Cases Encyclopedia course is always available
      final hasEncyclopedia = ic.any(
        (c) => (c['built_in_key'] ?? '').toString() == 'clinical_cases_encyclopedia',
      );
      if (!hasEncyclopedia) {
        ic.insert(0, {
          'id': 'built_in_clinical_cases_encyclopedia',
          'built_in_key': 'clinical_cases_encyclopedia',
          'title': 'موسوعة الحالات السريرية | Clinical Cases Encyclopedia',
          'subtitle':
              'دورة تفاعلية مجانية شاملة: 24 تخصصاً طبياً (حالات سريرية حقيقية 100% دون أي تكرار) + اختبار نهائي من 240 سؤالاً (صح/خطأ ومتعدد)',
          'is_published': true,
          'is_paid': false,
          'price_usd': 0,
          'category_name': 'التمريض والعلوم السريرية',
          'modules_count': 24,
          'cases_count': 1200,
          'exam_count': 240,
        });
      }

      final enrollMap = <String, String>{};
      for (final e in enr) {
        enrollMap[e['course_id'].toString()] = (e['status'] ?? '').toString();
      }

      _hubCache[cacheKey] = {
        'access': acc,
        'categories': cats,
        'courses': ic,
        'enrollStatus': enrollMap,
      };

      // Keep the global public cache warm for the next session/tab.
      LamhahPerfCache.instance.set('ic_hub_cats_v1', cats);
      LamhahPerfCache.instance.set('ic_hub_courses_v1', ic);

      // Pre-download the most-popular deferred course bundles in the
      // background so tapping them later opens instantly (zero loader).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final c in ic) {
          if (c['is_most_popular'] == true) {
            preloadInteractiveCourse((c['built_in_key'] ?? '').toString());
          }
        }
      });

      if (!mounted) return;
      setState(() {
        _access = acc;
        categories = cats;
        interactiveCourses = ic;
        _enrollStatus = enrollMap;
        loadingInteractive = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loadingInteractive = false);
    }
  }

  String _priceLabel(Map<String, dynamic> c) {
    final isPaid = c['is_paid'] == true;
    final usd = num.tryParse('${c['price_usd'] ?? 0}') ?? 0;
    if (!isPaid || usd <= 0) return 'مجانية';
    return PlatformConfig.instance.formatPriceUsd(usd);
  }

  void _openPaidCourseLuxurySheet(
    Map<String, dynamic> ic,
    String catName,
    String status,
  ) {
    final rawTitle = (ic['title'] ?? '').toString();
    final (arTitle, enTitle) = _splitBilingualTitle(rawTitle);
    final subtitle = (ic['subtitle'] ?? '').toString();
    final priceText = _priceLabel(ic);
    final modulesCount = (ic['modules_count'] as num?)?.toInt() ?? 0;
    final casesCount = (ic['cases_count'] as num?)?.toInt() ?? 0;
    final examCount = (ic['exam_count'] as num?)?.toInt() ?? 0;
    final isPending = status == 'pending';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 48, 12, 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0B1120), Color(0xFF131C33), Color(0xFF1E1B4B)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: const Color(0xFF06B6D4).withValues(alpha: 0.7),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF06B6D4).withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: const Color(0xFF818CF8).withValues(alpha: 0.65),
                        ),
                      ),
                      child: Text(
                        catName,
                        style: const TextStyle(
                          color: Color(0xFFC7D2FE),
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF10B981), Color(0xFF06B6D4)],
                        ),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        priceText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  arTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    height: 1.35,
                  ),
                ),
                if (enTitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      enTitle,
                      style: const TextStyle(
                        color: Color(0xFF22D3EE),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 13,
                      height: 1.55,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (modulesCount > 0)
                      _sheetStatChip(
                        Icons.menu_book_rounded,
                        '$modulesCount وحدة تفاعلية',
                      ),
                    if (casesCount > 0)
                      _sheetStatChip(
                        Icons.medical_services_rounded,
                        '$casesCount حالة سريرية',
                      ),
                    if (examCount > 0)
                      _sheetStatChip(
                        Icons.quiz_rounded,
                        '$examCount سؤال تقييم',
                      ),
                    _sheetStatChip(
                      Icons.verified_rounded,
                      'شهادة إتمام معتمدة',
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF06B6D4).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            color: Color(0xFF22D3EE),
                            size: 19,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'خطوات الاشتراك وفتح الدورة',
                            style: TextStyle(
                              color: Color(0xFF22D3EE),
                              fontWeight: FontWeight.w900,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _stepRow('1', 'اضغط «المتابعة للاشتراك وإثبات الدفع» بالأسفل.'),
                      const SizedBox(height: 6),
                      _stepRow('2', 'حوّل رسوم الدورة وارفع صورة إثبات الدفع مباشرة.'),
                      const SizedBox(height: 6),
                      _stepRow(
                        '3',
                        'يدخل طلبك حالة «قيد المراجعة» وتُفتح الدورة تلقائياً فور موافقة الإدارة.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  decoration: BoxDecoration(
                    gradient: isPending
                        ? null
                        : const LinearGradient(
                            colors: [Color(0xFF10B981), Color(0xFF06B6D4)],
                          ),
                    color: isPending ? const Color(0xFFFEF3C7) : null,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => DeferredAdminPageLoader(
                            factory: () => buildCheckoutPage(ic, status),
                          ),
                        ),
                      );
                      _loadInteractive();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      elevation: 0,
                      foregroundColor:
                          isPending ? const Color(0xFF92400E) : Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: Icon(
                      isPending
                          ? Icons.hourglass_top_rounded
                          : Icons.receipt_long_rounded,
                    ),
                    label: Text(
                      isPending
                          ? 'طلبك قيد المراجعة — عرض تفاصيل الطلب'
                          : 'المتابعة للاشتراك وإثبات الدفع • $priceText',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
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

  Widget _sheetStatChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFFF5D76E), size: 15),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepRow(String numStr, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFFD4AF37),
            shape: BoxShape.circle,
          ),
          child: Text(
            numStr,
            style: const TextStyle(
              color: Color(0xFF07162B),
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12.2,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _specialtyPill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? LamhahColors.navy : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected
                  ? const Color(0xFFD4AF37)
                  : LamhahColors.navy.withValues(alpha: 0.22),
              width: selected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: LamhahColors.navy
                    .withValues(alpha: selected ? 0.18 : 0.05),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFFF5D76E) : LamhahColors.navy,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }

  (String, String) _splitBilingualTitle(String raw) {
    final trimmed = raw.trim();
    if (trimmed.contains('|')) {
      final parts = trimmed.split('|');
      if (parts.length == 2 &&
          parts[0].trim().isNotEmpty &&
          parts[1].trim().isNotEmpty) {
        return (parts[0].trim(), parts[1].trim());
      }
    }
    final match = RegExp(r'^(.*?)\s*\(([^()]*[A-Za-z][^()]*)\)\s*$')
        .firstMatch(trimmed);
    if (match != null) {
      final ar = (match.group(1) ?? '').trim();
      final en = (match.group(2) ?? '').trim();
      if (ar.isNotEmpty && en.isNotEmpty) return (ar, en);
    }
    return (trimmed, '');
  }

  (IconData, Color, Color) _courseVisualTheme(
    String builtIn,
    String title,
    String catName,
  ) {
    final key = '$builtIn $title $catName'.toLowerCase();
    if (key.contains('ecg') || key.contains('تخطيط القلب')) {
      return (
        Icons.monitor_heart_rounded,
        const Color(0xFFFB7185),
        const Color(0xFFF43F5E),
      );
    }
    if (key.contains('drug_interaction') ||
        key.contains('التداخلات الدوائية') ||
        key.contains('الصيدلة')) {
      return (
        Icons.medication_rounded,
        const Color(0xFF2DD4BF),
        const Color(0xFF06B6D4),
      );
    }
    if (key.contains('infectious') || key.contains('المعدية')) {
      return (
        Icons.shield_rounded,
        const Color(0xFF34D399),
        const Color(0xFF10B981),
      );
    }
    if (key.contains('antibiotic') || key.contains('المضادات')) {
      return (
        Icons.healing_rounded,
        const Color(0xFF38BDF8),
        const Color(0xFF0EA5E9),
      );
    }
    if (key.contains('lab') || key.contains('التحاليل')) {
      return (
        Icons.biotech_rounded,
        const Color(0xFFA78BFA),
        const Color(0xFF8B5CF6),
      );
    }
    if (key.contains('الأشعة') || key.contains('xray') || key.contains('ct')) {
      return (
        Icons.document_scanner_rounded,
        const Color(0xFF60A5FA),
        const Color(0xFF3B82F6),
      );
    }
    if (key.contains('الأطفال') || key.contains('pediatric')) {
      return (
        Icons.child_care_rounded,
        const Color(0xFF34D399),
        const Color(0xFF059669),
      );
    }
    if (key.contains('er') ||
        key.contains('icu') ||
        key.contains('cpr') ||
        key.contains('الطوارئ') ||
        key.contains('العناية')) {
      return (
        Icons.local_hospital_rounded,
        const Color(0xFFFBBF24),
        const Color(0xFFF59E0B),
      );
    }
    if (key.contains('anesthesia') || key.contains('التخدير')) {
      return (
        Icons.air_rounded,
        const Color(0xFF818CF8),
        const Color(0xFF6366F1),
      );
    }
    if (key.contains('midwifery') ||
        key.contains('القبالة') ||
        key.contains('النساء')) {
      return (
        Icons.favorite_rounded,
        const Color(0xFFF472B6),
        const Color(0xFFEC4899),
      );
    }
    return (
      Icons.medical_services_rounded,
      const Color(0xFF22D3EE),
      const Color(0xFF6366F1),
    );
  }

  Widget _buildInteractiveTab() {
    if (loadingInteractive) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF06B6D4)),
      );
    }
    final q = _interactiveSearchQuery.trim().toLowerCase();
    final filtered = interactiveCourses.where((c) {
      final catOk = selectedInteractiveCatId == null ||
          c['category_id']?.toString() == selectedInteractiveCatId;
      if (!catOk) return false;
      if (q.isEmpty) return true;
      final t = (c['title'] ?? '').toString().toLowerCase();
      final s = (c['subtitle'] ?? '').toString().toLowerCase();
      return t.contains(q) || s.contains(q);
    }).toList();

    return Container(
      color: const Color(0xFFF1F5F9),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CareerTracksCatalogPage(),
                    ),
                  ),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0B1120), Color(0xFF1E1B4B), Color(0xFF083344)],
                        begin: Alignment.centerRight,
                        end: Alignment.centerLeft,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF22D3EE).withValues(alpha: 0.55)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF22D3EE).withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.workspace_premium_rounded, color: Color(0xFF22D3EE), size: 22),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '🎓 مسارات التخصص والدبلومات المعتمدة',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'دبلوم الطوارئ • الصيدلة السريرية • التمريض • الأمومة — وفّر 35% + شهادة دبلوم مجمّعة',
                                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF22D3EE), size: 15),
                      ],
                    ),
                  ),
                ),
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF6366F1).withValues(alpha: 0.2),
                    ),
                  ),
                  child: TextField(
                    onChanged: (v) =>
                        setState(() => _interactiveSearchQuery = v),
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF0F172A),
                    ),
                    decoration: const InputDecoration(
                      hintText: 'ابحث عن دورة تفاعلية أو محاكي سريري...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF94A3B8),
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: Color(0xFF6366F1),
                        size: 20,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _specialtyPill(
                        label: 'الكل (${interactiveCourses.length})',
                        selected: selectedInteractiveCatId == null,
                        onTap: () =>
                            setState(() => selectedInteractiveCatId = null),
                      ),
                      ...categories.map((cat) {
                        final cid = cat['id'].toString();
                        final count = interactiveCourses
                            .where((c) => c['category_id']?.toString() == cid)
                            .length;
                        if (count == 0) return const SizedBox.shrink();
                        return _specialtyPill(
                          label: '${cat['name']} ($count)',
                          selected: selectedInteractiveCatId == cid,
                          onTap: () =>
                              setState(() => selectedInteractiveCatId = cid),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'لا توجد دورات تفاعلية مطابقة لبحثك حالياً',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 26),
                    itemCount: filtered.length,
                    itemBuilder: (_, idx) {
                      final ic = filtered[idx];
                      final cid = (ic['id'] ?? '').toString();
                      final rawTitle = (ic['title'] ?? '').toString();
                      final (arTitle, enTitle) = _splitBilingualTitle(rawTitle);
                      final subtitle = (ic['subtitle'] ?? '').toString();
                      final builtIn = (ic['built_in_key'] ?? '').toString();
                      final catName =
                          ((ic['category_name'] ??
                                      (ic['categories'] as Map?)?['name'] ??
                                      'تخصص طبي'))
                              .toString();
                      final (courseIcon, accentLight, accentDeep) =
                          _courseVisualTheme(builtIn, rawTitle, catName);
                      final status = _enrollStatus[cid] ?? '';
                      final priceUsd =
                          num.tryParse('${ic['price_usd'] ?? 0}') ?? 0;
                      final coursePaid = ic['is_paid'] == true && priceUsd > 0;
                      final approved = status == 'approved';
                      final pending = status == 'pending';
                      final locked = coursePaid &&
                          !_access.isAdmin &&
                          !approved;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF0B1120),
                              Color(0xFF131C33),
                              Color(0xFF1E1B4B),
                            ],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: accentLight.withValues(alpha: 0.45),
                            width: 1.3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A)
                                  .withValues(alpha: 0.18),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    alignment: Alignment.center,
                                    margin: const EdgeInsets.only(left: 8),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [accentLight, accentDeep],
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: [
                                        BoxShadow(
                                          color: accentDeep
                                              .withValues(alpha: 0.4),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      (idx + 1).toString().padLeft(2, '0'),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF0B1120),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          accentLight.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color:
                                            accentLight.withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Text(
                                      catName,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: accentLight,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pending
                                          ? const Color(0xFFFEF3C7)
                                          : locked
                                              ? const Color(0xFF6366F1)
                                                  .withValues(alpha: 0.22)
                                              : const Color(0xFF10B981)
                                                  .withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: pending
                                            ? const Color(0xFFF59E0B)
                                            : locked
                                                ? const Color(0xFF818CF8)
                                                : const Color(0xFF34D399),
                                      ),
                                    ),
                                    child: Text(
                                      pending
                                          ? 'قيد المراجعة ⏳'
                                          : locked
                                              ? _priceLabel(ic)
                                              : approved
                                                  ? 'مفتوحة ✓'
                                                  : _priceLabel(ic),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: pending
                                            ? const Color(0xFF92400E)
                                            : locked
                                                ? const Color(0xFFC7D2FE)
                                                : const Color(0xFF6EE7B7),
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Builder(
                                builder: (_) {
                                  final isPopular = ic['is_most_popular'] == true;
                                  final curYer = int.tryParse('${ic['price_yer'] ?? 0}') ?? 0;
                                  final origYer = int.tryParse('${ic['original_price_yer'] ?? 0}') ?? 0;
                                  final hasDiscount = ic['is_paid'] == true && origYer > curYer && curYer > 0;
                                  final discPct = hasDiscount
                                      ? (((origYer - curYer) / origYer) * 100).round()
                                      : 0;
                                  final discLabel = (ic['discount_label'] ?? '').toString().trim();
                                  if (!isPopular && !hasDiscount) return const SizedBox.shrink();
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        if (isPopular)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [Color(0xFFF43F5E), Color(0xFFFB923C)],
                                              ),
                                              borderRadius: BorderRadius.circular(99),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0xFFF43F5E).withValues(alpha: 0.4),
                                                  blurRadius: 8,
                                                ),
                                              ],
                                            ),
                                            child: const Text(
                                              '🔥 الأكثر اشتراكاً',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10.8,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        if (hasDiscount)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [Color(0xFF10B981), Color(0xFF06B6D4)],
                                              ),
                                              borderRadius: BorderRadius.circular(99),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0xFF10B981).withValues(alpha: 0.4),
                                                  blurRadius: 8,
                                                ),
                                              ],
                                            ),
                                            child: Text(
                                              discLabel.isNotEmpty ? '✨ $discLabel' : '✨ خصم $discPct%',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 10.8,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        if (hasDiscount)
                                          Text(
                                            '$origYer ر.ي',
                                            style: const TextStyle(
                                              color: Colors.white54,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              decoration: TextDecoration.lineThrough,
                                              decorationColor: Color(0xFFFB7185),
                                              decorationThickness: 2,
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 14),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          accentLight.withValues(alpha: 0.22),
                                          accentDeep.withValues(alpha: 0.08),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color:
                                            accentLight.withValues(alpha: 0.55),
                                      ),
                                    ),
                                    child: Icon(
                                      courseIcon,
                                      color: accentLight,
                                      size: 27,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          arTitle,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 15.5,
                                            color: Colors.white,
                                            height: 1.35,
                                          ),
                                        ),
                                        if (enTitle.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Directionality(
                                            textDirection: TextDirection.ltr,
                                            child: Text(
                                              enTitle,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: accentLight
                                                    .withValues(alpha: 0.92),
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                          ),
                                        ],
                                        if (subtitle.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            subtitle,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: const Color(0xFFCBD5E1)
                                                  .withValues(alpha: 0.9),
                                              height: 1.45,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _courseMicroBadge(
                                    Icons.menu_book_rounded,
                                    'وحدات أكاديمية',
                                  ),
                                  _courseMicroBadge(
                                    Icons.science_rounded,
                                    'محاكي تفاعلي',
                                  ),
                                  _courseMicroBadge(
                                    Icons.quiz_rounded,
                                    'اختبار وشهادة',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Container(
                                decoration: BoxDecoration(
                                  gradient: locked || pending
                                      ? LinearGradient(
                                          colors: [
                                            const Color(0xFF6366F1)
                                                .withValues(alpha: 0.28),
                                            const Color(0xFF06B6D4)
                                                .withValues(alpha: 0.22),
                                          ],
                                        )
                                      : const LinearGradient(
                                          colors: [
                                            Color(0xFF10B981),
                                            Color(0xFF06B6D4),
                                          ],
                                        ),
                                  borderRadius: BorderRadius.circular(14),
                                  border: locked || pending
                                      ? Border.all(
                                          color: const Color(0xFF818CF8)
                                              .withValues(alpha: 0.65),
                                        )
                                      : null,
                                  boxShadow: locked || pending
                                      ? null
                                      : [
                                          BoxShadow(
                                            color: const Color(0xFF06B6D4)
                                                .withValues(alpha: 0.35),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                ),
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    final alt = _altAccess ?? await AltSystemService.checkAccess();
                                    if (!mounted) return;
                                    _altAccess = alt;
                                    if (alt.status == 'active_sub' &&
                                        !alt.includesInteractiveCourses) {
                                      _showVipUpgradeDialog('الدورات التفاعلية');
                                      return;
                                    }
                                    if (locked || pending) {
                                      _openPaidCourseLuxurySheet(
                                        ic,
                                        catName,
                                        status,
                                      );
                                      return;
                                    }
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            buildDeferredInteractiveCoursePage(ic),
                                      ),
                                    );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                elevation: 0,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 46),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: Icon(
                                pending
                                    ? Icons.hourglass_top_rounded
                                    : locked
                                        ? Icons.auto_awesome_rounded
                                        : Icons.play_circle_filled_rounded,
                                size: 20,
                                color: Colors.white,
                              ),
                              label: Text(
                                pending
                                    ? 'طلبك قيد المراجعة — بانتظار موافقة الإدارة'
                                    : locked
                                        ? 'تفاصيل الدورة والاشتراك • ${_priceLabel(ic)}'
                                        : 'ابدأ الدورة التفاعلية الآن',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }

  Widget _courseMicroBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFF94A3B8)),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFFE2E8F0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimulationsTab() {
    final sims = [
      (
        emoji: '🏥',
        label: 'المستشفى الافتراضي',
        enTitle: 'LAMHAH VIRTUAL HOSPITAL',
        subtitle: 'بيئة مستشفى ذكية متكاملة تضم 12 قسماً سريرياً و70 سيناريو تفاعلي مع خرائط الفرز ورحلة المريض الكاملة.',
        badge: '12 قسماً • 70 سيناريو',
        tags: ['🗺️ خرائط الفرز', '🩺 رحلة المريض', '🏆 شهادة تدريب'],
        colors: [const Color(0xFF0B1120), const Color(0xFF0F292E), const Color(0xFF134E4A)],
        accent: const Color(0xFF10B981),
        btnColors: [const Color(0xFF10B981), const Color(0xFF06B6D4)],
        page: () => deferredPage(vh_lib.loadLibrary,
            () => vh_lib.LamhahVirtualHospitalPage()),
      ),
      (
        emoji: '🚑',
        label: 'مركز الطوارئ والإنعاش',
        enTitle: 'ER & RESUSCITATION CENTER',
        subtitle: '14 حالة طوارئ حرجة مصمّمة لتدريبك على تقييم ABCDE واتخاذ قرارات الإنقاذ السريعة تحت ضغط الوقت.',
        badge: '14 حالة طوارئ حرجة',
        tags: ['⚡ تقييم ABCDE', '🚨 إنعاش فوري', '📊 تقييم الأداء'],
        colors: [const Color(0xFF0B1120), const Color(0xFF2B1224), const Color(0xFF4C1D3D)],
        accent: const Color(0xFFFB7185),
        btnColors: [const Color(0xFFF43F5E), const Color(0xFFFB923C)],
        page: () => deferredPage(er_lib.loadLibrary,
            () => er_lib.LamhahEmergencyCenterPage()),
      ),
      (
        emoji: '🫀',
        label: 'مركز العناية المركزة ICU',
        enTitle: 'ICU LIVE SIMULATION CENTER',
        subtitle: '12 غرفة عناية مركزة بمونيتور حي متكامل، جهاز التنفس الصناعي، مختبر ABG، وجرعات الأدوية والتسريب.',
        badge: 'مونيتور حي • 12 غرفة',
        tags: ['📈 مونيتور حي', '🫁 جهاز التنفس', '🧪 مختبر ABG'],
        colors: [const Color(0xFF0B1120), const Color(0xFF0F1E3D), const Color(0xFF163A5F)],
        accent: const Color(0xFF22D3EE),
        btnColors: [const Color(0xFF0284C7), const Color(0xFF06B6D4)],
        page: () => deferredPage(icu_lib.loadLibrary,
            () => icu_lib.LamhahIcuSimulationCenterPage()),
      ),
      (
        emoji: '🧬',
        label: 'بنك الحالات السريرية التفاعلي',
        enTitle: 'CLINICAL CASES SIMULATOR',
        subtitle: 'حالات سريرية متدرّجة في الطوارئ والقلب وECG والمختبرات مع تحليل فوري لقراراتك ونسبة دقة التشخيص.',
        badge: '50+ حالة سريرية',
        tags: ['💓 القلب وECG', '🔬 المختبرات', '🎯 دقة التشخيص'],
        colors: [const Color(0xFF0B1120), const Color(0xFF1E1B4B), const Color(0xFF312E81)],
        accent: const Color(0xFFA78BFA),
        btnColors: [const Color(0xFF4F46E5), const Color(0xFF7C3AED)],
        page: () => deferredPage(cc_sim_lib.loadLibrary,
            () => cc_sim_lib.ClinicalCasesSimulatorPage()),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        // Modern Luxury Hero Banner
        Container(
          margin: const EdgeInsets.only(bottom: 18),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0B1120), Color(0xFF131C33), Color(0xFF1E1B4B)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFF06B6D4).withValues(alpha: 0.65),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0B1120).withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF10B981), Color(0xFF06B6D4)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF06B6D4).withValues(alpha: 0.45),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Text('🩺', style: TextStyle(fontSize: 24)),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'مركز المحاكاة السريرية الذكي',
                          style: TextStyle(
                            color: Color(0xFF22D3EE),
                            fontWeight: FontWeight.w900,
                            fontSize: 16.5,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'اختر بيئة التدريب السريري المتقدمة وابدأ الممارسة الواقعية',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _simHeroStat('🏥', '4 بيئات', 'محاكاة متقدمة'),
                  const SizedBox(width: 8),
                  _simHeroStat('📋', '140+', 'سيناريو سريري'),
                  const SizedBox(width: 8),
                  _simHeroStat('⚡', 'فوري', 'تقييم وتحليل'),
                ],
              ),
            ],
          ),
        ),

        // 4 Ultra-Luxury Simulation Cards
        ...sims.map((s) {
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: s.colors,
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: s.accent.withValues(alpha: 0.55),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: s.colors.first.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: s.accent.withValues(alpha: 0.65),
                            width: 1.3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: s.accent.withValues(alpha: 0.25),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: Text(s.emoji, style: const TextStyle(fontSize: 30)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: s.accent.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: s.accent.withValues(alpha: 0.55),
                                ),
                              ),
                              child: Text(
                                s.badge,
                                style: TextStyle(
                                  color: s.accent,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              s.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 16.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.enTitle,
                              style: TextStyle(
                                color: s.accent.withValues(alpha: 0.85),
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.86),
                      fontSize: 12.8,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: s.tags
                        .map(
                          (tag) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: s.btnColors,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: s.accent.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          final alt = _altAccess ?? await AltSystemService.checkAccess();
                          if (!mounted) return;
                          _altAccess = alt;
                          if (alt.status == 'active_sub' &&
                              !alt.includesSimulations) {
                            _showVipUpgradeDialog('المحاكيات السريرية');
                            return;
                          }
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => s.page()),
                          );
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 13),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.play_circle_filled_rounded,
                                  color: Colors.white, size: 22),
                              SizedBox(width: 8),
                              Text(
                                'دخول المحاكاة الآن',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _simHeroStat(String emoji, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF06B6D4).withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          children: [
            Text('$emoji $value',
                style: const TextStyle(
                  color: Color(0xFF22D3EE),
                  fontWeight: FontWeight.w900,
                  fontSize: 12.5,
                )),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الدورات والمحاكاة السريرية'),
          bottom: TabBar(
            controller: _tabCtrl,
            indicatorColor: const Color(0xFF22D3EE),
            indicatorWeight: 3,
            labelColor: const Color(0xFF22D3EE),
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
            tabs: const [
              Tab(text: 'الدورات العادية'),
              Tab(text: 'الدورات التفاعلية'),
              Tab(text: 'المحاكاة السريرية'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            const CoursesCatalogPage(embeddedInHub: true),
            _buildInteractiveTab(),
            _buildSimulationsTab(),
          ],
        ),
      ),
    );
  }
}
