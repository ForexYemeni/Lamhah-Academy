import 'package:flutter/material.dart';
import 'interactive_exam_widget.dart';
import 'patient_assessment_data.dart';

/// الدورة 4: إتقان تقييم المريض والفحص السريري التمريضي الشامل
/// Lamhah Academy Imperial Navy & Gold Ultra-Luxury UI + Live GCS/MAP Tool + 30 Clinical Assessment Cases
class PatientAssessmentMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;

  const PatientAssessmentMasteryPage({super.key, required this.course});

  @override
  State<PatientAssessmentMasteryPage> createState() =>
      _PatientAssessmentMasteryPageState();
}

class _PatientAssessmentMasteryPageState
    extends State<PatientAssessmentMasteryPage>
    with TickerProviderStateMixin {
  static const _imperialDark = Color(0xFF050F1E);
  static const _imperialNavy = Color(0xFF0A1D38);
  static const _imperialBlue = Color(0xFF13345F);
  static const _gold = Color(0xFFD9B44A);
  static const _goldBright = Color(0xFFFBE698);
  static const _bg = Color(0xFFF1F5FA);

  late final TabController _tabs;

  final Set<int> _completedModules = {};
  final Map<int, int> _quickChecks = {};
  final Map<int, int> _caseAnswers = {};
  int _fcIndex = 0;
  bool _fcFlipped = false;
  String _fcTag = 'الكل';
  final Set<int> _knownCards = {};

  // Simulator state: 6 rounds x 5 cases = 30 cases
  int _selectedRoundIdx = 0;
  int _safetyScore = 0;
  final Map<String, bool> _caseDecision = {};
  final Map<String, bool> _caseCorrect = {};

  // Live Interactive GCS & MAP Calculator
  int _gcsE = 4;
  int _gcsV = 5;
  int _gcsM = 6;
  double _sbp = 110;
  double _dbp = 70;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  String _cKey(int r, int c) => '$r:$c';

  @override
  Widget build(BuildContext context) {
    final title = (widget.course['title'] ?? 'إتقان تقييم المريض والفحص السريري').toString();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _imperialDark,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '🔍 $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _goldBright, fontWeight: FontWeight.w900, fontSize: 14.5),
              ),
              const Text(
                'أكاديمية لمحة الطبية — الإصدار الإمبراطوري | حاسبة GCS/MAP + 30 حالة فحص سريري',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white70, fontSize: 10.5),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            indicatorColor: _gold,
            indicatorWeight: 3.4,
            labelColor: _goldBright,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.2),
            tabs: [
              Tab(text: '📚 الوحدات (${kPatientAssessmentModules.length})'),
              const Tab(text: '🩺 محاكي الفحص (30)'),
              Tab(text: '📋 الحالات (${kPatientAssessmentCases.length})'),
              Tab(text: '🃏 البطاقات (${kPatientAssessmentFlashcards.length})'),
              Tab(text: '🏆 الاختبار (${kPatientAssessmentExam.length})'),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              color: const Color(0xFFFFFBEB),
              child: const Text(
                '⚠️ تنبيه تعليمي طبي: هذه الدورة أداة تعليمية تدريبية ولا تغني عن التقييم السريري المباشر والإشراف الطبي المعتمد في المنشأة الصحية.',
                style: TextStyle(color: Color(0xFF92400E), fontSize: 10.5, fontWeight: FontWeight.w800),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _buildModulesTab(),
                  _buildAssessmentSimulatorTab(),
                  _buildCasesTab(),
                  _buildFlashcardsTab(),
                  InteractiveExamWidget(
                    course: widget.course,
                    exam: kPatientAssessmentExam,
                    certificateNote:
                        'شهادة إتمام تعليمية في تقييم المريض والفحص السريري التمريضي الشامل — أكاديمية لمحة الطبية (ليست اعتماداً وزارياً أو مهنياً رسمياً)',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===================== TAB 1: 15 IMPERIAL MODULES =====================
  Widget _buildModulesTab() {
    final progress = _completedModules.length / kPatientAssessmentModules.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [_imperialDark, _imperialNavy, _imperialBlue],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _gold, width: 1.8),
            boxShadow: [BoxShadow(color: _imperialDark.withValues(alpha: 0.34), blurRadius: 20, offset: const Offset(0, 9))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text('👑 مسار الفحص السريري الشامل من الرأس للقدم (15 وحدة)',
                        style: TextStyle(color: _goldBright, fontWeight: FontWeight.w900, fontSize: 14.5)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(color: _gold.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(99), border: Border.all(color: _gold)),
                    child: Text('${_completedModules.length} / ${kPatientAssessmentModules.length}',
                        style: const TextStyle(color: _goldBright, fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: progress, minHeight: 9, backgroundColor: Colors.white12, color: _gold),
              ),
            ],
          ),
        ),
        ...List.generate(kPatientAssessmentModules.length, (i) {
          final m = kPatientAssessmentModules[i];
          final done = _completedModules.contains(i);
          final numLabel = (i + 1).toString().padLeft(2, '0');
          final objectives = (m['objectives'] as List?) ?? [];
          final sections = (m['sections'] as List?)?.whereType<Map>().toList() ?? [];
          final table = m['comparison_table'] as Map?;
          final pearls = (m['clinical_pearls'] as List?) ?? [];
          final redFlags = (m['red_flags'] as List?) ?? [];
          final mistakes = (m['common_mistakes'] as List?) ?? [];
          final qc = m['quick_check'] as Map?;

          return Container(
            margin: const EdgeInsets.only(bottom: 13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: done ? Colors.green.shade500 : _gold.withValues(alpha: 0.65), width: done ? 1.8 : 1.3),
              boxShadow: [BoxShadow(color: _imperialDark.withValues(alpha: 0.07), blurRadius: 14, offset: const Offset(0, 5))],
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              leading: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: done ? [Colors.green.shade700, Colors.green.shade500] : [_imperialDark, _imperialBlue]),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _gold, width: 1.4),
                ),
                child: Text(numLabel, style: const TextStyle(color: _goldBright, fontWeight: FontWeight.w900, fontSize: 14.5)),
              ),
              title: Text(m['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.6, color: _imperialDark)),
              subtitle: Text('⏱️ ${m['duration']} • 📖 ${m['reference']}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(color: const Color(0xFFEEF3FA), borderRadius: BorderRadius.circular(13)),
                  child: Text(m['summary'].toString(), style: const TextStyle(fontSize: 12.6, height: 1.6, color: _imperialDark)),
                ),
                const SizedBox(height: 10),
                if (objectives.isNotEmpty) ...[
                  const Align(alignment: Alignment.centerRight, child: Text('🎯 الأهداف السريرية:', style: TextStyle(fontWeight: FontWeight.w900, color: _imperialNavy))),
                  ...objectives.map((o) => Padding(padding: const EdgeInsets.only(top: 3), child: Text('• $o', style: const TextStyle(fontSize: 12.2, height: 1.45)))),
                  const SizedBox(height: 10),
                ],
                ...sections.map((sec) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(color: const Color(0xFFFAFBFD), borderRadius: BorderRadius.circular(13), border: Border.all(color: _imperialBlue.withValues(alpha: 0.2))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sec['heading'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: _imperialBlue)),
                          const SizedBox(height: 5),
                          Text(sec['body'].toString(), style: const TextStyle(fontSize: 12.4, height: 1.6)),
                        ],
                      ),
                    )),
                if (table != null) _buildTable(table),
                if (pearls.isNotEmpty) _callout('💎 نقاط ذهبية (Clinical Pearls)', pearls, const Color(0xFFFFFBEB), const Color(0xFF9A6700)),
                if (redFlags.isNotEmpty) _callout('🚨 علامات خطر سريري (Red Flags)', redFlags, const Color(0xFFFEF2F2), const Color(0xFFB91C1C)),
                if (mistakes.isNotEmpty) _callout('⚠️ أخطاء فحص شائعة تجنبها', mistakes, const Color(0xFFF3F4F6), const Color(0xFF374151)),
                if (qc != null) _buildQuickCheck(i, qc),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() {
                      if (done) _completedModules.remove(i);
                      else _completedModules.add(i);
                    }),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: done ? Colors.green.shade700 : _imperialNavy,
                      foregroundColor: _goldBright,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                    ),
                    icon: Icon(done ? Icons.check_circle : Icons.verified_rounded),
                    label: Text(done ? 'تم إتقان الوحدة ✓' : 'تحديد الوحدة كمكتملة', style: const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTable(Map table) {
    final headers = (table['headers'] as List).map((e) => e.toString()).toList();
    final rows = (table['rows'] as List).whereType<List>().toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: _gold.withValues(alpha: 0.65))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(_imperialNavy),
          headingTextStyle: const TextStyle(color: _goldBright, fontWeight: FontWeight.w900, fontSize: 12),
          dataTextStyle: const TextStyle(color: _imperialDark, fontSize: 11.8),
          columns: headers.map((h) => DataColumn(label: Text(h))).toList(),
          rows: rows.map((r) => DataRow(cells: r.map((c) => DataCell(ConstrainedBox(constraints: const BoxConstraints(maxWidth: 210), child: Text(c.toString())))).toList())).toList(),
        ),
      ),
    );
  }

  Widget _callout(String title, List items, Color bg, Color fg) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(13), border: Border.all(color: fg.withValues(alpha: 0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: fg)),
          const SizedBox(height: 4),
          ...items.map((e) => Text('• $e', style: const TextStyle(fontSize: 12, height: 1.45))),
        ],
      ),
    );
  }

  Widget _buildQuickCheck(int idx, Map qc) {
    final opts = (qc['options'] as List).map((e) => e.toString()).toList();
    final correct = (qc['correct_index'] as num).toInt();
    final picked = _quickChecks[idx];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFEEF3FA), borderRadius: BorderRadius.circular(13)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('⚡ سؤال تحقق: ${qc['question']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: _imperialDark)),
          const SizedBox(height: 6),
          ...List.generate(opts.length, (i) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: InkWell(
                  onTap: () => setState(() => _quickChecks[idx] = i),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: picked == null ? Colors.white : (i == correct ? Colors.green.shade50 : (picked == i ? Colors.red.shade50 : Colors.white)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: picked != null && i == correct ? Colors.green : Colors.grey.shade300),
                    ),
                    child: Text(opts[i], style: const TextStyle(fontSize: 12.2)),
                  ),
                ),
              )),
          if (picked != null)
            Text('💡 ${qc['explanation']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _imperialDark)),
        ],
      ),
    );
  }

  // ===================== TAB 2: LIVE GCS/MAP + 30 ASSESSMENT CASES =====================
  Widget _buildAssessmentSimulatorTab() {
    final round = kPatientAssessmentSimulatorRounds[_selectedRoundIdx];
    final cases = (round['cases'] as List).cast<Map<String, dynamic>>();
    final totalDone = _caseDecision.length;
    final gcsTotal = _gcsE + _gcsV + _gcsM;
    final mapVal = (_sbp + 2 * _dbp) / 3;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Live Interactive GCS & MAP Clinical Calculator
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_imperialDark, _imperialNavy, _imperialBlue]),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _gold, width: 1.7),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('🧠 حاسبة غلاسكو (GCS) والضغط الوسطي (MAP) الحية',
                  style: TextStyle(color: _goldBright, fontWeight: FontWeight.w900, fontSize: 14.5)),
              const SizedBox(height: 10),
              Row(
                children: [
                  _metricBox(
                    'مجموع GCS',
                    '$gcsTotal / 15',
                    gcsTotal <= 8 ? '🚨 حماية مجرى الهواء (Intubate)' : (gcsTotal <= 12 ? '⚠️ تدهور متوسط' : '✅ وعي جيد'),
                  ),
                  const SizedBox(width: 8),
                  _metricBox(
                    'الضغط الوسطي MAP',
                    '${mapVal.toStringAsFixed(0)} mmHg',
                    mapVal < 65 ? '🚨 نقص تروية (< 65)' : '✅ تروية كافية (≥ 65)',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _intSlider('فتح العين (E): $_gcsE / 4', _gcsE, 1, 4, (v) => setState(() => _gcsE = v)),
              _intSlider('الاستجابة اللفظية (V): $_gcsV / 5', _gcsV, 1, 5, (v) => setState(() => _gcsV = v)),
              _intSlider('الاستجابة الحركية (M): $_gcsM / 6', _gcsM, 1, 6, (v) => setState(() => _gcsM = v)),
              Text('ضغط الدم: ${_sbp.toInt()}/${_dbp.toInt()} mmHg', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
              Slider(value: _sbp, min: 70, max: 200, activeColor: _gold, inactiveColor: Colors.white24, onChanged: (v) => setState(() => _sbp = v)),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. 30 Patient Assessment Cases
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _gold)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🩺 ${round['title']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _imperialDark)),
                  Text('${round['subtitle']} • المنجز: $totalDone / 30', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: _imperialNavy, borderRadius: BorderRadius.circular(12)),
                child: Text('🏆 $_safetyScore', style: const TextStyle(color: _goldBright, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(kPatientAssessmentSimulatorRounds.length, (rIdx) {
              final sel = _selectedRoundIdx == rIdx;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: InkWell(
                  onTap: () => setState(() => _selectedRoundIdx = rIdx),
                  borderRadius: BorderRadius.circular(13),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? _gold : _imperialNavy,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: _gold),
                    ),
                    child: Text('الجولة ${rIdx + 1} (5)',
                        style: TextStyle(color: sel ? _imperialDark : Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 12),

        ...List.generate(cases.length, (cIdx) {
          final c = cases[cIdx];
          final key = _cKey(_selectedRoundIdx, cIdx);
          final answered = _caseDecision.containsKey(key);
          final isRight = _caseCorrect[key] == true;
          final expectedSafe = c['safe'] == true;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: answered ? (isRight ? Colors.green : Colors.red) : _gold.withValues(alpha: 0.65), width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('👤 ${c['patient']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _imperialDark)),
                const SizedBox(height: 5),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFEEF3FA), borderRadius: BorderRadius.circular(10)),
                  child: Text('📋 القرار التمريضي المقترح: ${c['order']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: _imperialNavy)),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: answered
                            ? null
                            : () => setState(() {
                                  _caseDecision[key] = true;
                                  final ok = expectedSafe == true;
                                  _caseCorrect[key] = ok;
                                  _safetyScore += ok ? 10 : 0;
                                }),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700, foregroundColor: Colors.white),
                        child: const Text('✅ تقييم سليم', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: answered
                            ? null
                            : () => setState(() {
                                  _caseDecision[key] = false;
                                  final ok = expectedSafe == false;
                                  _caseCorrect[key] = ok;
                                  _safetyScore += ok ? 10 : 0;
                                }),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white),
                        child: const Text('⛔ خطأ سريري', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                if (answered) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: isRight ? Colors.green.shade50 : Colors.red.shade50, borderRadius: BorderRadius.circular(10)),
                    child: Text(c['fb'].toString(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _metricBox(String title, String val, String note) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _gold.withValues(alpha: 0.6)),
        ),
        child: Column(
          children: [
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 10.8)),
            Text(val, style: const TextStyle(color: _goldBright, fontWeight: FontWeight.w900, fontSize: 15)),
            Text(note, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 10.2, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _intSlider(String label, int val, int min, int max, ValueChanged<int> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
        Slider(
          value: val.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          activeColor: _gold,
          inactiveColor: Colors.white24,
          onChanged: (v) => onChanged(v.round()),
        ),
      ],
    );
  }

  // ===================== TAB 3: 10 CLINICAL CASES =====================
  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: kPatientAssessmentCases.length,
      itemBuilder: (ctx, i) {
        final c = kPatientAssessmentCases[i];
        final opts = (c['options'] as List).map((e) => e.toString()).toList();
        final correct = (c['correct_index'] as num).toInt();
        final picked = _caseAnswers[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _gold.withValues(alpha: 0.65))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.2, color: _imperialDark)),
              const SizedBox(height: 6),
              Text('👤 ${c['patient']}', style: const TextStyle(fontSize: 12.3, height: 1.45)),
              const SizedBox(height: 4),
              Text('💓 ${c['vitals']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _imperialBlue)),
              const Divider(height: 18),
              Text(c['question'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
              const SizedBox(height: 8),
              ...List.generate(opts.length, (idx) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      onTap: () => setState(() => _caseAnswers[i] = idx),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: picked == null ? Colors.white : (idx == correct ? Colors.green.shade50 : (picked == idx ? Colors.red.shade50 : Colors.white)),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: picked != null && idx == correct ? Colors.green : Colors.grey.shade300),
                        ),
                        child: Text(opts[idx], style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  )),
              if (picked != null) ...[
                const SizedBox(height: 6),
                Text('💡 ${c['explanation']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _imperialDark)),
                const SizedBox(height: 4),
                Text('💎 ${c['pearl']}', style: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w800, color: Color(0xFF9A6700))),
              ],
            ],
          ),
        );
      },
    );
  }

  // ===================== TAB 4: 20 FLASHCARDS =====================
  Widget _buildFlashcardsTab() {
    final tags = ['الكل', ...{for (final f in kPatientAssessmentFlashcards) f['tag'].toString()}];
    final filtered = _fcTag == 'الكل' ? kPatientAssessmentFlashcards : kPatientAssessmentFlashcards.where((f) => f['tag'] == _fcTag).toList();
    final safeIdx = _fcIndex.clamp(0, filtered.length - 1);
    final card = filtered[safeIdx];
    final cardId = (card['id'] as num).toInt();
    final mastered = _knownCards.contains(cardId);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: tags.map((t) => Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: InkWell(
                    onTap: () => setState(() { _fcTag = t; _fcIndex = 0; _fcFlipped = false; }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(color: _fcTag == t ? _gold : _imperialNavy, borderRadius: BorderRadius.circular(12)),
                      child: Text(t, style: TextStyle(color: _fcTag == t ? _imperialDark : Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                    ),
                  ),
                )).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Text('بطاقة ${safeIdx + 1} من ${filtered.length} • المتقنة: ${_knownCards.length} / ${kPatientAssessmentFlashcards.length}',
            textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, color: _imperialDark)),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setState(() => _fcFlipped = !_fcFlipped),
          child: Container(
            constraints: const BoxConstraints(minHeight: 235),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: _fcFlipped ? [const Color(0xFF064E3B), const Color(0xFF047857)] : [_imperialDark, _imperialNavy, _imperialBlue]),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _gold, width: 1.7),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_fcFlipped ? '💡 الإجابة السريرية' : '❓ اضغط لقلب البطاقة (${card['tag']})', style: const TextStyle(color: _goldBright, fontWeight: FontWeight.w900)),
                const SizedBox(height: 14),
                Text((_fcFlipped ? card['back'] : card['front']).toString(),
                    textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15.5, height: 1.55)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: OutlinedButton(onPressed: safeIdx > 0 ? () => setState(() { _fcIndex--; _fcFlipped = false; }) : null, child: const Text('السابقة'))),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: () => setState(() {
                  if (mastered) _knownCards.remove(cardId);
                  else _knownCards.add(cardId);
                }),
                style: ElevatedButton.styleFrom(backgroundColor: mastered ? Colors.green.shade700 : _gold, foregroundColor: mastered ? Colors.white : _imperialDark),
                child: Text(mastered ? 'متقنة ✓' : 'أتقنتها'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(onPressed: safeIdx < filtered.length - 1 ? () => setState(() { _fcIndex++; _fcFlipped = false; }) : null, child: const Text('التالية'))),
          ],
        ),
      ],
    );
  }
}
