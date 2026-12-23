import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_core.dart';
import 'emergency_models.dart';
import 'emergency_cases_data.dart';

const Color _kErNavy = Color(0xFF0B1120);
const Color _kErBlue = Color(0xFFE11D48);
const Color _kErGold = Color(0xFF22D3EE);

// ============================================================================
// MAIN HUB: LAMHAH ADVANCED EMERGENCY & RESUSCITATION SIMULATION CENTER
// ============================================================================
class LamhahEmergencyCenterPage extends StatefulWidget {
  const LamhahEmergencyCenterPage({super.key});

  @override
  State<LamhahEmergencyCenterPage> createState() =>
      _LamhahEmergencyCenterPageState();
}

class _LamhahEmergencyCenterPageState extends State<LamhahEmergencyCenterPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  String _search = '';
  ErDifficulty? _diffFilter;
  String _groupFilter = 'الكل';

  Map<String, int> _scores = {};
  bool _isAdmin = false;
  bool _hasSub = false;
  bool _simIsPaid = true;
  Set<String> _freeIds = {'er_01_vf_arrest', 'er_02_stemi', 'er_05_anaphylaxis'};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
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
      final raw = prefs.getString('lamhah_er_scores_v1');
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _scores = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
      }

      final cfg = await supabase
          .from('medical_simulation_configs')
          .select('is_paid, free_scenario_ids')
          .eq('id', 'emergency_center')
          .maybeSingle();
      if (cfg != null) {
        _simIsPaid = cfg['is_paid'] == true;
        if (cfg['free_scenario_ids'] is List) {
          _freeIds =
              (cfg['free_scenario_ids'] as List).map((e) => e.toString()).toSet();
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

        // Check if virtual_hospital or dept_er is set to free
        final extraCfgs = await supabase
            .from('medical_simulation_configs')
            .select('id, is_paid')
            .inFilter('id', ['virtual_hospital', 'dept_er']);
        bool freeViaHospital = false;
        for (final row in (extraCfgs as List)) {
          if (row['is_paid'] == false) freeViaHospital = true;
        }

        if (_isAdmin || freeViaHospital) {
          _hasSub = true;
        } else {
          final sub = await supabase
              .from('medical_simulation_subscriptions')
              .select('id, status, expires_at')
              .eq('user_id', user.id)
              .inFilter('simulation_id', ['emergency_center', 'virtual_hospital', 'dept_er'])
              .eq('status', 'APPROVED')
              .order('created_at', ascending: false)
              .limit(1);
          final list = sub as List;
          if (list.isNotEmpty) {
            final exp = list.first['expires_at'] != null
                ? DateTime.tryParse(list.first['expires_at'].toString())
                : null;
            _hasSub = exp == null || exp.isAfter(DateTime.now());
          }
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveScore(String caseId, int score) async {
    final prev = _scores[caseId] ?? 0;
    if (score >= prev) _scores[caseId] = score;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lamhah_er_scores_v1', jsonEncode(_scores));
    if (mounted) setState(() {});
  }

  bool _isCaseFree(ErCase c) => !_simIsPaid || _freeIds.contains(c.id);

  int get _passed => _scores.values.where((v) => v >= 70).length;
  int get _totalPoints => _scores.values.fold(0, (a, b) => a + b);
  double get _avg =>
      _scores.isEmpty ? 0 : _totalPoints / _scores.length;

  String get _levelLabel {
    if (_passed >= 12) return 'خبير إنعاش وطوارئ (تعليمي)';
    if (_passed >= 8) return 'متقدم طوارئ';
    if (_passed >= 4) return 'ممارس طوارئ';
    return 'مبتدئ طوارئ';
  }

  void _openCase(ErCase c) {
    final canOpen = _isCaseFree(c) || _hasSub || _isAdmin;
    if (!canOpen) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              '🔒 هذه الحالة مدفوعة — اشترك في مركز لمحة للطوارئ والإنعاش لفتح جميع الحالات.'),
          backgroundColor: _kErNavy,
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EmergencyVirtualRoomPage(
          erCase: c,
          onCompleted: (score) => _saveScore(c.id, score),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = ['الكل', ...kEmergencyCases.map((e) => e.groupName).toSet()];
    final filtered = kEmergencyCases.where((c) {
      if (_diffFilter != null && c.difficulty != _diffFilter) return false;
      if (_groupFilter != 'الكل' && c.groupName != _groupFilter) return false;
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        if (!c.titleAr.toLowerCase().contains(q) &&
            !c.titleEn.toLowerCase().contains(q) &&
            !c.groupName.toLowerCase().contains(q)) {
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
          backgroundColor: _kErNavy,
          foregroundColor: Colors.white,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('LAMHAH EMERGENCY CENTER',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: _kErGold)),
              Text('مركز لمحة المتقدم للإنعاش والطوارئ',
                  style: TextStyle(fontSize: 11, color: Colors.white70)),
            ],
          ),
          actions: [
            if (_isAdmin)
              IconButton(
                tooltip: 'إدارة سيناريوهات الطوارئ',
                icon: const Icon(Icons.admin_panel_settings_rounded,
                    color: _kErGold),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) =>
                            const AdminEmergencyScenariosControlPage()),
                  );
                  _load();
                },
              ),
          ],
          bottom: TabBar(
            controller: _tabCtrl,
            indicatorColor: _kErGold,
            labelColor: _kErGold,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(text: 'غرفة الطوارئ (14 حالة)'),
              Tab(text: 'MY EMERGENCY TRAINING'),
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
                      // Hero Dashboard
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_kErNavy, Color(0xFF0A2548), _kErBlue],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _kErGold, width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _kErGold.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: _kErGold),
                                  ),
                                  child: Text(_levelLabel,
                                      style: const TextStyle(
                                          color: _kErGold,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 11)),
                                ),
                                const Spacer(),
                                Text(
                                  _hasSub ? '✅ اشتراك فعّال' : '🎁 حالات مجانية متاحة',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _stat('المتاحة', '${kEmergencyCases.length}'),
                                const SizedBox(width: 8),
                                _stat('المكتملة', '${_scores.length}'),
                                const SizedBox(width: 8),
                                _stat('النقاط', '$_totalPoints'),
                                const SizedBox(width: 8),
                                _stat('المتوسط', '${_avg.round()}%'),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: _kErGold,
                                    foregroundColor: _kErNavy),
                                onPressed: () =>
                                    _openCase(kEmergencyCases.first),
                                icon: const Icon(Icons.emergency_rounded),
                                label: const Text('بدء حالة طوارئ وإنعاش جديدة',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w900)),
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
                        child: const Text(kErSafetyNotice,
                            style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF78350F),
                                fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        onChanged: (v) => setState(() => _search = v),
                        decoration: InputDecoration(
                          hintText: 'ابحث عن حالة طوارئ أو مجموعة...',
                          prefixIcon:
                              const Icon(Icons.search_rounded, color: _kErNavy),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 10),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: groups.map((g) {
                            final sel = _groupFilter == g;
                            return Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: ChoiceChip(
                                label: Text(g,
                                    style: TextStyle(
                                        color: sel ? _kErGold : _kErNavy,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11)),
                                selected: sel,
                                selectedColor: _kErNavy,
                                backgroundColor: Colors.white,
                                onSelected: (_) =>
                                    setState(() => _groupFilter = g),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text('كل المستويات',
                                  style: TextStyle(fontSize: 11)),
                              selected: _diffFilter == null,
                              onSelected: (_) =>
                                  setState(() => _diffFilter = null),
                            ),
                            const SizedBox(width: 6),
                            ...ErDifficulty.values.map((d) => Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: ChoiceChip(
                                    label: Text(d.labelAr,
                                        style: const TextStyle(fontSize: 11)),
                                    selected: _diffFilter == d,
                                    onSelected: (_) =>
                                        setState(() => _diffFilter = d),
                                  ),
                                )),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...filtered.map((c) {
                        final isFree = _isCaseFree(c);
                        final unlocked = isFree || _hasSub || _isAdmin;
                        final sc = _scores[c.id];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  c.difficulty.color.withValues(alpha: 0.14),
                              child: Text('${c.number}',
                                  style: TextStyle(
                                      color: c.difficulty.color,
                                      fontWeight: FontWeight.w900)),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text('${c.titleAr} (${c.titleEn})',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: _kErNavy,
                                          fontSize: 13)),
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
                            subtitle: Text(
                              '${c.groupName} • ${c.difficulty.labelAr}${sc != null ? " • أعلى درجة: $sc%" : ""}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 15,
                                color: _kErNavy),
                            onTap: () => _openCase(c),
                          ),
                        );
                      }),
                    ],
                  ),
                  // MY EMERGENCY TRAINING Tab
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: _kErNavy.withValues(alpha: 0.15)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('MY EMERGENCY TRAINING — سجل تدريبي',
                                style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: _kErNavy,
                                    fontSize: 14.5)),
                            const Divider(),
                            Text('• المستوى: $_levelLabel'),
                            Text(
                                '• الحالات المكتملة: ${_scores.length} / ${kEmergencyCases.length}'),
                            Text(
                                '• الحالات المتبقية: ${kEmergencyCases.length - _scores.length}'),
                            Text('• مجموع النقاط: $_totalPoints'),
                            Text(
                                '• متوسط الدرجات: ${_avg.toStringAsFixed(1)}%'),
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
                    color: _kErGold,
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
// VIRTUAL EMERGENCY ROOM (Timer, Live Monitor, Labs, ECG, Imaging, Decisions, AI)
// ============================================================================
class EmergencyVirtualRoomPage extends StatefulWidget {
  final ErCase erCase;
  final void Function(int score) onCompleted;

  const EmergencyVirtualRoomPage({
    super.key,
    required this.erCase,
    required this.onCompleted,
  });

  @override
  State<EmergencyVirtualRoomPage> createState() =>
      _EmergencyVirtualRoomPageState();
}

class _EmergencyVirtualRoomPageState extends State<EmergencyVirtualRoomPage>
    with TickerProviderStateMixin {
  late final TabController _toolTabs;
  late final AnimationController _ecgAnim;
  late ErVitals _vitals;
  Timer? _clock;
  int _elapsedSec = 0;
  bool _paused = false;

  final Set<String> _checkedAbcde = {};
  final Set<String> _orderedLabs = {};
  bool _orderedEcg = false;
  final Set<String> _orderedImaging = {};
  ErDecision? _picked1;
  ErDecision? _picked2;
  bool _finished = false;
  int _score = 20;

  @override
  void initState() {
    super.initState();
    _toolTabs = TabController(length: 5, vsync: this);
    _vitals = widget.erCase.initialVitals;
    _ecgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_paused && !_finished && mounted) {
        setState(() => _elapsedSec++);
      }
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _ecgAnim.dispose();
    _toolTabs.dispose();
    super.dispose();
  }

  String get _timerText {
    final m = (_elapsedSec ~/ 60).toString().padLeft(2, '0');
    final s = (_elapsedSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _pickDecision(ErDecision d, bool isFirst) {
    setState(() {
      if (isFirst) {
        _picked1 = d;
      } else {
        _picked2 = d;
      }
      _vitals = d.nextVitals;
      _score = (_score + d.pointsDelta).clamp(0, 100);
    });
  }

  void _completeCase() {
    setState(() => _finished = true);
    widget.onCompleted(_score);
  }

  void _openClinicalAi() {
    final c = widget.erCase;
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
                  Icon(Icons.psychology_rounded, color: _kErBlue),
                  SizedBox(width: 8),
                  Text('LAMHAH CLINICAL AI — المساعد السريري',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _kErNavy,
                          fontSize: 14)),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'إرشاد سريري مبني على القواعد المعتمدة للحالة (${c.titleAr}):\n'
                '• المسار العلمي الصحيح: ${c.scientificPath}\n'
                '• المراجع المعتمدة: ${c.references.join(' • ')}',
                style: const TextStyle(fontSize: 12.5, height: 1.6),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _kErNavy, foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('العودة لغرفة الطوارئ'),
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
    final c = widget.erCase;
    final critical =
        _vitals.map < 65 || _vitals.spo2 < 90 || _vitals.hr == 0 || _vitals.gcs <= 8;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _kErNavy,
          foregroundColor: Colors.white,
          title: Text('ER #${c.number}: ${c.titleAr}',
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900)),
          actions: [
            IconButton(
              tooltip: _paused ? 'استئناف' : 'إيقاف مؤقت',
              icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  color: _kErGold),
              onPressed: () => setState(() => _paused = !_paused),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(_timerText,
                    style: const TextStyle(
                        color: _kErGold,
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5)),
              ),
            ),
            IconButton(
              tooltip: 'LAMHAH CLINICAL AI',
              icon: const Icon(Icons.psychology_rounded, color: _kErGold),
              onPressed: _openClinicalAi,
            ),
          ],
        ),
        body: Column(
          children: [
            // Live ER Monitor
            Container(
              margin: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF040D1A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: critical
                        ? const Color(0xFFEF4444)
                        : const Color(0xFF22C55E),
                    width: 1.8),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('MONITOR • ${_vitals.rhythm}',
                            style: const TextStyle(
                                color: _kErGold,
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
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 36,
                    width: double.infinity,
                    child: AnimatedBuilder(
                      animation: _ecgAnim,
                      builder: (_, __) => CustomPaint(
                        painter: _ErEcgPainter(
                            phase: _ecgAnim.value, critical: critical),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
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
            // ER Tools Tabs
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _toolTabs,
                isScrollable: true,
                labelColor: _kErNavy,
                unselectedLabelColor: const Color(0xFF475569),
                indicatorColor: _kErBlue,
                labelStyle:
                    const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5),
                unselectedLabelStyle:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5),
                tabs: const [
                  Tab(text: 'المريض & ABCDE'),
                  Tab(text: 'المختبر'),
                  Tab(text: 'وحدة ECG'),
                  Tab(text: 'الأشعة'),
                  Tab(text: 'القرارات والتقييم'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _toolTabs,
                children: [
                  _buildAbcdeTab(c),
                  _buildLabsTab(c),
                  _buildEcgTab(c),
                  _buildImagingTab(c),
                  _buildDecisionsTab(c),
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
                  color: c, fontWeight: FontWeight.w900, fontSize: 13.5)),
        ],
      ),
    );
  }

  Widget _buildAbcdeTab(ErCase c) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${c.patientName} (${c.age} سنة • ${c.gender} • ${c.weightKg} كغ)',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, color: _kErNavy)),
                Text('الشكوى: ${c.chiefComplaint}',
                    style: const TextStyle(fontSize: 12.5)),
                Text('التاريخ: ${c.history} | الحساسية: ${c.allergies}',
                    style: const TextStyle(
                        fontSize: 11.5, color: Color(0xFF475569))),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        ...c.abcde.entries.map((e) {
          final done = _checkedAbcde.contains(e.key);
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: done ? _kErBlue : _kErNavy,
                child: Text(e.key,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w900)),
              ),
              title: Text(done ? e.value : 'اضغط لإجراء تقييم ${e.key}',
                  style: const TextStyle(fontSize: 12.5)),
              onTap: () => setState(() => _checkedAbcde.add(e.key)),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildLabsTab(ErCase c) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: c.labs.map((l) {
            final ord = _orderedLabs.contains(l.name);
            return FilterChip(
              label: Text(l.name, style: const TextStyle(fontSize: 12)),
              selected: ord,
              onSelected: (_) => setState(() => _orderedLabs.add(l.name)),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        ...c.labs.where((l) => _orderedLabs.contains(l.name)).map((l) => Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(l.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w900, color: _kErNavy)),
                        const Spacer(),
                        Text(l.isAbnormal ? '⚠️ غير طبيعي' : '✅ طبيعي',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: l.isAbnormal
                                    ? const Color(0xFFDC2626)
                                    : const Color(0xFF059669))),
                      ],
                    ),
                    Text('النتيجة: ${l.value} (المرجع: ${l.referenceRange})',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 12.5)),
                    Text('التفسير: ${l.interpretation}',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF475569))),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildEcgTab(ErCase c) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (!_orderedEcg)
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
                backgroundColor: _kErNavy, foregroundColor: Colors.white),
            onPressed: () => setState(() => _orderedEcg = true),
            icon: const Icon(Icons.monitor_heart_rounded),
            label: const Text('طلب تخطيط قلب 12 قطب (ECG)'),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.ecgSummary,
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _kErNavy,
                          fontSize: 14)),
                  const SizedBox(height: 8),
                  InteractiveViewer(
                    child: Container(
                      height: 90,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF040D1A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: AnimatedBuilder(
                        animation: _ecgAnim,
                        builder: (_, __) => CustomPaint(
                          painter:
                              _ErEcgPainter(phase: _ecgAnim.value, critical: true),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(c.ecgDetails,
                      style: const TextStyle(fontSize: 12.5, height: 1.5)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildImagingTab(ErCase c) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Wrap(
          spacing: 8,
          children: c.imaging.map((img) {
            final ord = _orderedImaging.contains(img.title);
            return FilterChip(
              label: Text('${img.modality}: ${img.title}',
                  style: const TextStyle(fontSize: 11.5)),
              selected: ord,
              onSelected: (_) =>
                  setState(() => _orderedImaging.add(img.title)),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        ...c.imaging
            .where((img) => _orderedImaging.contains(img.title))
            .map((img) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${img.modality} — ${img.title}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w900, color: _kErNavy)),
                        const SizedBox(height: 4),
                        Text('الموجودات: ${img.findings}',
                            style: const TextStyle(fontSize: 12.5)),
                        Text('الدلالة السريرية: ${img.clinicalMeaning}',
                            style: const TextStyle(
                                fontSize: 12, color: _kErBlue)),
                      ],
                    ),
                  ),
                )),
      ],
    );
  }

  Widget _buildDecisionsTab(ErCase c) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text('القرار السريري الأول:',
            style: TextStyle(fontWeight: FontWeight.w900, color: _kErNavy)),
        const SizedBox(height: 8),
        ...c.step1Decisions.map((d) => _decCard(d, _picked1, true)),
        if (_picked1 != null) ...[
          const SizedBox(height: 14),
          const Text('القرار السريري الثاني وإعادة التقييم:',
              style: TextStyle(fontWeight: FontWeight.w900, color: _kErNavy)),
          const SizedBox(height: 8),
          ...c.step2Decisions.map((d) => _decCard(d, _picked2, false)),
        ],
        if (_picked2 != null && !_finished) ...[
          const SizedBox(height: 14),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: _kErNavy, foregroundColor: Colors.white),
            onPressed: _completeCase,
            child: const Text('إنهاء الحالة وعرض التقييم التفصيلي (100 نقطة)'),
          ),
        ],
        if (_finished) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _kErGold, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('النتيجة النهائية: $_score / 100 (الوقت: $_timerText)',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _kErNavy,
                        fontSize: 15)),
                const Divider(),
                Text('التشخيص النهائي: ${c.finalDiagnosis}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('المسار العلمي الصحيح: ${c.scientificPath}',
                    style: const TextStyle(fontSize: 12.5, height: 1.5)),
                const SizedBox(height: 6),
                Text('📚 المراجع: ${c.references.join(' • ')} | مراجعة: ${c.reviewedAt}',
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _decCard(ErDecision d, ErDecision? picked, bool isFirst) {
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
      onTap: picked == null ? () => _pickDecision(d, isFirst) : null,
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
                    fontWeight: FontWeight.w800, fontSize: 12.5)),
            if (picked != null && (sel || d.isCorrect)) ...[
              const SizedBox(height: 6),
              Text('${d.explanation}\nالاستجابة: ${d.consequence}',
                  style: const TextStyle(
                      fontSize: 11.5, color: Color(0xFF334155))),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErEcgPainter extends CustomPainter {
  final double phase;
  final bool critical;
  _ErEcgPainter({required this.phase, required this.critical});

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
        y -= 16 * math.sin((t - 0.28) / 0.08 * math.pi);
      } else if (t > 0.52 && t < 0.65) {
        y -= 5 * math.sin((t - 0.52) / 0.13 * math.pi);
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
  bool shouldRepaint(covariant _ErEcgPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.critical != critical;
}

// ============================================================================
// ADMIN SCENARIOS CONTROL (Free/Paid per case synced with Supabase)
// ============================================================================
class AdminEmergencyScenariosControlPage extends StatefulWidget {
  const AdminEmergencyScenariosControlPage({super.key});

  @override
  State<AdminEmergencyScenariosControlPage> createState() =>
      _AdminEmergencyScenariosControlPageState();
}

class _AdminEmergencyScenariosControlPageState
    extends State<AdminEmergencyScenariosControlPage> {
  bool _loading = true;
  bool _saving = false;
  Set<String> _freeIds = {'er_01_vf_arrest', 'er_02_stemi', 'er_05_anaphylaxis'};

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
          .eq('id', 'emergency_center')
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
      await supabase.from('medical_simulation_configs').upsert({
        'id': 'emergency_center',
        'title_ar': 'مركز لمحة المتقدم للإنعاش والطوارئ',
        'free_scenario_ids': _freeIds.toList(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ تم حفظ إعدادات المجاني والمدفوع بنجاح!')),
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

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _kErNavy,
          foregroundColor: Colors.white,
          title: const Text('إدارة سيناريوهات الطوارئ والإنعاش (مجاني/مدفوع)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
          actions: [
            TextButton(
              onPressed: _saving ? null : _save,
              child: const Text('حفظ',
                  style: TextStyle(
                      color: _kErGold, fontWeight: FontWeight.w900)),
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
                          onPressed: () => setState(() => _freeIds =
                              kEmergencyCases.map((e) => e.id).toSet()),
                          child: const Text('جعل الكل مجاني'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _freeIds = {}),
                          child: const Text('جعل الكل مدفوع'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...kEmergencyCases.map((c) {
                    final isFree = _freeIds.contains(c.id);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: SwitchListTile(
                        activeColor: const Color(0xFF059669),
                        title: Text('${c.number}. ${c.titleAr}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 13)),
                        subtitle: Text(
                            '${c.groupName} • ${isFree ? "🟢 مجاني" : "🔒 مدفوع"}',
                            style: const TextStyle(fontSize: 11.5)),
                        value: isFree,
                        onChanged: (v) {
                          setState(() {
                            if (v) {
                              _freeIds.add(c.id);
                            } else {
                              _freeIds.remove(c.id);
                            }
                          });
                        },
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }
}
