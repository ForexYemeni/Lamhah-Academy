import 'package:flutter/material.dart';
import 'interactive_exam_widget.dart';
import 'emergency_nursing_data.dart';

/// الدورة 5: تمريض الطوارئ والفرز والاستجابة الحرجة
/// Lamhah Academy Signature Royal Palette (Deep Navy & Radiant Gold) + Ultra-Luxury Design + Live Parkland Burn Calculator + 30 ER Cases
class EmergencyNursingMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;

  const EmergencyNursingMasteryPage({super.key, required this.course});

  @override
  State<EmergencyNursingMasteryPage> createState() =>
      _EmergencyNursingMasteryPageState();
}

class _EmergencyNursingMasteryPageState
    extends State<EmergencyNursingMasteryPage>
    with TickerProviderStateMixin {
  // Lamhah Academy Signature Colors (Unchanged Official Brand Palette)
  static const _navyDark = Color(0xFF061326);
  static const _navy = Color(0xFF0B2242);
  static const _navyBright = Color(0xFF133B6E);
  static const _gold = Color(0xFFD4AF37);
  static const _goldLight = Color(0xFFF7DC6F);
  static const _surface = Color(0xFFF3F6FB);

  late final TabController _tabs;

  final Set<int> _completedModules = {};
  final Map<int, int> _quickChecks = {};
  final Map<int, int> _caseAnswers = {};
  int _fcIndex = 0;
  bool _fcFlipped = false;
  String _fcTag = 'الكل';
  final Set<int> _knownCards = {};

  // Simulator state: 6 rounds x 5 cases = 30 ER cases
  int _selectedRoundIdx = 0;
  int _rescueScore = 0;
  final Map<String, bool> _caseDecision = {};
  final Map<String, bool> _caseCorrect = {};

  // Live Interactive Parkland Burn Formula Calculator
  double _burnWeightKg = 70;
  double _burnTbsa = 30;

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
    final title = (widget.course['title'] ?? 'تمريض الطوارئ والفرز والحالات الحرجة').toString();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _surface,
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '🚨 $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14.5),
              ),
              const Text(
                'أكاديمية لمحة الطبية — الهوية الملكية | حاسبة Parkland + 30 حالة طوارئ وفرز',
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
            labelColor: _goldLight,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.2),
            tabs: [
              Tab(text: '📚 الوحدات (${kEmergencyNursingModules.length})'),
              const Tab(text: '🚑 محاكي الطوارئ (30)'),
              Tab(text: '🩺 الحالات (${kEmergencyNursingCases.length})'),
              Tab(text: '🃏 البطاقات (${kEmergencyNursingFlashcards.length})'),
              Tab(text: '🏆 الاختبار (${kEmergencyNursingExam.length})'),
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
                '⚠️ تنبيه تعليمي طبي: هذه الدورة أداة تعليمية تدريبية في تمريض الطوارئ ولا تغني عن الإشراف السريري وبروتوكولات الطوارئ المعتمدة في المنشأة الصحية.',
                style: TextStyle(color: Color(0xFF92400E), fontSize: 10.5, fontWeight: FontWeight.w800),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _buildModulesTab(),
                  _buildErSimulatorTab(),
                  _buildCasesTab(),
                  _buildFlashcardsTab(),
                  InteractiveExamWidget(
                    course: widget.course,
                    exam: kEmergencyNursingExam,
                    certificateNote:
                        'شهادة إتمام تعليمية في تمريض الطوارئ والفرز والحالات الحرجة — أكاديمية لمحة الطبية (ليست اعتماداً وزارياً أو مهنياً رسمياً)',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===================== TAB 1: 15 ULTRA-LUXURY LAMHAH MODULES =====================
  Widget _buildModulesTab() {
    final progress = _completedModules.length / kEmergencyNursingModules.length;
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
              colors: [_navyDark, _navy, _navyBright],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _gold, width: 1.9),
            boxShadow: [BoxShadow(color: _navyDark.withValues(alpha: 0.35), blurRadius: 22, offset: const Offset(0, 10))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text('👑 مسار تمريض الطوارئ والإنقاذ الحرج (15 وحدة)',
                        style: TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14.5)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(color: _gold.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(99), border: Border.all(color: _gold)),
                    child: Text('${_completedModules.length} / ${kEmergencyNursingModules.length}',
                        style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 12)),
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
        ...List.generate(kEmergencyNursingModules.length, (i) {
          final m = kEmergencyNursingModules[i];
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
              boxShadow: [BoxShadow(color: _navyDark.withValues(alpha: 0.08), blurRadius: 14, offset: const Offset(0, 5))],
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              leading: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: done ? [Colors.green.shade700, Colors.green.shade500] : [_navyDark, _navyBright]),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _gold, width: 1.4),
                ),
                child: Text(numLabel, style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14.5)),
              ),
              title: Text(m['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.6, color: _navyDark)),
              subtitle: Text('⏱️ ${m['duration']} • 📖 ${m['reference']}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(color: const Color(0xFFEEF4FC), borderRadius: BorderRadius.circular(13)),
                  child: Text(m['summary'].toString(), style: const TextStyle(fontSize: 12.6, height: 1.6, color: _navyDark)),
                ),
                const SizedBox(height: 10),
                if (objectives.isNotEmpty) ...[
                  const Align(alignment: Alignment.centerRight, child: Text('🎯 الأهداف السريرية:', style: TextStyle(fontWeight: FontWeight.w900, color: _navy))),
                  ...objectives.map((o) => Padding(padding: const EdgeInsets.only(top: 3), child: Text('• $o', style: const TextStyle(fontSize: 12.2, height: 1.45)))),
                  const SizedBox(height: 10),
                ],
                ...sections.map((sec) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(color: const Color(0xFFFAFBFD), borderRadius: BorderRadius.circular(13), border: Border.all(color: _navyBright.withValues(alpha: 0.2))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sec['heading'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: _navyBright)),
                          const SizedBox(height: 5),
                          Text(sec['body'].toString(), style: const TextStyle(fontSize: 12.4, height: 1.6)),
                        ],
                      ),
                    )),
                if (table != null) _buildTable(table),
                if (pearls.isNotEmpty) _callout('💎 نقاط ذهبية (Clinical Pearls)', pearls, const Color(0xFFFFFBEB), const Color(0xFF9A6700)),
                if (redFlags.isNotEmpty) _callout('🚨 علامات خطر قاتلة (Red Flags)', redFlags, const Color(0xFFFEF2F2), const Color(0xFFB91C1C)),
                if (mistakes.isNotEmpty) _callout('⚠️ أخطاء طوارئ شائعة تجنبها', mistakes, const Color(0xFFF3F4F6), const Color(0xFF374151)),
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
                      backgroundColor: done ? Colors.green.shade700 : _navy,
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
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: _gold.withValues(alpha: 0.65))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(_navy),
          headingTextStyle: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 12),
          dataTextStyle: const TextStyle(color: _navyDark, fontSize: 11.8),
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
      decoration: BoxDecoration(color: const Color(0xFFEEF4FC), borderRadius: BorderRadius.circular(13)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('⚡ سؤال تحقق: ${qc['question']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: _navyDark)),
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
            Text('💡 ${qc['explanation']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _navyDark)),
        ],
      ),
    );
  }

  // ===================== TAB 2: LIVE PARKLAND BURN CALC + 30 ER CASES =====================
  Widget _buildErSimulatorTab() {
    final round = kEmergencyNursingSimulatorRounds[_selectedRoundIdx];
    final cases = (round['cases'] as List).cast<Map<String, dynamic>>();
    final totalDone = _caseDecision.length;
    final total24h = 4 * _burnWeightKg * _burnTbsa;
    final first8h = total24h / 2;
    final rate8h = first8h / 8;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Live Interactive Parkland Burn Formula Calculator
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_navyDark, _navy, _navyBright]),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _gold, width: 1.7),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('🔥 حاسبة سوائل الحروق الحية (Parkland Formula)',
                  style: TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14.5)),
              const SizedBox(height: 10),
              Row(
                children: [
                  _calcBox('إجمالي 24 ساعة', '${total24h.toInt()} mL'),
                  const SizedBox(width: 8),
                  _calcBox('أول 8 ساعات (50%)', '${first8h.toInt()} mL'),
                  const SizedBox(width: 8),
                  _calcBox('معدل المضخة', '${rate8h.toInt()} mL/hr'),
                ],
              ),
              const SizedBox(height: 10),
              Text('وزن المصاب: ${_burnWeightKg.toInt()} kg', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
              Slider(value: _burnWeightKg, min: 20, max: 140, activeColor: _gold, inactiveColor: Colors.white24, onChanged: (v) => setState(() => _burnWeightKg = v)),
              Text('مساحة الحرق (%TBSA): ${_burnTbsa.toInt()}%', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
              Slider(value: _burnTbsa, min: 10, max: 90, activeColor: _gold, inactiveColor: Colors.white24, onChanged: (v) => setState(() => _burnTbsa = v)),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. 30 Emergency & Triage Simulator Cases
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _gold)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🚑 ${round['title']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _navyDark)),
                  Text('${round['subtitle']} • المنجز: $totalDone / 30', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(12)),
                child: Text('🏆 $_rescueScore', style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(kEmergencyNursingSimulatorRounds.length, (rIdx) {
              final sel = _selectedRoundIdx == rIdx;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: InkWell(
                  onTap: () => setState(() => _selectedRoundIdx = rIdx),
                  borderRadius: BorderRadius.circular(13),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? _gold : _navy,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: _gold),
                    ),
                    child: Text('الجولة ${rIdx + 1} (5)',
                        style: TextStyle(color: sel ? _navyDark : Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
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
                Text('👤 ${c['patient']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _navyDark)),
                const SizedBox(height: 5),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFEEF4FC), borderRadius: BorderRadius.circular(10)),
                  child: Text('📋 التدخل المقترح: ${c['order']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: _navy)),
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
                                  _rescueScore += ok ? 10 : 0;
                                }),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700, foregroundColor: Colors.white),
                        child: const Text('✅ تدخل منقذ', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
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
                                  _rescueScore += ok ? 10 : 0;
                                }),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white),
                        child: const Text('⛔ خطأ قاتل', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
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
            Text(val, style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 12.8)),
          ],
        ),
      ),
    );
  }

  // ===================== TAB 3: 10 CLINICAL CASES =====================
  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: kEmergencyNursingCases.length,
      itemBuilder: (ctx, i) {
        final c = kEmergencyNursingCases[i];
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
              Text(c['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.2, color: _navyDark)),
              const SizedBox(height: 6),
              Text('👤 ${c['patient']}', style: const TextStyle(fontSize: 12.3, height: 1.45)),
              const SizedBox(height: 4),
              Text('💓 ${c['vitals']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _navyBright)),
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
                Text('💡 ${c['explanation']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _navyDark)),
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
    final tags = ['الكل', ...{for (final f in kEmergencyNursingFlashcards) f['tag'].toString()}];
    final filtered = _fcTag == 'الكل' ? kEmergencyNursingFlashcards : kEmergencyNursingFlashcards.where((f) => f['tag'] == _fcTag).toList();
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
                      decoration: BoxDecoration(color: _fcTag == t ? _gold : _navy, borderRadius: BorderRadius.circular(12)),
                      child: Text(t, style: TextStyle(color: _fcTag == t ? _navyDark : Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                    ),
                  ),
                )).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Text('بطاقة ${safeIdx + 1} من ${filtered.length} • المتقنة: ${_knownCards.length} / ${kEmergencyNursingFlashcards.length}',
            textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, color: _navyDark)),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setState(() => _fcFlipped = !_fcFlipped),
          child: Container(
            constraints: const BoxConstraints(minHeight: 235),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: _fcFlipped ? [const Color(0xFF064E3B), const Color(0xFF047857)] : [_navyDark, _navy, _navyBright]),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _gold, width: 1.7),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_fcFlipped ? '💡 الإجابة الطارئة' : '❓ اضغط لقلب البطاقة (${card['tag']})', style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900)),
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
                style: ElevatedButton.styleFrom(backgroundColor: mastered ? Colors.green.shade700 : _gold, foregroundColor: mastered ? Colors.white : _navyDark),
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
