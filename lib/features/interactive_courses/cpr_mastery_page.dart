import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/app_core.dart';
import 'interactive_exam_widget.dart';

class CprMasteryInteractivePage extends StatefulWidget {
  final Map<String, dynamic> course;

  const CprMasteryInteractivePage({super.key, required this.course});

  @override
  State<CprMasteryInteractivePage> createState() =>
      _CprMasteryInteractivePageState();
}

class _CprMasteryInteractivePageState extends State<CprMasteryInteractivePage>
    with TickerProviderStateMixin {
  static const _navyDark = Color(0xFF07162B);
  static const _navy = Color(0xFF0F2A43);
  static const _blue = Color(0xFF173B5E);
  static const _gold = Color(0xFFD4AF37);
  static const _goldLight = Color(0xFFF5D76E);

  late final TabController _tabs;
  late final AnimationController _ecgAnim;

  // Modules
  final Set<int> _completedModules = {};

  // Live CPR Simulator state
  int _selectedRhythm = 3; // VF default
  bool _aedPower = false;
  bool _aedPads = false;
  bool _aedAnalyzed = false;
  String _aedStatus = 'اضغط تشغيل (Power) لبدء جهاز AED الافتراضي.';
  final List<DateTime> _tapTimes = [];
  int _measuredCpm = 0;
  int _compressionCount = 0;
  String _selectedRole = 'قائد الفريق (Team Leader)';

  // Cases
  final Map<int, int> _caseAnswers = {};

  // Flashcards
  int _fcIndex = 0;
  bool _fcFlipped = false;
  String _fcTag = 'الكل';
  final Set<int> _knownCards = {};
  final Set<int> _reviewCards = {};

  // Exam
  final Map<int, int> _examAnswers = {};
  bool _examSubmitted = false;

  List<Map<String, dynamic>> get _modules => List<Map<String, dynamic>>.from(
      (widget.course['modules_json'] as List?) ?? const []);
  List<Map<String, dynamic>> get _cases => List<Map<String, dynamic>>.from(
      (widget.course['cases_json'] as List?) ?? const []);
  List<Map<String, dynamic>> get _flashcards =>
      List<Map<String, dynamic>>.from(
          (widget.course['flashcards_json'] as List?) ?? const []);
  List<Map<String, dynamic>> get _exam => List<Map<String, dynamic>>.from(
      (widget.course['exam_json'] as List?) ?? const []);

  static const _rhythms = [
    (name: 'Normal Sinus Rhythm', hr: 78, bp: '120/78', spo2: 99, etco2: 38, pulse: true, shockable: false, mode: 'nsr'),
    (name: 'Sinus Bradycardia', hr: 44, bp: '86/54', spo2: 96, etco2: 35, pulse: true, shockable: false, mode: 'nsr'),
    (name: 'Sinus Tachycardia', hr: 132, bp: '108/68', spo2: 97, etco2: 32, pulse: true, shockable: false, mode: 'nsr'),
    (name: 'Ventricular Fibrillation (VF)', hr: 0, bp: '0/0', spo2: 72, etco2: 12, pulse: false, shockable: true, mode: 'vf'),
    (name: 'Pulseless VT (pVT)', hr: 190, bp: '0/0', spo2: 74, etco2: 14, pulse: false, shockable: true, mode: 'vt'),
    (name: 'Asystole', hr: 0, bp: '0/0', spo2: 68, etco2: 8, pulse: false, shockable: false, mode: 'flat'),
    (name: 'PEA (لا يوجد نبض رغم الموجة!)', hr: 88, bp: '0/0', spo2: 75, etco2: 11, pulse: false, shockable: false, mode: 'nsr'),
    (name: 'Atrial Fibrillation', hr: 126, bp: '112/70', spo2: 96, etco2: 36, pulse: true, shockable: false, mode: 'nsr'),
    (name: 'SVT', hr: 178, bp: '94/60', spo2: 95, etco2: 33, pulse: true, shockable: false, mode: 'nsr'),
    (name: 'Organized Rhythm (ROSC)', hr: 92, bp: '104/66', spo2: 95, etco2: 41, pulse: true, shockable: false, mode: 'nsr'),
  ];

  static const _teamRoles = {
    'قائد الفريق (Team Leader)': 'يوزع الأدوار، يراقب جودة CPR، يتخذ قرارات ACLS، ويضمن التواصل المغلق (Closed-Loop).',
    'الضاغط (Compressor)': 'ينفذ 100-120 ضغطة/دقيقة بعمق 5-6 سم وارتداد كامل، ويتبدل كل دقيقتين.',
    'إدارة مجرى الهواء (Airway)': 'يفتح مجرى الهواء، يهوّي بـ BVM (30:2 أو نفس كل 6 ثوانٍ بعد ETT) ويراقب EtCO2.',
    'مشغل AED / Monitor': 'يضع الأقطاب، يحلل النظم كل دقيقتين، يضمن الأمان (Clear!) ويعطي الصدمة عند اللزوم.',
    'الوريد والأدوية (IV/IO)': 'يفتح IV/IO ويجهز Epinephrine وAmiodarone ويدفع 20 mL ملحي بعد كل جرعة.',
    'المسجل (Recorder)': 'يضبط المؤقت كل دقيقتين ويوثق أوقات الصدمات والأدوية والـ Hs & Ts.',
  };

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
    _ecgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _ecgAnim.dispose();
    super.dispose();
  }

  void _recordCompressionTap() {
    final now = DateTime.now();
    setState(() {
      _compressionCount++;
      _tapTimes.add(now);
      _tapTimes.removeWhere((t) => now.difference(t).inSeconds > 5);
      if (_tapTimes.length >= 2) {
        final spanMs =
            _tapTimes.last.difference(_tapTimes.first).inMilliseconds;
        if (spanMs > 0) {
          _measuredCpm = (((_tapTimes.length - 1) * 60000) / spanMs).round();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          title: const Text(
            'إتقان الإنعاش القلبي الرئوي | CPR Mastery',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5),
          ),
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            indicatorColor: _gold,
            indicatorWeight: 3,
            labelColor: _goldLight,
            unselectedLabelColor: Colors.white,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
            tabs: const [
              Tab(text: 'الوحدات (8)'),
              Tab(text: 'مركز الإنعاش الحي'),
              Tab(text: 'الحالات (10)'),
              Tab(text: 'البطاقات (20)'),
              Tab(text: 'الاختبار والشهادة'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            _buildModulesTab(),
            _buildSimulatorTab(),
            _buildCasesTab(),
            _buildFlashcardsTab(),
            InteractiveExamWidget(
              course: widget.course,
              exam: _exam,
              certificateNote:
                  'شهادة إتمام تعليمية — أكاديمية لمحة الطبية (ليست اعتماداً رسمياً من AHA)',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModulesTab() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: _modules.length + 1,
      itemBuilder: (_, idx) {
        if (idx == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_navyDark, _navy, _blue]),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _gold.withValues(alpha: 0.7)),
            ),
            child: Text(
              'تنبيه أكاديمي: هذه الدورة تعليمية مبنية على أحدث إرشادات AHA (2020) وERC وILCOR، ولا تمنح اعتماد BLS/ACLS/PALS الرسمي ولا تغني عن التدريب العملي على دمى الإنعاش بإشراف مدرب معتمد.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.92),
                fontSize: 12,
                height: 1.5,
              ),
            ),
          );
        }
        final i = idx - 1;
        final m = _modules[i];
        final done = _completedModules.contains(i);
        final content = List<String>.from((m['content'] as List?) ?? const []);
        final pearls = List<String>.from((m['pearls'] as List?) ?? const []);
        final redFlags =
            List<String>.from((m['red_flags'] as List?) ?? const []);
        final refs = (m['references'] ?? '').toString();

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color:
                  done ? const Color(0xFF10B981) : _gold.withValues(alpha: 0.45),
            ),
          ),
          child: ExpansionTile(
            tilePadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: CircleAvatar(
              backgroundColor: done ? const Color(0xFF10B981) : _navyDark,
              child: Text(
                '${i + 1}',
                style: TextStyle(
                  color: done ? Colors.white : _goldLight,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            title: Text(
              (m['title'] ?? '').toString(),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: _navyDark,
                fontSize: 14,
              ),
            ),
            subtitle: Text(
              (m['summary'] ?? '').toString(),
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final p in content)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('• $p',
                            style: const TextStyle(fontSize: 13, height: 1.6)),
                      ),
                    if (pearls.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(top: 4),
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _gold.withValues(alpha: 0.5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('نقاط ذهبية (Clinical Pearls)',
                                style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: _navyDark,
                                    fontSize: 12.5)),
                            for (final x in pearls)
                              Text('★ $x',
                                  style: const TextStyle(
                                      fontSize: 12.2, height: 1.5)),
                          ],
                        ),
                      ),
                    ],
                    if (redFlags.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(top: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFEF4444)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('تحذيرات حرجة (Red Flags)',
                                style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF991B1B),
                                    fontSize: 12.5)),
                            for (final x in redFlags)
                              Text('⚠ $x',
                                  style: const TextStyle(
                                      fontSize: 12.2, height: 1.5)),
                          ],
                        ),
                      ),
                    ],
                    if (refs.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('المراجع: $refs',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.black54)),
                    ],
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: () => setState(() {
                        done
                            ? _completedModules.remove(i)
                            : _completedModules.add(i);
                      }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            done ? const Color(0xFF10B981) : _navyDark,
                        foregroundColor: Colors.white,
                      ),
                      icon: Icon(
                          done ? Icons.check_circle : Icons.check_circle_outline),
                      label: Text(
                          done ? 'تم إكمال الوحدة ✓' : 'تحديد الوحدة كمكتملة'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSimulatorTab() {
    final r = _rhythms[_selectedRhythm];
    final cpmGood = _measuredCpm >= 100 && _measuredCpm <= 120;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        // 1. Live Cardiac Monitor
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF050B14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold, width: 1.6),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.monitor_heart_rounded,
                      color: _goldLight, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      r.name,
                      style: const TextStyle(
                          color: _goldLight,
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: r.pulse
                          ? const Color(0xFF10B981).withValues(alpha: 0.25)
                          : const Color(0xFFEF4444).withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      r.pulse ? 'النبض: موجود ✓' : 'النبض: غائب ✕',
                      style: TextStyle(
                        color: r.pulse
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFFFCA5A5),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 46,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _ecgAnim,
                  builder: (_, __) => CustomPaint(
                    painter: _CprEcgPainter(
                      phase: _ecgAnim.value,
                      mode: r.mode,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _mStat('HR', '${r.hr}', const Color(0xFF22C55E)),
                  _mStat('BP', r.bp, const Color(0xFFF59E0B)),
                  _mStat('SpO2', '${r.spo2}%', const Color(0xFF38BDF8)),
                  _mStat('EtCO2', '${r.etco2}', const Color(0xFFEAB308)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Rhythm selector (10 rhythms)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(_rhythms.length, (i) {
              final sel = _selectedRhythm == i;
              return Padding(
                padding: const EdgeInsets.only(left: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() {
                    _selectedRhythm = i;
                    _aedAnalyzed = false;
                    _aedStatus = 'تم تغيير النظم — أعد التحليل بجهاز AED.';
                  }),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: sel ? _navyDark : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: sel ? _gold : Colors.black12),
                    ),
                    child: Text(
                      _rhythms[i].name,
                      style: TextStyle(
                        color: sel ? _goldLight : _navyDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 14),
        // 2. Virtual AED Simulator
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: _gold.withValues(alpha: 0.65)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'محاكي جهاز مزيل الرجفان الآلي (Virtual AED)',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _navyDark,
                      fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(_aedStatus,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _blue)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: () => setState(() {
                        _aedPower = true;
                        _aedStatus =
                            'الجهاز يعمل ✓ — الخطوة التالية: إلصاق الأقطاب على الصدر.';
                      }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            _aedPower ? const Color(0xFF10B981) : _navyDark,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('1. تشغيل Power'),
                    ),
                    ElevatedButton(
                      onPressed: !_aedPower
                          ? null
                          : () => setState(() {
                                _aedPads = true;
                                _aedStatus =
                                    'تم لصق الأقطاب ✓ — اضغط تحليل النظم (Analyze) دون لمس المريض.';
                              }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            _aedPads ? const Color(0xFF10B981) : _navy,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('2. إلصاق الأقطاب'),
                    ),
                    ElevatedButton(
                      onPressed: !_aedPads
                          ? null
                          : () => setState(() {
                                _aedAnalyzed = true;
                                _aedStatus = r.shockable
                                    ? '⚡ SHOCK ADVISED (${r.name}) — تأكد من ابتعاد الجميع (Clear!) واضغط Shock.'
                                    : '✕ NO SHOCK ADVISED (${r.name}) — الصدمة ممنوعة! استأنف CPR فوراً.';
                              }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _gold,
                        foregroundColor: _navyDark,
                      ),
                      child: const Text('3. تحليل Analyze'),
                    ),
                    ElevatedButton(
                      onPressed: (!_aedAnalyzed || !r.shockable)
                          ? null
                          : () => setState(() {
                                _selectedRhythm = 9; // ROSC
                                _aedAnalyzed = false;
                                _aedStatus =
                                    '✓ تم إعطاء الصدمة بأمان! استأنف الضغطات الصدرية فوراً لمدة دقيقتين.';
                              }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('4. صدمة SHOCK ⚡'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // 3. Chest Compression Trainer
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: _navyDark.withValues(alpha: 0.2)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                const Text(
                  'مدرب جودة الضغطات الصدرية (الهدف: 100-120 ضغطة/دقيقة)',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _navyDark,
                      fontSize: 13.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'السرعة الحالية: $_measuredCpm / دقيقة • عدد الضغطات: $_compressionCount',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: _measuredCpm == 0
                        ? Colors.black54
                        : cpmGood
                            ? const Color(0xFF047857)
                            : const Color(0xFFDC2626),
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _recordCompressionTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _navyDark,
                    foregroundColor: _goldLight,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.favorite_rounded),
                  label: const Text('اضغط بإيقاع منتظم (Chest Compression)',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // 4. Resuscitation Team Roles
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('محاكي أدوار فريق الإنعاش (Resuscitation Team):',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _navyDark,
                        fontSize: 13.5)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _teamRoles.keys.map((role) {
                    final sel = _selectedRole == role;
                    return InkWell(
                      onTap: () => setState(() => _selectedRole = role),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: sel ? _navyDark : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          role,
                          style: TextStyle(
                            color: sel ? _goldLight : _navyDark,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Text(
                  _teamRoles[_selectedRole] ?? '',
                  style: const TextStyle(fontSize: 12.5, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _mStat(String k, String v, Color c) => Column(
        children: [
          Text(k, style: TextStyle(color: c, fontSize: 10.5, fontWeight: FontWeight.w800)),
          Text(v, style: TextStyle(color: c, fontSize: 15, fontWeight: FontWeight.w900)),
        ],
      );

  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: _cases.length,
      itemBuilder: (_, idx) {
        final c = _cases[idx];
        final chosen = _caseAnswers[idx];
        final corr = (c['correct_index'] as num?)?.toInt() ?? 0;
        final opts = List<String>.from((c['options'] as List?) ?? const []);
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: _gold.withValues(alpha: 0.5)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text((c['title'] ?? '').toString(),
                    style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _navyDark,
                        fontSize: 14)),
                const SizedBox(height: 4),
                Text('${c['patient'] ?? ''} — ${c['vitals'] ?? ''}',
                    style: const TextStyle(fontSize: 12.2, color: Color(0xFF991B1B))),
                const SizedBox(height: 8),
                Text((c['question'] ?? '').toString(),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13)),
                const SizedBox(height: 8),
                for (var oi = 0; oi < opts.length; oi++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      onTap: () => setState(() => _caseAnswers[idx] = oi),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: chosen == null
                              ? Colors.white
                              : oi == corr
                                  ? const Color(0xFFD1FAE5)
                                  : chosen == oi
                                      ? const Color(0xFFFEE2E2)
                                      : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: chosen == oi ? _navyDark : Colors.black12),
                        ),
                        child: Text(opts[oi],
                            style: const TextStyle(fontSize: 12.5)),
                      ),
                    ),
                  ),
                if (chosen != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text((c['explanation'] ?? '').toString(),
                        style: const TextStyle(fontSize: 12.2, height: 1.5)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFlashcardsTab() {
    if (_flashcards.isEmpty) return const Center(child: Text('لا توجد بطاقات'));
    final tags = <String>{
      'الكل',
      ..._flashcards.map((f) => (f['tag'] ?? 'عام').toString())
    };
    final list = _fcTag == 'الكل'
        ? _flashcards
        : _flashcards
            .where((f) => (f['tag'] ?? 'عام').toString() == _fcTag)
            .toList();
    final safeIdx = _fcIndex.clamp(0, list.length - 1);
    final card = list[safeIdx];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: tags.map((t) {
                final sel = _fcTag == t;
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: InkWell(
                    onTap: () => setState(() {
                      _fcTag = t;
                      _fcIndex = 0;
                      _fcFlipped = false;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: sel ? _navyDark : Colors.white,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: sel ? _gold : Colors.black12),
                      ),
                      child: Text(t,
                          style: TextStyle(
                              color: sel ? _goldLight : _navyDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 12)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _fcFlipped = !_fcFlipped),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_navyDark, _navy, _blue]),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _gold, width: 1.6),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _fcFlipped
                          ? 'الإجابة المعتمدة'
                          : 'اضغط لقلب البطاقة (${safeIdx + 1}/${list.length})',
                      style: const TextStyle(
                          color: _goldLight,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      (_fcFlipped ? card['back'] : card['front']).toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          height: 1.6),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    _reviewCards.add(safeIdx);
                    _fcIndex = (safeIdx + 1) % list.length;
                    _fcFlipped = false;
                  }),
                  child: Text('للمراجعة (${_reviewCards.length})'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => setState(() {
                    _knownCards.add(safeIdx);
                    _fcIndex = (safeIdx + 1) % list.length;
                    _fcFlipped = false;
                  }),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _navyDark, foregroundColor: _goldLight),
                  child: Text('أعرف الإجابة (${_knownCards.length})'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExamTab() {
    var correctCount = 0;
    for (var i = 0; i < _exam.length; i++) {
      final ans = _examAnswers[i];
      final corr = (_exam[i]['correct_index'] as num?)?.toInt() ?? 0;
      if (ans != null && ans == corr) correctCount++;
    }
    final pct = _exam.isEmpty ? 0.0 : (correctCount / _exam.length) * 100;
    final passed = _examSubmitted && pct >= 70;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        if (_examSubmitted)
          Container(
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: passed
                    ? const [Color(0xFF064E3B), Color(0xFF047857)]
                    : const [Color(0xFF7F1D1D), Color(0xFF991B1B)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _gold, width: 1.5),
            ),
            child: Column(
              children: [
                Icon(
                  passed
                      ? Icons.workspace_premium_rounded
                      : Icons.refresh_rounded,
                  color: _goldLight,
                  size: 40,
                ),
                const SizedBox(height: 8),
                Text(
                  passed
                      ? 'مبروك! اجتزت اختبار CPR Mastery بنسبة ${pct.toStringAsFixed(0)}%'
                      : 'نتيجتك ${pct.toStringAsFixed(0)}% (النجاح من 70%)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15),
                ),
                if (passed)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'شهادة إتمام تعليمية — أكاديمية لمحة الطبية (ليست اعتماداً رسمياً من AHA)',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _goldLight, fontSize: 11.5),
                    ),
                  ),
              ],
            ),
          ),
        for (var i = 0; i < _exam.length; i++)
          Builder(builder: (_) {
            final q = _exam[i];
            final opts = List<String>.from((q['options'] as List?) ?? const []);
            final corr = (q['correct_index'] as num?)?.toInt() ?? 0;
            final sel = _examAnswers[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('${i + 1}. ${q['question'] ?? ''}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: _navyDark,
                            fontSize: 13.5)),
                    for (var oi = 0; oi < opts.length; oi++)
                      RadioListTile<int>(
                        dense: true,
                        value: oi,
                        groupValue: sel,
                        activeColor: _navyDark,
                        onChanged: _examSubmitted
                            ? null
                            : (v) => setState(() => _examAnswers[i] = v!),
                        title: Text(opts[oi],
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: _examSubmitted && oi == corr
                                  ? FontWeight.w900
                                  : FontWeight.normal,
                              color: _examSubmitted && oi == corr
                                  ? const Color(0xFF047857)
                                  : null,
                            )),
                      ),
                    if (_examSubmitted)
                      Text('التفسير: ${q['explanation'] ?? ''}',
                          style: const TextStyle(
                              fontSize: 11.8, color: Colors.black87)),
                  ],
                ),
              ),
            );
          }),
        ElevatedButton.icon(
          onPressed: () => setState(() {
            if (_examSubmitted) {
              _examSubmitted = false;
              _examAnswers.clear();
            } else {
              _examSubmitted = true;
            }
          }),
          style: ElevatedButton.styleFrom(
            backgroundColor: _navyDark,
            foregroundColor: _goldLight,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          icon: Icon(_examSubmitted ? Icons.refresh : Icons.check_circle),
          label: Text(
              _examSubmitted ? 'إعادة الاختبار' : 'اعتماد الإجابات وإصدار النتيجة',
              style: const TextStyle(fontWeight: FontWeight.w900)),
        ),
      ],
    );
  }
}

class _CprEcgPainter extends CustomPainter {
  final double phase;
  final String mode;

  _CprEcgPainter({required this.phase, required this.mode});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = mode == 'vf' || mode == 'vt'
          ? const Color(0xFFEF4444)
          : const Color(0xFF22C55E)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    final midY = size.height * 0.55;
    for (double x = 0; x <= size.width; x += 2) {
      double y = midY;
      if (mode == 'flat') {
        y = midY;
      } else if (mode == 'vf') {
        y = midY +
            math.sin((x * 0.14) + phase * 18) * 10 +
            math.cos((x * 0.27) + phase * 11) * 6;
      } else if (mode == 'vt') {
        y = midY + math.sin((x * 0.18) + phase * 20) * 16;
      } else {
        final t = ((x / size.width) * 3.0 + phase) % 1.0;
        if (t > 0.15 && t < 0.22) {
          y -= math.sin((t - 0.15) / 0.07 * math.pi) * 6;
        } else if (t >= 0.30 && t < 0.34) {
          y += 5;
        } else if (t >= 0.34 && t < 0.40) {
          y -= 20;
        } else if (t >= 0.40 && t < 0.45) {
          y += 8;
        } else if (t >= 0.55 && t < 0.72) {
          y -= math.sin((t - 0.55) / 0.17 * math.pi) * 9;
        }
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
  bool shouldRepaint(covariant _CprEcgPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.mode != mode;
}
