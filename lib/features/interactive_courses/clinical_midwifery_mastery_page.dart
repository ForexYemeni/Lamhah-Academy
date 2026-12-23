import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lamhah_academy/features/interactive_courses/clinical_midwifery_data.dart';
import 'package:lamhah_academy/features/interactive_courses/clinical_midwifery_assessments_data.dart';
import 'package:lamhah_academy/features/interactive_courses/midwifery_extra_simulators_data.dart';
import 'package:lamhah_academy/features/interactive_courses/interactive_exam_widget.dart';
import 'package:lamhah_academy/features/interactive_courses/structured_lesson_view.dart';

/// الدورة 7: إتقان القبالة السريرية — Clinical Midwifery Mastery
/// Lamhah Academy Signature Royal Luxury Palette (matching Emergency Nursing Mastery)
class ClinicalMidwiferyMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;
  const ClinicalMidwiferyMasteryPage({super.key, required this.course});

  @override
  State<ClinicalMidwiferyMasteryPage> createState() =>
      _ClinicalMidwiferyMasteryPageState();
}

class _ClinicalMidwiferyMasteryPageState
    extends State<ClinicalMidwiferyMasteryPage> with TickerProviderStateMixin {
  // Exact Lamhah Academy Signature Royal Palette (matching Emergency Nursing Mastery)
  static const _navyDark = Color(0xFF061326);
  static const _navy = Color(0xFF0B2242);
  static const _navyBright = Color(0xFF133B6E);
  static const _gold = Color(0xFFD4AF37);
  static const _goldLight = Color(0xFFF7DC6F);
  static const _surface = Color(0xFFF3F6FB);

  late TabController _tabController;
  late AnimationController _waveController;

  int _selectedModuleIndex = 0;
  final Map<String, int> _quickCheckAnswers = {};
  int _patternIndex = 0;
  String? _activeEvent;
  final Set<String> _appliedResus = {};
  List<Map<String, dynamic>> get _allCtgPatterns => [
        ...kMidwiferyCtgPatterns,
        ...kMidwiferyExtraCtgPatterns,
      ];
  final Map<int, int> _caseSelected = {};
  int _flashcardIndex = 0;
  bool _showFlashcardBack = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.course['title'] ??
            'إتقان القبالة السريرية — Clinical Midwifery Mastery')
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
                '🤰 $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: _goldLight,
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5),
              ),
              const Text(
                'أكاديمية لمحة الطبية — الهوية الملكية | محاكي CTG الحي + 10 طوارئ توليدية',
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
              Tab(text: '📚 الوحدات (${kMidwiferyModules.length})'),
              Tab(text: '💓 محاكي CTG الحي (${_allCtgPatterns.length})'),
              Tab(text: '🩺 الطوارئ (${kMidwiferyClinicalCases.length})'),
              Tab(text: '🃏 البطاقات (${kMidwiferyFlashcards.length})'),
              Tab(text: '🏆 الاختبار (${kMidwiferyFinalExam.length})'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildModulesTab(),
            _buildCtgSimulatorTab(),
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
    final mod = kMidwiferyModules[_selectedModuleIndex];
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
            itemCount: kMidwiferyModules.length,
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
                  onSelected: (_) => setState(() => _selectedModuleIndex = i),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_selectedModuleIndex == 1) _buildLaborTimelineBanner(),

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
              const SizedBox(height: 16),

              // Luxury White Lesson Cards
              ...lessons.map((l) => Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _gold.withOpacity(0.35)),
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
                          ],
                        ),
                        const SizedBox(height: 10),
                        StructuredLessonView(
                          text: l['body'] ?? '',
                          textColor: _navyDark,
                          bulletColor: _gold,
                        ),
                      ],
                    ),
                  )),

              // Comparison Table
              if (table != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _gold.withOpacity(0.55)),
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

              _buildCalloutCard(
                  '💡 لآلئ سريرية رقمية (Clinical Pearls)',
                  pearls,
                  const Color(0xFF9A7B0A),
                  const Color(0xFFFFFBEB)),
              _buildCalloutCard(
                  '🚨 علامات الخطر الرقمية (Red Flags)',
                  redFlags,
                  const Color(0xFFB91C1C),
                  const Color(0xFFFEF2F2)),

              // Quick Check Card
              Container(
                margin: const EdgeInsets.only(top: 6, bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _gold, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: _navyDark.withOpacity(0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '✅ سؤال التحقق السريع',
                      style: TextStyle(
                          color: _navyDark,
                          fontWeight: FontWeight.w900,
                          fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      qc['question'] ?? '',
                      style: const TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w800,
                          fontSize: 14),
                    ),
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
                        child: Text(
                          qc['explanation'] ?? '',
                          style: const TextStyle(
                              color: _navyDark, fontSize: 12.5, height: 1.5),
                        ),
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

  Widget _buildLaborTimelineBanner() {
    const stages = [
      ('المرحلة 1', '0–10 سم\nLatent & Active'),
      ('المرحلة 2', '10 سم ← الولادة\n7 Movements'),
      ('المرحلة 3', 'المشيمة ≤30د\nAMTSL'),
      ('المرحلة 4', 'أول ساعتين\nذروة PPH'),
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
          const Text(
            '✨ الخط الزمني الذهبي لمراحل الولادة الأربع',
            style: TextStyle(
                color: _navyDark, fontWeight: FontWeight.w900, fontSize: 13.5),
          ),
          const SizedBox(height: 10),
          Row(
            children: stages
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

  // ==================== TAB 2: LIVE CTG & LABOR MONITOR SIMULATOR ====================
  Widget _buildCtgSimulatorTab() {
    final patterns = _allCtgPatterns;
    final pat = patterns[_patternIndex];
    final maternal = pat['maternal'] as Map<String, dynamic>;
    final isStabilized = _appliedResus.length >= 2 &&
        pat['id'] != 'normal' &&
        pat['id'] != 'early_decel' &&
        pat['id'] != 'sinusoidal';
    final effectivePatternId = isStabilized
        ? 'normal'
        : (_activeEvent == 'hyperstim'
            ? 'prolonged_decel'
            : (_activeEvent == 'hypotension'
                ? 'late_decel'
                : pat['id'] as String));
    final isCat3 =
        pat['category'].toString().contains('Category III') && !isStabilized;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Royal Pattern Selector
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
                '📡 CTG & LABOR MONITOR SIMULATOR — اختر المحاكاة (${patterns.length} حالة):',
                style: const TextStyle(
                    color: _goldLight,
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: _patternIndex,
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
                  patterns.length,
                  (i) => DropdownMenuItem(
                    value: i,
                    child: Text(
                      patterns[i]['name'].toString(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _patternIndex = v;
                      _activeEvent = null;
                      _appliedResus.clear();
                    });
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // LIVE CTG HARDWARE SCREEN
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF040D18),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isStabilized
                  ? Colors.greenAccent
                  : (isCat3 ? Colors.redAccent : _gold),
              width: 1.8,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '💓 FHR: ${isStabilized ? 138 : pat['fhr_baseline']} bpm  |  ${isStabilized ? 'Moderate (12 bpm)' : pat['variability']}',
                    style: TextStyle(
                      color: isStabilized
                          ? Colors.greenAccent
                          : (isCat3 ? Colors.redAccent : Colors.cyanAccent),
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isStabilized
                          ? Colors.green.withOpacity(0.25)
                          : (isCat3
                              ? Colors.red.withOpacity(0.25)
                              : _gold.withOpacity(0.2)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isStabilized
                          ? 'RESUSCITATED ✓'
                          : pat['category'].toString(),
                      style: TextStyle(
                        color: isStabilized
                            ? Colors.greenAccent
                            : (isCat3 ? Colors.redAccent : _goldLight),
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text('Fetal Heart Rate (FHR — bpm)',
                  style: TextStyle(color: Colors.white54, fontSize: 10)),
              SizedBox(
                height: 76,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _waveController,
                  builder: (_, __) => CustomPaint(
                    painter: _LiveCtgFhrPainter(
                        phase: _waveController.value,
                        patternId: effectivePatternId),
                  ),
                ),
              ),
              const Divider(color: Colors.white12, height: 12),
              Text(
                'Uterine Contractions (Toco — ${pat['toco_freq']})',
                style: const TextStyle(color: Colors.white54, fontSize: 10),
              ),
              SizedBox(
                height: 46,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _waveController,
                  builder: (_, __) => CustomPaint(
                    painter: _LiveCtgTocoPainter(
                      phase: _waveController.value,
                      hyperstim: _activeEvent == 'hyperstim' ||
                          effectivePatternId == 'prolonged_decel',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _vitalChip('BP', maternal['bp'].toString(), Colors.redAccent),
                  _vitalChip('HR', '${maternal['hr']} bpm', Colors.greenAccent),
                  _vitalChip('SpO2', '${maternal['spo2']}%', Colors.cyanAccent),
                  _vitalChip('Temp', '${maternal['temp']}°C', _goldLight),
                  _vitalChip('RR', '${maternal['rr']}/m', Colors.yellowAccent),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Trigger Obstetric Events (Luxury White Card)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.orange.withOpacity(0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '⚡ تحفيز حدث توليدي (Trigger Obstetric Event):',
                style: TextStyle(
                    color: Color(0xFFC2410C),
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _actionChip(
                      'Maternal Hypotension',
                      _activeEvent == 'hypotension',
                      const Color(0xFFC2410C),
                      () => setState(() {
                            _activeEvent = 'hypotension';
                            _appliedResus.clear();
                          })),
                  _actionChip(
                      'Oxytocin Hyperstimulation',
                      _activeEvent == 'hyperstim',
                      const Color(0xFFB91C1C),
                      () => setState(() {
                            _activeEvent = 'hyperstim';
                            _appliedResus.clear();
                          })),
                  _actionChip(
                      'Reset Event',
                      _activeEvent == null,
                      _navy,
                      () => setState(() {
                            _activeEvent = null;
                            _appliedResus.clear();
                          })),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Apply Intrauterine Resuscitation (Luxury White Card)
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
              const Text(
                '🩺 تطبيق الإنعاش داخل الرحم (Intrauterine Resuscitation):',
                style: TextStyle(
                    color: Color(0xFF15803D),
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final step in const [
                    'Left Lateral',
                    'IV Bolus',
                    'Stop Oxytocin',
                    'O₂ Mask',
                    'Tocolytic (Terbutaline)'
                  ])
                    _actionChip(
                      step,
                      _appliedResus.contains(step),
                      const Color(0xFF15803D),
                      () => setState(() {
                        if (_appliedResus.contains(step)) {
                          _appliedResus.remove(step);
                        } else {
                          _appliedResus.add(step);
                        }
                      }),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Instant Clinical Feedback (Luxury White Card)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold, width: 1.5),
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
              Text('🎯 التشخيص: ${pat['diagnosis']}',
                  style: const TextStyle(
                      color: _navyDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 14)),
              if ((pat['workup'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('🔬 الفحوصات المطلوبة: ${pat['workup']}',
                    style: const TextStyle(
                        color: _navyBright,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        height: 1.5)),
              ],
              if ((pat['medications'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('💊 الأدوية والجرعات: ${pat['medications']}',
                    style: const TextStyle(
                        color: Color(0xFF15803D),
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        height: 1.5)),
              ],
              const SizedBox(height: 8),
              Text('🧬 الفيزيولوجيا: ${pat['physiology']}',
                  style: const TextStyle(
                      color: _navy, fontSize: 13, height: 1.5)),
              const SizedBox(height: 8),
              Text('🚑 الخطوة الإسعافية الأولى: ${pat['first_action']}',
                  style: const TextStyle(
                      color: _navyBright,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      height: 1.5)),
              const SizedBox(height: 8),
              Text('🏥 قرار الولادة: ${pat['delivery_decision']}',
                  style: const TextStyle(
                      color: Color(0xFF15803D),
                      fontWeight: FontWeight.w900,
                      fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _vitalChip(String label, String val, Color c) {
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

  Widget _actionChip(
      String label, bool active, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? color.withOpacity(0.15) : _surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? color : Colors.black12),
        ),
        child: Text(
          active ? '✓ $label' : label,
          style: TextStyle(
            color: active ? color : _navyDark,
            fontWeight: FontWeight.w800,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }

  // ==================== TAB 3: 10 OBSTETRIC EMERGENCY CASES ====================
  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: kMidwiferyClinicalCases.length,
      itemBuilder: (ctx, i) {
        final c = kMidwiferyClinicalCases[i];
        final picked = _caseSelected[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.45)),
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
              Text(c['title'] ?? '',
                  style: const TextStyle(
                      color: _navyDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 15)),
              const SizedBox(height: 4),
              Text('المريضة: ${c['patient']}',
                  style: const TextStyle(color: Colors.black54, fontSize: 12)),
              Text('العلامات الحيوية: ${c['vitals']}',
                  style: const TextStyle(
                      color: _navyBright,
                      fontWeight: FontWeight.w800,
                      fontSize: 12)),
              const SizedBox(height: 8),
              Text(c['finding'] ?? '',
                  style: const TextStyle(
                      color: _navy, fontSize: 13, height: 1.5)),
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
    final card = kMidwiferyFlashcards[_flashcardIndex];
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'بطاقة ${_flashcardIndex + 1} من ${kMidwiferyFlashcards.length}',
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
                  boxShadow: [
                    BoxShadow(
                      color: _navyDark.withOpacity(0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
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
                    backgroundColor: _navy,
                    foregroundColor: Colors.white,
                  ),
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
                    backgroundColor: _gold,
                    foregroundColor: _navyDark,
                  ),
                  onPressed: _flashcardIndex < kMidwiferyFlashcards.length - 1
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
      exam: kMidwiferyFinalExam,
      certificateNote:
          'أتمّ بنجاح دورة إتقان القبالة السريرية (Clinical Midwifery Mastery) بدرجة النجاح المطلوبة (70% فأكثر).',
    );
  }
}

class _LiveCtgFhrPainter extends CustomPainter {
  final double phase;
  final String patternId;
  _LiveCtgFhrPainter({required this.phase, required this.patternId});

  @override
  void paint(Canvas canvas, Size size) {
    final isDanger = patternId == 'bradycardia' ||
        patternId == 'late_decel' ||
        patternId == 'prolonged_decel' ||
        patternId == 'sinusoidal' ||
        patternId == 'cat3_emergency';

    final paint = Paint()
      ..color = isDanger ? Colors.redAccent : Colors.greenAccent
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final path = Path();
    for (double x = 0; x <= size.width; x += 2) {
      final t = ((x / size.width) * 2.0 + phase * 2.0) % 1.0;
      double y = size.height * 0.45;
      final varAmp = (patternId == 'absent_var' ||
              patternId == 'cat3_emergency' ||
              patternId == 'sinusoidal')
          ? 0.0
          : 4.5;
      final jitter = math.sin(x * 0.45 + phase * 20) * varAmp;

      if (patternId == 'tachycardia') {
        y = size.height * 0.22 + jitter;
      } else if (patternId == 'bradycardia') {
        y = size.height * 0.78 + jitter * 0.4;
      } else if (patternId == 'sinusoidal') {
        y = size.height * 0.50 +
            math.sin(t * 6 * math.pi) * (size.height * 0.22);
      } else if (patternId == 'early_decel') {
        final dip = (t > 0.25 && t < 0.65)
            ? math.sin(((t - 0.25) / 0.40) * math.pi) * (size.height * 0.30)
            : 0.0;
        y = size.height * 0.40 + dip + jitter;
      } else if (patternId == 'late_decel' || patternId == 'cat3_emergency') {
        final dip = (t > 0.45 && t < 0.85)
            ? math.sin(((t - 0.45) / 0.40) * math.pi) * (size.height * 0.36)
            : 0.0;
        y = size.height * 0.38 + dip + jitter;
      } else if (patternId == 'variable_decel') {
        final dip = (t > 0.30 && t < 0.48)
            ? (1 - ((t - 0.39).abs() / 0.09)) * (size.height * 0.42)
            : 0.0;
        y = size.height * 0.38 + dip + jitter;
      } else if (patternId == 'prolonged_decel') {
        final dip = (t > 0.15 && t < 0.85) ? size.height * 0.40 : 0.0;
        y = size.height * 0.38 + dip + jitter * 0.4;
      } else {
        final accel = (t > 0.20 && t < 0.40)
            ? math.sin(((t - 0.20) / 0.20) * math.pi) * 12
            : 0.0;
        y = size.height * 0.45 - accel + jitter;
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
  bool shouldRepaint(covariant _LiveCtgFhrPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.patternId != patternId;
}

class _LiveCtgTocoPainter extends CustomPainter {
  final double phase;
  final bool hyperstim;
  _LiveCtgTocoPainter({required this.phase, required this.hyperstim});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = hyperstim ? Colors.orangeAccent : Colors.cyanAccent
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final path = Path();
    final cycles = hyperstim ? 3.5 : 2.0;
    for (double x = 0; x <= size.width; x += 2) {
      final t = ((x / size.width) * cycles + phase * cycles) % 1.0;
      final hill = (t > 0.25 && t < 0.65)
          ? math.sin(((t - 0.25) / 0.40) * math.pi) * (size.height * 0.70)
          : 0.0;
      final y = size.height * 0.88 - hill;
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LiveCtgTocoPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.hyperstim != hyperstim;
}
