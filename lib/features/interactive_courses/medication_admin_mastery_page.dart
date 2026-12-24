import 'package:flutter/material.dart';
import 'interactive_exam_widget.dart';
import 'structured_lesson_view.dart';
import 'medication_admin_data.dart';

/// الدورة 2: إعطاء الأدوية وسلامة الدواء التمريضية الشاملة
/// Royal Emerald & Platinum Gold Luxury Design + Live Dose/IV Calculator + 30 Safety Cases
class MedicationAdminMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;

  const MedicationAdminMasteryPage({super.key, required this.course});

  @override
  State<MedicationAdminMasteryPage> createState() =>
      _MedicationAdminMasteryPageState();
}

class _MedicationAdminMasteryPageState extends State<MedicationAdminMasteryPage>
    with TickerProviderStateMixin {
  // Unique Ultra-Luxury Palette: Royal Emerald & Platinum Gold
  static const _emeraldDark = Color(0xFF031C19);
  static const _emerald = Color(0xFF06332D);
  static const _emeraldMid = Color(0xFF0A4D43);
  static const _gold = Color(0xFFE5C158);
  static const _goldLight = Color(0xFFFBF0B2);
  static const _surface = Color(0xFFF2F7F6);

  late final TabController _tabs;

  // Modules, Cases, Flashcards state
  final Set<int> _completedModules = {};
  final Map<int, int> _quickChecks = {};
  final Map<int, int> _caseAnswers = {};
  int _fcIndex = 0;
  bool _fcFlipped = false;
  String _fcTag = 'الكل';
  final Set<int> _knownCards = {};

  // Simulator State: 6 Rounds x 5 Medication Orders = 30 Real Cases
  int _selectedRoundIdx = 0;
  int _safetyScore = 0;
  final Map<String, bool> _caseDecision = {};
  final Map<String, bool> _caseCorrect = {};

  // Live Interactive Dose & IV Drip Calculator State
  double _desiredDose = 500; // mg
  double _onHandDose = 250; // mg
  double _vehicleVol = 5; // mL
  double _ivVolume = 1000; // mL
  double _ivHours = 8; // hr
  int _dropFactor = 20; // gtt/mL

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
    final title = (widget.course['title'] ?? 'إعطاء الأدوية وسلامة الدواء التمريضية').toString();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _surface,
        appBar: AppBar(
          backgroundColor: _emeraldDark,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '💊 $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14.5),
              ),
              const Text(
                'أكاديمية لمحة الطبية — إصدار الزمرد الملكي | حاسبة جرعات + 30 حالة دوائية',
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
            indicatorWeight: 3.2,
            labelColor: _goldLight,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.2),
            tabs: [
              Tab(text: '📚 الوحدات (${kMedAdminModules.length})'),
              const Tab(text: '🧪 محاكي الدواء (30)'),
              Tab(text: '🩺 الحالات (${kMedAdminCases.length})'),
              Tab(text: '🃏 البطاقات (${kMedAdminFlashcards.length})'),
              Tab(text: '🏆 الاختبار (${kMedAdminExam.length})'),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFFFEF9E7), Color(0xFFFDF2E9)]),
              ),
              child: const Text(
                '⚠️ تنبيه تعليمي طبي: هذه الدورة أداة تعليمية تدريبية ولا تغني عن بروتوكولات الصيدلية السريرية أو التحقق المزدوج الفعلي داخل المنشأة الصحية.',
                style: TextStyle(color: Color(0xFF7D5A00), fontSize: 10.5, fontWeight: FontWeight.w800),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _buildModulesTab(),
                  _buildMedSimulatorTab(),
                  _buildCasesTab(),
                  _buildFlashcardsTab(),
                  InteractiveExamWidget(
                    course: widget.course,
                    exam: kMedAdminExam,
                    certificateNote:
                        'شهادة إتمام تعليمية في إعطاء الأدوية وسلامة الدواء التمريضية — أكاديمية لمحة الطبية (ليست اعتماداً وزارياً أو مهنياً رسمياً)',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===================== TAB 1: 15 ULTRA-LUXURY MODULES =====================
  Widget _buildModulesTab() {
    final progress = _completedModules.length / kMedAdminModules.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [_emeraldDark, _emerald, _emeraldMid],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _gold, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: _emeraldDark.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('👑 مسار إتقان سلامة الدواء (15 وحدة)',
                      style: TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 15)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _gold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: _gold),
                    ),
                    child: Text('${_completedModules.length} / ${kMedAdminModules.length}',
                        style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 9,
                  backgroundColor: Colors.white12,
                  color: _gold,
                ),
              ),
            ],
          ),
        ),
        ...List.generate(kMedAdminModules.length, (i) {
          final m = kMedAdminModules[i];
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
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: done ? Colors.green.shade500 : _gold.withValues(alpha: 0.55),
                width: done ? 1.8 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: _emeraldDark.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              leading: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: done ? [Colors.green.shade700, Colors.green.shade500] : [_emeraldDark, _emeraldMid],
                  ),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: _gold, width: 1.2),
                ),
                child: Text(numLabel, style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14)),
              ),
              title: Text(m['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _emeraldDark)),
              subtitle: Text('⏱️ ${m['duration']} • 📖 ${m['reference']}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(color: const Color(0xFFEDF6F4), borderRadius: BorderRadius.circular(13)),
                  child: StructuredLessonView(text: m['summary'].toString()),
                ),
                const SizedBox(height: 10),
                if (objectives.isNotEmpty) ...[
                  const Align(alignment: Alignment.centerRight, child: Text('🎯 الأهداف السريرية:', style: TextStyle(fontWeight: FontWeight.w900, color: _emerald))),
                  ...objectives.map((o) => Padding(padding: const EdgeInsets.only(top: 3), child: Text('• $o', style: const TextStyle(fontSize: 12.2, height: 1.45)))),
                  const SizedBox(height: 10),
                ],
                ...sections.map((sec) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(color: const Color(0xFFFAFDFC), borderRadius: BorderRadius.circular(13), border: Border.all(color: _emeraldMid.withValues(alpha: 0.2))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sec['heading'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: _emeraldMid)),
                          const SizedBox(height: 5),
                          StructuredLessonView(text: sec['body'].toString()),
                        ],
                      ),
                    )),
                if (table != null) _buildTable(table),
                if (pearls.isNotEmpty) _callout('💎 نقاط ذهبية (Clinical Pearls)', pearls, const Color(0xFFFFFBEB), const Color(0xFF9A6700)),
                if (redFlags.isNotEmpty) _callout('🚨 علامات خطر دوائي (Red Flags)', redFlags, const Color(0xFFFEF2F2), const Color(0xFFB91C1C)),
                if (mistakes.isNotEmpty) _callout('⚠️ أخطاء قاتلة تجنبها', mistakes, const Color(0xFFF3F4F6), const Color(0xFF374151)),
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
                      backgroundColor: done ? Colors.green.shade700 : _emerald,
                      foregroundColor: _goldLight,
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
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: _gold.withValues(alpha: 0.6))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(_emerald),
          headingTextStyle: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 12),
          dataTextStyle: const TextStyle(color: _emeraldDark, fontSize: 11.8),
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
      decoration: BoxDecoration(color: const Color(0xFFE8F5F3), borderRadius: BorderRadius.circular(13)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('⚡ سؤال تحقق: ${qc['question']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: _emeraldDark)),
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
            Text('💡 ${qc['explanation']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _emeraldDark)),
        ],
      ),
    );
  }

  // ===================== TAB 2: LIVE CALCULATOR + 30 MED SAFETY CASES =====================
  Widget _buildMedSimulatorTab() {
    final round = kMedAdminSimulatorRounds[_selectedRoundIdx];
    final cases = (round['cases'] as List).cast<Map<String, dynamic>>();
    final totalDone = _caseDecision.length;
    final calcDoseMl = (_desiredDose / _onHandDose) * _vehicleVol;
    final calcMlHr = _ivVolume / _ivHours;
    final calcGttMin = (_ivVolume * _dropFactor) / (_ivHours * 60);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Ultra-Luxury Interactive Smart Pump, Graduated Syringe & Dose Lab
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [_emeraldDark, _emerald, _emeraldMid],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _gold, width: 1.8),
            boxShadow: [
              BoxShadow(
                color: _emeraldDark.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _gold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _gold.withValues(alpha: 0.5)),
                    ),
                    child: const Icon(Icons.medication_liquid_rounded, color: _goldLight, size: 22),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('مختبر المضخة الذكية والمحقنة التفاعلي الحي',
                            style: TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14.5)),
                        Text('محاكاة فورية للسحب بالمحقنة وبرمجة مضخة التسريب الوريدي (ISMP Safe Lab)',
                            style: TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Live Smart Pump Digital Readout
              Row(
                children: [
                  _calcBox('السحب بالمحقنة', '${calcDoseMl.toStringAsFixed(1)} mL'),
                  const SizedBox(width: 8),
                  _calcBox('معدل المضخة', '${calcMlHr.toStringAsFixed(0)} mL/hr'),
                  const SizedBox(width: 8),
                  _calcBox('التنقيط اليدوي', '${calcGttMin.toStringAsFixed(0)} gtt/min'),
                ],
              ),
              const SizedBox(height: 12),
              // Visual Graduated Syringe Bar (0 - 10 mL live fill)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _gold.withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('💉 مؤشر المحقنة الحي (D ÷ H × V)',
                            style: TextStyle(color: _goldLight, fontSize: 11.5, fontWeight: FontWeight.w800)),
                        Text(
                          calcDoseMl > 10
                              ? '⚠️ الحجم (${calcDoseMl.toStringAsFixed(1)} mL) يتطلب محقنة 20 mL أو تخفيف IV!'
                              : '✅ جاهز للسحب: ${calcDoseMl.toStringAsFixed(1)} mL',
                          style: TextStyle(
                            color: calcDoseMl > 10 ? Colors.amberAccent : const Color(0xFF6EE7B7),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (calcDoseMl / 10).clamp(0.05, 1.0),
                        minHeight: 10,
                        backgroundColor: Colors.white12,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          calcDoseMl > 10 ? Colors.amberAccent : const Color(0xFF34D399),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _sliderRow('المطلوب (D): ${_desiredDose.toInt()} mg', _desiredDose, 100, 1500, (v) => setState(() => _desiredDose = v)),
              _sliderRow('المتوفر (H): ${_onHandDose.toInt()} mg في ${_vehicleVol.toInt()} mL', _onHandDose, 100, 1000, (v) => setState(() => _onHandDose = v)),
              _sliderRow('حجم المحلول: ${_ivVolume.toInt()} mL', _ivVolume, 250, 2000, (v) => setState(() => _ivVolume = v)),
              _sliderRow('زمن التسريب: ${_ivHours.toInt()} ساعات (عامل التقطير ${_dropFactor.toInt()} gtt/mL)', _ivHours, 1, 24, (v) => setState(() => _ivHours = v)),
              const SizedBox(height: 6),
              // Drop Factor Selector Pills (10, 15, 20, 60 gtt/mL)
              Row(
                children: [
                  const Text('عامل التقطير:', style: TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  ...[10.0, 15.0, 20.0, 60.0].map((df) {
                    final active = _dropFactor == df;
                    return Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: InkWell(
                        onTap: () => setState(() => _dropFactor = df),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: active ? _gold : Colors.white12,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            df == 60 ? '60 (Micro)' : '${df.toInt()}',
                            style: TextStyle(
                              color: active ? _emeraldDark : Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. 30 Medication Safety Simulator Header & Round Selector
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _gold)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🧪 ${round['title']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _emeraldDark)),
                  Text('${round['subtitle']} • المنجز: $totalDone / 30', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: _emerald, borderRadius: BorderRadius.circular(12)),
                child: Text('🏆 $_safetyScore', style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(kMedAdminSimulatorRounds.length, (rIdx) {
              final sel = _selectedRoundIdx == rIdx;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: InkWell(
                  onTap: () => setState(() => _selectedRoundIdx = rIdx),
                  borderRadius: BorderRadius.circular(13),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? _gold : _emerald,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: _gold),
                    ),
                    child: Text('الجولة ${rIdx + 1} (5)',
                        style: TextStyle(color: sel ? _emeraldDark : Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 12),

        // 5 Medication Orders in Selected Round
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
              border: Border.all(color: answered ? (isRight ? Colors.green : Colors.red) : _gold.withValues(alpha: 0.55), width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('👤 ${c['patient']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _emeraldDark)),
                const SizedBox(height: 5),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFEDF6F4), borderRadius: BorderRadius.circular(10)),
                  child: Text('📋 الأمر الطبي: ${c['order']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: _emerald)),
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
                        child: const Text('✅ إعطاء بأمان', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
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
                        child: const Text('⛔ إيقاف (Hold)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                if (answered) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isRight ? Colors.green.shade50 : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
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

  Widget _calcBox(String label, String val) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _gold.withValues(alpha: 0.6)),
        ),
        child: Column(
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10.2)),
            const SizedBox(height: 2),
            Text(val, style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _sliderRow(String label, double value, double min, double max, ValueChanged<double> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
        Slider(value: value, min: min, max: max, divisions: 20, activeColor: _gold, inactiveColor: Colors.white24, onChanged: onChanged),
      ],
    );
  }

  // ===================== TAB 3: 10 CLINICAL CASES =====================
  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: kMedAdminCases.length,
      itemBuilder: (ctx, i) {
        final c = kMedAdminCases[i];
        final opts = (c['options'] as List).map((e) => e.toString()).toList();
        final correct = (c['correct_index'] as num).toInt();
        final picked = _caseAnswers[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _gold.withValues(alpha: 0.6))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.2, color: _emeraldDark)),
              const SizedBox(height: 6),
              Text('👤 ${c['patient']}', style: const TextStyle(fontSize: 12.3, height: 1.45)),
              const SizedBox(height: 4),
              Text('💓 ${c['vitals']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _emeraldMid)),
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
                Text('💡 ${c['explanation']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _emeraldDark)),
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
    final tags = ['الكل', ...{for (final f in kMedAdminFlashcards) f['tag'].toString()}];
    final filtered = _fcTag == 'الكل' ? kMedAdminFlashcards : kMedAdminFlashcards.where((f) => f['tag'] == _fcTag).toList();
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
                      decoration: BoxDecoration(color: _fcTag == t ? _gold : _emerald, borderRadius: BorderRadius.circular(12)),
                      child: Text(t, style: TextStyle(color: _fcTag == t ? _emeraldDark : Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                    ),
                  ),
                )).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Text('بطاقة ${safeIdx + 1} من ${filtered.length} • المتقنة: ${_knownCards.length} / ${kMedAdminFlashcards.length}',
            textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, color: _emeraldDark)),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setState(() => _fcFlipped = !_fcFlipped),
          child: Container(
            constraints: const BoxConstraints(minHeight: 235),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: _fcFlipped ? [const Color(0xFF14532D), const Color(0xFF166534)] : [_emeraldDark, _emerald, _emeraldMid]),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _gold, width: 1.6),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_fcFlipped ? '💡 الإجابة الدوائية الآمنة' : '❓ اضغط لقلب البطاقة (${card['tag']})', style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900)),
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
                style: ElevatedButton.styleFrom(backgroundColor: mastered ? Colors.green.shade700 : _gold, foregroundColor: mastered ? Colors.white : _emeraldDark),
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
