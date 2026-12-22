import 'package:flutter/material.dart';
import '../../core/app_core.dart';
import '../clinical_cases/clinical_cases_simulator_page.dart';
import '../emergency_center/emergency_center_page.dart';
import '../icu_simulation/icu_simulation_center_page.dart';
import '../interactive_courses/anesthesia_pharmacology_mastery_page.dart';
import '../interactive_courses/cpr_mastery_page.dart';
import '../interactive_courses/ecg_mastery_page.dart';
import '../interactive_courses/interactive_courses_admin_page.dart';
import '../subscriptions/feature_subscriptions_page.dart';
import '../virtual_hospital/lamhah_virtual_hospital_page.dart';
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
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> interactiveCourses = [];
  Map<String, String> _enrollStatus = {};
  String? selectedInteractiveCatId;
  int selectedSimIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadInteractive();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInteractive() async {
    try {
      final acc = await FeatureAccessService.load();
      final cats = await supabase
          .from('categories')
          .select('id, name, slug')
          .order('name', ascending: true);
      final ic = await supabase
          .from('interactive_courses')
          .select('*, categories(name)')
          .eq('is_published', true)
          .order('created_at', ascending: true);

      final enrollMap = <String, String>{};
      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        final enr = await supabase
            .from('interactive_course_enrollments')
            .select('course_id, status')
            .eq('user_id', uid);
        for (final e in (enr as List)) {
          enrollMap[e['course_id'].toString()] =
              (e['status'] ?? '').toString();
        }
      }

      if (!mounted) return;
      setState(() {
        _access = acc;
        categories = List<Map<String, dynamic>>.from(cats as List);
        interactiveCourses = List<Map<String, dynamic>>.from(ic as List);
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
    final title = (ic['title'] ?? '').toString();
    final subtitle = (ic['subtitle'] ?? '').toString();
    final priceText = _priceLabel(ic);
    final modulesCount = (ic['modules_json'] as List?)?.length ?? 0;
    final casesCount = (ic['cases_json'] as List?)?.length ?? 0;
    final examCount = (ic['exam_json'] as List?)?.length ?? 0;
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
              colors: [Color(0xFF07162B), Color(0xFF0F2A43), Color(0xFF173B5E)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: const Color(0xFFD4AF37),
              width: 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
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
                      color: const Color(0xFFD4AF37).withValues(alpha: 0.6),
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
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: const Color(0xFFD4AF37).withValues(alpha: 0.65),
                        ),
                      ),
                      child: Text(
                        catName,
                        style: const TextStyle(
                          color: Color(0xFFF5D76E),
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
                        color: const Color(0xFFD4AF37),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        priceText,
                        style: const TextStyle(
                          color: Color(0xFF07162B),
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    height: 1.35,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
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
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFD4AF37).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.workspace_premium_rounded,
                            color: Color(0xFFF5D76E),
                            size: 19,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'خطوات الاشتراك وفتح الدورة',
                            style: TextStyle(
                              color: Color(0xFFF5D76E),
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
                ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => InteractiveCourseCheckoutPage(
                          course: ic,
                          initialStatus: status,
                        ),
                      ),
                    );
                    _loadInteractive();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isPending
                        ? const Color(0xFFFEF3C7)
                        : const Color(0xFFD4AF37),
                    foregroundColor: const Color(0xFF07162B),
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
                        : 'المتابعة للاشتراك وإثبات الدفع ($priceText)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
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

  Widget _buildInteractiveTab() {
    if (loadingInteractive) {
      return const Center(
        child: CircularProgressIndicator(color: LamhahColors.navy),
      );
    }
    final filtered = selectedInteractiveCatId == null
        ? interactiveCourses
        : interactiveCourses
            .where(
              (c) => c['category_id']?.toString() == selectedInteractiveCatId,
            )
            .toList();

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          decoration: BoxDecoration(
            color: LamhahColors.scaffoldBg,
            border: Border(
              bottom: BorderSide(
                color: LamhahColors.navy.withValues(alpha: 0.08),
              ),
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _specialtyPill(
                  label: 'الكل (${interactiveCourses.length})',
                  selected: selectedInteractiveCatId == null,
                  onTap: () => setState(() => selectedInteractiveCatId = null),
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
                    onTap: () => setState(() => selectedInteractiveCatId = cid),
                  );
                }),
              ],
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'لا توجد دورات تفاعلية في هذا القسم حالياً',
                    style: TextStyle(color: Colors.black54, fontSize: 14),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 26),
                  itemCount: filtered.length,
                  itemBuilder: (_, idx) {
                    final ic = filtered[idx];
                    final cid = (ic['id'] ?? '').toString();
                    final title = (ic['title'] ?? '').toString();
                    final subtitle = (ic['subtitle'] ?? '').toString();
                    final catName =
                        ((ic['categories'] as Map?)?['name'] ?? 'تخصص طبي')
                            .toString();
                    final status = _enrollStatus[cid] ?? '';
                    final priceUsd =
                        num.tryParse('${ic['price_usd'] ?? 0}') ?? 0;
                    final coursePaid = ic['is_paid'] == true && priceUsd > 0;
                    final approved = status == 'approved';
                    final pending = status == 'pending';
                    final locked = coursePaid &&
                        !_access.isAdmin &&
                        !_access.hasActiveDrugSub &&
                        !approved;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF07162B),
                            Color(0xFF0F2A43),
                            Color(0xFF173B5E),
                          ],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFFD4AF37).withValues(alpha: 0.8),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: LamhahColors.navy.withValues(alpha: 0.24),
                            blurRadius: 16,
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD4AF37)
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: const Color(0xFFD4AF37)
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                  child: Text(
                                    catName,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFF5D76E),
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
                                            ? Colors.white
                                                .withValues(alpha: 0.14)
                                            : const Color(0xFF10B981)
                                                .withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: pending
                                          ? const Color(0xFFF59E0B)
                                          : locked
                                              ? const Color(0xFFD4AF37)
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
                                              ? const Color(0xFFF5D76E)
                                              : const Color(0xFF6EE7B7),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFFD4AF37)
                                          .withValues(alpha: 0.65),
                                    ),
                                  ),
                                  child: Icon(
                                    locked
                                        ? Icons.workspace_premium_rounded
                                        : Icons.auto_awesome_rounded,
                                    color: const Color(0xFFF5D76E),
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15.5,
                                          color: Colors.white,
                                          height: 1.35,
                                        ),
                                      ),
                                      if (subtitle.isNotEmpty) ...[
                                        const SizedBox(height: 5),
                                        Text(
                                          subtitle,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.2,
                                            color: Colors.white
                                                .withValues(alpha: 0.82),
                                            height: 1.45,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              onPressed: () {
                                if (locked || pending) {
                                  _openPaidCourseLuxurySheet(
                                    ic,
                                    catName,
                                    status,
                                  );
                                  return;
                                }
                                final builtIn =
                                    (ic['built_in_key'] ?? '').toString();
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => builtIn == 'ecg_mastery'
                                        ? const EcgMasteryInteractivePage()
                                        : builtIn ==
                                                'anesthesia_pharmacology_mastery'
                                            ? AnesthesiaPharmacologyMasteryPage(
                                                course: ic,
                                              )
                                            : builtIn == 'cpr_mastery'
                                                ? CprMasteryInteractivePage(
                                                    course: ic,
                                                  )
                                                : DynamicInteractiveCoursePage(
                                                    course: ic,
                                                  ),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: pending
                                    ? const Color(0xFFFEF3C7)
                                    : locked
                                        ? Colors.white
                                        : const Color(0xFFD4AF37),
                                foregroundColor: const Color(0xFF07162B),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              icon: Icon(
                                pending
                                    ? Icons.hourglass_top_rounded
                                    : locked
                                        ? Icons.lock_open_rounded
                                        : Icons.play_circle_filled_rounded,
                                size: 20,
                              ),
                              label: Text(
                                pending
                                    ? 'طلبك قيد المراجعة — بانتظار موافقة الإدارة'
                                    : locked
                                        ? 'تفاصيل الدورة والاشتراك (${_priceLabel(ic)})'
                                        : 'ابدأ الدورة التفاعلية الآن',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13.5,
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
    );
  }

  Widget _buildSimulationsTab() {
    final sims = [
      (
        label: 'المستشفى الافتراضي',
        badge: '12 قسماً',
        icon: Icons.local_hospital_rounded,
        page: const LamhahVirtualHospitalPage(),
      ),
      (
        label: 'مركز الطوارئ',
        badge: '14 حالة',
        icon: Icons.emergency_rounded,
        page: const LamhahEmergencyCenterPage(),
      ),
      (
        label: 'العناية المركزة ICU',
        badge: 'مونيتور حي',
        icon: Icons.monitor_heart_rounded,
        page: const LamhahIcuSimulationCenterPage(),
      ),
      (
        label: 'بنك الحالات',
        badge: '50 حالة',
        icon: Icons.biotech_rounded,
        page: const ClinicalCasesSimulatorPage(),
      ),
    ];

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF050F21), Color(0xFF0B2142), Color(0xFF133362)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            border: const Border(
              bottom: BorderSide(color: Color(0xFFD4AF37), width: 1.6),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4AF37).withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.65),
                      ),
                    ),
                    child: const Icon(
                      Icons.hub_rounded,
                      color: Color(0xFFF5D76E),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'مركز المحاكاة السريرية الملكي — اختر بيئة التدريب',
                      style: TextStyle(
                        color: Color(0xFFF5D76E),
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(sims.length, (i) {
                    final s = sims[i];
                    final isSel = selectedSimIndex == i;
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => setState(() => selectedSimIndex = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            gradient: isSel
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFFE7C77A),
                                      Color(0xFFD4AF37),
                                    ],
                                  )
                                : null,
                            color: isSel
                                ? null
                                : Colors.white.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSel
                                  ? const Color(0xFFFFF3C4)
                                  : const Color(0xFFD4AF37)
                                      .withValues(alpha: 0.35),
                              width: isSel ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                s.icon,
                                size: 17,
                                color: isSel
                                    ? const Color(0xFF07162B)
                                    : const Color(0xFFF5D76E),
                              ),
                              const SizedBox(width: 7),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    s.label,
                                    style: TextStyle(
                                      color: isSel
                                          ? const Color(0xFF07162B)
                                          : Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    s.badge,
                                    style: TextStyle(
                                      color: isSel
                                          ? const Color(0xFF07162B)
                                              .withValues(alpha: 0.78)
                                          : const Color(0xFFF5D76E),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: sims[selectedSimIndex].page,
        ),
      ],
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
            indicatorColor: const Color(0xFFD4AF37),
            indicatorWeight: 3,
            labelColor: const Color(0xFFF5D76E),
            unselectedLabelColor: Colors.white,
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
