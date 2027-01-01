import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_core.dart';
import '../emergency_center/emergency_center_page.dart';
import '../icu_simulation/icu_simulation_center_page.dart';
import '../simulations/lamhah_simulation_platform_page.dart';
import 'virtual_patient_engine.dart';
import 'hospital_triage_mindmaps_page.dart';

const Color _kHospNavy = Color(0xFF0B1120);
const Color _kHospBlue = Color(0xFF0F766E);
const Color _kHospGold = Color(0xFF22D3EE);

// ============================================================================
// MAIN PAGE: LAMHAH VIRTUAL HOSPITAL
// ============================================================================
class LamhahVirtualHospitalPage extends StatefulWidget {
  const LamhahVirtualHospitalPage({super.key});

  @override
  State<LamhahVirtualHospitalPage> createState() =>
      _LamhahVirtualHospitalPageState();
}

class _LamhahVirtualHospitalPageState extends State<LamhahVirtualHospitalPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  Map<String, int> _journeyScores = {};
  String _lastDept = 'قسم الطوارئ والإنعاش (ER)';
  bool _isAdmin = false;
  bool _hasHospitalSub = false;
  bool _simIsPaid = true;
  Set<String> _freeDeptIds = {'dept_er', 'dept_lab', 'dept_ward'};
  Map<String, Map<String, dynamic>> _deptConfigs = {};
  Set<String> _approvedDeptSubs = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('lamhah_vh_scores_v1');
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _journeyScores = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
      }
      _lastDept = prefs.getString('lamhah_vh_last_dept') ?? _lastDept;

      final allIds = ['virtual_hospital', ...kHospitalDepartments.map((d) => d.id)];
      final cfgs = await supabase
          .from('medical_simulation_configs')
          .select('id, is_paid, price, currency, duration_days, free_scenario_ids')
          .inFilter('id', allIds);
      for (final row in (cfgs as List)) {
        final id = row['id'].toString();
        _deptConfigs[id] = Map<String, dynamic>.from(row);
        if (id == 'virtual_hospital') {
          _simIsPaid = row['is_paid'] == true;
          if (row['free_scenario_ids'] is List) {
            _freeDeptIds = (row['free_scenario_ids'] as List)
                .map((e) => e.toString())
                .toSet();
          }
        }
      }

      final user = supabase.auth.currentUser;
      if (user != null) {
        final prof = await supabase
            .from('profiles')
            .select('role')
            .eq('id', user.id)
            .maybeSingle();
        final role = (prof?['role'] ?? '').toString().toLowerCase();
        _isAdmin = role == 'admin' || role == 'super_admin' || role == 'owner';
        if (_isAdmin || !_simIsPaid) {
          _hasHospitalSub = true;
        } else {
          final subs = await supabase
              .from('medical_simulation_subscriptions')
              .select('simulation_id, status, expires_at')
              .eq('user_id', user.id)
              .inFilter('simulation_id', allIds)
              .eq('status', 'APPROVED');
          for (final s in (subs as List)) {
            final exp = s['expires_at'] != null
                ? DateTime.tryParse(s['expires_at'].toString())
                : null;
            if (exp == null || exp.isAfter(DateTime.now())) {
              final sid = s['simulation_id'].toString();
              _approvedDeptSubs.add(sid);
              if (sid == 'virtual_hospital') _hasHospitalSub = true;
            }
          }
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveJourneyResult(String journeyId, int score) async {
    final prev = _journeyScores[journeyId] ?? 0;
    if (score >= prev) _journeyScores[journeyId] = score;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lamhah_vh_scores_v1', jsonEncode(_journeyScores));
    if (mounted) setState(() {});
  }

  Future<void> _setLastDept(String name) async {
    _lastDept = name;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lamhah_vh_last_dept', name);
  }

  bool _isDeptFree(HospitalDepartmentMeta d) {
    final c = _deptConfigs[d.id];
    if (c != null) return c['is_paid'] != true;
    return !_simIsPaid || _freeDeptIds.contains(d.id);
  }

  double _deptPrice(HospitalDepartmentMeta d) {
    final c = _deptConfigs[d.id];
    if (c != null && c['price'] != null) {
      return (c['price'] as num).toDouble();
    }
    return 10.0;
  }

  String _deptCurrency(HospitalDepartmentMeta d) =>
      (_deptConfigs[d.id]?['currency'] ?? 'USD').toString();

  int _deptDuration(HospitalDepartmentMeta d) =>
      ((_deptConfigs[d.id]?['duration_days'] ?? 30) as num).toInt();

  bool _isDeptUnlocked(HospitalDepartmentMeta d) =>
      _isDeptFree(d) ||
      _hasHospitalSub ||
      _approvedDeptSubs.contains(d.id) ||
      _isAdmin;

  Future<void> _openDepartment(HospitalDepartmentMeta d) async {
    _setLastDept('${d.nameAr} (${d.code})');

    if (!_isDeptUnlocked(d)) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SimulationCheckoutPage(
            simulationId: d.id,
            simulationTitle: 'قسم ${d.nameAr} (${d.code})',
            amount: _deptPrice(d),
            currency: _deptCurrency(d),
            durationDays: _deptDuration(d),
          ),
        ),
      );
      _load();
      return;
    }

    // Link directly to existing ER & ICU centers without duplication!
    if (d.linkedSimId == 'emergency_center') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const LamhahEmergencyCenterPage()),
      );
      return;
    }
    if (d.linkedSimId == 'icu_simulation') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const LamhahIcuSimulationCenterPage()),
      );
      return;
    }

    final j = kVirtualPatientJourneys.firstWhere(
      (x) => x.id == d.defaultJourneyId,
      orElse: () => kVirtualPatientJourneys.first,
    );
    _openJourney(j);
  }

  void _openJourney(VirtualPatientJourney j) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VirtualPatientJourneyRoomPage(
          journey: j,
          onCompleted: (score) => _saveJourneyResult(j.id, score),
        ),
      ),
    );
  }

  int get _completionPct =>
      ((_journeyScores.length / kVirtualPatientJourneys.length) * 100).round();

  String get _studentLevel {
    if (_journeyScores.length >= 4) return 'مقيم متقدم (تعليمي)';
    if (_journeyScores.length >= 2) return 'طبيب امتياز سريري';
    return 'متدرب سريري';
  }

  @override
  Widget build(BuildContext context) {
    final totalScenarios =
        kHospitalDepartments.fold<int>(0, (sum, d) => sum + d.scenariosCount);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _kHospNavy,
          foregroundColor: Colors.white,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('LAMHAH VIRTUAL HOSPITAL',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: _kHospGold)),
              Text('مستشفى لمحة التفاعلي — من المحاكاة إلى الخبرة السريرية',
                  style: TextStyle(fontSize: 10.5, color: Colors.white70)),
            ],
          ),
          actions: [
            if (_isAdmin)
              IconButton(
                tooltip: 'إدارة أقسام المستشفى',
                icon: const Icon(Icons.admin_panel_settings_rounded,
                    color: _kHospGold),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) =>
                            const AdminVirtualHospitalControlPage()),
                  );
                  _load();
                },
              ),
          ],
          bottom: TabBar(
            controller: _tabCtrl,
            indicatorColor: _kHospGold,
            labelColor: _kHospGold,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(text: 'خريطة الأقسام (12)'),
              Tab(text: 'رحلة المريض (Journey)'),
              Tab(text: 'سجل التدريب والشهادة'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabCtrl,
                children: [
                  // TAB 1: Reception + Interactive Hospital Map + 12 Departments
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Luxury Reception Banner
                      Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_kHospNavy, Color(0xFF0A2548), _kHospBlue],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _kHospGold, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(18)),
                              child: Image.asset(
                                'assets/images/course_covers/virtual_hospital.webp',
                                height: 130,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const SizedBox(height: 16),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _kHospGold.withValues(alpha: 0.2),
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(color: _kHospGold),
                                        ),
                                        child: Text(_studentLevel,
                                            style: const TextStyle(
                                                color: _kHospGold,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 11)),
                                      ),
                                      const Spacer(),
                                      Text(
                                        _hasHospitalSub
                                            ? '✅ الباقة الشاملة فعّالة'
                                            : '🏥 استقبال المستشفى',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      _stat('الأقسام', '12'),
                                      const SizedBox(width: 8),
                                      _stat('السيناريوهات', '$totalScenarios'),
                                      const SizedBox(width: 8),
                                      _stat('الإنجاز', '$_completionPct%'),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text('آخر قسم: $_lastDept',
                                      style: const TextStyle(
                                          color: Colors.white70, fontSize: 11)),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _kHospGold,
                                        foregroundColor: _kHospNavy,
                                      ),
                                      onPressed: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const HospitalTriageMindMapsPage(),
                                        ),
                                      ),
                                      icon: const Icon(Icons.account_tree_rounded),
                                      label: const Text(
                                        'خرائط الفرز واستقبال الحالات بين الأقسام (Mind-Maps)',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF59E0B)),
                        ),
                        child: const Text(kHospitalDisclaimer,
                            style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF78350F),
                                fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 14),
                      // Interactive Quick Map Chips
                      const Text('🗺️ خريطة المستشفى التفاعلية (اختر قسماً للدخول المباشر)',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: _kHospNavy,
                              fontSize: 13.5)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: kHospitalDepartments.map((d) {
                          return ActionChip(
                            avatar: Icon(d.icon, size: 15, color: d.accent),
                            label: Text('${d.code} • ${d.nameAr}',
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w800)),
                            backgroundColor: Colors.white,
                            onPressed: () => _openDepartment(d),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      // Detailed Department Cards
                      ...kHospitalDepartments.map((d) {
                        final unlocked = _isDeptUnlocked(d);
                        final isFree = _isDeptFree(d);
                        final price = _deptPrice(d);
                        final curr = _deptCurrency(d);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor:
                                          d.accent.withValues(alpha: 0.14),
                                      child: Icon(d.icon, color: d.accent),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('${d.nameAr} (${d.code})',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  color: _kHospNavy,
                                                  fontSize: 13.5)),
                                          Text(d.nameEn,
                                              style: const TextStyle(
                                                  fontSize: 10.5,
                                                  color: Color(0xFF64748B))),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: unlocked
                                            ? const Color(0xFFDCFCE7)
                                            : const Color(0xFFFEF3C7),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        isFree
                                            ? 'مجاني'
                                            : (unlocked
                                                ? '✅ مشترك'
                                                : '🔒 ${price.toStringAsFixed(0)} $curr'),
                                        style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            color: unlocked
                                                ? const Color(0xFF15803D)
                                                : const Color(0xFFB45309)),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(d.description,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF475569))),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Text(
                                        '📋 ${d.scenariosCount} سيناريو • ${d.difficulty}',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: _kHospBlue)),
                                    const Spacer(),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: unlocked
                                            ? _kHospNavy
                                            : const Color(0xFFD97706),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 6),
                                      ),
                                      onPressed: () => _openDepartment(d),
                                      child: Text(
                                          unlocked ? 'دخول القسم' : 'اشترك الآن',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800)),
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

                  // TAB 2: VIRTUAL PATIENT JOURNEY (Cross-department)
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text(
                        '🚑 VIRTUAL PATIENT JOURNEY — انتقال المريض بين الأقسام',
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: _kHospNavy,
                            fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'استقبل المريض في الطوارئ، اطلب المختبر والأشعة وECG، انقله إلى CCU أو ICU أو العمليات، ثم تابعه في التنويم حتى الخروج بملف طبي مترابط.',
                        style:
                            TextStyle(fontSize: 12, color: Color(0xFF475569)),
                      ),
                      const SizedBox(height: 12),
                      ...kVirtualPatientJourneys.map((j) {
                        final sc = _journeyScores[j.id];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),
                            title: Text(j.titleAr,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: _kHospNavy,
                                    fontSize: 13.5)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                    'المسار: ${j.pathwayDepartments.join(' ← ')} • ${j.difficulty}',
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        color: _kHospBlue,
                                        fontWeight: FontWeight.w800)),
                                if (sc != null)
                                  Text('✅ أعلى تقييم: $sc / 100',
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF059669),
                                          fontWeight: FontWeight.w800)),
                              ],
                            ),
                            trailing: const Icon(
                                Icons.play_circle_fill_rounded,
                                color: _kHospNavy,
                                size: 32),
                            onTap: () => _openJourney(j),
                          ),
                        );
                      }),
                    ],
                  ),

                  // TAB 3: Training Record & Educational Certificate
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _kHospGold, width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('🏆 سجل التدريب والإنجازات',
                                style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: _kHospNavy,
                                    fontSize: 15)),
                            const Divider(),
                            Text('• المستوى الحالي: $_studentLevel'),
                            Text(
                                '• رحلات المريض المكتملة: ${_journeyScores.length} / ${kVirtualPatientJourneys.length}'),
                            Text('• نسبة الإنجاز: $_completionPct%'),
                            Text('• آخر قسم تدربت فيه: $_lastDept'),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: _kHospNavy),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                      '🎓 شهادة إنجاز تدريبية (تعليمية)',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: _kHospNavy)),
                                  const SizedBox(height: 4),
                                  Text(
                                    _journeyScores.length >= 3
                                        ? 'مبارك! أكملت 3+ رحلات سريرية متكاملة في مستشفى لمحة التفاعلي.'
                                        : 'أكمل 3 رحلات مريض مترابطة على الأقل لفتح شهادة الإنجاز التدريبية.',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'ملاحظة: شهادة إنجاز تعليمية للتدريب بالمحاكاة فقط وليست ترخيصاً لممارسة المهنة.',
                                    style: TextStyle(
                                        fontSize: 10.5,
                                        color: Color(0xFF64748B)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _stat(String k, String v) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(v,
                style: const TextStyle(
                    color: _kHospGold,
                    fontWeight: FontWeight.w900,
                    fontSize: 15)),
            Text(k,
                style: const TextStyle(color: Colors.white70, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// VIRTUAL PATIENT JOURNEY ROOM (Cross-Department Linked Engine)
// ============================================================================
class VirtualPatientJourneyRoomPage extends StatefulWidget {
  final VirtualPatientJourney journey;
  final void Function(int score) onCompleted;

  const VirtualPatientJourneyRoomPage({
    super.key,
    required this.journey,
    required this.onCompleted,
  });

  @override
  State<VirtualPatientJourneyRoomPage> createState() =>
      _VirtualPatientJourneyRoomPageState();
}

class _VirtualPatientJourneyRoomPageState
    extends State<VirtualPatientJourneyRoomPage> with TickerProviderStateMixin {
  late final TabController _toolTabs;
  late final AnimationController _ecgAnim;
  late HospitalVitals _vitals;
  Timer? _timer;
  int _sec = 0;

  int _stageIdx = 0;
  final Map<int, JourneyDecision> _stagePicked = {};
  final Set<String> _orderedLabs = {};
  final Set<String> _orderedImaging = {};
  final List<String> _patientTimeline = [];
  bool _finished = false;
  int _score = 20;

  @override
  void initState() {
    super.initState();
    _toolTabs = TabController(length: 5, vsync: this);
    _vitals = widget.journey.initialVitals;
    _patientTimeline.add(
        'استقبال المريض (${widget.journey.patientName}) في ${widget.journey.stages.first.departmentTitleAr}');
    _ecgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_finished && mounted) setState(() => _sec++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ecgAnim.dispose();
    _toolTabs.dispose();
    super.dispose();
  }

  String get _timeText =>
      '${(_sec ~/ 60).toString().padLeft(2, '0')}:${(_sec % 60).toString().padLeft(2, '0')}';

  void _pickDecision(JourneyDecision d) {
    setState(() {
      _stagePicked[_stageIdx] = d;
      _vitals = d.nextVitals;
      _score = (_score + d.pointsDelta).clamp(0, 100);
      _patientTimeline.add(
          '[${widget.journey.stages[_stageIdx].departmentCode}] ${d.label} ← ${d.patientResponse}');
    });
  }

  void _transferNext() {
    if (_stageIdx + 1 < widget.journey.stages.length) {
      setState(() {
        _stageIdx++;
        _patientTimeline.add(
            '🚑 تم نقل المريض مع ملفه الكامل إلى: ${widget.journey.stages[_stageIdx].departmentTitleAr}');
      });
    } else {
      setState(() => _finished = true);
      widget.onCompleted(_score);
    }
  }

  void _openClinicalAi() {
    final j = widget.journey;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.psychology_rounded, color: _kHospBlue),
                  SizedBox(width: 8),
                  Text('LAMHAH CLINICAL AI — المساعد السريري',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _kHospNavy,
                          fontSize: 14)),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'تحليل تعليمي لرحلة المريض (${j.titleAr}):\n'
                '• التشخيص المستهدف: ${j.finalDiagnosis}\n'
                '• الملخص العلمي: ${j.scientificSummary}\n'
                '• المراجع: ${j.references.join(' • ')}',
                style: const TextStyle(fontSize: 12.5, height: 1.6),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _kHospNavy,
                      foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إغلاق'),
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
    final j = widget.journey;
    final currentStage = j.stages[_stageIdx];
    final picked = _stagePicked[_stageIdx];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _kHospNavy,
          foregroundColor: Colors.white,
          title: Text('${currentStage.departmentCode} • ${j.patientName}',
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900)),
          actions: [
            Center(
              child: Text(_timeText,
                  style: const TextStyle(
                      color: _kHospGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 12)),
            ),
            IconButton(
              tooltip: 'LAMHAH CLINICAL AI',
              icon: const Icon(Icons.psychology_rounded, color: _kHospGold),
              onPressed: _openClinicalAi,
            ),
          ],
        ),
        body: Column(
          children: [
            // Cross-Department Patient Journey Bar
            Container(
              color: const Color(0xFF0A2548),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  const Text('مسار المريض: ',
                      style: TextStyle(
                          color: _kHospGold,
                          fontWeight: FontWeight.w900,
                          fontSize: 11)),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(j.stages.length, (i) {
                          final active = i == _stageIdx;
                          final done = i < _stageIdx;
                          return Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: active
                                  ? _kHospGold
                                  : (done
                                      ? const Color(0xFF059669)
                                      : Colors.white12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${i + 1}. ${j.stages[i].departmentCode}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: active ? _kHospNavy : Colors.white,
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Live Patient Monitor
            Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF040D1A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _vitals.isCritical
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF22C55E),
                  width: 1.6,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('MONITOR • ${_vitals.rhythm}',
                            style: const TextStyle(
                                color: _kHospGold,
                                fontWeight: FontWeight.w900,
                                fontSize: 11)),
                      ),
                      Text('GCS ${_vitals.gcs}/15 • Score $_score%',
                          style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w800,
                              fontSize: 11)),
                    ],
                  ),
                  SizedBox(
                    height: 30,
                    width: double.infinity,
                    child: AnimatedBuilder(
                      animation: _ecgAnim,
                      builder: (_, __) => CustomPaint(
                        painter: _HospEcgPainter(
                            phase: _ecgAnim.value,
                            critical: _vitals.isCritical),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      _m('HR', '${_vitals.hr}', const Color(0xFF22C55E)),
                      _m('BP', _vitals.bpText, const Color(0xFFF59E0B)),
                      _m('SpO2', '${_vitals.spo2}%', const Color(0xFF38BDF8)),
                      _m('RR', '${_vitals.rr}', Colors.white),
                      _m('Temp', '${_vitals.temp}°', Colors.white70),
                    ],
                  ),
                ],
              ),
            ),
            // Tools Tabs
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _toolTabs,
                isScrollable: true,
                labelColor: _kHospNavy,
                unselectedLabelColor: const Color(0xFF475569),
                indicatorColor: _kHospBlue,
                labelStyle:
                    const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5),
                unselectedLabelStyle:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5),
                tabs: const [
                  Tab(text: 'القرارات والنقل'),
                  Tab(text: 'ملف المريض'),
                  Tab(text: 'المختبر'),
                  Tab(text: 'الأشعة & ECG'),
                  Tab(text: 'الصيدلية'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _toolTabs,
                children: [
                  // 1. Decisions & Department Transfer
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Text(currentStage.departmentTitleAr,
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: _kHospNavy,
                              fontSize: 14)),
                      const SizedBox(height: 6),
                      Text(currentStage.stagePrompt,
                          style: const TextStyle(fontSize: 12.5)),
                      const SizedBox(height: 10),
                      ...currentStage.decisions.map((d) {
                        final sel = picked?.id == d.id;
                        Color bg = Colors.white;
                        Color border = const Color(0xFFCBD5E1);
                        if (picked != null) {
                          if (d.isCorrect) {
                            bg = const Color(0xFFECFDF5);
                            border = const Color(0xFF059669);
                          } else if (sel) {
                            bg = const Color(0xFFFEF2F2);
                            border = const Color(0xFFDC2626);
                          }
                        }
                        return InkWell(
                          onTap: picked == null ? () => _pickDecision(d) : null,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: border, width: 1.5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(d.label,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5)),
                                if (picked != null && (sel || d.isCorrect)) ...[
                                  const SizedBox(height: 6),
                                  Text('${d.rationale}\nالاستجابة: ${d.patientResponse}',
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF334155))),
                                ],
                              ],
                            ),
                          ),
                        );
                      }),
                      if (picked != null && !_finished) ...[
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: _kHospNavy,
                              foregroundColor: Colors.white),
                          onPressed: _transferNext,
                          icon: const Icon(Icons.transfer_within_a_station_rounded),
                          label: Text(
                            currentStage.transferButtonLabel ??
                                'إنهاء الحالة وإصدار تقرير التقييم (100 نقطة)',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                      if (_finished) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _kHospGold, width: 1.5),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  'التقييم النهائي: $_score / 100 (الوقت: $_timeText)',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: _kHospNavy,
                                      fontSize: 15)),
                              const Divider(),
                              Text('التشخيص: ${j.finalDiagnosis}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 4),
                              Text(j.scientificSummary,
                                  style: const TextStyle(fontSize: 12.5)),
                              const SizedBox(height: 6),
                              Text('📚 المراجع: ${j.references.join(' • ')}',
                                  style: const TextStyle(
                                      fontSize: 11, color: Color(0xFF64748B))),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  // 2. Linked Patient Record & Timeline
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${j.patientName} (${j.ageGender})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: _kHospNavy)),
                              Text('الشكوى: ${j.chiefComplaint}'),
                              Text('التاريخ: ${j.history}'),
                              Text('الفحص: ${j.physicalExam}'),
                              Text('الحساسية: ${j.allergies}',
                                  style: const TextStyle(
                                      color: Color(0xFFDC2626),
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text('سجل المريض المترابط بين الأقسام:',
                          style: TextStyle(
                              fontWeight: FontWeight.w900, color: _kHospNavy)),
                      ..._patientTimeline.map((e) => ListTile(
                            dense: true,
                            leading: const Icon(Icons.check_circle_outline,
                                size: 18, color: _kHospBlue),
                            title: Text(e, style: const TextStyle(fontSize: 12)),
                          )),
                    ],
                  ),
                  // 3. Central Lab
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: j.labs.map((l) {
                          final ord = _orderedLabs.contains(l.name);
                          return FilterChip(
                            label: Text('${l.category}: ${l.name}',
                                style: const TextStyle(fontSize: 11.5)),
                            selected: ord,
                            onSelected: (_) =>
                                setState(() => _orderedLabs.add(l.name)),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      ...j.labs
                          .where((l) => _orderedLabs.contains(l.name))
                          .map((l) => Card(
                                child: ListTile(
                                  title: Text('${l.name}: ${l.value}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13)),
                                  subtitle: Text(
                                      'المرجع: ${l.referenceRange}\n${l.interpretation}',
                                      style: const TextStyle(fontSize: 12)),
                                  trailing: Text(
                                      l.isAbnormal ? '⚠️' : '✅',
                                      style: const TextStyle(fontSize: 16)),
                                ),
                              )),
                    ],
                  ),
                  // 4. Radiology & ECG
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('ECG: ${j.ecgSummary}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: _kHospNavy)),
                              Text(j.ecgDetails,
                                  style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: j.imaging.map((img) {
                          final ord = _orderedImaging.contains(img.title);
                          return FilterChip(
                            label: Text('${img.modality}: ${img.title}',
                                style: const TextStyle(fontSize: 11.5)),
                            selected: ord,
                            onSelected: (_) => setState(
                                () => _orderedImaging.add(img.title)),
                          );
                        }).toList(),
                      ),
                      ...j.imaging
                          .where((img) => _orderedImaging.contains(img.title))
                          .map((img) => Card(
                                child: ListTile(
                                  title: Text('${img.modality} — ${img.title}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13)),
                                  subtitle: Text(
                                      'الموجودات: ${img.findings}\nالتفسير: ${img.interpretation}',
                                      style: const TextStyle(fontSize: 12)),
                                ),
                              )),
                    ],
                  ),
                  // 5. Clinical Pharmacy
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: j.pharmacyReview
                        .map((m) => Card(
                              child: ListTile(
                                leading: Icon(
                                  m.hasInteractionOrAlert
                                      ? Icons.warning_amber_rounded
                                      : Icons.medication_rounded,
                                  color: m.hasInteractionOrAlert
                                      ? const Color(0xFFD97706)
                                      : _kHospBlue,
                                ),
                                title: Text('${m.drugName} (${m.dose})',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13)),
                                subtitle: Text(m.safetyNote,
                                    style: const TextStyle(fontSize: 12)),
                              ),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _m(String k, String v, Color c) {
    return Expanded(
      child: Column(
        children: [
          Text(k, style: const TextStyle(color: Colors.white54, fontSize: 9.5)),
          Text(v,
              style: TextStyle(
                  color: c, fontWeight: FontWeight.w900, fontSize: 13)),
        ],
      ),
    );
  }
}

class _HospEcgPainter extends CustomPainter {
  final double phase;
  final bool critical;
  _HospEcgPainter({required this.phase, required this.critical});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = critical ? const Color(0xFFEF4444) : const Color(0xFF22C55E)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path();
    final mid = size.height * 0.55;
    for (double x = 0; x < size.width; x += 2) {
      final t = ((x / 50.0) + phase * 3.0) % 1.0;
      double y = mid;
      if (t > 0.28 && t < 0.36) {
        y -= 13 * math.sin((t - 0.28) / 0.08 * math.pi);
      } else if (t > 0.52 && t < 0.65) {
        y -= 4 * math.sin((t - 0.52) / 0.13 * math.pi);
      }
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _HospEcgPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.critical != critical;
}

// ============================================================================
// ADMIN VIRTUAL HOSPITAL CONTROL (Free/Paid per department synced with Supabase)
// ============================================================================
class AdminVirtualHospitalControlPage extends StatefulWidget {
  const AdminVirtualHospitalControlPage({super.key});

  @override
  State<AdminVirtualHospitalControlPage> createState() =>
      _AdminVirtualHospitalControlPageState();
}

class _AdminVirtualHospitalControlPageState
    extends State<AdminVirtualHospitalControlPage> {
  bool _loading = true;
  bool _saving = false;
  final Map<String, bool> _isFreeMap = {};
  final Map<String, double> _priceMap = {};
  final Map<String, String> _currencyMap = {};
  final Map<String, int> _durationMap = {};

  @override
  void initState() {
    super.initState();
    for (final d in kHospitalDepartments) {
      _isFreeMap[d.id] = d.id == 'dept_er' || d.id == 'dept_lab' || d.id == 'dept_ward';
      _priceMap[d.id] = 10.0;
      _currencyMap[d.id] = 'USD';
      _durationMap[d.id] = 30;
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final ids = kHospitalDepartments.map((d) => d.id).toList();
      final rows = await supabase
          .from('medical_simulation_configs')
          .select('id, is_paid, price, currency, duration_days')
          .inFilter('id', ids);
      for (final r in (rows as List)) {
        final id = r['id'].toString();
        _isFreeMap[id] = r['is_paid'] != true;
        if (r['price'] != null) _priceMap[id] = (r['price'] as num).toDouble();
        if (r['currency'] != null) _currencyMap[id] = r['currency'].toString();
        if (r['duration_days'] != null) {
          _durationMap[id] = (r['duration_days'] as num).toInt();
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      final freeIds = <String>[];
      final upserts = <Map<String, dynamic>>[];
      for (final d in kHospitalDepartments) {
        final isFree = _isFreeMap[d.id] ?? false;
        if (isFree) freeIds.add(d.id);
        upserts.add({
          'id': d.id,
          'title_ar': 'قسم ${d.nameAr} (${d.code})',
          'is_active': true,
          'is_paid': !isFree,
          'price': _priceMap[d.id] ?? 10.0,
          'currency': _currencyMap[d.id] ?? 'USD',
          'duration_days': _durationMap[d.id] ?? 30,
          'updated_at': now,
        });
      }
      await supabase.from('medical_simulation_configs').upsert(upserts);
      // Sync ER & ICU linked centers automatically
      await supabase.from('medical_simulation_configs').upsert([
        {
          'id': 'emergency_center',
          'title_ar': 'مركز لمحة المتقدم للإنعاش والطوارئ',
          'is_paid': !(_isFreeMap['dept_er'] ?? false),
          'price': _priceMap['dept_er'] ?? 15.0,
          'currency': _currencyMap['dept_er'] ?? 'USD',
          'duration_days': _durationMap['dept_er'] ?? 30,
          'updated_at': now,
        },
        {
          'id': 'icu_simulation',
          'title_ar': 'محاكي العناية المركزة ICU',
          'is_paid': !(_isFreeMap['dept_icu'] ?? false),
          'price': _priceMap['dept_icu'] ?? 15.0,
          'currency': _currencyMap['dept_icu'] ?? 'USD',
          'duration_days': _durationMap['dept_icu'] ?? 30,
          'updated_at': now,
        },
      ]);
      await supabase.from('medical_simulation_configs').upsert({
        'id': 'virtual_hospital',
        'title_ar': 'مستشفى لمحة التفاعلي المتكامل',
        'free_scenario_ids': freeIds,
        'updated_at': now,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('✅ تم حفظ أسعار وحالة جميع الأقسام في قاعدة البيانات بنجاح!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('تعذر الحفظ: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editPriceDialog(HospitalDepartmentMeta d) async {
    final priceCtrl = TextEditingController(
        text: (_priceMap[d.id] ?? 10.0).toStringAsFixed(0));
    final durCtrl =
        TextEditingController(text: '${_durationMap[d.id] ?? 30}');
    String curr = _currencyMap[d.id] ?? 'USD';

    await showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setS) => AlertDialog(
            title: Text('تسعير قسم ${d.nameAr}',
                style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: _kHospNavy,
                    fontSize: 15)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'السعر',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: curr,
                  decoration: const InputDecoration(
                    labelText: 'العملة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'USD', child: Text('USD — دولار')),
                    DropdownMenuItem(value: 'YER', child: Text('YER — ريال يمني')),
                    DropdownMenuItem(value: 'SAR', child: Text('SAR — ريال سعودي')),
                  ],
                  onChanged: (v) => setS(() => curr = v ?? 'USD'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: durCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'مدة الاشتراك (بالأيام)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _kHospNavy, foregroundColor: Colors.white),
                onPressed: () {
                  setState(() {
                    _priceMap[d.id] =
                        double.tryParse(priceCtrl.text.trim()) ?? 10.0;
                    _currencyMap[d.id] = curr;
                    _durationMap[d.id] =
                        int.tryParse(durCtrl.text.trim()) ?? 30;
                    _isFreeMap[d.id] = false;
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('اعتماد السعر'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _kHospNavy,
          foregroundColor: Colors.white,
          title: const Text('إدارة وتسعير أقسام المستشفى (مجاني/مدفوع)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
          actions: [
            TextButton(
              onPressed: _saving ? null : _save,
              child: const Text('حفظ الكل',
                  style: TextStyle(
                      color: _kHospGold, fontWeight: FontWeight.w900)),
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
                          onPressed: () => setState(() {
                            for (final d in kHospitalDepartments) {
                              _isFreeMap[d.id] = true;
                            }
                          }),
                          child: const Text('جعل جميع الأقسام مجانية'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() {
                            for (final d in kHospitalDepartments) {
                              _isFreeMap[d.id] = false;
                            }
                          }),
                          child: const Text('جعل جميع الأقسام مدفوعة'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...kHospitalDepartments.map((d) {
                    final isFree = _isFreeMap[d.id] ?? false;
                    final price = _priceMap[d.id] ?? 10.0;
                    final curr = _currencyMap[d.id] ?? 'USD';
                    final dur = _durationMap[d.id] ?? 30;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Column(
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              activeColor: const Color(0xFF059669),
                              title: Text('${d.nameAr} (${d.code})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13)),
                              subtitle: Text(
                                isFree
                                    ? '🟢 قسم مجاني'
                                    : '🔒 مدفوع: ${price.toStringAsFixed(0)} $curr / $dur يوم',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              value: isFree,
                              onChanged: (v) =>
                                  setState(() => _isFreeMap[d.id] = v),
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.end,
                              children: [
                                if (d.linkedSimId == 'emergency_center')
                                  OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const AdminEmergencyScenariosControlPage()),
                                    ),
                                    icon: const Icon(Icons.checklist_rounded,
                                        size: 16),
                                    label: const Text('محاكيات الطوارئ (14)',
                                        style: TextStyle(fontSize: 11.5)),
                                  ),
                                if (d.linkedSimId == 'icu_simulation')
                                  OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const AdminIcuSimulationManagementPage()),
                                    ),
                                    icon: const Icon(Icons.checklist_rounded,
                                        size: 16),
                                    label: const Text('محاكيات ICU (12)',
                                        style: TextStyle(fontSize: 11.5)),
                                  ),
                                OutlinedButton.icon(
                                  onPressed: () => _editPriceDialog(d),
                                  icon: const Icon(Icons.payments_rounded,
                                      size: 16),
                                  label: const Text('تحديد السعر والمدة',
                                      style: TextStyle(fontSize: 11.5)),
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
    );
  }
}
