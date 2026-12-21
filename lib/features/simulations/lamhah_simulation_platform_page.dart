import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_core.dart';
import '../clinical_cases/clinical_cases_simulator_page.dart';
import '../icu_simulation/icu_simulation_center_page.dart';
import '../icu_simulation/icu_tools_widgets.dart';
import '../emergency_center/emergency_center_page.dart';
import '../virtual_hospital/lamhah_virtual_hospital_page.dart';

const Color _kNavy = Color(0xFF123B70);
const Color _kBlue = Color(0xFF2475B9);
const Color _kGold = Color(0xFFE7C77A);

class _SimMeta {
  final String id;
  final String titleAr;
  final String titleEn;
  final String specialty;
  final String description;
  final int scenariosCount;
  final String difficulty;
  final String coverAsset;
  final WidgetBuilder pageBuilder;

  const _SimMeta({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.specialty,
    required this.description,
    required this.scenariosCount,
    required this.difficulty,
    required this.coverAsset,
    required this.pageBuilder,
  });
}

final List<_SimMeta> _kRealSimsMeta = [
  _SimMeta(
    id: 'virtual_hospital',
    titleAr: 'مستشفى لمحة الافتراضي المتكامل',
    titleEn: 'LAMHAH VIRTUAL HOSPITAL',
    specialty: 'منظومة المستشفى الافتراضي',
    description:
        '12 قسماً طبياً مترابطاً (ER, ICU, CCU, PICU, NICU, OR, التخدير، المختبر، الأشعة، التنويم، الصيدلية، الأمراض المعدية) مع رحلة انتقال المريض بين الأقسام.',
    scenariosCount: 64,
    difficulty: 'مبتدئ → خبير',
    coverAsset: 'assets/images/course_covers/virtual_hospital.png',
    pageBuilder: (_) => const LamhahVirtualHospitalPage(),
  ),
  _SimMeta(
    id: 'emergency_center',
    titleAr: 'مركز لمحة المتقدم للإنعاش والطوارئ',
    titleEn: 'LAMHAH EMERGENCY CENTER',
    specialty: 'محاكاة الطوارئ والإنعاش',
    description:
        'غرفة طوارئ وإنعاش افتراضية بـ 14 حالة سريرية عبر 7 مجموعات، مراقبة حية مع ECG وGCS، مختبر افتراضي، أشعة EFAST/CT/CXR، ومساعد LAMHAH CLINICAL AI.',
    scenariosCount: 14,
    difficulty: 'مبتدئ → خبير',
    coverAsset: 'assets/images/course_covers/emergency_center.png',
    pageBuilder: (_) => const LamhahEmergencyCenterPage(),
  ),
  _SimMeta(
    id: 'icu_simulation',
    titleAr: 'محاكي العناية المركزة ICU',
    titleEn: 'LAMHAH ICU SIMULATION',
    specialty: 'محاكاة العناية المركزة',
    description:
        'غرفة عناية مركزة افتراضية بمريض حرج، جهاز مراقبة حي ECG، تقييم ABCDE، طلب فحوصات، و7 مراحل تفاعلية.',
    scenariosCount: 12,
    difficulty: 'متدرج (Basic → Mastery)',
    coverAsset: 'assets/images/course_covers/er_icu_algorithms.png',
    pageBuilder: (_) => const LamhahIcuSimulationCenterPage(),
  ),
  _SimMeta(
    id: 'clinical_cases',
    titleAr: 'محاكي الحالات السريرية العالمي',
    titleEn: 'Clinical Cases Simulator',
    specialty: 'محاكاة التخصصات الطبية',
    description:
        '50 حالة سريرية فريدة عبر 10 تخصصات طبية مع جهاز مراقبة حي ECG+Pleth، تشخيص تفريقي، وأدوية بالجرعات.',
    scenariosCount: 50,
    difficulty: 'متوسط — متقدم',
    coverAsset: 'assets/images/course_covers/outpatient_mastery.png',
    pageBuilder: (_) => const ClinicalCasesSimulatorPage(),
  ),
  _SimMeta(
    id: 'ventilator_sim',
    titleAr: 'محاكي جهاز التنفس الصناعي',
    titleEn: 'VENTILATOR SIMULATOR',
    specialty: 'محاكاة العناية المركزة',
    description:
        'تعديل أوضاع VC / PC / SIMV / PS وPEEP وFiO2 وVt مع منحنيات الضغط والحجم والتدفق وتنبيهات ARDS وCOPD.',
    scenariosCount: 3,
    difficulty: 'متوسط — متقدم',
    coverAsset: 'assets/images/course_covers/radiology_mastery.png',
    pageBuilder: (_) => const _StandaloneToolScaffold(
      title: 'VENTILATOR SIMULATOR — محاكي التنفس الصناعي',
      child: VentilatorSimulatorView(),
    ),
  ),
  _SimMeta(
    id: 'abg_lab',
    titleAr: 'محاكي ومختبر غازات الدم ABG',
    titleEn: 'ABG INTERACTIVE LAB',
    specialty: 'محاكاة المختبرات',
    description:
        'تفسير تفاعلي لغازات الدم (pH, PaCO2, HCO3, PaO2, Lactate) مع تصحيح فوري وشرح علمي مفصل.',
    scenariosCount: 5,
    difficulty: 'أساسي — متوسط',
    coverAsset: 'assets/images/course_covers/clinical_lab_mastery.png',
    pageBuilder: (_) => const _StandaloneToolScaffold(
      title: 'ABG INTERACTIVE LAB — مختبر غازات الدم',
      child: AbgInteractiveLabView(),
    ),
  ),
  _SimMeta(
    id: 'iv_drugs_sim',
    titleAr: 'محاكي الأدوية الوريدية وحاسبة التسريب',
    titleEn: 'IV Drugs & Infusion Calculator',
    specialty: 'محاكاة الأدوية',
    description:
        'دليل الفئات الدوائية الـ 7 في العناية المركزة والطوارئ مع حاسبة معدل التسريب الوريدي (mL/hr) بخطوات الحساب.',
    scenariosCount: 7,
    difficulty: 'أساسي — متقدم',
    coverAsset: 'assets/images/course_covers/clinical_pharmacy_mastery.png',
    pageBuilder: (_) => const _StandaloneToolScaffold(
      title: 'IV Drugs & Infusion Calculator — أدوية العناية',
      child: IcuIvDrugsAndCalculatorView(),
    ),
  ),
];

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
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900)),
        ),
        body: child,
      ),
    );
  }
}

double _effectivePrice(Map<String, dynamic> cfg) {
  final base = (cfg['price'] as num?)?.toDouble() ?? 0.0;
  final disc = (cfg['discount_price'] as num?)?.toDouble();
  if (disc != null && disc > 0 && disc < base) return disc;
  return base;
}

String _formatArabicDate(dynamic iso) {
  if (iso == null) return '—';
  final dt = DateTime.tryParse(iso.toString())?.toLocal();
  if (dt == null) return iso.toString();
  final y = dt.year;
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  final h = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '$y/$m/$d — $h:$min';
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
  String _priceFilter = 'الكل';

  bool _loading = true;
  bool _isAdmin = false;
  Map<String, Map<String, dynamic>> _configs = {};
  Map<String, Map<String, dynamic>> _mySubsBySim = {}; // simId -> latest sub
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

      final cfgRows =
          await supabase.from('medical_simulation_configs').select('*');
      _configs = {
        for (final r in (cfgRows as List))
          r['id'].toString(): Map<String, dynamic>.from(r as Map),
      };

      final user = supabase.auth.currentUser;
      if (user != null) {
        final prof = await supabase
            .from('profiles')
            .select('role')
            .eq('id', user.id)
            .maybeSingle();
        final role = (prof?['role'] ?? '').toString();
        _isAdmin = role == 'admin' || role == 'super_admin';

        final subRows = await supabase
            .from('medical_simulation_subscriptions')
            .select('*')
            .eq('user_id', user.id)
            .order('created_at', ascending: false);
        _mySubsBySim = {};
        for (final r in (subRows as List)) {
          final m = Map<String, dynamic>.from(r as Map);
          final sid = m['simulation_id'].toString();
          _mySubsBySim.putIfAbsent(sid, () => m);
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  bool _isSubActive(Map<String, dynamic>? sub) {
    if (sub == null) return false;
    if (sub['status'] != 'APPROVED') return false;
    final exp = sub['expires_at'] != null
        ? DateTime.tryParse(sub['expires_at'].toString())
        : null;
    if (exp != null && exp.isBefore(DateTime.now())) return false;
    return true;
  }

  bool _isSubExpired(Map<String, dynamic>? sub) {
    if (sub == null || sub['status'] != 'APPROVED') return false;
    final exp = sub['expires_at'] != null
        ? DateTime.tryParse(sub['expires_at'].toString())
        : null;
    return exp != null && exp.isBefore(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final specialties = [
      'الكل',
      ..._kRealSimsMeta.map((e) => e.specialty).toSet()
    ];

    final filtered = _kRealSimsMeta.where((item) {
      final cfg = _configs[item.id] ?? {};
      final isPaid = cfg['is_paid'] == true;
      if (_specialtyFilter != 'الكل' && item.specialty != _specialtyFilter) {
        return false;
      }
      if (_priceFilter == 'مجاني' && isPaid) return false;
      if (_priceFilter == 'مدفوع' && !isPaid) return false;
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
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const LamhahSimulationManagementPage(),
                    ),
                  );
                  _loadData();
                },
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
                  _buildMyProgressTab(),
                ],
              ),
      ),
    );
  }

  Widget _buildCatalogTab(List<_SimMeta> items, List<String> specialties) {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
      ),
    );
  }

  Widget _buildSimCard(_SimMeta item) {
    final cfg = _configs[item.id] ??
        {'is_active': true, 'is_paid': false, 'price': 0, 'currency': 'USD', 'duration_days': 365};
    final isActive = cfg['is_active'] != false;
    final isPaid = cfg['is_paid'] == true;
    final price = _effectivePrice(cfg);
    final currency = (cfg['currency'] ?? 'USD').toString();
    final durationDays = (cfg['duration_days'] as num?)?.toInt() ?? 365;
    final mySub = _mySubsBySim[item.id];
    final hasAccess = _isAdmin || !isPaid || _isSubActive(mySub);
    final isPending = mySub?['status'] == 'PENDING_REVIEW';
    final isExpired = _isSubExpired(mySub);

    String btnLabel;
    if (!isActive) {
      btnLabel = 'غير متاحة حالياً';
    } else if (!isPaid) {
      btnLabel = 'ابدأ الآن';
    } else if (hasAccess) {
      btnLabel = 'ابدأ المحاكاة';
    } else if (isPending) {
      btnLabel = 'طلبك قيد المراجعة (PENDING_REVIEW)';
    } else if (isExpired) {
      btnLabel = 'تجديد الاشتراك ($price $currency)';
    } else {
      btnLabel = 'اشترك الآن ($price $currency)';
    }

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
                      color: isPaid
                          ? const Color(0xFFD97706)
                          : const Color(0xFF059669),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isPaid ? '$price $currency' : 'مجاني',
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
                    _metaChip(Icons.schedule_rounded,
                        isPaid ? 'المدة: $durationDays يوم' : 'مجاني بالكامل'),
                  ],
                ),
                if (mySub?['status'] == 'REJECTED') ...[
                  const SizedBox(height: 8),
                  Text(
                    '⚠️ تم رفض طلبك السابق: ${mySub?['rejection_reason'] ?? 'يرجى إعادة رفع الإيصال'}',
                    style: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: !isActive
                              ? Colors.grey
                              : hasAccess
                                  ? _kNavy
                                  : isPending
                                      ? const Color(0xFFD97706)
                                      : _kBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        onPressed: !isActive || isPending
                            ? null
                            : () async {
                                if (hasAccess) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: item.pageBuilder),
                                  );
                                } else {
                                  final ok = await Navigator.of(context).push<bool>(
                                    MaterialPageRoute(
                                      builder: (_) => SimulationCheckoutPage(
                                        simulationId: item.id,
                                        simulationTitle: item.titleAr,
                                        amount: price,
                                        currency: currency,
                                        durationDays: durationDays,
                                      ),
                                    ),
                                  );
                                  if (ok == true) _loadData();
                                }
                              },
                        icon: Icon(hasAccess
                            ? Icons.play_arrow_rounded
                            : Icons.workspace_premium_rounded),
                        label: Text(btnLabel,
                            style: const TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                    if (!hasAccess &&
                        isActive &&
                        (item.id == 'icu_simulation' ||
                            item.id == 'clinical_cases')) ...[
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: item.pageBuilder),
                        ),
                        child: const Text('تجربة مجانية',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ],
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

  Widget _buildMyProgressTab() {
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
              const Text('تقدمي واشتراكاتي المستقلة في المحاكيات',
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
              ..._mySubsBySim.entries.map((e) {
                final sub = e.value;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('اشتراك: ${e.key}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13)),
                  subtitle: Text(
                    'الحالة: ${sub['status']} • المبلغ: ${sub['amount']} ${sub['currency']}',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// STUDENT CHECKOUT PAGE (Connected to Academy payment_methods + Receipt Upload)
// ============================================================================
class SimulationCheckoutPage extends StatefulWidget {
  final String simulationId;
  final String simulationTitle;
  final double amount;
  final String currency;
  final int durationDays;

  const SimulationCheckoutPage({
    super.key,
    required this.simulationId,
    required this.simulationTitle,
    required this.amount,
    required this.currency,
    required this.durationDays,
  });

  @override
  State<SimulationCheckoutPage> createState() => _SimulationCheckoutPageState();
}

class _SimulationCheckoutPageState extends State<SimulationCheckoutPage> {
  bool _loadingMethods = true;
  bool _submitting = false;
  List<Map<String, dynamic>> _methods = [];
  Map<String, dynamic>? _selectedMethod;
  Uint8List? _receiptBytes;
  String? _receiptExt;

  @override
  void initState() {
    super.initState();
    _loadPaymentMethods();
  }

  Future<void> _loadPaymentMethods() async {
    try {
      final rows = await supabase
          .from('payment_methods')
          .select('id, name, account_details, instructions, is_active')
          .eq('is_active', true);
      _methods = List<Map<String, dynamic>>.from(rows as List);
      if (_methods.isNotEmpty) _selectedMethod = _methods.first;
    } catch (_) {}
    if (mounted) setState(() => _loadingMethods = false);
  }

  Future<void> _pickReceipt() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;
      final file = res.files.first;
      final bytes = file.bytes;
      if (bytes == null) return;
      if (bytes.length > 6 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('⚠️ حجم الصورة يتجاوز 6 ميجابايت.')),
          );
        }
        return;
      }
      final ext = (file.extension ?? 'jpg').toLowerCase();
      setState(() {
        _receiptBytes = bytes;
        _receiptExt = (ext == 'png' || ext == 'webp') ? ext : 'jpg';
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر اختيار الصورة: $e')),
        );
      }
    }
  }

  Future<void> _submitOrder() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تسجيل الدخول أولاً.')),
      );
      return;
    }
    if (_selectedMethod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا توجد طريقة دفع مفعلة حالياً.')),
      );
      return;
    }
    if (_receiptBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى رفع صورة إيصال الدفع أولاً.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final path =
          'simulation_receipts/${user.id}/${widget.simulationId}_${DateTime.now().millisecondsSinceEpoch}.${_receiptExt ?? 'jpg'}';
      await supabase.storage.from('receipts').uploadBinary(
            path,
            _receiptBytes!,
            fileOptions: const FileOptions(upsert: true),
          );

      await supabase.from('medical_simulation_subscriptions').insert({
        'user_id': user.id,
        'simulation_id': widget.simulationId,
        'payment_method_id': _selectedMethod!['id'],
        'payment_method_name': _selectedMethod!['name'],
        'amount': widget.amount,
        'currency': widget.currency,
        'receipt_path': path,
        'status': 'PENDING_REVIEW',
      });

      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('✅ تم إرسال الطلب بنجاح'),
            content: const Text(
              'تم إرسال طلب اشتراكك وإيصال الدفع بنجاح. طلبك الآن قيد المراجعة من الإدارة، وسيصلك إشعار فور اتخاذ القرار.',
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _kNavy, foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(context),
                child: const Text('حسناً'),
              ),
            ],
          ),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إرسال الطلب: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _kNavy,
          foregroundColor: Colors.white,
          title: const Text('الاشتراك وتأكيد الدفع',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900)),
        ),
        body: _loadingMethods
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Summary Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_kNavy, _kBlue],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _kGold, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.simulationTitle,
                            style: const TextStyle(
                                color: _kGold,
                                fontWeight: FontWeight.w900,
                                fontSize: 16)),
                        const SizedBox(height: 8),
                        Text(
                          'السعر النهائي: ${widget.amount} ${widget.currency} • مدة الاشتراك: ${widget.durationDays} يوم',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('طرق الدفع المعتمدة من الإدارة:',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _kNavy,
                          fontSize: 14)),
                  const SizedBox(height: 8),
                  if (_methods.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFDC2626)),
                      ),
                      child: const Text(
                        '⚠️ لا توجد طريقة دفع مفعلة حالياً من الإدارة. يرجى التواصل مع الدعم الفني.',
                        style: TextStyle(
                            color: Color(0xFF991B1B),
                            fontWeight: FontWeight.w700),
                      ),
                    )
                  else
                    ..._methods.map((m) {
                      final sel = _selectedMethod?['id'] == m['id'];
                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                              color: sel ? _kBlue : const Color(0xFFE2E8F0),
                              width: sel ? 2 : 1),
                        ),
                        child: RadioListTile<String>(
                          value: m['id'].toString(),
                          groupValue: _selectedMethod?['id']?.toString(),
                          onChanged: (_) => setState(() => _selectedMethod = m),
                          title: Text((m['name'] ?? '').toString(),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900, color: _kNavy)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if ((m['account_details'] ?? '').toString().isNotEmpty)
                                Text('رقم الحساب/المحفظة: ${m['account_details']}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: _kBlue)),
                              if ((m['instructions'] ?? '').toString().isNotEmpty)
                                Text('الاسم/التعليمات: ${m['instructions']}'),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                  const Text('رفع إيصال الدفع:',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _kNavy,
                          fontSize: 14)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _pickReceipt,
                      icon: const Icon(Icons.upload_file_rounded),
                      label: const Text('اختيار صورة الإيصال من الهاتف / الكاميرا'),
                    ),
                  ),
                  if (_receiptBytes != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(_receiptBytes!,
                          height: 200, width: double.infinity, fit: BoxFit.cover),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kNavy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _submitting || _methods.isEmpty
                          ? null
                          : _submitOrder,
                      icon: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.send_rounded),
                      label: const Text('إرسال طلب الاشتراك وإيصال الدفع',
                          style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              ),
      ),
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
  Map<String, Map<String, dynamic>> _configs = {};
  List<Map<String, dynamic>> _subs = [];
  Map<String, String> _userNames = {};

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadAdminData();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAdminData() async {
    try {
      final cfgRows =
          await supabase.from('medical_simulation_configs').select('*');
      _configs = {
        for (final r in (cfgRows as List))
          r['id'].toString(): Map<String, dynamic>.from(r as Map),
      };

      final subRows = await supabase
          .from('medical_simulation_subscriptions')
          .select('*')
          .order('created_at', ascending: false);
      _subs = List<Map<String, dynamic>>.from(subRows as List);

      final uids = _subs.map((e) => e['user_id'].toString()).toSet().toList();
      if (uids.isNotEmpty) {
        final profs = await supabase
            .from('profiles')
            .select('id, full_name')
            .inFilter('id', uids);
        _userNames = {
          for (final p in (profs as List))
            p['id'].toString(): (p['full_name'] ?? 'طالب').toString(),
        };
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _editPriceDialog(_SimMeta meta) async {
    final cfg = _configs[meta.id] ??
        {
          'id': meta.id,
          'title_ar': meta.titleAr,
          'is_active': true,
          'is_paid': false,
          'price': 0,
          'discount_price': null,
          'currency': 'USD',
          'duration_days': 365,
        };
    bool isActive = cfg['is_active'] != false;
    bool isPaid = cfg['is_paid'] == true;
    String currency = (cfg['currency'] ?? 'USD').toString();
    final priceCtrl = TextEditingController(text: '${cfg['price'] ?? 0}');
    final discCtrl = TextEditingController(
        text: cfg['discount_price'] != null ? '${cfg['discount_price']}' : '');
    final durCtrl =
        TextEditingController(text: '${cfg['duration_days'] ?? 365}');

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setD) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text('إدارة السعر والاشتراك: ${meta.titleAr}',
                style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: _kNavy)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    title: const Text('تفعيل المحاكاة للطلاب'),
                    value: isActive,
                    onChanged: (v) => setD(() => isActive = v),
                  ),
                  SwitchListTile(
                    title: const Text('محاكاة مدفوعة (Paid)'),
                    value: isPaid,
                    onChanged: (v) => setD(() => isPaid = v),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: currency,
                    decoration: const InputDecoration(
                        labelText: 'العملة', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'USD', child: Text('USD (\$)')),
                      DropdownMenuItem(value: 'YER', child: Text('ريال يمني (YER)')),
                      DropdownMenuItem(value: 'SAR', child: Text('ريال سعودي (SAR)')),
                    ],
                    onChanged: (v) => setD(() => currency = v ?? 'USD'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: priceCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'السعر الأساسي',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: discCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'السعر المخفض (اختياري)',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: durCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'مدة الاشتراك (بالأيام)',
                        border: OutlineInputBorder()),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('إلغاء')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _kNavy, foregroundColor: Colors.white),
                onPressed: () async {
                  await supabase.from('medical_simulation_configs').upsert({
                    'id': meta.id,
                    'title_ar': meta.titleAr,
                    'is_active': isActive,
                    'is_paid': isPaid,
                    'price': double.tryParse(priceCtrl.text.trim()) ?? 0,
                    'discount_price': discCtrl.text.trim().isEmpty
                        ? null
                        : double.tryParse(discCtrl.text.trim()),
                    'currency': currency,
                    'duration_days': int.tryParse(durCtrl.text.trim()) ?? 365,
                    'updated_at': DateTime.now().toUtc().toIso8601String(),
                  });
                  if (ctx.mounted) Navigator.pop(ctx, true);
                },
                child: const Text('حفظ التغييرات'),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == true) {
      await _loadAdminData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ تم حفظ السعر والإعدادات بنجاح.')),
        );
      }
    }
  }

  Future<void> _viewReceipt(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final url =
          await supabase.storage.from('receipts').createSignedUrl(path, 3600);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => Dialog(
          child: InteractiveViewer(
            child: Image.network(url, fit: BoxFit.contain),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر عرض الإيصال: $e')),
        );
      }
    }
  }

  Future<void> _approveSub(Map<String, dynamic> sub) async {
    final adminId = supabase.auth.currentUser?.id;
    final cfg = _configs[sub['simulation_id'].toString()];
    final days = (cfg?['duration_days'] as num?)?.toInt() ?? 365;
    final now = DateTime.now().toUtc();
    final expires = now.add(Duration(days: days));

    await supabase.from('medical_simulation_subscriptions').update({
      'status': 'APPROVED',
      'approved_by': adminId,
      'starts_at': now.toIso8601String(),
      'expires_at': expires.toIso8601String(),
      'updated_at': now.toIso8601String(),
    }).eq('id', sub['id']);

    await _loadAdminData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('✅ تمت الموافقة وتفعيل الاشتراك وإرسال إشعار للطالب.')),
      );
    }
  }

  Future<void> _rejectSub(Map<String, dynamic> sub) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('رفض طلب الاشتراك'),
          content: TextField(
            controller: reasonCtrl,
            decoration: const InputDecoration(
              labelText: 'سبب الرفض (سيصل للطالب في الإشعار)',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('تأكيد الرفض'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await supabase.from('medical_simulation_subscriptions').update({
      'status': 'REJECTED',
      'rejection_reason': reasonCtrl.text.trim().isEmpty
          ? 'يرجى التحقق من وضوح الإيصال وإعادة الإرسال'
          : reasonCtrl.text.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', sub['id']);
    await _loadAdminData();
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount =
        _subs.where((s) => s['status'] == 'PENDING_REVIEW').length;
    final approvedCount = _subs.where((s) => s['status'] == 'APPROVED').length;
    final rejectedCount = _subs.where((s) => s['status'] == 'REJECTED').length;
    final collectedRevenue = _subs
        .where((s) => s['status'] == 'APPROVED')
        .fold<double>(
            0, (sum, r) => sum + ((r['amount'] as num?)?.toDouble() ?? 0));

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
              Text('الإدارة المركزية للأسعار والطلبات والإيرادات',
                  style: TextStyle(fontSize: 11, color: Colors.white70)),
            ],
          ),
          bottom: TabBar(
            controller: _tabCtrl,
            indicatorColor: _kGold,
            labelColor: _kGold,
            unselectedLabelColor: Colors.white70,
            tabs: [
              const Tab(text: 'المحاكيات والأسعار'),
              Tab(text: 'طلبات الاشتراك ($pendingCount)'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabCtrl,
                children: [
                  RefreshIndicator(
                    onRefresh: _loadAdminData,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _statTile('طلبات معلقة', '$pendingCount',
                                const Color(0xFFD97706)),
                            _statTile('اشتراكات مقبولة', '$approvedCount',
                                const Color(0xFF059669)),
                            _statTile('طلبات مرفوضة', '$rejectedCount',
                                const Color(0xFFDC2626)),
                            _statTile('الإيرادات المحصلة',
                                collectedRevenue.toStringAsFixed(0), _kNavy),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ..._kRealSimsMeta.map((m) {
                          final cfg = _configs[m.id] ?? {};
                          final isPaid = cfg['is_paid'] == true;
                          final isActive = cfg['is_active'] != false;
                          final price = _effectivePrice(cfg);
                          final currency = (cfg['currency'] ?? 'USD').toString();
                          return Card(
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
                                        child: Text(m.titleAr,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w900,
                                                color: _kNavy,
                                                fontSize: 13.5)),
                                      ),
                                      Text(
                                        isPaid ? '$price $currency' : 'مجاني',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            color: isPaid
                                                ? const Color(0xFFD97706)
                                                : const Color(0xFF059669)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'التخصص: ${m.specialty} • الحالة: ${isActive ? "نشط" : "متوقف"}',
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFF64748B)),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                            backgroundColor: _kNavy,
                                            foregroundColor: Colors.white),
                                        onPressed: () => _editPriceDialog(m),
                                        icon: const Icon(Icons.tune_rounded,
                                            size: 16),
                                        label: const Text(
                                            'إدارة السعر والاشتراك',
                                            style: TextStyle(fontSize: 12)),
                                      ),
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                            backgroundColor: _kBlue,
                                            foregroundColor: Colors.white),
                                        onPressed: () =>
                                            Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) {
                                              if (m.id == 'virtual_hospital') {
                                                return const AdminVirtualHospitalControlPage();
                                              }
                                              if (m.id == 'emergency_center') {
                                                return const AdminEmergencyScenariosControlPage();
                                              }
                                              if (m.id == 'icu_simulation') {
                                                return const AdminIcuSimulationManagementPage();
                                              }
                                              if (m.id == 'clinical_cases') {
                                                return const AdminClinicalCasesControlPage();
                                              }
                                              return _AdminGenericScenariosControlPage(
                                                simulationId: m.id,
                                                simulationTitle: m.titleAr,
                                              );
                                            },
                                          ),
                                        ),
                                        icon: const Icon(
                                            Icons.checklist_rounded,
                                            size: 16),
                                        label: const Text(
                                            'إدارة السيناريوهات (مجاني/مدفوع)',
                                            style: TextStyle(fontSize: 12)),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            Navigator.of(context).push(
                                          MaterialPageRoute(
                                              builder: m.pageBuilder),
                                        ),
                                        icon: const Icon(
                                            Icons.visibility_rounded,
                                            size: 16),
                                        label: const Text('معاينة',
                                            style: TextStyle(fontSize: 12)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  // Subscriptions Review Tab
                  RefreshIndicator(
                    onRefresh: _loadAdminData,
                    child: _subs.isEmpty
                        ? const Center(
                            child: Text('لا توجد طلبات اشتراك حالياً.',
                                style: TextStyle(color: Color(0xFF64748B))))
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _subs.length,
                            itemBuilder: (_, i) {
                              final r = _subs[i];
                              final uid = r['user_id'].toString();
                              final studentName = _userNames[uid] ?? 'طالب';
                              final simTitle = _configs[r['simulation_id']]
                                      ?['title_ar'] ??
                                  r['simulation_id'];
                              final status = (r['status'] ?? '').toString();
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(studentName,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w900,
                                                    color: _kNavy,
                                                    fontSize: 14)),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: status == 'APPROVED'
                                                  ? const Color(0xFFDCFCE7)
                                                  : status == 'REJECTED'
                                                      ? const Color(0xFFFEE2E2)
                                                      : const Color(0xFFFEF3C7),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(status,
                                                style: const TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight:
                                                        FontWeight.w900)),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                          'المحاكاة: $simTitle • المبلغ: ${r['amount']} ${r['currency']}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12.5)),
                                      Text(
                                          'طريقة الدفع: ${r['payment_method_name'] ?? '—'} • التاريخ: ${_formatArabicDate(r['created_at'])}',
                                          style: const TextStyle(
                                              fontSize: 11.5,
                                              color: Color(0xFF64748B))),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: () {
                                              Clipboard.setData(
                                                  ClipboardData(text: uid));
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(const SnackBar(
                                                      content:
                                                          Text('تم نسخ UUID')));
                                            },
                                            icon: const Icon(Icons.copy_rounded,
                                                size: 14),
                                            label: const Text('نسخ UUID',
                                                style: TextStyle(fontSize: 11)),
                                          ),
                                          if (r['receipt_path'] != null)
                                            OutlinedButton.icon(
                                              onPressed: () => _viewReceipt(
                                                  r['receipt_path'].toString()),
                                              icon: const Icon(
                                                  Icons.receipt_long_rounded,
                                                  size: 15),
                                              label: const Text('عرض الإيصال',
                                                  style:
                                                      TextStyle(fontSize: 11)),
                                            ),
                                          if (status == 'PENDING_REVIEW') ...[
                                            ElevatedButton.icon(
                                              style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      const Color(0xFF059669),
                                                  foregroundColor:
                                                      Colors.white),
                                              onPressed: () => _approveSub(r),
                                              icon: const Icon(
                                                  Icons.check_rounded,
                                                  size: 15),
                                              label: const Text(
                                                  'موافقة وتفعيل الاشتراك',
                                                  style:
                                                      TextStyle(fontSize: 11)),
                                            ),
                                            ElevatedButton.icon(
                                              style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      const Color(0xFFDC2626),
                                                  foregroundColor:
                                                      Colors.white),
                                              onPressed: () => _rejectSub(r),
                                              icon: const Icon(
                                                  Icons.close_rounded,
                                                  size: 15),
                                              label: const Text('رفض الطلب',
                                                  style:
                                                      TextStyle(fontSize: 11)),
                                            ),
                                          ],
                                        ],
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
      ),
    );
  }

  Widget _statTile(String label, String val, Color c) {
    return Container(
      width: 155,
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
              style: const TextStyle(fontSize: 11, color: Color(0xFF475569))),
        ],
      ),
    );
  }
}

class _AdminGenericScenariosControlPage extends StatefulWidget {
  final String simulationId;
  final String simulationTitle;
  const _AdminGenericScenariosControlPage({
    required this.simulationId,
    required this.simulationTitle,
  });

  @override
  State<_AdminGenericScenariosControlPage> createState() =>
      _AdminGenericScenariosControlPageState();
}

class _AdminGenericScenariosControlPageState
    extends State<_AdminGenericScenariosControlPage> {
  bool _loading = true;
  bool _saving = false;
  Set<String> _freeIds = {};

  List<Map<String, String>> get _items {
    if (widget.simulationId == 'ventilator_sim') {
      return const [
        {'id': 'vent_ards', 'title': 'ARDS (PBW 70 kg) — التهوية الوقائية للرئة'},
        {'id': 'vent_copd', 'title': 'COPD Exacerbation — تجنب Auto-PEEP'},
        {'id': 'vent_normal', 'title': 'Normal Lung (Post-Op) — الإعدادات القياسية'},
      ];
    }
    if (widget.simulationId == 'abg_lab') {
      return const [
        {'id': 'abg_1', 'title': 'حالة ABG #1: الحماض الكيتوني السكري (DKA)'},
        {'id': 'abg_2', 'title': 'حالة ABG #2: حماض تنفسي حاد على مزمن (COPD)'},
        {'id': 'abg_3', 'title': 'حالة ABG #3: قلاء استقلابي (تضيق البواب)'},
        {'id': 'abg_4', 'title': 'حالة ABG #4: حماض لاكتيكي (صدمة إنتانية)'},
        {'id': 'abg_5', 'title': 'حالة ABG #5: قلاء تنفسي حاد مع نقص أكسجة (PE)'},
      ];
    }
    return const [
      {'id': 'drug_vaso', 'title': 'Vasopressors (Norepinephrine)'},
      {'id': 'drug_ino', 'title': 'Inotropes (Dobutamine)'},
      {'id': 'drug_sed', 'title': 'Sedatives (Propofol)'},
      {'id': 'drug_analg', 'title': 'Analgesics (Fentanyl IV)'},
      {'id': 'drug_abx', 'title': 'Antibiotics (Meropenem / Tazocin)'},
      {'id': 'drug_anti', 'title': 'Anticoagulants (UFH)'},
      {'id': 'drug_elec', 'title': 'Electrolyte Replacement (KCl IV)'},
    ];
  }

  @override
  void initState() {
    super.initState();
    _freeIds = _items.map((e) => e['id']!).toSet();
    _load();
  }

  Future<void> _load() async {
    try {
      final cfg = await supabase
          .from('medical_simulation_configs')
          .select('free_scenario_ids')
          .eq('id', widget.simulationId)
          .maybeSingle();
      if (cfg != null && cfg['free_scenario_ids'] is List) {
        _freeIds =
            (cfg['free_scenario_ids'] as List).map((e) => e.toString()).toSet();
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await supabase.from('medical_simulation_configs').update({
        'free_scenario_ids': _freeIds.toList(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', widget.simulationId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('✅ تم حفظ إعدادات المجاني والمدفوع بنجاح!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر الحفظ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _kNavy,
          foregroundColor: Colors.white,
          title: Text('إدارة سيناريوهات: ${widget.simulationTitle}',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900)),
          actions: [
            TextButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_rounded, color: _kGold, size: 18),
              label: const Text('حفظ',
                  style: TextStyle(color: _kGold, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() =>
                              _freeIds = _items.map((e) => e['id']!).toSet()),
                          child: const Text('جعل الكل مجاني',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _freeIds = {}),
                          child: const Text('جعل الكل مدفوع',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ..._items.map((it) {
                    final id = it['id']!;
                    final isFree = _freeIds.contains(id);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: SwitchListTile(
                        activeColor: const Color(0xFF059669),
                        title: Text(it['title']!,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 13)),
                        subtitle: Text(
                          isFree ? '🟢 مجاني للجميع' : '🔒 مدفوع للمشتركين',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        value: isFree,
                        onChanged: (v) {
                          setState(() {
                            if (v) {
                              _freeIds.add(id);
                            } else {
                              _freeIds.remove(id);
                            }
                          });
                        },
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kNavy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _saving ? null : _save,
                      icon: const Icon(Icons.save_rounded),
                      label: const Text('حفظ التغييرات في قاعدة البيانات',
                          style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
