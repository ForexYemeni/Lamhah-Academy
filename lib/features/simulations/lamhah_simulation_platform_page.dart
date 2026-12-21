import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_core.dart';
import '../clinical_cases/clinical_cases_simulator_page.dart';
import '../icu_simulation/icu_simulation_center_page.dart';
import '../icu_simulation/icu_tools_widgets.dart';

const Color _kNavy = Color(0xFF123B70);
const Color _kBlue = Color(0xFF2475B9);
const Color _kGold = Color(0xFFE7C77A);

class _SimCatalogItem {
  final String id;
  final String titleAr;
  final String titleEn;
  final String specialty;
  final String description;
  final int scenariosCount;
  final String difficulty;
  final String coverAsset;
  final bool isPaid;
  final double priceUsd;
  final String durationLabel;
  final bool isActive;
  final WidgetBuilder pageBuilder;

  const _SimCatalogItem({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.specialty,
    required this.description,
    required this.scenariosCount,
    required this.difficulty,
    required this.coverAsset,
    required this.isPaid,
    required this.priceUsd,
    required this.durationLabel,
    required this.isActive,
    required this.pageBuilder,
  });
}

// Only REAL, implemented simulators are listed (no fake/placeholder simulators)
List<_SimCatalogItem> _buildRealSimulators({
  required bool clinicalCasesPaid,
  required double clinicalCasesPriceUsd,
  required bool clinicalCasesEnabled,
}) {
  return [
    _SimCatalogItem(
      id: 'icu_simulation',
      titleAr: 'محاكي العناية المركزة ICU',
      titleEn: 'LAMHAH ICU SIMULATION',
      specialty: 'محاكاة العناية المركزة',
      description:
          'غرفة عناية مركزة افتراضية بمريض حرج، جهاز مراقبة حي ECG، تقييم ABCDE، طلب فحوصات، و7 مراحل تفاعلية.',
      scenariosCount: 12,
      difficulty: 'متدرج (Basic → Mastery)',
      coverAsset: 'assets/images/course_covers/er_icu_algorithms.png',
      isPaid: true,
      priceUsd: 19,
      durationLabel: 'وصول شامل (2 مجاني للتجربة)',
      isActive: true,
      pageBuilder: (_) => const LamhahIcuSimulationCenterPage(),
    ),
    _SimCatalogItem(
      id: 'clinical_cases',
      titleAr: 'محاكي الحالات السريرية العالمي',
      titleEn: 'Clinical Cases Simulator',
      specialty: 'محاكاة التخصصات الطبية',
      description:
          '50 حالة سريرية فريدة عبر 10 تخصصات طبية مع جهاز مراقبة حي ECG+Pleth، تشخيص تفريقي، وأدوية بالجرعات.',
      scenariosCount: 50,
      difficulty: 'متوسط — متقدم',
      coverAsset: 'assets/images/course_covers/outpatient_mastery.png',
      isPaid: clinicalCasesPaid,
      priceUsd: clinicalCasesPriceUsd,
      durationLabel: clinicalCasesPaid ? 'اشتراك مفتوح (تخصص مجاني للتجربة)' : 'مجاني بالكامل',
      isActive: clinicalCasesEnabled,
      pageBuilder: (_) => const ClinicalCasesSimulatorPage(),
    ),
    _SimCatalogItem(
      id: 'ventilator_sim',
      titleAr: 'محاكي جهاز التنفس الصناعي',
      titleEn: 'VENTILATOR SIMULATOR',
      specialty: 'محاكاة العناية المركزة',
      description:
          'تعديل أوضاع VC / PC / SIMV / PS وPEEP وFiO2 وVt مع منحنيات الضغط والحجم والتدفق وتنبيهات ARDS وCOPD.',
      scenariosCount: 3,
      difficulty: 'متوسط — متقدم',
      coverAsset: 'assets/images/course_covers/radiology_mastery.png',
      isPaid: false,
      priceUsd: 0,
      durationLabel: 'مجاني بالكامل',
      isActive: true,
      pageBuilder: (_) => _StandaloneToolScaffold(
        title: 'VENTILATOR SIMULATOR — محاكي التنفس الصناعي',
        child: const VentilatorSimulatorView(),
      ),
    ),
    _SimCatalogItem(
      id: 'abg_lab',
      titleAr: 'محاكي ومختبر غازات الدم ABG',
      titleEn: 'ABG INTERACTIVE LAB',
      specialty: 'محاكاة المختبرات',
      description:
          'تفسير تفاعلي لغازات الدم (pH, PaCO2, HCO3, PaO2, Lactate) مع تصحيح فوري وشرح علمي مفصل.',
      scenariosCount: 5,
      difficulty: 'أساسي — متوسط',
      coverAsset: 'assets/images/course_covers/clinical_lab_mastery.png',
      isPaid: false,
      priceUsd: 0,
      durationLabel: 'مجاني بالكامل',
      isActive: true,
      pageBuilder: (_) => _StandaloneToolScaffold(
        title: 'ABG INTERACTIVE LAB — مختبر غازات الدم',
        child: const AbgInteractiveLabView(),
      ),
    ),
    _SimCatalogItem(
      id: 'iv_drugs_sim',
      titleAr: 'محاكي الأدوية الوريدية وحاسبة التسريب',
      titleEn: 'IV Drugs & Infusion Calculator',
      specialty: 'محاكاة الأدوية',
      description:
          'دليل الفئات الدوائية الـ 7 في العناية المركزة والطوارئ مع حاسبة معدل التسريب الوريدي (mL/hr) بخطوات الحساب.',
      scenariosCount: 7,
      difficulty: 'أساسي — متقدم',
      coverAsset: 'assets/images/course_covers/clinical_pharmacy_mastery.png',
      isPaid: false,
      priceUsd: 0,
      durationLabel: 'مجاني بالكامل',
      isActive: true,
      pageBuilder: (_) => _StandaloneToolScaffold(
        title: 'IV Drugs & Infusion Calculator — أدوية العناية',
        child: const IcuIvDrugsAndCalculatorView(),
      ),
    ),
  ];
}

class _StandaloneToolScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  const _StandaloneToolScaffold({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _kNavy,
          foregroundColor: Colors.white,
          title: Text(title,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900)),
        ),
        body: child,
      ),
    );
  }
}

// ============================================================================
// STUDENT UNIFIED HUB: LAMHAH MEDICAL SIMULATIONS
// ============================================================================
class LamhahMedicalSimulationsPage extends StatefulWidget {
  const LamhahMedicalSimulationsPage({super.key});

  @override
  State<LamhahMedicalSimulationsPage> createState() =>
      _LamhahMedicalSimulationsPageState();
}

class _LamhahMedicalSimulationsPageState
    extends State<LamhahMedicalSimulationsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  String _search = '';
  String _specialtyFilter = 'الكل';
  String _priceFilter = 'الكل'; // الكل / مجاني / مدفوع

  bool _loading = true;
  bool _isAdmin = false;
  bool _clinicalCasesPaid = false;
  double _clinicalCasesPriceUsd = 15;
  bool _clinicalCasesEnabled = true;
  bool _hasClinicalCasesSub = false;
  bool _hasFeatureSub = false;
  int _icuCompleted = 0;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('lamhah_icu_scores_v1');
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _icuCompleted = decoded.length;
      }

      final ctrl = await supabase
          .from('academy_feature_controls')
          .select(
              'clinical_cases_enabled, clinical_cases_paid, clinical_cases_price_usd')
          .eq('id', 'global')
          .maybeSingle();
      if (ctrl != null) {
        _clinicalCasesEnabled = ctrl['clinical_cases_enabled'] != false;
        _clinicalCasesPaid = ctrl['clinical_cases_paid'] == true;
        _clinicalCasesPriceUsd =
            (ctrl['clinical_cases_price_usd'] as num?)?.toDouble() ?? 15.0;
      }

      final user = supabase.auth.currentUser;
      if (user != null) {
        final prof = await supabase
            .from('profiles')
            .select('role')
            .eq('id', user.id)
            .maybeSingle();
        final role = (prof?['role'] ?? '').toString();
        _isAdmin = role == 'admin' || role == 'super_admin';

        final cc = await supabase
            .from('clinical_cases_subscriptions')
            .select('id')
            .eq('user_id', user.id)
            .eq('status', 'approved')
            .limit(1);
        _hasClinicalCasesSub = (cc as List).isNotEmpty;

        final fs = await supabase
            .from('user_feature_subscriptions')
            .select('id')
            .eq('user_id', user.id)
            .eq('status', 'active')
            .limit(1);
        _hasFeatureSub = (fs as List).isNotEmpty;
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  bool _isSubscribed(_SimCatalogItem item) {
    if (_isAdmin) return true;
    if (!item.isPaid) return true;
    if (item.id == 'clinical_cases') return _hasClinicalCasesSub;
    if (item.id == 'icu_simulation') return _hasFeatureSub;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final all = _buildRealSimulators(
      clinicalCasesPaid: _clinicalCasesPaid,
      clinicalCasesPriceUsd: _clinicalCasesPriceUsd,
      clinicalCasesEnabled: _clinicalCasesEnabled,
    );
    final specialties = ['الكل', ...all.map((e) => e.specialty).toSet()];

    final filtered = all.where((item) {
      if (_specialtyFilter != 'الكل' && item.specialty != _specialtyFilter) {
        return false;
      }
      if (_priceFilter == 'مجاني' && item.isPaid) return false;
      if (_priceFilter == 'مدفوع' && !item.isPaid) return false;
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        if (!item.titleAr.toLowerCase().contains(q) &&
            !item.titleEn.toLowerCase().contains(q) &&
            !item.specialty.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _kNavy,
          foregroundColor: Colors.white,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('LAMHAH MEDICAL SIMULATIONS',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: _kGold)),
              Text('منظومة المحاكاة الطبية التفاعلية الموحدة',
                  style: TextStyle(fontSize: 11, color: Colors.white70)),
            ],
          ),
          actions: [
            if (_isAdmin)
              IconButton(
                tooltip: 'LAMHAH SIMULATION MANAGEMENT',
                icon: const Icon(Icons.admin_panel_settings_rounded,
                    color: _kGold),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const LamhahSimulationManagementPage(),
                  ),
                ),
              ),
          ],
          bottom: TabBar(
            controller: _tabCtrl,
            indicatorColor: _kGold,
            labelColor: _kGold,
            unselectedLabelColor: Colors.white70,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            tabs: const [
              Tab(text: 'جميع المحاكيات'),
              Tab(text: 'محاكياتي وتقدمي'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabCtrl,
                children: [
                  _buildCatalogTab(filtered, specialties),
                  _buildMyProgressTab(all),
                ],
              ),
      ),
    );
  }

  Widget _buildCatalogTab(
      List<_SimCatalogItem> items, List<String> specialties) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Search
        TextField(
          onChanged: (v) => setState(() => _search = v),
          decoration: InputDecoration(
            hintText: 'ابحث باسم المحاكاة أو التخصص...',
            prefixIcon: const Icon(Icons.search_rounded, color: _kNavy),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Specialty chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: specialties.map((sp) {
              final sel = _specialtyFilter == sp;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: InkWell(
                  onTap: () => setState(() => _specialtyFilter = sp),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: sel ? _kNavy : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: sel ? _kGold : const Color(0xFFCBD5E1)),
                    ),
                    child: Text(sp,
                        style: TextStyle(
                            color: sel ? _kGold : _kNavy,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5)),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        // Price filter
        Row(
          children: ['الكل', 'مجاني', 'مدفوع'].map((p) {
            final sel = _priceFilter == p;
            return Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ChoiceChip(
                label: Text(p,
                    style: TextStyle(
                        color: sel ? Colors.white : _kNavy,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5)),
                selected: sel,
                selectedColor: _kBlue,
                backgroundColor: Colors.white,
                onSelected: (_) => setState(() => _priceFilter = p),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        ...items.map(_buildSimCard),
      ],
    );
  }

  Widget _buildSimCard(_SimCatalogItem item) {
    final subscribed = _isSubscribed(item);
    final btnLabel = !item.isActive
        ? 'غير متاحة حالياً'
        : !item.isPaid
            ? 'ابدأ الآن'
            : subscribed
                ? 'ابدأ المحاكاة'
                : 'اشترك الآن / تجربة مجانية';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kNavy.withValues(alpha: 0.14), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: _kNavy.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cover header
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
            child: Stack(
              children: [
                Image.asset(
                  item.coverAsset,
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 120,
                    color: _kNavy,
                    child: const Center(
                        child: Icon(Icons.monitor_heart_rounded,
                            color: _kGold, size: 42)),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _kNavy.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _kGold),
                    ),
                    child: Text(item.specialty,
                        style: const TextStyle(
                            color: _kGold,
                            fontWeight: FontWeight.w800,
                            fontSize: 10.5)),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: item.isPaid
                          ? const Color(0xFFD97706)
                          : const Color(0xFF059669),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      item.isPaid ? '\$${item.priceUsd.toStringAsFixed(0)}' : 'مجاني',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.titleAr,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _kNavy,
                        fontSize: 15)),
                Text(item.titleEn,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _kBlue,
                        fontSize: 11.5)),
                const SizedBox(height: 6),
                Text(item.description,
                    style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF475569),
                        height: 1.45)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _metaChip(Icons.list_alt_rounded,
                        '${item.scenariosCount} سيناريو/حالة'),
                    _metaChip(Icons.speed_rounded, item.difficulty),
                    _metaChip(Icons.schedule_rounded, item.durationLabel),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: !item.isActive
                          ? Colors.grey
                          : subscribed
                              ? _kNavy
                              : _kBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    onPressed: item.isActive
                        ? () => Navigator.of(context).push(
                              MaterialPageRoute(builder: item.pageBuilder),
                            )
                        : null,
                    icon: Icon(subscribed
                        ? Icons.play_arrow_rounded
                        : Icons.workspace_premium_rounded),
                    label: Text(btnLabel,
                        style: const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metaChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: _kNavy),
          const SizedBox(width: 4),
          Text(text,
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w700, color: _kNavy)),
        ],
      ),
    );
  }

  Widget _buildMyProgressTab(List<_SimCatalogItem> all) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kNavy.withValues(alpha: 0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('تقدمي المستقل في كل محاكاة',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _kNavy,
                      fontSize: 15)),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                    backgroundColor: _kNavy,
                    child: Icon(Icons.monitor_heart_rounded, color: _kGold)),
                title: const Text('محاكي العناية المركزة ICU',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('السيناريوهات المكتملة: $_icuCompleted / 12'),
                trailing: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const LamhahIcuSimulationCenterPage()),
                  ),
                  child: const Text('استكمال'),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                    backgroundColor: Color(0xFF0F766E),
                    child:
                        Icon(Icons.medical_services_rounded, color: _kGold)),
                title: const Text('محاكي الحالات السريرية العالمي',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(_hasClinicalCasesSub || !_clinicalCasesPaid
                    ? 'الحالة: وصول مفتوح (50 حالة فريدة)'
                    : 'الحالة: وضع التجربة (تخصص مجاني)'),
                trailing: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const ClinicalCasesSimulatorPage()),
                  ),
                  child: const Text('دخول'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// ADMIN UNIFIED HUB: LAMHAH SIMULATION MANAGEMENT
// ============================================================================
class LamhahSimulationManagementPage extends StatefulWidget {
  const LamhahSimulationManagementPage({super.key});

  @override
  State<LamhahSimulationManagementPage> createState() =>
      _LamhahSimulationManagementPageState();
}

class _LamhahSimulationManagementPageState
    extends State<LamhahSimulationManagementPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool _loading = true;
  bool _clinicalCasesEnabled = true;
  bool _clinicalCasesPaid = false;
  double _clinicalCasesPriceUsd = 15;
  List<Map<String, dynamic>> _subs = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadAdminStats();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAdminStats() async {
    try {
      final ctrl = await supabase
          .from('academy_feature_controls')
          .select(
              'clinical_cases_enabled, clinical_cases_paid, clinical_cases_price_usd')
          .eq('id', 'global')
          .maybeSingle();
      if (ctrl != null) {
        _clinicalCasesEnabled = ctrl['clinical_cases_enabled'] != false;
        _clinicalCasesPaid = ctrl['clinical_cases_paid'] == true;
        _clinicalCasesPriceUsd =
            (ctrl['clinical_cases_price_usd'] as num?)?.toDouble() ?? 15.0;
      }

      final rows = await supabase
          .from('clinical_cases_subscriptions')
          .select('*')
          .order('created_at', ascending: false);
      _subs = List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final sims = _buildRealSimulators(
      clinicalCasesPaid: _clinicalCasesPaid,
      clinicalCasesPriceUsd: _clinicalCasesPriceUsd,
      clinicalCasesEnabled: _clinicalCasesEnabled,
    );
    final activeCount = sims.where((s) => s.isActive).length;
    final paidCount = sims.where((s) => s.isPaid).length;
    final approvedSubs = _subs.where((s) => s['status'] == 'approved').length;
    final pendingSubs = _subs.where((s) => s['status'] == 'pending').length;
    final totalRevenue = _subs
        .where((s) => s['status'] == 'approved')
        .fold<double>(
            0, (sum, r) => sum + ((r['amount_usd'] as num?)?.toDouble() ?? 0));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _kNavy,
          foregroundColor: Colors.white,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('LAMHAH SIMULATION MANAGEMENT',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w900, color: _kGold)),
              Text('الإدارة المركزية الموحدة لجميع المحاكيات الطبية',
                  style: TextStyle(fontSize: 11, color: Colors.white70)),
            ],
          ),
          bottom: TabBar(
            controller: _tabCtrl,
            indicatorColor: _kGold,
            labelColor: _kGold,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(text: 'الإحصائيات وإدارة المحاكيات'),
              Tab(text: 'المشتركون وطلبات الاشتراك'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabCtrl,
                children: [
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Real Stats Grid
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _statTile('إجمالي المحاكيات', '${sims.length}', _kNavy),
                          _statTile('النشطة', '$activeCount', const Color(0xFF059669)),
                          _statTile('المجانية', '${sims.length - paidCount}', _kBlue),
                          _statTile('المدفوعة', '$paidCount', const Color(0xFFD97706)),
                          _statTile('الاشتراكات النشطة', '$approvedSubs', const Color(0xFF059669)),
                          _statTile('طلبات معلقة', '$pendingSubs', const Color(0xFFDC2626)),
                          _statTile('الإيرادات', '\$${totalRevenue.toStringAsFixed(0)}', _kNavy),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text('قائمة المحاكيات المنفّذة وإجراءات الإدارة:',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: _kNavy,
                              fontSize: 14)),
                      const SizedBox(height: 10),
                      ...sims.map((s) => Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                            '${s.titleAr} (${s.scenariosCount} سيناريو)',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w900,
                                                color: _kNavy,
                                                fontSize: 13.5)),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: s.isPaid
                                              ? const Color(0xFFFEF3C7)
                                              : const Color(0xFFDCFCE7),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          s.isPaid
                                              ? 'مدفوع (\$${s.priceUsd.toStringAsFixed(0)})'
                                              : 'مجاني',
                                          style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: s.isPaid
                                                  ? const Color(0xFF92400E)
                                                  : const Color(0xFF166534)),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                      'التخصص: ${s.specialty} • الحالة: ${s.isActive ? "نشط" : "متوقف"}',
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF64748B))),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            Navigator.of(context).push(
                                          MaterialPageRoute(
                                              builder: s.pageBuilder),
                                        ),
                                        icon: const Icon(
                                            Icons.visibility_rounded,
                                            size: 16),
                                        label: const Text('معاينة',
                                            style: TextStyle(fontSize: 12)),
                                      ),
                                      if (s.id == 'clinical_cases')
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                              backgroundColor: _kNavy,
                                              foregroundColor: Colors.white),
                                          onPressed: () async {
                                            await Navigator.of(context).push(
                                              MaterialPageRoute(
                                                  builder: (_) =>
                                                      const AdminClinicalCasesControlPage()),
                                            );
                                            _loadAdminStats();
                                          },
                                          icon: const Icon(
                                              Icons.tune_rounded,
                                              size: 16),
                                          label: const Text(
                                              'إدارة السعر والاشتراكات',
                                              style: TextStyle(fontSize: 12)),
                                        ),
                                      if (s.id == 'icu_simulation')
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                              backgroundColor: _kBlue,
                                              foregroundColor: Colors.white),
                                          onPressed: () =>
                                              Navigator.of(context).push(
                                            MaterialPageRoute(
                                                builder: (_) =>
                                                    const AdminIcuSimulationManagementPage()),
                                          ),
                                          icon: const Icon(
                                              Icons.settings_rounded,
                                              size: 16),
                                          label: const Text('إدارة سيناريوهات ICU',
                                              style: TextStyle(fontSize: 12)),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          )),
                    ],
                  ),
                  // Subscribers Tab
                  _subs.isEmpty
                      ? const Center(
                          child: Text('لا توجد طلبات اشتراك حالياً.',
                              style: TextStyle(color: Color(0xFF64748B))))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _subs.length,
                          itemBuilder: (_, i) {
                            final r = _subs[i];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                title: Text(
                                    'UUID: ${r['user_id']} • \$${r['amount_usd'] ?? 0}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12)),
                                subtitle: Text(
                                    'الحالة: ${r['status']} • التاريخ: ${r['created_at']}',
                                    style: const TextStyle(fontSize: 11)),
                              ),
                            );
                          },
                        ),
                ],
              ),
      ),
    );
  }

  Widget _statTile(String label, String val, Color c) {
    return Container(
      width: 104,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(val,
              style: TextStyle(
                  color: c, fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10.5, color: Color(0xFF475569))),
        ],
      ),
    );
  }
}
