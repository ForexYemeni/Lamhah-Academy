import 'package:flutter/material.dart';
import 'interactive_exam_widget.dart';
import 'iv_therapy_data.dart';

/// الدورة 3: إتقان القسطرة الوريدية والسوائل ونقل الدم
/// Lamhah Academy Signature Royal Palette (Deep Navy + Radiant Gold + Medical Sapphire)
class IvTherapyMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;

  const IvTherapyMasteryPage({super.key, required this.course});

  @override
  State<IvTherapyMasteryPage> createState() => _IvTherapyMasteryPageState();
}

class _IvTherapyMasteryPageState extends State<IvTherapyMasteryPage>
    with TickerProviderStateMixin {
  // Lamhah Academy Signature Royal Colors
  static const _lamhahNavyDark = Color(0xFF061326);
  static const _lamhahNavy = Color(0xFF0B2242);
  static const _lamhahSapphire = Color(0xFF133B6E);
  static const _lamhahGold = Color(0xFFD4AF37);
  static const _lamhahGoldLight = Color(0xFFF7DC6F);
  static const _surface = Color(0xFFF3F6FB);

  late final TabController _tabs;

  final Set<int> _completedModules = {};
  final Map<int, int> _quickChecks = {};
  final Map<int, int> _caseAnswers = {};
  int _fcIndex = 0;
  bool _fcFlipped = false;
  String _fcTag = 'الكل';
  final Set<int> _knownCards = {};

  // Simulator state: 6 rounds x 5 cases = 30 IV & Blood Transfusion cases
  int _selectedRoundIdx = 0;
  int _safetyScore = 0;
  final Map<String, bool> _caseDecision = {};
  final Map<String, bool> _caseCorrect = {};

  // Interactive IV Gauge Selector (14G–24G)
  int _selectedGaugeIdx = 2; // default 18G Green
  static const List<Map<String, dynamic>> _gauges = [
    {'g': '14G', 'color': Color(0xFFEA580C), 'name': 'برتقالي', 'flow': '240–300 mL/min', 'use': 'إنعاش الصدمات النزفية الكبرى والطوارئ الحرجة'},
    {'g': '16G', 'color': Color(0xFF6B7280), 'name': 'رمادي', 'flow': '180–200 mL/min', 'use': 'نقل دم وسوائل سريع في العمليات والصدمات'},
    {'g': '18G', 'color': Color(0xFF16A34A), 'name': 'أخضر', 'flow': '90–105 mL/min', 'use': 'نقل الدم، الجراحة الكبرى، والأشعة بالصبغة'},
    {'g': '20G', 'color': Color(0xFFEC4899), 'name': 'وردي', 'flow': '60 mL/min', 'use': 'الخيار القياسي لمعظم البالغين والمحاليل والمضادات'},
    {'g': '22G', 'color': Color(0xFF2563EB), 'name': 'أزرق', 'flow': '36 mL/min', 'use': 'كبار السن والأوردة الدقيقة والهشة'},
    {'g': '24G', 'color': Color(0xFFEAB308), 'name': 'أصفر', 'flow': '20 mL/min', 'use': 'الأطفال والرضّع وحديثو الولادة'},
  ];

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
    final title = (widget.course['title'] ?? 'إتقان القسطرة الوريدية والسوائل').toString();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _surface,
        appBar: AppBar(
          backgroundColor: _lamhahNavyDark,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '🩸 $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _lamhahGoldLight, fontWeight: FontWeight.w900, fontSize: 14.5),
              ),
              const Text(
                'أكاديمية لمحة الطبية — الهوية الملكية الرسمية | محدد الكانيولا + 30 حالة وريدية',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white70, fontSize: 10.5),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            indicatorColor: _lamhahGold,
            indicatorWeight: 3.2,
            labelColor: _lamhahGoldLight,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.2),
            tabs: [
              Tab(text: '📚 الوحدات (${kIvTherapyModules.length})'),
              const Tab(text: '💉 محاكي الوريد (30)'),
              Tab(text: '🩺 الحالات (${kIvTherapyCases.length})'),
              Tab(text: '🃏 البطاقات (${kIvTherapyFlashcards.length})'),
              Tab(text: '🏆 الاختبار (${kIvTherapyExam.length})'),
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
                '⚠️ تنبيه تعليمي طبي: هذه الدورة أداة تعليمية تدريبية ولا تغني عن التدريب العملي السريري أو بروتوكولات العلاج الوريدي ونقل الدم في المنشأة الصحية.',
                style: TextStyle(color: Color(0xFF92400E), fontSize: 10.5, fontWeight: FontWeight.w800),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _buildModulesTab(),
                  _buildIvSimulatorTab(),
                  _buildCasesTab(),
                  _buildFlashcardsTab(),
                  InteractiveExamWidget(
                    course: widget.course,
                    exam: kIvTherapyExam,
                    certificateNote:
                        'شهادة إتمام تعليمية في إتقان القسطرة الوريدية والسوائل ونقل الدم — أكاديمية لمحة الطبية (ليست اعتماداً وزارياً أو مهنياً رسمياً)',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===================== TAB 1: 15 LAMHAH SIGNATURE MODULES =====================
  Widget _buildModulesTab() {
    final progress = _completedModules.length / kIvTherapyModules.length;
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
              colors: [_lamhahNavyDark, _lamhahNavy, _lamhahSapphire],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _lamhahGold, width: 1.8),
            boxShadow: [
              BoxShadow(
                color: _lamhahNavyDark.withValues(alpha: 0.3),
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
                  const Text('👑 مسار أكاديمية لمحة للعلاج الوريدي (15 وحدة)',
                      style: TextStyle(color: _lamhahGoldLight, fontWeight: FontWeight.w900, fontSize: 14.5)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _lamhahGold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: _lamhahGold),
                    ),
                    child: Text('${_completedModules.length} / ${kIvTherapyModules.length}',
                        style: const TextStyle(color: _lamhahGoldLight, fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: progress, minHeight: 9, backgroundColor: Colors.white12, color: _lamhahGold),
              ),
            ],
          ),
        ),
        ...List.generate(kIvTherapyModules.length, (i) {
          final m = kIvTherapyModules[i];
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
              border: Border.all(color: done ? Colors.green.shade500 : _lamhahGold.withValues(alpha: 0.6), width: done ? 1.8 : 1.2),
              boxShadow: [BoxShadow(color: _lamhahNavyDark.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              leading: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: done ? [Colors.green.shade700, Colors.green.shade500] : [_lamhahNavyDark, _lamhahSapphire]),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: _lamhahGold, width: 1.3),
                ),
                child: Text(numLabel, style: const TextStyle(color: _lamhahGoldLight, fontWeight: FontWeight.w900, fontSize: 14)),
              ),
              title: Text(m['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _lamhahNavyDark)),
              subtitle: Text('⏱️ ${m['duration']} • 📖 ${m['reference']}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(color: const Color(0xFFEEF4FC), borderRadius: BorderRadius.circular(13)),
                  child: Text(m['summary'].toString(), style: const TextStyle(fontSize: 12.6, height: 1.6, color: _lamhahNavyDark)),
                ),
                const SizedBox(height: 10),
                if (objectives.isNotEmpty) ...[
                  const Align(alignment: Alignment.centerRight, child: Text('🎯 الأهداف السريرية:', style: TextStyle(fontWeight: FontWeight.w900, color: _lamhahNavy))),
                  ...objectives.map((o) => Padding(padding: const EdgeInsets.only(top: 3), child: Text('• $o', style: const TextStyle(fontSize: 12.2, height: 1.45)))),
                  const SizedBox(height: 10),
                ],
                ...sections.map((sec) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(color: const Color(0xFFFAFBFD), borderRadius: BorderRadius.circular(13), border: Border.all(color: _lamhahSapphire.withValues(alpha: 0.2))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sec['heading'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: _lamhahSapphire)),
                          const SizedBox(height: 5),
                          Text(sec['body'].toString(), style: const TextStyle(fontSize: 12.4, height: 1.6)),
                        ],
                      ),
                    )),
                if (table != null) _buildTable(table),
                if (pearls.isNotEmpty) _callout('💎 نقاط ذهبية (Clinical Pearls)', pearls, const Color(0xFFFFFBEB), const Color(0xFF9A6700)),
                if (redFlags.isNotEmpty) _callout('🚨 علامات خطر وريدي (Red Flags)', redFlags, const Color(0xFFFEF2F2), const Color(0xFFB91C1C)),
                if (mistakes.isNotEmpty) _callout('⚠️ أخطاء شائعة تجنبها', mistakes, const Color(0xFFF3F4F6), const Color(0xFF374151)),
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
                      backgroundColor: done ? Colors.green.shade700 : _lamhahNavy,
                      foregroundColor: _lamhahGoldLight,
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
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: _lamhahGold.withValues(alpha: 0.6))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(_lamhahNavy),
          headingTextStyle: const TextStyle(color: _lamhahGoldLight, fontWeight: FontWeight.w900, fontSize: 12),
          dataTextStyle: const TextStyle(color: _lamhahNavyDark, fontSize: 11.8),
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
          Text('⚡ سؤال تحقق: ${qc['question']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: _lamhahNavyDark)),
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
            Text('💡 ${qc['explanation']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _lamhahNavyDark)),
        ],
      ),
    );
  }

  // ===================== TAB 2: IV GAUGE SELECTOR + 30 IV CASES =====================
  Widget _buildIvSimulatorTab() {
    final round = kIvTherapySimulatorRounds[_selectedRoundIdx];
    final cases = (round['cases'] as List).cast<Map<String, dynamic>>();
    final totalDone = _caseDecision.length;
    final activeG = _gauges[_selectedGaugeIdx];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Interactive Color-Coded IV Cannula Gauge Selector
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_lamhahNavyDark, _lamhahNavy, _lamhahSapphire]),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _lamhahGold, width: 1.6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('💉 محدد مقاس الكانيولا القياسي بالألوان (14G – 24G)',
                  style: TextStyle(color: _lamhahGoldLight, fontWeight: FontWeight.w900, fontSize: 14.5)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(_gauges.length, (idx) {
                  final g = _gauges[idx];
                  final sel = _selectedGaugeIdx == idx;
                  return InkWell(
                    onTap: () => setState(() => _selectedGaugeIdx = idx),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: g['color'] as Color,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: sel ? _lamhahGoldLight : Colors.white24, width: sel ? 2.5 : 1),
                      ),
                      child: Text(g['g'].toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12.5)),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _lamhahGold.withValues(alpha: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${activeG['g']} (${activeG['name']}) • التدفق: ${activeG['flow']}',
                        style: const TextStyle(color: _lamhahGoldLight, fontWeight: FontWeight.w900, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text('الاستخدام الأمثل: ${activeG['use']}', style: const TextStyle(color: Colors.white, fontSize: 12.2)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. 30 IV & Blood Transfusion Safety Cases
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _lamhahGold)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🩸 ${round['title']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _lamhahNavyDark)),
                  Text('${round['subtitle']} • المنجز: $totalDone / 30', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: _lamhahNavy, borderRadius: BorderRadius.circular(12)),
                child: Text('🏆 $_safetyScore', style: const TextStyle(color: _lamhahGoldLight, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(kIvTherapySimulatorRounds.length, (rIdx) {
              final sel = _selectedRoundIdx == rIdx;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: InkWell(
                  onTap: () => setState(() => _selectedRoundIdx = rIdx),
                  borderRadius: BorderRadius.circular(13),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? _lamhahGold : _lamhahNavy,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: _lamhahGold),
                    ),
                    child: Text('الجولة ${rIdx + 1} (5)',
                        style: TextStyle(color: sel ? _lamhahNavyDark : Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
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
              border: Border.all(color: answered ? (isRight ? Colors.green : Colors.red) : _lamhahGold.withValues(alpha: 0.6), width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('👤 ${c['patient']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _lamhahNavyDark)),
                const SizedBox(height: 5),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFEEF4FC), borderRadius: BorderRadius.circular(10)),
                  child: Text('📋 الإجراء المقترح: ${c['order']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: _lamhahNavy)),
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
                        child: const Text('✅ إجراء آمن', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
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
                        child: const Text('⛔ خطر — أوقف', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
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

  // ===================== TAB 3: 10 CLINICAL CASES =====================
  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: kIvTherapyCases.length,
      itemBuilder: (ctx, i) {
        final c = kIvTherapyCases[i];
        final opts = (c['options'] as List).map((e) => e.toString()).toList();
        final correct = (c['correct_index'] as num).toInt();
        final picked = _caseAnswers[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _lamhahGold.withValues(alpha: 0.6))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.2, color: _lamhahNavyDark)),
              const SizedBox(height: 6),
              Text('👤 ${c['patient']}', style: const TextStyle(fontSize: 12.3, height: 1.45)),
              const SizedBox(height: 4),
              Text('💓 ${c['vitals']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _lamhahSapphire)),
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
                Text('💡 ${c['explanation']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _lamhahNavyDark)),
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
    final tags = ['الكل', ...{for (final f in kIvTherapyFlashcards) f['tag'].toString()}];
    final filtered = _fcTag == 'الكل' ? kIvTherapyFlashcards : kIvTherapyFlashcards.where((f) => f['tag'] == _fcTag).toList();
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
                      decoration: BoxDecoration(color: _fcTag == t ? _lamhahGold : _lamhahNavy, borderRadius: BorderRadius.circular(12)),
                      child: Text(t, style: TextStyle(color: _fcTag == t ? _lamhahNavyDark : Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                    ),
                  ),
                )).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Text('بطاقة ${safeIdx + 1} من ${filtered.length} • المتقنة: ${_knownCards.length} / ${kIvTherapyFlashcards.length}',
            textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, color: _lamhahNavyDark)),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setState(() => _fcFlipped = !_fcFlipped),
          child: Container(
            constraints: const BoxConstraints(minHeight: 235),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: _fcFlipped ? [const Color(0xFF064E3B), const Color(0xFF047857)] : [_lamhahNavyDark, _lamhahNavy, _lamhahSapphire]),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _lamhahGold, width: 1.6),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_fcFlipped ? '💡 الإجابة السريرية' : '❓ اضغط لقلب البطاقة (${card['tag']})', style: const TextStyle(color: _lamhahGoldLight, fontWeight: FontWeight.w900)),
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
                style: ElevatedButton.styleFrom(backgroundColor: mastered ? Colors.green.shade700 : _lamhahGold, foregroundColor: mastered ? Colors.white : _lamhahNavyDark),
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
