import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lamhah_academy/features/interactive_courses/infectious_diseases_data.dart';
import 'package:lamhah_academy/features/interactive_courses/infectious_diseases_assessments_data.dart';
import 'package:lamhah_academy/features/interactive_courses/interactive_exam_widget.dart';
import 'package:lamhah_academy/features/interactive_courses/structured_lesson_view.dart';

/// الدورة 8: إتقان الأمراض المعدية والمضادات الحيوية
/// Lamhah Academy Signature Royal Luxury Palette (matching Emergency Nursing Mastery)
class InfectiousDiseasesMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;
  const InfectiousDiseasesMasteryPage({super.key, required this.course});

  @override
  State<InfectiousDiseasesMasteryPage> createState() =>
      _InfectiousDiseasesMasteryPageState();
}

class _InfectiousDiseasesMasteryPageState
    extends State<InfectiousDiseasesMasteryPage> with TickerProviderStateMixin {
  static const _navyDark = Color(0xFF061326);
  static const _navy = Color(0xFF0B2242);
  static const _navyBright = Color(0xFF133B6E);
  static const _gold = Color(0xFF06B6D4);
  static const _goldLight = Color(0xFFF7DC6F);
  static const _surface = Color(0xFFF3F6FB);

  late TabController _tabController;

  int _selectedModuleIndex = 0;
  int _selectedLessonIndex = 0;
  final Set<String> _completedLessons = {};
  final Map<String, int> _lessonReviewAnswers = {};
  final Map<String, int> _quickCheckAnswers = {};

  // Live Sepsis & Antimicrobial Simulator (30 scenarios)
  int _simIndex = 0;
  final Set<String> _bundleDone = {};
  bool _deEscalated = false;

  // Cases & Flashcards
  final Map<int, int> _caseSelected = {};
  int _flashcardIndex = 0;
  bool _showFlashcardBack = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _selectedModuleIndex = (prefs.getInt('id8_last_module') ?? 0)
          .clamp(0, kInfectiousModules.length - 1);
      _selectedLessonIndex = prefs.getInt('id8_last_lesson') ?? 0;
      _completedLessons
        ..clear()
        ..addAll(prefs.getStringList('id8_completed_lessons') ?? const []);
    });
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('id8_last_module', _selectedModuleIndex);
    await prefs.setInt('id8_last_lesson', _selectedLessonIndex);
    await prefs.setStringList(
        'id8_completed_lessons', _completedLessons.toList());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.course['title'] ??
            'إتقان الأمراض المعدية والمضادات الحيوية')
        .toString();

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
                '🦠 $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: _goldLight,
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5),
              ),
              const Text(
                'أكاديمية لمحة الطبية — الهوية الملكية | 30 محاكاة Sepsis ومضادات حية',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white70, fontSize: 10.5),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            indicatorColor: _gold,
            indicatorWeight: 3.4,
            labelColor: _goldLight,
            unselectedLabelColor: Colors.white70,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.2),
            tabs: [
              Tab(text: '📚 الوحدات (${kInfectiousModules.length})'),
              Tab(text: '🧪 محاكي الإنتان الحي (${kInfectiousSimulators.length})'),
              Tab(text: '🩺 الطوارئ (${kInfectiousClinicalCases.length})'),
              Tab(text: '🃏 البطاقات (${kInfectiousFlashcards.length})'),
              Tab(text: '🏆 الاختبار (${kInfectiousFinalExam.length})'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildModulesTab(),
            _buildSepsisSimulatorTab(),
            _buildCasesTab(),
            _buildFlashcardsTab(),
            _buildExamTab(),
          ],
        ),
      ),
    );
  }

  // ==================== TAB 1: 10 MODULES ====================
  Widget _buildModulesTab() {
    final mod = kInfectiousModules[_selectedModuleIndex];
    final lessons = (mod['lessons'] as List).cast<Map<String, dynamic>>();
    final table = mod['comparison_table'] as Map<String, dynamic>?;
    final pearls = (mod['clinical_pearls'] as List).cast<String>();
    final redFlags = (mod['red_flags'] as List).cast<String>();
    final qc = mod['quick_check'] as Map<String, dynamic>;
    final modId = mod['id'] as String;
    final qcAns = _quickCheckAnswers[modId];

    return Column(
      children: [
        Container(
          height: 54,
          color: _navy,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            itemCount: kInfectiousModules.length,
            itemBuilder: (ctx, i) {
              final selected = i == _selectedModuleIndex;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  selected: selected,
                  label: Text(
                    'وحدة ${i + 1}',
                    style: TextStyle(
                      color: selected ? _navyDark : Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  selectedColor: _goldLight,
                  backgroundColor: _navyBright,
                  onSelected: (_) {
                    setState(() {
                      _selectedModuleIndex = i;
                      _selectedLessonIndex = 0;
                    });
                    _saveProgress();
                  },
                ),
              );
            },
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_selectedModuleIndex == 4) _buildHourOneBundleBanner(),

              // Royal Hero Header Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_navyDark, _navy, _navyBright],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _gold.withOpacity(0.7), width: 1.4),
                  boxShadow: [
                    BoxShadow(
                      color: _navyDark.withOpacity(0.18),
                      blurRadius: 14,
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
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _gold.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _gold),
                          ),
                          child: Text(
                            mod['duration'] ?? '',
                            style: const TextStyle(
                                color: _goldLight,
                                fontWeight: FontWeight.w800,
                                fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'المرجع: ${mod['reference']}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      mod['title'] ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w900,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    StructuredLessonView(
                      text: mod['summary'] ?? '',
                      textColor: Colors.white,
                      bulletColor: _goldLight,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Interactive Lesson Index & Progress Saver
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _gold.withOpacity(0.55)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '📑 فهرس دروس الوحدة (حفظ التقدم تلقائياً)',
                          style: TextStyle(
                              color: _navyDark,
                              fontWeight: FontWeight.w900,
                              fontSize: 13),
                        ),
                        Text(
                          'المكتمل: ${lessons.asMap().entries.where((e) => _completedLessons.contains('${modId}_L${e.key}')).length}/${lessons.length}',
                          style: const TextStyle(
                              color: Color(0xFF15803D),
                              fontWeight: FontWeight.w900,
                              fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: List.generate(lessons.length, (li) {
                        final key = '${modId}_L$li';
                        final isDone = _completedLessons.contains(key);
                        final isCur = _selectedLessonIndex == li;
                        return ChoiceChip(
                          selected: isCur,
                          label: Text(
                            '${isDone ? '✅ ' : ''}درس ${li + 1}',
                            style: TextStyle(
                              color: isCur ? _navyDark : _navy,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          selectedColor: _goldLight,
                          backgroundColor: _surface,
                          onSelected: (_) {
                            setState(() => _selectedLessonIndex = li);
                            _saveProgress();
                          },
                        );
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              ...lessons.asMap().entries.map((entry) {
                final li = entry.key;
                final l = entry.value;
                final lKey = '${modId}_L$li';
                final isDone = _completedLessons.contains(lKey);
                final revQ = l['review_question'] as Map<String, dynamic>?;
                final revAns = _lessonReviewAnswers[lKey];
                return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: _selectedLessonIndex == li
                              ? _gold
                              : _gold.withOpacity(0.35),
                          width: _selectedLessonIndex == li ? 1.8 : 1.0),
                      boxShadow: [
                        BoxShadow(
                          color: _navyDark.withOpacity(0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 4,
                              height: 18,
                              decoration: BoxDecoration(
                                color: _gold,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l['heading'] ?? '',
                                style: const TextStyle(
                                  color: _navyDark,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                setState(() {
                                  if (isDone) {
                                    _completedLessons.remove(lKey);
                                  } else {
                                    _completedLessons.add(lKey);
                                  }
                                  _selectedLessonIndex = li;
                                });
                                _saveProgress();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isDone
                                      ? const Color(0xFFDCFCE7)
                                      : _surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: isDone
                                          ? Colors.green
                                          : Colors.black12),
                                ),
                                child: Text(
                                  isDone ? '✅ مكتمل' : 'إتمام الدرس',
                                  style: TextStyle(
                                    color: isDone
                                        ? const Color(0xFF15803D)
                                        : _navy,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        StructuredLessonView(
                          text: l['body'] ?? '',
                          textColor: _navyDark,
                          bulletColor: _gold,
                        ),
                        if (revQ != null) ...[
                          const Divider(height: 22),
                          const Text('📝 سؤال مراجعة نهاية الدرس:',
                              style: TextStyle(
                                  color: _navyBright,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13)),
                          const SizedBox(height: 6),
                          Text(revQ['question'] ?? '',
                              style: const TextStyle(
                                  color: _navyDark,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13)),
                          const SizedBox(height: 8),
                          ...List.generate((revQ['options'] as List).length,
                              (idx) {
                            final isPicked = revAns == idx;
                            final isCorrect = idx == revQ['correct_index'];
                            Color bg = _surface;
                            Color border = Colors.black12;
                            if (revAns != null) {
                              if (isCorrect) {
                                bg = const Color(0xFFDCFCE7);
                                border = Colors.green;
                              } else if (isPicked) {
                                bg = const Color(0xFFFEE2E2);
                                border = Colors.redAccent;
                              }
                            }
                            return InkWell(
                              onTap: () => setState(
                                  () => _lessonReviewAnswers[lKey] = idx),
                              child: Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: border),
                                ),
                                child: Text(
                                    (revQ['options'] as List)[idx].toString(),
                                    style: const TextStyle(
                                        color: _navyDark,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600)),
                              ),
                            );
                          }),
                          if (revAns != null)
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: _gold),
                              ),
                              child: Text(
                                  'التعليل: ${revQ['explanation'] ?? ''}',
                                  style: const TextStyle(
                                      color: _navyDark,
                                      fontSize: 12,
                                      height: 1.5)),
                            ),
                        ],
                      ],
                    ),
                  );
              }),

              if (table != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _gold.withOpacity(0.55)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '📊 جدول المقارنة السريرية التفاضلي',
                        style: TextStyle(
                            color: _navyDark,
                            fontWeight: FontWeight.w900,
                            fontSize: 14),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(_navyDark),
                          columns: (table['headers'] as List)
                              .map((h) => DataColumn(
                                    label: Text(
                                      h.toString(),
                                      style: const TextStyle(
                                          color: _goldLight,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12),
                                    ),
                                  ))
                              .toList(),
                          rows: (table['rows'] as List)
                              .map((r) => DataRow(
                                    cells: (r as List)
                                        .map((c) => DataCell(Text(
                                              c.toString(),
                                              style: const TextStyle(
                                                  color: _navyDark,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600),
                                            )))
                                        .toList(),
                                  ))
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),

              _buildCalloutCard('💡 لآلئ سريرية رقمية (Clinical Pearls)', pearls,
                  const Color(0xFF9A7B0A), const Color(0xFFFFFBEB)),
              _buildCalloutCard('🚨 علامات الخطر الرقمية (Red Flags)', redFlags,
                  const Color(0xFFB91C1C), const Color(0xFFFEF2F2)),

              // Quick Check
              Container(
                margin: const EdgeInsets.only(top: 6, bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _gold, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('✅ سؤال التحقق السريع',
                        style: TextStyle(
                            color: _navyDark,
                            fontWeight: FontWeight.w900,
                            fontSize: 14)),
                    const SizedBox(height: 8),
                    Text(qc['question'] ?? '',
                        style: const TextStyle(
                            color: _navy,
                            fontWeight: FontWeight.w800,
                            fontSize: 14)),
                    const SizedBox(height: 10),
                    ...List.generate((qc['options'] as List).length, (idx) {
                      final isPicked = qcAns == idx;
                      final isCorrect = idx == qc['correct_index'];
                      Color bg = _surface;
                      Color border = Colors.black12;
                      if (qcAns != null) {
                        if (isCorrect) {
                          bg = const Color(0xFFDCFCE7);
                          border = Colors.green;
                        } else if (isPicked) {
                          bg = const Color(0xFFFEE2E2);
                          border = Colors.redAccent;
                        }
                      }
                      return InkWell(
                        onTap: () =>
                            setState(() => _quickCheckAnswers[modId] = idx),
                        child: Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: border),
                          ),
                          child: Text(
                            (qc['options'] as List)[idx].toString(),
                            style: const TextStyle(
                                color: _navyDark,
                                fontSize: 13,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      );
                    }),
                    if (qcAns != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _gold),
                        ),
                        child: Text(qc['explanation'] ?? '',
                            style: const TextStyle(
                                color: _navyDark, fontSize: 12.5, height: 1.5)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHourOneBundleBanner() {
    const steps = [
      ('0–15د', 'Lactate\n+ مزارع دم'),
      ('15–30د', 'مضاد واسع\nخلال ساعة'),
      ('30–45د', '30 mL/kg\nسوائل بلورية'),
      ('45–60د', 'Norepi\nMAP ≥ 65'),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _gold, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⏱️ الخط الزمني الذهبي لحزمة الساعة الأولى للإنتان (Hour-1 Bundle)',
              style: TextStyle(
                  color: _navyDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 13)),
          const SizedBox(height: 10),
          Row(
            children: steps
                .map((s) => Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _gold.withOpacity(0.6)),
                        ),
                        child: Column(
                          children: [
                            Text(s.$1,
                                style: const TextStyle(
                                    color: _navyDark,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11)),
                            const SizedBox(height: 4),
                            Text(s.$2,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: _navy, fontSize: 10)),
                          ],
                        ),
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCalloutCard(
      String title, List<String> items, Color accent, Color bg) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  color: accent, fontWeight: FontWeight.w900, fontSize: 13.5)),
          const SizedBox(height: 6),
          ...items.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• $e',
                    style: const TextStyle(
                        color: _navyDark, fontSize: 13, height: 1.5)),
              )),
        ],
      ),
    );
  }

  // ==================== TAB 2: SEPSIS & ANTIBIOTIC STEWARDSHIP SIMULATOR (30) ====================
  Widget _buildSepsisSimulatorTab() {
    final sim = kInfectiousSimulators[_simIndex];
    final vitals = sim['vitals'] as Map<String, dynamic>;
    final labs = sim['labs'] as Map<String, dynamic>;
    const bundleItems = [
      'قياس Lactate',
      'سحب مزارع الدم قبل المضاد',
      'بدء المضاد الحيوي خلال ساعة',
      'سوائل بلورية 30 mL/kg',
      'Vasopressors (MAP ≥ 65)'
    ];
    final compliancePct = ((_bundleDone.length / bundleItems.length) * 100).round();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Royal Dropdown Selector
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_navyDark, _navyBright]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold, width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '🧪 SEPSIS & ANTIBIOTIC SIMULATOR — اختر المحاكاة (${kInfectiousSimulators.length} حالة):',
                style: const TextStyle(
                    color: _goldLight,
                    fontWeight: FontWeight.w900,
                    fontSize: 12),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: _simIndex,
                isExpanded: true,
                dropdownColor: _navyDark,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: _navy,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _gold),
                  ),
                ),
                items: List.generate(
                  kInfectiousSimulators.length,
                  (i) => DropdownMenuItem(
                    value: i,
                    child: Text(
                      kInfectiousSimulators[i]['name'].toString(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _simIndex = v;
                      _bundleDone.clear();
                      _deEscalated = false;
                    });
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // LIVE MEDICAL MONITOR SCREEN (Vitals + Labs + Culture)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF040D18),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: compliancePct == 100 ? Colors.greenAccent : _gold,
              width: 1.8,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('🖥️ SEPSIS & LABS MONITOR — الشاشة الحية',
                      style: TextStyle(
                          color: Colors.greenAccent,
                          fontWeight: FontWeight.w900,
                          fontSize: 12)),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: compliancePct == 100
                          ? Colors.green.withOpacity(0.25)
                          : Colors.orange.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Bundle: $compliancePct%',
                      style: TextStyle(
                        color: compliancePct == 100
                            ? Colors.greenAccent
                            : Colors.orangeAccent,
                        fontWeight: FontWeight.w900,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _darkChip('HR', '${vitals['hr']} bpm', Colors.greenAccent),
                  _darkChip('BP', '${vitals['bp']}', Colors.redAccent),
                  _darkChip('MAP', '${vitals['map']} mmHg', Colors.orangeAccent),
                  _darkChip('SpO2', '${vitals['spo2']}%', Colors.cyanAccent),
                  _darkChip('Temp', '${vitals['temp']}°C', _goldLight),
                  _darkChip('RR', '${vitals['rr']}/m', Colors.yellowAccent),
                  _darkChip('UOP', '${vitals['uop']}', Colors.purpleAccent),
                ],
              ),
              const Divider(color: Colors.white12, height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _darkChip('Lactate', '${labs['lactate']} mmol/L', Colors.redAccent),
                  _darkChip('WBC', '${labs['wbc']} K', Colors.white),
                  _darkChip('CRP', '${labs['crp']} mg/L', Colors.orangeAccent),
                  _darkChip('PCT', '${labs['pct']} ng/mL', _goldLight),
                  _darkChip('Cr', '${labs['cr']} mg/dL', Colors.cyanAccent),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.cyanAccent.withOpacity(0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('🧫 الكائن المسبب: ${sim['organism']}',
                        style: const TextStyle(
                            color: Colors.cyanAccent,
                            fontWeight: FontWeight.w800,
                            fontSize: 12)),
                    const SizedBox(height: 2),
                    Text('🧬 الحساسية: ${sim['sensitivity']}',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // INTERACTIVE HOUR-1 BUNDLE CHECKLIST
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.green.withOpacity(0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('⏱️ تنفيذ حزمة الساعة الأولى (اضغط لتطبيق كل عنصر):',
                  style: TextStyle(
                      color: Color(0xFF15803D),
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final item in bundleItems)
                    InkWell(
                      onTap: () => setState(() {
                        if (_bundleDone.contains(item)) {
                          _bundleDone.remove(item);
                        } else {
                          _bundleDone.add(item);
                        }
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _bundleDone.contains(item)
                              ? const Color(0xFFDCFCE7)
                              : _surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: _bundleDone.contains(item)
                                  ? Colors.green
                                  : Colors.black12),
                        ),
                        child: Text(
                          _bundleDone.contains(item) ? '✅ $item' : '❌ $item',
                          style: TextStyle(
                            color: _bundleDone.contains(item)
                                ? const Color(0xFF15803D)
                                : _navyDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ),
                  InkWell(
                    onTap: () => setState(() => _deEscalated = !_deEscalated),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _deEscalated
                            ? const Color(0xFFFFFBEB)
                            : _surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: _deEscalated ? _gold : Colors.black12),
                      ),
                      child: Text(
                        _deEscalated
                            ? '✅ De-escalation (48–72h) مُفعّل'
                            : '🔄 تطبيق De-escalation بعد 48–72س',
                        style: const TextStyle(
                            color: _navyDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // CLINICAL FEEDBACK CARD (Diagnosis + Workup + Medications + Stewardship)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('🎯 التشخيص النهائي: ${sim['diagnosis']}',
                  style: const TextStyle(
                      color: _navyDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 14)),
              const SizedBox(height: 8),
              Text('🔬 الفحوصات المطلوبة: ${sim['workup']}',
                  style: const TextStyle(
                      color: _navyBright,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      height: 1.5)),
              const SizedBox(height: 8),
              Text('💊 المضاد الحيوي والجرعات (Sanford 2024): ${sim['medications']}',
                  style: const TextStyle(
                      color: Color(0xFF15803D),
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                      height: 1.5)),
              const SizedBox(height: 8),
              Text('🛡️ Stewardship Spectrum: ${sim['spectrum']}',
                  style: const TextStyle(
                      color: Color(0xFF9A7B0A),
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5)),
              const SizedBox(height: 6),
              Text('🔄 De-escalation: ${sim['de_escalation']}',
                  style: const TextStyle(
                      color: _navy, fontSize: 12.5, height: 1.5)),
              const SizedBox(height: 6),
              Text('🚑 الخطوة الإسعافية التالية: ${sim['next_step']}',
                  style: const TextStyle(
                      color: Color(0xFFB91C1C),
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      height: 1.5)),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _darkChip(String label, String val, Color c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.withOpacity(0.45)),
      ),
      child: Text('$label: $val',
          style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 11)),
    );
  }

  // ==================== TAB 3: 10 CLINICAL CASES ====================
  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: kInfectiousClinicalCases.length,
      itemBuilder: (ctx, i) {
        final c = kInfectiousClinicalCases[i];
        final picked = _caseSelected[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c['title'] ?? '',
                  style: const TextStyle(
                      color: _navyDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 15)),
              const SizedBox(height: 6),
              Text(c['patient'] ?? '',
                  style: const TextStyle(
                      color: _navyBright,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5)),
              const SizedBox(height: 8),
              Text(c['question'] ?? '',
                  style: const TextStyle(
                      color: _navyDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 13)),
              const SizedBox(height: 10),
              ...List.generate((c['options'] as List).length, (idx) {
                final isPicked = picked == idx;
                final isCorrect = idx == c['correct_index'];
                Color bg = _surface;
                Color border = Colors.black12;
                if (picked != null) {
                  if (isCorrect) {
                    bg = const Color(0xFFDCFCE7);
                    border = Colors.green;
                  } else if (isPicked) {
                    bg = const Color(0xFFFEE2E2);
                    border = Colors.redAccent;
                  }
                }
                return InkWell(
                  onTap: () => setState(() => _caseSelected[i] = idx),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: border),
                    ),
                    child: Text((c['options'] as List)[idx].toString(),
                        style: const TextStyle(
                            color: _navyDark,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                  ),
                );
              }),
              if (picked != null)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _gold),
                  ),
                  child: Text('التعليل السريري: ${c['explanation']}',
                      style: const TextStyle(
                          color: _navyDark, fontSize: 12.5, height: 1.5)),
                ),
            ],
          ),
        );
      },
    );
  }

  // ==================== TAB 4: 20 FLASHCARDS ====================
  Widget _buildFlashcardsTab() {
    final card = kInfectiousFlashcards[_flashcardIndex];
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'بطاقة ${_flashcardIndex + 1} من ${kInfectiousFlashcards.length}',
              style: const TextStyle(
                  color: _navyDark, fontWeight: FontWeight.w900, fontSize: 14),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () =>
                  setState(() => _showFlashcardBack = !_showFlashcardBack),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 230),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _showFlashcardBack
                        ? [_navy, _navyBright]
                        : [_navyDark, _navy],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _gold, width: 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _showFlashcardBack ? 'الإجابة النموذجية' : 'سؤال المراجعة',
                      style: const TextStyle(
                          color: _goldLight,
                          fontWeight: FontWeight.w800,
                          fontSize: 12),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _showFlashcardBack
                          ? (card['back'] ?? '')
                          : (card['front'] ?? ''),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('اضغط على البطاقة لقلبها',
                        style: TextStyle(color: Colors.white54, fontSize: 11)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _navy, foregroundColor: Colors.white),
                  onPressed: _flashcardIndex > 0
                      ? () => setState(() {
                            _flashcardIndex--;
                            _showFlashcardBack = false;
                          })
                      : null,
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('السابقة'),
                ),
                const SizedBox(width: 14),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _gold, foregroundColor: _navyDark),
                  onPressed: _flashcardIndex < kInfectiousFlashcards.length - 1
                      ? () => setState(() {
                            _flashcardIndex++;
                            _showFlashcardBack = false;
                          })
                      : null,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('التالية'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==================== TAB 5: FINAL EXAM (25 QUESTIONS) ====================
  Widget _buildExamTab() {
    return InteractiveExamWidget(
      course: widget.course,
      exam: kInfectiousFinalExam,
      certificateNote:
          'أتمّ بنجاح دورة إتقان الأمراض المعدية والمضادات الحيوية (Clinical Infectious Diseases & Antimicrobial Mastery) بدرجة النجاح المطلوبة (70% فأكثر).',
    );
  }
}
