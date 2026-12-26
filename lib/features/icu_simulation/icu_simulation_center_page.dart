import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_core.dart';
import 'icu_models.dart';
import 'icu_scenarios_data.dart';
import 'icu_tools_widgets.dart';

const Color kIcuNavy = Color(0xFF0B1120);
const Color kIcuBlue = Color(0xFF0284C7);
const Color kIcuGold = Color(0xFF22D3EE);

// ============================================================================
// MAIN CENTER: LAMHAH ICU SIMULATION CENTER
// ============================================================================
class LamhahIcuSimulationCenterPage extends StatefulWidget {
  const LamhahIcuSimulationCenterPage({super.key});

  @override
  State<LamhahIcuSimulationCenterPage> createState() =>
      _LamhahIcuSimulationCenterPageState();
}

class _LamhahIcuSimulationCenterPageState
    extends State<LamhahIcuSimulationCenterPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  IcuDifficulty? _filterDiff;
  Map<String, int> _bestScores = {}; // scenarioId -> score (0..100)
  int _mistakesLearned = 0;
  String? _lastScenarioId;
  bool _hasPaidAccess = false;
  bool _isAdmin = false;
  bool _simIsPaid = true;
  Set<String> _freeScenarioIds = {'icu_01_septic_shock', 'icu_02_resp_failure'};
  bool _loadingAccess = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 5, vsync: this);
    _loadProgressAndAccess();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProgressAndAccess() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('lamhah_icu_scores_v1');
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _bestScores = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
      }
      _mistakesLearned = prefs.getInt('lamhah_icu_mistakes_v1') ?? 0;
      _lastScenarioId = prefs.getString('lamhah_icu_last_id_v1');

      final cfg = await supabase
          .from('medical_simulation_configs')
          .select('is_paid, free_scenario_ids')
          .eq('id', 'icu_simulation')
          .maybeSingle();
      if (cfg != null) {
        _simIsPaid = cfg['is_paid'] == true;
        final freeList = cfg['free_scenario_ids'];
        if (freeList is List) {
          _freeScenarioIds = freeList.map((e) => e.toString()).toSet();
        }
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

        if (_isAdmin) {
          _hasPaidAccess = true;
        } else {
          // Server-side verification against independent simulation subscriptions + expiry
          final icuSub = await supabase
              .from('medical_simulation_subscriptions')
              .select('id, status, expires_at')
              .eq('user_id', user.id)
              .eq('simulation_id', 'icu_simulation')
              .eq('status', 'APPROVED')
              .order('created_at', ascending: false)
              .limit(1);
          final list = icuSub as List;
          if (list.isNotEmpty) {
            final exp = list.first['expires_at'] != null
                ? DateTime.tryParse(list.first['expires_at'].toString())
                : null;
            _hasPaidAccess = exp == null || exp.isAfter(DateTime.now());
          } else {
            _hasPaidAccess = false;
          }
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingAccess = false);
  }

  Future<void> _saveResult(String scenarioId, int score, int mistakes) async {
    final prev = _bestScores[scenarioId] ?? 0;
    if (score >= prev) _bestScores[scenarioId] = score;
    _mistakesLearned += mistakes;
    _lastScenarioId = scenarioId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lamhah_icu_scores_v1', jsonEncode(_bestScores));
    await prefs.setInt('lamhah_icu_mistakes_v1', _mistakesLearned);
    await prefs.setString('lamhah_icu_last_id_v1', scenarioId);
    if (mounted) setState(() {});
  }

  int get _passedCount => _bestScores.values.where((s) => s >= 70).length;
  double get _completionPct =>
      kIcuScenarios.isEmpty ? 0 : (_passedCount / kIcuScenarios.length) * 100;
  double get _avgScore => _bestScores.isEmpty
      ? 0
      : _bestScores.values.reduce((a, b) => a + b) / _bestScores.length;

  String get _studentLevelTitle {
    if (_passedCount >= 10) return 'Critical Care Specialist (تعليمي)';
    if (_passedCount >= 7) return 'ICU Advanced';
    if (_passedCount >= 3) return 'ICU Practitioner';
    return 'ICU Beginner';
  }

  bool _isScenarioFree(IcuScenario s) =>
      !_simIsPaid || _freeScenarioIds.contains(s.id);

  void _openScenario(IcuScenario s) {
    final canOpen = _isScenarioFree(s) || _hasPaidAccess || _isAdmin;
    if (!canOpen) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              '🔒 هذا السيناريو مدفوع — اشترك في محاكي ICU لفتح جميع السيناريوهات.'),
          backgroundColor: kIcuNavy,
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IcuVirtualRoomPage(
          scenario: s,
          onCompleted: (score, mistakes) => _saveResult(s.id, score, mistakes),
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
          backgroundColor: kIcuNavy,
          foregroundColor: Colors.white,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('LAMHAH ICU SIMULATION CENTER',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: kIcuGold)),
              Text('مركز لمحة للمحاكاة والتدريب على العناية المركزة',
                  style: TextStyle(fontSize: 11, color: Colors.white70)),
            ],
          ),
          actions: [
            if (_isAdmin)
              IconButton(
                tooltip: 'ICU SIMULATION MANAGEMENT',
                icon: const Icon(Icons.admin_panel_settings_rounded,
                    color: kIcuGold),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AdminIcuSimulationManagementPage(),
                  ),
                ),
              ),
          ],
          bottom: TabBar(
            controller: _tabCtrl,
            isScrollable: true,
            indicatorColor: kIcuGold,
            labelColor: kIcuGold,
            unselectedLabelColor: Colors.white70,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            tabs: const [
              Tab(icon: Icon(Icons.monitor_heart_rounded, size: 18), text: 'غرفة ICU (12)'),
              Tab(icon: Icon(Icons.air_rounded, size: 18), text: 'جهاز التنفس'),
              Tab(icon: Icon(Icons.science_rounded, size: 18), text: 'مختبر ABG'),
              Tab(icon: Icon(Icons.medication_liquid_rounded, size: 18), text: 'الأدوية والتسريب'),
              Tab(icon: Icon(Icons.workspace_premium_rounded, size: 18), text: 'التقرير والشهادة'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _buildHomeTab(),
            const VentilatorSimulatorView(),
            const AbgInteractiveLabView(),
            const IcuIvDrugsAndCalculatorView(),
            _buildReportTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTab() {
    final filtered = _filterDiff == null
        ? kIcuScenarios
        : kIcuScenarios.where((s) => s.difficulty == _filterDiff).toList();
    final lastScenario = _lastScenarioId == null
        ? null
        : kIcuScenarios.where((s) => s.id == _lastScenarioId).firstOrNull;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Luxury Header Dashboard
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [kIcuNavy, Color(0xFF0A2548), kIcuBlue],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kIcuGold.withValues(alpha: 0.7), width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: kIcuGold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: kIcuGold),
                    ),
                    child: Text(_studentLevelTitle,
                        style: const TextStyle(
                            color: kIcuGold,
                            fontWeight: FontWeight.w900,
                            fontSize: 11)),
                  ),
                  const Spacer(),
                  if (_loadingAccess)
                    const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: kIcuGold))
                  else
                    Text(
                      _hasPaidAccess ? '✅ اشتراك فعّال' : '🎁 وضع التجربة (2 مجاني)',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'بيئة محاكاة سريرية تفاعلية متكاملة للعناية المركزة',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 15),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _statBox('السيناريوهات', '${kIcuScenarios.length}'),
                  const SizedBox(width: 8),
                  _statBox('المجتازة', '$_passedCount'),
                  const SizedBox(width: 8),
                  _statBox('الإكمال', '${_completionPct.round()}%'),
                  const SizedBox(width: 8),
                  _statBox('المتوسط', '${_avgScore.round()}%'),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kIcuGold,
                        foregroundColor: kIcuNavy,
                      ),
                      onPressed: () => _openScenario(kIcuScenarios.first),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('بدء محاكاة جديدة',
                          style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                  if (lastScenario != null) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        onPressed: () => _openScenario(lastScenario),
                        icon: const Icon(Icons.replay_rounded, size: 18),
                        label: const Text('استكمال آخر حالة',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 12)),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Safety Disclaimer
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF59E0B)),
          ),
          child: const Text(kIcuSafetyDisclaimer,
              style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF78350F),
                  fontWeight: FontWeight.w700,
                  height: 1.4)),
        ),
        const SizedBox(height: 12),
        // Level Filters
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _diffPill(null, 'الكل (${kIcuScenarios.length})'),
              ...IcuDifficulty.values.map((d) => _diffPill(d, d.labelAr)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Scenarios List
        ...filtered.map((s) {
          final score = _bestScores[s.id];
          final isFree = _isScenarioFree(s);
          final unlocked = isFree || _hasPaidAccess || _isAdmin;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: score != null && score >= 70
                    ? const Color(0xFF059669)
                    : const Color(0xFFE2E8F0),
                width: 1.4,
              ),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              leading: CircleAvatar(
                backgroundColor: s.difficulty.color.withValues(alpha: 0.14),
                child: Text('${s.number}',
                    style: TextStyle(
                        color: s.difficulty.color,
                        fontWeight: FontWeight.w900)),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text('${s.titleAr} (${s.titleEn})',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: kIcuNavy,
                            fontSize: 13.5)),
                  ),
                  if (!unlocked)
                    const Icon(Icons.lock_rounded,
                        size: 16, color: Color(0xFFD97706)),
                  if (isFree)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text('مجاني',
                          style: TextStyle(
                              color: Color(0xFF15803D),
                              fontSize: 10,
                              fontWeight: FontWeight.w900)),
                    ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.difficulty.labelAr,
                        style: TextStyle(
                            color: s.difficulty.color,
                            fontSize: 11,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      'HR ${s.initialVitals.hr} • BP ${s.initialVitals.bpText} • SpO2 ${s.initialVitals.spo2}% • ${s.initialVitals.rhythm}',
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF475569)),
                    ),
                    if (score != null)
                      Text('✅ أعلى تقييم لك: $score%',
                          style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF059669),
                              fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: kIcuNavy),
              onTap: () => _openScenario(s),
            ),
          );
        }),
      ],
    );
  }

  Widget _statBox(String label, String val) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(val,
                style: const TextStyle(
                    color: kIcuGold,
                    fontWeight: FontWeight.w900,
                    fontSize: 15)),
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _diffPill(IcuDifficulty? d, String label) {
    final sel = _filterDiff == d;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: InkWell(
        onTap: () => setState(() => _filterDiff = d),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: sel ? kIcuNavy : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: sel ? kIcuGold : const Color(0xFFCBD5E1), width: 1.4),
          ),
          child: Text(label,
              style: TextStyle(
                  color: sel ? kIcuGold : kIcuNavy,
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5)),
        ),
      ),
    );
  }

  Widget _buildReportTab() {
    final eligibleCert = _passedCount >= 8 && _avgScore >= 75;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: kIcuNavy.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('التقرير التدريبي الشامل للطالب',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: kIcuNavy,
                      fontSize: 15)),
              const Divider(),
              _repRow('المستوى التعليمي الحالي', _studentLevelTitle),
              _repRow('عدد الحالات المكتملة', '${_bestScores.length} / ${kIcuScenarios.length}'),
              _repRow('عدد الحالات المجتازة (≥70%)', '$_passedCount'),
              _repRow('متوسط الدرجات', '${_avgScore.toStringAsFixed(1)}%'),
              _repRow('الأخطاء التي تم التعلم منها', '$_mistakesLearned'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [kIcuNavy, Color(0xFF0A2548)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: kIcuGold, width: 1.6),
          ),
          child: Column(
            children: [
              const Icon(Icons.workspace_premium_rounded,
                  color: kIcuGold, size: 42),
              const SizedBox(height: 8),
              const Text('شهادة إتمام تعليمية — LAMHAH ICU SIMULATION',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: kIcuGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 14)),
              const SizedBox(height: 6),
              Text(
                eligibleCert
                    ? '🎉 تهانينا! استوفيت شروط النجاح (≥8 حالات مجتازة بمتوسط ≥75%).'
                    : 'شرط الحصول على الشهادة التعليمية: اجتياز 8 سيناريوهات على الأقل بمتوسط ≥ 75% (الحالي: $_passedCount / 8).',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 8),
              const Text(
                'ملاحظة نظامية: هذه شهادة إتمام تدريب تعليمي بالمحاكاة فقط وليست ترخيص مزاولة مهنة أو شهادة اختصاص مهني.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 10.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _repRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(k, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
          const Spacer(),
          Text(v,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: kIcuBlue, fontSize: 13)),
        ],
      ),
    );
  }
}

// ============================================================================
// VIRTUAL ICU ROOM (7 Interactive Clinical Stages + Live Monitor + Timeline + AI Tutor)
// ============================================================================
class IcuVirtualRoomPage extends StatefulWidget {
  final IcuScenario scenario;
  final void Function(int score, int mistakes) onCompleted;

  const IcuVirtualRoomPage({
    super.key,
    required this.scenario,
    required this.onCompleted,
  });

  @override
  State<IcuVirtualRoomPage> createState() => _IcuVirtualRoomPageState();
}

class _IcuVirtualRoomPageState extends State<IcuVirtualRoomPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ecgAnim;
  late IcuVitals _vitals;
  int _stage = 0; // 0:Receive, 1:ABCDE, 2:Labs, 3:Decision1, 4:Decision2, 5:Reassess/Outcome
  final Set<String> _checkedAbcde = {};
  final Set<String> _orderedLabs = {};
  IcuDecisionOption? _pickedStep1;
  IcuDecisionOption? _pickedStep2;
  int _score = 20; // base
  int _mistakes = 0;
  final List<IcuTimelineEvent> _timeline = [];

  @override
  void initState() {
    super.initState();
    _vitals = widget.scenario.initialVitals;
    _ecgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _timeline.add(IcuTimelineEvent(
      timeLabel: '00:00',
      title: 'دخول المريض إلى وحدة العناية المركزة',
      detail:
          '${widget.scenario.patient.name} — ${widget.scenario.patient.admissionReason}',
    ));
  }

  @override
  void dispose() {
    _ecgAnim.dispose();
    super.dispose();
  }

  void _applyDecision(IcuDecisionOption opt, bool isStep1) {
    setState(() {
      if (isStep1) {
        _pickedStep1 = opt;
      } else {
        _pickedStep2 = opt;
      }
      _vitals = opt.resultingVitals;
      _score = (_score + opt.scoreDelta).clamp(0, 100);
      if (!opt.isCorrect) _mistakes++;
      _timeline.add(IcuTimelineEvent(
        timeLabel: isStep1 ? '00:12' : '00:25',
        title: opt.isCorrect ? '✅ تدخل سريري صحيح' : '⚠️ قرار غير مناسب',
        detail: '${opt.label}\nالاستجابة: ${opt.physiologicalEffect}',
        isError: !opt.isCorrect,
        isSuccess: opt.isCorrect,
      ));
    });
  }

  void _finishScenario() {
    widget.onCompleted(_score, _mistakes);
    setState(() => _stage = 5);
  }

  void _openAiTutorSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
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
                  Icon(Icons.psychology_rounded, color: kIcuBlue),
                  SizedBox(width: 8),
                  Text('LAMHAH ICU AI TUTOR — المساعد التعليمي',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: kIcuNavy,
                          fontSize: 14)),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'تلميح تعليمي للحالة الحالية (${widget.scenario.titleAr}):\n'
                '• ركّز على تقييم ABCDE أولاً وطلب الفحوصات الأساسية: ${widget.scenario.essentialLabKeys.join('، ')}.\n'
                '• الملخص العلمي المعتمد: ${widget.scenario.scientificSummary}\n'
                '• المراجع: ${widget.scenario.references.join(' | ')}',
                style: const TextStyle(fontSize: 12.5, height: 1.6),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: kIcuNavy, foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('فهمت — العودة للغرفة'),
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
    final s = widget.scenario;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: kIcuNavy,
          foregroundColor: Colors.white,
          title: Text('ICU Room #${s.number}: ${s.titleAr}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
          actions: [
            IconButton(
              tooltip: 'LAMHAH ICU AI TUTOR',
              icon: const Icon(Icons.psychology_rounded, color: kIcuGold),
              onPressed: _openAiTutorSheet,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            // 1. LIVE PATIENT MONITOR
            _buildPatientMonitor(),
            const SizedBox(height: 12),
            // Stage Stepper Indicator
            Row(
              children: List.generate(6, (i) {
                final active = i <= _stage;
                return Expanded(
                  child: Container(
                    height: 5,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: active ? kIcuBlue : const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
            // Stage Content
            if (_stage == 0) _buildStage0PatientFile(s),
            if (_stage == 1) _buildStage1Abcde(s),
            if (_stage == 2) _buildStage2Labs(s),
            if (_stage == 3) _buildStage3Decision(s, true),
            if (_stage == 4) _buildStage3Decision(s, false),
            if (_stage == 5) _buildStage5Outcome(s),
            const SizedBox(height: 14),
            // Timeline
            _buildTimelineCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientMonitor() {
    final critical = _vitals.map < 65 || _vitals.spo2 < 90 || _vitals.hr > 130 || _vitals.hr < 50;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF040D1A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: critical ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
          width: 1.8,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.monitor_heart_rounded,
                  color: critical ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
                  size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text('PATIENT MONITOR • ${_vitals.rhythm}',
                    style: const TextStyle(
                        color: kIcuGold,
                        fontWeight: FontWeight.w900,
                        fontSize: 11.5)),
              ),
              Text('Score: $_score%',
                  style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w800,
                      fontSize: 11)),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 46,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _ecgAnim,
              builder: (_, __) => CustomPaint(
                painter: _MiniEcgPainter(
                    phase: _ecgAnim.value, isCritical: critical),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _monVal('HR', '${_vitals.hr}', 'bpm', const Color(0xFF22C55E)),
              _monVal('BP', _vitals.bpText, 'MAP ${_vitals.map}',
                  _vitals.map < 65 ? const Color(0xFFEF4444) : const Color(0xFFF59E0B)),
              _monVal('SpO2', '${_vitals.spo2}%', 'RR ${_vitals.rr}',
                  _vitals.spo2 < 90 ? const Color(0xFFEF4444) : const Color(0xFF38BDF8)),
              _monVal('Temp', '${_vitals.temp}°C', 'ICU', Colors.white),
            ],
          ),
        ],
      ),
    );
  }

  Widget _monVal(String k, String v, String sub, Color c) {
    return Expanded(
      child: Column(
        children: [
          Text(k, style: const TextStyle(color: Colors.white54, fontSize: 10)),
          Text(v,
              style: TextStyle(
                  color: c, fontWeight: FontWeight.w900, fontSize: 15)),
          Text(sub, style: const TextStyle(color: Colors.white60, fontSize: 9.5)),
        ],
      ),
    );
  }

  Widget _buildStage0PatientFile(IcuScenario s) {
    final p = s.patient;
    return _stageCard(
      'المرحلة 1: استقبال المريض وملف العناية المركزة',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.story, style: const TextStyle(fontSize: 13, height: 1.6)),
          const Divider(height: 20),
          _kv('المريض', '${p.name} (${p.age} سنة • ${p.gender} • ${p.weightKg} كغ)'),
          _kv('سبب الدخول', p.admissionReason),
          _kv('التاريخ المرضي', p.pastHistory),
          _kv('الحساسية', p.allergies),
          _kv('الأدوية الحالية', p.currentMeds),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: kIcuNavy, foregroundColor: Colors.white),
              onPressed: () => setState(() => _stage = 1),
              child: const Text('الانتقال للتقييم الأولي (ABCDE)'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStage1Abcde(IcuScenario s) {
    return _stageCard(
      'المرحلة 2: التقييم الأولي المنهجي (ABCDE)',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('اضغط على كل حرف لفحص المريض:',
              style: TextStyle(fontSize: 12, color: Color(0xFF475569))),
          const SizedBox(height: 8),
          ...s.abcdeFindings.entries.map((e) {
            final done = _checkedAbcde.contains(e.key);
            return InkWell(
              onTap: () {
                if (!done) {
                  setState(() {
                    _checkedAbcde.add(e.key);
                    _timeline.add(IcuTimelineEvent(
                      timeLabel: '00:04',
                      title: 'فحص ${e.key}',
                      detail: e.value,
                    ));
                  });
                }
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: done ? const Color(0xFFF0F9FF) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: done ? kIcuBlue : const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: done ? kIcuBlue : kIcuNavy,
                      child: Text(e.key,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        done ? e.value : 'اضغط لإجراء فحص ${e.key}',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: done ? FontWeight.w700 : FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: kIcuNavy, foregroundColor: Colors.white),
              onPressed: _checkedAbcde.length >= 3
                  ? () => setState(() => _stage = 2)
                  : null,
              child: const Text('الانتقال لطلب الفحوصات والتحاليل'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStage2Labs(IcuScenario s) {
    return _stageCard(
      'المرحلة 3: طلب الفحوصات (تظهر النتائج عند الطلب فقط)',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: s.availableLabs.keys.map((lab) {
              final ordered = _orderedLabs.contains(lab);
              return FilterChip(
                label: Text(lab,
                    style: TextStyle(
                        color: ordered ? Colors.white : kIcuNavy,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5)),
                selected: ordered,
                selectedColor: kIcuBlue,
                onSelected: (_) {
                  if (!ordered) {
                    setState(() {
                      _orderedLabs.add(lab);
                      _timeline.add(IcuTimelineEvent(
                        timeLabel: '00:08',
                        title: 'نتيجة فحص: $lab',
                        detail: s.availableLabs[lab]!,
                      ));
                    });
                  }
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          ..._orderedLabs.map((lab) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kIcuBlue.withValues(alpha: 0.4)),
                ),
                child: Text('$lab: ${s.availableLabs[lab]}',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700)),
              )),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: kIcuNavy, foregroundColor: Colors.white),
              onPressed: _orderedLabs.isNotEmpty
                  ? () => setState(() => _stage = 3)
                  : null,
              child: const Text('الانتقال لاتخاذ القرار السريري الأول'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStage3Decision(IcuScenario s, bool isStep1) {
    final options = isStep1 ? s.step1Decisions : s.step2Decisions;
    final picked = isStep1 ? _pickedStep1 : _pickedStep2;
    return _stageCard(
      isStep1
          ? 'المرحلة 4: القرار السريري الأول (راقب استجابة الجهاز!)'
          : 'المرحلة 5 و 6: إعادة التقييم والقرار السريري الثاني',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...options.map((opt) {
            final isSel = picked?.id == opt.id;
            Color bg = Colors.white;
            Color border = const Color(0xFFCBD5E1);
            if (picked != null) {
              if (opt.isCorrect) {
                bg = const Color(0xFFECFDF5);
                border = const Color(0xFF059669);
              } else if (isSel) {
                bg = const Color(0xFFFEF2F2);
                border = const Color(0xFFDC2626);
              }
            }
            return InkWell(
              onTap: picked == null ? () => _applyDecision(opt, isStep1) : null,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(opt.label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13)),
                    if (picked != null && (isSel || opt.isCorrect)) ...[
                      const SizedBox(height: 6),
                      Text(opt.explanation,
                          style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF334155),
                              height: 1.45)),
                    ],
                  ],
                ),
              ),
            );
          }),
          if (picked != null)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: kIcuNavy, foregroundColor: Colors.white),
                onPressed: isStep1
                    ? () => setState(() => _stage = 4)
                    : _finishScenario,
                child: Text(isStep1
                    ? 'إعادة التقييم والانتقال للقرار الثاني'
                    : 'عرض النتيجة النهائية والتقييم'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStage5Outcome(IcuScenario s) {
    final stabilized = _score >= 70;
    return _stageCard(
      'المرحلة 7: النتيجة النهائية والتقييم التعليمي',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: stabilized
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: stabilized
                      ? const Color(0xFF059669)
                      : const Color(0xFFDC2626)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stabilized
                      ? '✅ استقرار المريض الافتراضي — الدرجة: $_score%'
                      : '⚠️ استمرار عدم الاستقرار — الدرجة: $_score%',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5,
                      color: stabilized
                          ? const Color(0xFF065F46)
                          : const Color(0xFF991B1B)),
                ),
                const SizedBox(height: 6),
                Text(stabilized
                    ? s.finalStabilizedOutcome
                    : s.finalDeterioratedOutcome),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('الملخص العلمي:\n${s.scientificSummary}',
              style: const TextStyle(fontSize: 12.5, height: 1.6)),
          const SizedBox(height: 8),
          Text(
            '📚 المراجع: ${s.references.join(' • ')}\n🗓️ تاريخ آخر مراجعة: ${s.lastReviewed}',
            style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: kIcuNavy, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(context),
              child: const Text('العودة لمركز المحاكاة'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('سجل الأحداث السريرية (ICU Timeline)',
              style: TextStyle(
                  fontWeight: FontWeight.w900, color: kIcuNavy, fontSize: 13)),
          const Divider(),
          ..._timeline.reversed.take(6).map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.timeLabel,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: kIcuBlue)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.title,
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  color: e.isError
                                      ? const Color(0xFFDC2626)
                                      : e.isSuccess
                                          ? const Color(0xFF059669)
                                          : kIcuNavy)),
                          Text(e.detail,
                              style: const TextStyle(
                                  fontSize: 11.5, color: Color(0xFF475569))),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _stageCard(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kIcuNavy.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: kIcuNavy, fontSize: 14)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text('• $k: $v',
          style: const TextStyle(fontSize: 12.5, height: 1.45)),
    );
  }
}

class _MiniEcgPainter extends CustomPainter {
  final double phase;
  final bool isCritical;
  _MiniEcgPainter({required this.phase, required this.isCritical});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isCritical ? const Color(0xFFEF4444) : const Color(0xFF22C55E)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path();
    final mid = size.height * 0.55;
    for (double x = 0; x < size.width; x += 2) {
      final t = ((x / 55.0) + phase * 3.0) % 1.0;
      double y = mid;
      if (t > 0.15 && t < 0.22) {
        y -= 4 * math.sin((t - 0.15) / 0.07 * math.pi);
      } else if (t > 0.28 && t < 0.32) {
        y += 5;
      } else if (t >= 0.32 && t < 0.38) {
        y -= 20 * math.sin((t - 0.32) / 0.06 * math.pi);
      } else if (t >= 0.38 && t < 0.42) {
        y += 7;
      } else if (t > 0.52 && t < 0.68) {
        y -= 6 * math.sin((t - 0.52) / 0.16 * math.pi);
      }
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MiniEcgPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.isCritical != isCritical;
}

// ============================================================================
// ADMIN PANEL: ICU SCENARIOS FREE/PAID MANAGEMENT (Server Role Protected)
// ============================================================================
class AdminIcuSimulationManagementPage extends StatefulWidget {
  const AdminIcuSimulationManagementPage({super.key});

  @override
  State<AdminIcuSimulationManagementPage> createState() =>
      _AdminIcuSimulationManagementPageState();
}

class _AdminIcuSimulationManagementPageState
    extends State<AdminIcuSimulationManagementPage> {
  bool _loading = true;
  bool _saving = false;
  Set<String> _freeIds = {'icu_01_septic_shock', 'icu_02_resp_failure'};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final cfg = await supabase
          .from('medical_simulation_configs')
          .select('free_scenario_ids')
          .eq('id', 'icu_simulation')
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
      }).eq('id', 'icu_simulation');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('✅ تم حفظ إعدادات المجاني والمدفوع لجميع سيناريوهات ICU!')),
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
          backgroundColor: kIcuNavy,
          foregroundColor: Colors.white,
          title: const Text('إدارة سيناريوهات ICU (مجاني / مدفوع)',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900)),
          actions: [
            TextButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_rounded, color: kIcuGold, size: 18),
              label: const Text('حفظ',
                  style: TextStyle(
                      color: kIcuGold, fontWeight: FontWeight.w900)),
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
                              _freeIds = kIcuScenarios.map((e) => e.id).toSet()),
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
                  ...kIcuScenarios.map((s) {
                    final isFree = _freeIds.contains(s.id);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: SwitchListTile(
                        activeColor: const Color(0xFF059669),
                        secondary: CircleAvatar(
                          backgroundColor: kIcuNavy,
                          child: Text('${s.number}',
                              style: const TextStyle(color: kIcuGold)),
                        ),
                        title: Text('${s.titleAr} (${s.titleEn})',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 13)),
                        subtitle: Text(
                          '${s.difficulty.labelAr} • ${isFree ? "🟢 مجاني للجميع" : "🔒 مدفوع للمشتركين"}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        value: isFree,
                        onChanged: (v) {
                          setState(() {
                            if (v) {
                              _freeIds.add(s.id);
                            } else {
                              _freeIds.remove(s.id);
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
                        backgroundColor: kIcuNavy,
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
