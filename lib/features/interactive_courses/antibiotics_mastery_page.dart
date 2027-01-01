import 'package:flutter/material.dart';
import 'antibiotics_mastery_data.dart';
import 'antibiotics_selector_100_cases_data.dart';
import 'antibiotics_mastery_modules_data.dart';
import 'interactive_exam_widget.dart';
import 'structured_lesson_view.dart';

/// إتقان المضادات الحيوية السريرية | Antibiotics Mastery
/// Royal Luxury Interactive Medical Course — Lamhah Academy
class AntibioticsMasteryInteractivePage extends StatefulWidget {
  final Map<String, dynamic> course;

  const AntibioticsMasteryInteractivePage({super.key, required this.course});

  @override
  State<AntibioticsMasteryInteractivePage> createState() =>
      _AntibioticsMasteryInteractivePageState();
}

class _AntibioticsMasteryInteractivePageState
    extends State<AntibioticsMasteryInteractivePage>
    with TickerProviderStateMixin {
  static const _navyDark = Color(0xFF0B1120);
  static const _navy = Color(0xFF1E1B4B);
  static const _blue = Color(0xFF0F172A);
  static const _gold = Color(0xFF06B6D4);
  static const _goldLight = Color(0xFF22D3EE);

  late final TabController _tabs;

  // Modules state
  final Set<int> _completedModules = {};
  final Map<int, int> _quickCheckAnswers = {};
  final Map<String, int> _abxLessonReviewAnswers = {};

  // Simulator state (6 interactive clinical labs)
  int _simMode = 0; // 0: Selection, 1: Culture, 2: Dosing, 3: Interactions, 4: Stewardship, 5: Allergy
  int _simScore = 0;
  final Set<String> _simSolvedKeys = {};

  // Mode 0: Antibiotic Selection
  int _selCaseIdx = 0;
  String _selCategory = 'الكل';
  int? _selPickedDrug;

  // Mode 1: Culture & Antibiogram
  int _cultCaseIdx = 0;
  int? _cultPickedDrug;

  // Mode 2: Renal Dosing (Cockcroft-Gault)
  double _doseAge = 65;
  double _doseWeight = 72;
  double _doseScr = 1.8;
  bool _doseFemale = false;
  int _doseDrugIdx = 0; // 0: Meropenem, 1: Vancomycin, 2: Ceftriaxone, 3: Nitrofurantoin

  // Mode 3: Drug Interactions
  int _interIdx = 0;
  int? _interPicked;

  // Mode 4: Stewardship & De-escalation
  int _stewIdx = 0;
  int? _stewPicked;

  // Mode 5: Penicillin Allergy
  int _allergyIdx = 0;
  int? _allergyPicked;

  // Cases state
  final Map<int, int> _caseAnswers = {};

  // Flashcards state
  int _fcIndex = 0;
  bool _fcFlipped = false;
  String _fcTag = 'الكل';
  final Set<int> _knownCards = {};

  List<Map<String, dynamic>> get _modules {
    final l = _asList(widget.course['modules_json']);
    return (l.isNotEmpty && l.first.containsKey('sections')) ? l : kAntibioticsModules;
  }

  List<Map<String, dynamic>> get _cases {
    final l = _asList(widget.course['cases_json']);
    return (l.isNotEmpty && l.first.containsKey('options')) ? l : kAntibioticsCases;
  }

  List<Map<String, dynamic>> get _flashcards {
    final l = _asList(widget.course['flashcards_json']);
    return (l.isNotEmpty && l.first.containsKey('back')) ? l : kAntibioticsFlashcards;
  }

  List<Map<String, dynamic>> get _exam {
    final l = _asList(widget.course['exam_json']);
    return (l.isNotEmpty && l.first.containsKey('options')) ? l : kAntibioticsExam;
  }

  List<Map<String, dynamic>> _asList(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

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

  void _awardSimPoint(String key) {
    if (!_simSolvedKeys.contains(key)) {
      _simSolvedKeys.add(key);
      _simScore += 10;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.course['title'] ?? 'إتقان المضادات الحيوية السريرية').toString();
    final passPct = (widget.course['pass_percentage'] as num?)?.toInt() ?? 70;
    final retakeFee = (widget.course['retake_fee_yer'] as num?)?.toInt() ?? 1000;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _goldLight,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              const Text(
                'اختر المضاد الصحيح، وافهم المقاومة، واتخذ القرار العلاجي بثقة',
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
            indicatorWeight: 3,
            labelColor: _goldLight,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
            tabs: [
              Tab(text: '📚 الوحدات (${_modules.length})'),
              const Tab(text: '🧪 مختبر القرار العلاجي'),
              Tab(text: '🩺 الحالات (${_cases.length})'),
              Tab(text: '🃏 البطاقات (${20})'),
              Tab(text: '🏆 الاختبار (${_exam.length})'),
            ],
          ),
        ),
        body: Column(
          children: [
            _buildMedicalDisclaimerBanner(),
            Expanded(
              child: TabBarView(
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
                        'شهادة إتمام تعليمية في إتقان المضادات الحيوية السريرية — أكاديمية لمحة الطبية (ليست اعتماداً مهنياً رسمياً أو وزارياً)',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMedicalDisclaimerBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        border: Border(
          bottom: BorderSide(color: _gold.withValues(alpha: 0.45)),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.verified_user_outlined, color: Color(0xFFB45309), size: 16),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'هذه الدورة أداة تعليمية وليست بديلاً عن التشخيص الطبي أو البروتوكولات المعتمدة في المنشأة الصحية أو مراجعة الطبيب المختص والصيدلي السريري.',
              style: TextStyle(
                color: Color(0xFF92400E),
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===================== TAB 1: MODULES (8) =====================
  Widget _buildModulesTab() {
    final totalUnits = kAntibioticsMasteryDeepUnits.length;
    final progress = totalUnits == 0 ? 0.0 : _completedModules.length / totalUnits;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_navyDark, _navy, _blue]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold.withValues(alpha: 0.7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '📊 تقدمك في المنهج الموسّع (8 وحدات • 16 درساً)',
                    style: TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 13.5),
                  ),
                  Text(
                    '${_completedModules.length} / $totalUnits',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: Colors.white12,
                  color: _gold,
                ),
              ),
            ],
          ),
        ),
        ...List.generate(totalUnits, (i) {
          final unit = kAntibioticsMasteryDeepUnits[i];
          final unitId = (unit['id'] ?? 'abx${i + 1}').toString();
          final lessons = List<Map<String, dynamic>>.from(unit['lessons'] as List);
          final done = _completedModules.contains(i);

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: done ? const Color(0xFF10B981) : _gold.withValues(alpha: 0.35),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: _navyDark.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              leading: CircleAvatar(
                backgroundColor: done ? const Color(0xFF10B981) : _navyDark,
                child: done
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : Text(
                        '${i + 1}'.padLeft(2, '0'),
                        style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 12),
                      ),
              ),
              title: Text(
                (unit['title'] ?? '').toString(),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _navyDark),
              ),
              subtitle: Text(
                '${lessons.length} دروس عميقة • المرجع: ${unit['reference'] ?? ''}',
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
              children: [
                ...lessons.asMap().entries.map((entry) {
                  final li = entry.key;
                  final l = entry.value;
                  final lKey = '${unitId}_L$li';
                  final revQ = l['review_question'] as Map<String, dynamic>?;
                  final revAns = _abxLessonReviewAnswers[lKey];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _gold.withValues(alpha: 0.25)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (l['heading'] ?? '').toString(),
                          style: const TextStyle(
                            color: _navyDark,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        StructuredLessonView(text: (l['body'] ?? '').toString()),
                        if (revQ != null) ...[
                          const Divider(height: 20),
                          const Text(
                            '📝 سؤال مراجعة نهاية الدرس:',
                            style: TextStyle(
                              color: Color(0xFF4F46E5),
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            (revQ['question'] ?? '').toString(),
                            style: const TextStyle(
                              color: _navyDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...List.generate(
                            (revQ['options'] as List).length,
                            (idx) {
                              final isPicked = revAns == idx;
                              final isCorrect = idx == revQ['correct_index'];
                              Color bg = Colors.white;
                              Color border = Colors.black12;
                              if (revAns != null) {
                                if (isCorrect) {
                                  bg = const Color(0xFFDCFCE7);
                                  border = const Color(0xFF10B981);
                                } else if (isPicked) {
                                  bg = const Color(0xFFFEE2E2);
                                  border = Colors.redAccent;
                                }
                              }
                              return InkWell(
                                onTap: () => setState(() => _abxLessonReviewAnswers[lKey] = idx),
                                child: Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    color: bg,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: border),
                                  ),
                                  child: Text(
                                    (revQ['options'] as List)[idx].toString(),
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              );
                            },
                          ),
                          if (revAns != null)
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFF10B981)),
                              ),
                              child: Text(
                                'التعليل: ${revQ['explanation'] ?? ''}',
                                style: const TextStyle(fontSize: 11.8, height: 1.45),
                              ),
                            ),
                        ],
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() {
                      if (done) {
                        _completedModules.remove(i);
                      } else {
                        _completedModules.add(i);
                      }
                    }),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: done ? const Color(0xFF10B981) : _navyDark,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: Icon(done ? Icons.check_circle_rounded : Icons.task_alt_rounded),
                    label: Text(done ? 'تم إكمال الوحدة ✓' : 'تحديد الوحدة كمكتملة'),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildLegacyModulesTabUnused() {
    if (_modules.isEmpty) {
      return const Center(child: Text('جاري تحميل الوحدات التعليمية...'));
    }
    final progress = _modules.isEmpty ? 0.0 : _completedModules.length / _modules.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_navyDark, _navy, _blue]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold.withValues(alpha: 0.7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '📊 تقدمك في الوحدات السريرية',
                    style: TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                  Text(
                    '${_completedModules.length} / ${_modules.length}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: Colors.white12,
                  color: _gold,
                ),
              ),
            ],
          ),
        ),
        ...List.generate(_modules.length, (i) {
          final m = _modules[i];
          final done = _completedModules.contains(i);
          final objectives = (m['objectives'] as List?)?.cast<dynamic>() ?? [];
          final sections = (m['sections'] as List?)?.whereType<Map>().toList() ?? [];
          final table = m['comparison_table'] as Map?;
          final pearls = (m['clinical_pearls'] as List?)?.cast<dynamic>() ?? [];
          final redFlags = (m['red_flags'] as List?)?.cast<dynamic>() ?? [];
          final mistakes = (m['common_mistakes'] as List?)?.cast<dynamic>() ?? [];
          final qc = m['quick_check'] as Map?;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: done ? Colors.green.shade400 : _gold.withValues(alpha: 0.35),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: _navyDark.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              leading: CircleAvatar(
                backgroundColor: done ? Colors.green.shade600 : _navy,
                child: done
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : Text('${i + 1}', style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900)),
              ),
              title: Text(
                (m['title'] ?? '').toString(),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _navyDark),
              ),
              subtitle: Text(
                '⏱️ ${m['duration'] ?? ''} • 📖 ${m['reference'] ?? ''}',
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
              children: [
                if ((m['summary'] ?? '').toString().isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F4FA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      m['summary'].toString(),
                      style: const TextStyle(fontSize: 12.8, height: 1.6, color: _navyDark),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (objectives.isNotEmpty) ...[
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text('🎯 الأهداف التعليمية:', style: TextStyle(fontWeight: FontWeight.w900, color: _navy)),
                  ),
                  const SizedBox(height: 4),
                  ...objectives.map((o) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('• ', style: TextStyle(color: _gold, fontWeight: FontWeight.w900)),
                            Expanded(child: Text(o.toString(), style: const TextStyle(fontSize: 12.3, height: 1.45))),
                          ],
                        ),
                      )),
                  const SizedBox(height: 10),
                ],
                ...sections.map((sec) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFBFD),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blueGrey.shade100),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (sec['heading'] ?? '').toString(),
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: _blue),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            (sec['body'] ?? '').toString(),
                            style: const TextStyle(fontSize: 12.5, height: 1.6),
                          ),
                        ],
                      ),
                    )),
                if (table != null) _buildComparisonTable(table),
                if (pearls.isNotEmpty) _buildCalloutBox('💎 نقاط سريرية ذهبية (Clinical Pearls)', pearls, const Color(0xFFFFFBEB), const Color(0xFFB45309)),
                if (redFlags.isNotEmpty) _buildCalloutBox('🚨 علامات خطر (Red Flags)', redFlags, const Color(0xFFFEF2F2), const Color(0xFFB91C1C)),
                if (mistakes.isNotEmpty) _buildCalloutBox('⚠️ أخطاء شائعة يجب تجنبها', mistakes, const Color(0xFFF3F4F6), const Color(0xFF374151)),
                if (qc != null) _buildQuickCheck(i, qc),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() {
                      if (done) {
                        _completedModules.remove(i);
                      } else {
                        _completedModules.add(i);
                      }
                    }),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: done ? Colors.green.shade600 : _navy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: Icon(done ? Icons.check_circle : Icons.task_alt),
                    label: Text(done ? 'تم إتمام الوحدة ✓' : 'تحديد الوحدة كمكتملة'),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildComparisonTable(Map table) {
    final headers = (table['headers'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final rows = (table['rows'] as List?)?.whereType<List>().toList() ?? [];
    if (headers.isEmpty || rows.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _gold.withValues(alpha: 0.4)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(_navy),
          headingTextStyle: const TextStyle(color: _goldLight, fontWeight: FontWeight.w800, fontSize: 12),
          dataTextStyle: const TextStyle(color: _navyDark, fontSize: 11.5),
          columns: headers.map((h) => DataColumn(label: Text(h))).toList(),
          rows: rows
              .map((r) => DataRow(
                    cells: r.map((c) => DataCell(ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 210),
                      child: Text(c.toString()),
                    ))).toList(),
                  ))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildCalloutBox(String title, List items, Color bg, Color fg) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: fg)),
          const SizedBox(height: 5),
          ...items.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text('• ${e.toString()}', style: const TextStyle(fontSize: 12, height: 1.45)),
              )),
        ],
      ),
    );
  }

  Widget _buildQuickCheck(int modIdx, Map qc) {
    final options = (qc['options'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final correct = (qc['correct_index'] as num?)?.toInt() ?? 0;
    final picked = _quickCheckAnswers[modIdx];
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _blue.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚡ سؤال تحقق سريع:', style: TextStyle(fontWeight: FontWeight.w900, color: _navy)),
          const SizedBox(height: 6),
          Text((qc['question'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.8)),
          const SizedBox(height: 8),
          ...List.generate(options.length, (idx) {
            final isPicked = picked == idx;
            final isRight = idx == correct;
            Color bg = Colors.white;
            if (picked != null) {
              if (isRight) bg = Colors.green.shade50;
              else if (isPicked) bg = Colors.red.shade50;
            }
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _quickCheckAnswers[modIdx] = idx),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: picked != null && isRight
                          ? Colors.green
                          : isPicked
                              ? Colors.red
                              : Colors.grey.shade300,
                    ),
                  ),
                  child: Text(options[idx], style: const TextStyle(fontSize: 12.3, fontWeight: FontWeight.w600)),
                ),
              ),
            );
          }),
          if (picked != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '💡 التفسير: ${qc['explanation'] ?? ''}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: picked == correct ? Colors.green.shade800 : Colors.red.shade800,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ===================== TAB 2: CLINICAL DECISION SIMULATOR =====================
  Widget _buildSimulatorTab() {
    final modes = [
      ('💊', 'اختيار المضاد'),
      ('🧫', 'نتائج المزارع'),
      ('⚖️', 'حاسبة الجرعات'),
      ('⚡', 'التداخلات وQT'),
      ('🛡️', 'ترشيد المضادات'),
      ('🚨', 'حساسية البنسلين'),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_navyDark, _navy, _blue]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold, width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      '🧪 مختبر القرار العلاجي للمضادات الحيوية',
                      style: TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _gold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: _gold),
                    ),
                    child: Text(
                      '🏆 النقاط: $_simScore',
                      style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(modes.length, (i) {
                  final sel = _simMode == i;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _simMode = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: sel
                            ? _gold
                            : Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: sel
                              ? _goldLight
                              : _gold.withValues(alpha: 0.55),
                          width: sel ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        '${modes[i].$1} ${modes[i].$2}',
                        style: TextStyle(
                          color: sel ? _navyDark : Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_simMode == 0) _buildSimSelection(),
        if (_simMode == 1) _buildSimCulture(),
        if (_simMode == 2) _buildSimDosing(),
        if (_simMode == 3) _buildSimInteractions(),
        if (_simMode == 4) _buildSimStewardship(),
        if (_simMode == 5) _buildSimAllergy(),
      ],
    );
  }

  Widget _buildSimSelection() {
    const categories = [
      'الكل',
      'التنفسية',
      'المسالك البولية',
      'الجلد والعظام',
      'الجهاز العصبي',
      'الإنتان والدم',
      'البطن والجهاز الهضمي',
      'النسائية والتوليد',
      'الأطفال',
      'المقاومة والترشيد',
      'المدارية والنوعية',
    ];
    final filtered = _selCategory == 'الكل'
        ? kAntibioticsSelector100Cases
        : kAntibioticsSelector100Cases.where((c) => c['category'] == _selCategory).toList();
    final safeIdx = _selCaseIdx.clamp(0, filtered.length - 1);
    final sc = filtered[safeIdx];
    final drugs = (sc['drugs'] as List).cast<Map<String, dynamic>>();
    final caseId = sc['id'] as int;

    return _simCard(
      title: '💊 محاكي اختيار المضاد الحيوي (${kAntibioticsSelector100Cases.length} حالة سريرية)',
      patient: sc['patient'] as String,
      switcher: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: categories.map((cat) {
                final active = _selCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(cat, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? Colors.white : _navyDark)),
                    selected: active,
                    selectedColor: _navyDark,
                    backgroundColor: const Color(0xFFF1F5F9),
                    onSelected: (_) => setState(() {
                      _selCategory = cat;
                      _selCaseIdx = 0;
                      _selPickedDrug = null;
                    }),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: safeIdx > 0
                    ? () => setState(() {
                          _selCaseIdx = safeIdx - 1;
                          _selPickedDrug = null;
                        })
                    : null,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 14),
                label: const Text('السابقة'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Text(
                    'الحالة ${safeIdx + 1} من ${filtered.length} • ${sc['category']}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: _navyDark),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _navyDark),
                onPressed: safeIdx < filtered.length - 1
                    ? () => setState(() {
                          _selCaseIdx = safeIdx + 1;
                          _selPickedDrug = null;
                        })
                    : null,
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                label: const Text('التالية'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('#$caseId — ${sc['title']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: _navyDark)),
          const SizedBox(height: 10),
          ...List.generate(drugs.length, (i) {
            final d = drugs[i];
            final picked = _selPickedDrug == i;
            final isCorrect = d['is_correct'] == true;
            return _simOptionTile(
              label: d['label'] as String,
              picked: picked,
              revealed: _selPickedDrug != null,
              isCorrect: isCorrect,
              feedback: d['feedback'] as String,
              onTap: () => setState(() {
                _selPickedDrug = i;
                if (isCorrect) _awardSimPoint('sel_$caseId');
              }),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSimCulture() {
    final cultures = [
      (
        organism: 'Escherichia coli (ESBL-Positive) — مزرعة دم لمريض إنتان بولي',
        antibiogram: [
          ('Ampicillin', 'R', '≥32'),
          ('Ceftriaxone', 'R', '≥64'),
          ('Ciprofloxacin', 'R', '≥4'),
          ('Meropenem', 'S', '≤0.25'),
        ],
        options: [
          ('Meropenem IV (حساس S • MIC ≤0.25)', true, 'صحيح 100%! في تجرثم الدم بـ ESBL، Meropenem هو الخيار المرجعي الأول (IDSA 2024).'),
          ('Ceftriaxone IV (مقاوم R)', false, 'خطأ: البكتيريا منتجة لـ ESBL ومقاومة لـ Ceftriaxone.'),
          ('Ciprofloxacin PO (مقاوم R)', false, 'خطأ: النتيجة R تعني فشلاً علاجياً متوقعاً.'),
        ],
      ),
      (
        organism: 'Staphylococcus aureus (MSSA — Cefoxitin Screen Negative) — مزرعة دم',
        antibiogram: [
          ('Penicillin', 'R', '≥0.5'),
          ('Oxacillin / Cefazolin', 'S', '≤0.25'),
          ('Vancomycin', 'S', '1.0'),
        ],
        options: [
          ('Cefazolin IV أو Oxacillin IV', true, 'اختيار خبير! في MSSA، Cefazolin/Oxacillin أعلى فعالية وأقل وفيات من Vancomycin.'),
          ('Vancomycin IV', false, 'أقل فعالية: رغم أنه S، لكن Vancomycin أضعف سريرياً من Cefazolin ضد MSSA ويزيد سمية الكلى.'),
          ('Penicillin G', false, 'خطأ: البكتيريا مقاومة (R) للبنسلين بسبب إنزيم Beta-lactamase.'),
        ],
      ),
    ];
    final c = cultures[_cultCaseIdx];
    return _simCard(
      title: '🧫 محاكي قراءة المزارع والحساسية (Antibiogram)',
      patient: c.organism,
      switcher: Row(
        children: List.generate(cultures.length, (i) => Padding(
          padding: const EdgeInsets.only(left: 8),
          child: OutlinedButton(
            onPressed: () => setState(() {
              _cultCaseIdx = i;
              _cultPickedDrug = null;
            }),
            child: Text('مزرعة ${i + 1}'),
          ),
        )),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DataTable(
            headingRowColor: WidgetStateProperty.all(_navy),
            headingTextStyle: const TextStyle(color: _goldLight, fontWeight: FontWeight.w800, fontSize: 12),
            columns: const [
              DataColumn(label: Text('المضاد')),
              DataColumn(label: Text('الحساسية')),
              DataColumn(label: Text('MIC')),
            ],
            rows: c.antibiogram.map((r) => DataRow(cells: [
              DataCell(Text(r.$1, style: const TextStyle(fontWeight: FontWeight.w700))),
              DataCell(Text(r.$2, style: TextStyle(fontWeight: FontWeight.w900, color: r.$2 == 'S' ? Colors.green.shade700 : Colors.red.shade700))),
              DataCell(Text(r.$3)),
            ])).toList(),
          ),
          const SizedBox(height: 12),
          ...List.generate(c.options.length, (i) {
            final o = c.options[i];
            return _simOptionTile(
              label: o.$1,
              picked: _cultPickedDrug == i,
              revealed: _cultPickedDrug != null,
              isCorrect: o.$2,
              feedback: o.$3,
              onTap: () => setState(() {
                _cultPickedDrug = i;
                if (o.$2) _awardSimPoint('cult_$_cultCaseIdx');
              }),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSimDosing() {
    final crclRaw = ((140 - _doseAge) * _doseWeight) / (72 * _doseScr);
    final crcl = (_doseFemale ? crclRaw * 0.85 : crclRaw).clamp(5.0, 160.0);
    final drugs = ['Meropenem (إنتان شديد)', 'Vancomycin (MRSA)', 'Ceftriaxone (التهاب رئوي)', 'Nitrofurantoin (التهاب مثانة)'];

    String rec;
    String ref;
    bool unsafe = false;
    if (_doseDrugIdx == 0) {
      ref = 'IDSA / Sanford Renal Dosing Reference';
      if (crcl >= 50) rec = 'الجرعة المرجعية: 1g IV كل 8 ساعات (تعديل كلوي غير مطلوب).';
      else if (crcl >= 26) rec = 'تعديل كلوي (CrCl 26–49): جرعة أولية 1g كاملة ثم 1g IV كل 12 ساعة.';
      else if (crcl >= 10) rec = 'تعديل كلوي (CrCl 10–25): جرعة أولية 1g كاملة ثم 500mg IV كل 12 ساعة (مراقبة النوبات).';
      else rec = 'قصور كلوي شديد (CrCl <10): 500mg IV كل 24 ساعة مع استشارة الصيدلي السريري.';
    } else if (_doseDrugIdx == 1) {
      ref = 'IDSA/ASHP Vancomycin Consensus (2020)';
      final load = (25 * _doseWeight).round().clamp(1000, 3000);
      rec = 'الجرعة التحميلية (Loading): ~$load mg IV (25 mg/kg) كاملة بغض النظر عن الكلى، ثم جرعة الاستمرار تُضبط بمراقبة TDM (الهدف AUC/MIC 400–600) — وبسبب CrCl=${crcl.toStringAsFixed(0)} mL/min يتطلب فواصل أطول ومراجعة الصيدلي السريري.';
    } else if (_doseDrugIdx == 2) {
      ref = 'WHO AWaRe (2022) / BNF';
      rec = 'Ceftriaxone 1–2g IV كل 24 ساعة — لا يتطلب تعديلاً كلوياً روتينياً (إخراج كلوي وصفراوي مزدوج).';
    } else {
      ref = 'IDSA UTI Guidelines / Beers Criteria';
      if (crcl < 30) {
        unsafe = true;
        rec = '⛔ ممنوع طبياً عند CrCl < 30 mL/min! لا يحقق تركيزاً بولياً فعّالاً ويزيد خطر السمية العصبية والرئوية — اختر بديلاً آمناً.';
      } else {
        rec = 'Nitrofurantoin Macrocrystals 100mg PO كل 12 ساعة لمدة 5 أيام (لالتهاب المثانة البسيط فقط، وليس لالتهاب الكلى).';
      }
    }

    return _simCard(
      title: '⚖️ محاكي الجرعات وحاسبة الكلى (Cockcroft-Gault)',
      patient: 'أدخل بيانات المريض لحساب CrCl وتحديد التعديل الكلوي المرجعي الآمن:',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: List.generate(drugs.length, (i) => ChoiceChip(
              selected: _doseDrugIdx == i,
              selectedColor: _gold,
              label: Text(drugs[i], style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
              onSelected: (_) => setState(() => _doseDrugIdx = i),
            )),
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('الجنس: أنثى (ضرب الناتج في 0.85)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            value: _doseFemale,
            onChanged: (v) => setState(() => _doseFemale = v),
          ),
          Text('العمر: ${_doseAge.round()} سنة', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
          Slider(value: _doseAge, min: 18, max: 95, onChanged: (v) => setState(() => _doseAge = v)),
          Text('الوزن: ${_doseWeight.round()} كغم', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
          Slider(value: _doseWeight, min: 40, max: 130, onChanged: (v) => setState(() => _doseWeight = v)),
          Text('الكرياتينين (SCr): ${_doseScr.toStringAsFixed(1)} mg/dL', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
          Slider(value: _doseScr, min: 0.5, max: 5.0, onChanged: (v) => setState(() => _doseScr = v)),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: unsafe ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: unsafe ? Colors.red : Colors.green),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تصفية الكرياتينين المحسوبة (CrCl): ${crcl.toStringAsFixed(1)} mL/min',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: unsafe ? Colors.red.shade900 : Colors.green.shade900),
                ),
                const SizedBox(height: 6),
                Text(rec, style: const TextStyle(fontSize: 12.5, height: 1.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('📖 المرجع: $ref', style: const TextStyle(fontSize: 11, color: Colors.black54)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimInteractions() {
    final items = [
      (
        patient: 'مريض 72 سنة يتناول Amiodarone وFurosemide (K+ = 3.1 mEq/L) ووُصف له Levofloxacin + Azithromycin.',
        options: [
          ('خطر شديد لإطالة QT وTorsades de Pointes — يجب تغيير المضاد وتصحيح البوتاسيوم ومراقبة ECG', true, 'ممتاز! الجمع بين Amiodarone + Levofloxacin + Azithromycin مع نقص K+ يرفع خطر اضطراب النظم المميت.'),
          ('لا يوجد تداخل مهم — استمر على نفس الوصفة', false, 'خطير جداً: هذا أحد أخطر تداخلات إطالة QT السريرية.'),
        ],
      ),
      (
        patient: 'مريض إنتان يتلقى Vancomycin IV وأُضيف له Piperacillin-Tazobactam IV لمدة 5 أيام.',
        options: [
          ('ارتفاع كبير في خطر القصور الكلوي الحاد (AKI) — يُفضّل استبدال Pip-Tazo بـ Cefepime ومراقبة الكلى', true, 'صحيح 100%! الجمع بين Vancomycin وPip-Tazo يضاعف خطر AKI.'),
          ('يحمي الكلى من السمية', false, 'غير صحيح إطلاقاً؛ بل يرفع خطر السمية الكلوية بشكل موثّق.'),
        ],
      ),
    ];
    final it = items[_interIdx];
    return _simCard(
      title: '⚡ محاكي التداخلات الدوائية وسمية الأعضاء',
      patient: it.patient,
      switcher: Row(
        children: List.generate(items.length, (i) => Padding(
          padding: const EdgeInsets.only(left: 8),
          child: OutlinedButton(
            onPressed: () => setState(() {
              _interIdx = i;
              _interPicked = null;
            }),
            child: Text('تداخل ${i + 1}'),
          ),
        )),
      ),
      body: Column(
        children: List.generate(it.options.length, (i) {
          final o = it.options[i];
          return _simOptionTile(
            label: o.$1,
            picked: _interPicked == i,
            revealed: _interPicked != null,
            isCorrect: o.$2,
            feedback: o.$3,
            onTap: () => setState(() {
              _interPicked = i;
              if (o.$2) _awardSimPoint('inter_$_interIdx');
            }),
          );
        }),
      ),
    );
  }

  Widget _buildSimStewardship() {
    final items = [
      (
        patient: 'اليوم 3 في الجناح (Antibiotic Time-out): مريضة التهاب رئوي بدأت على Ceftriaxone IV + Azithromycin. الآن بدون حمى منذ 30 ساعة، تأكل وتشرب طبيعياً، WBC عادت للطبيعي.',
        options: [
          ('التحويل من الوريدي إلى الفموي (IV-to-PO Switch) وإكمال مدة 5 أيام إجمالاً', true, 'قرار ترشيد ممتاز (IDSA/ATS 2019): التحويل للفموي عند الاستقرار السريري يقلل التنويم ومضاعفات القسطرة.'),
          ('الاستمرار على الوريدي لمدة 14 يوماً احتياطاً', false, 'إفراط غير مبرر يزيد خطر عدوى القساطر وC. difficile.'),
        ],
      ),
    ];
    final it = items[_stewIdx];
    return _simCard(
      title: '🛡️ محاكي ترشيد المضادات (Antimicrobial Stewardship)',
      patient: it.patient,
      body: Column(
        children: List.generate(it.options.length, (i) {
          final o = it.options[i];
          return _simOptionTile(
            label: o.$1,
            picked: _stewPicked == i,
            revealed: _stewPicked != null,
            isCorrect: o.$2,
            feedback: o.$3,
            onTap: () => setState(() {
              _stewPicked = i;
              if (o.$2) _awardSimPoint('stew_$_stewIdx');
            }),
          );
        }),
      ),
    );
  }

  Widget _buildSimAllergy() {
    final items = [
      (
        patient: 'مريضة لديها تاريخ موثّق لصدمة تأقية (Anaphylaxis ووذمة حنجرة) بعد Amoxicillin قبل عامين، وتحتاج تغطية لسالبة الغرام واللاهوائيات.',
        options: [
          ('تجنب البنسلينات تماماً واستخدام Aztreonam + Metronidazole (تقييم الحساسية يتم عبر مختص فقط)', true, 'قرار آمن 100%! Aztreonam آمن في الحساسية التأقية للبنسلين، ولا يُجرى اختبار تحدي دوائي ذاتياً.'),
          ('إعطاء Piperacillin-Tazobactam مع مراقبة المريضة', false, 'خطير وممنوع: Piperacillin من عائلة البنسلينات وقد يسبب صدمة تأقية قاتلة.'),
        ],
      ),
    ];
    final it = items[_allergyIdx];
    return _simCard(
      title: '🚨 محاكي تقييم الحساسية الدوائية الآمن',
      patient: it.patient,
      body: Column(
        children: List.generate(it.options.length, (i) {
          final o = it.options[i];
          return _simOptionTile(
            label: o.$1,
            picked: _allergyPicked == i,
            revealed: _allergyPicked != null,
            isCorrect: o.$2,
            feedback: o.$3,
            onTap: () => setState(() {
              _allergyPicked = i;
              if (o.$2) _awardSimPoint('allergy_$_allergyIdx');
            }),
          );
        }),
      ),
    );
  }

  Widget _simCard({required String title, required String patient, Widget? switcher, required Widget body}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withValues(alpha: 0.45)),
        boxShadow: [BoxShadow(color: _navyDark.withValues(alpha: 0.06), blurRadius: 12)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: _navyDark)),
          if (switcher != null) ...[const SizedBox(height: 8), switcher],
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(patient, style: const TextStyle(fontSize: 12.6, height: 1.5, fontWeight: FontWeight.w700, color: _navy)),
          ),
          const SizedBox(height: 12),
          body,
        ],
      ),
    );
  }

  Widget _simOptionTile({
    required String label,
    required bool picked,
    required bool revealed,
    required bool isCorrect,
    required String feedback,
    required VoidCallback onTap,
  }) {
    Color bg = Colors.white;
    Color border = Colors.grey.shade300;
    if (revealed) {
      if (isCorrect) {
        bg = Colors.green.shade50;
        border = Colors.green;
      } else if (picked) {
        bg = Colors.red.shade50;
        border = Colors.red;
      }
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
              if (revealed && (picked || isCorrect)) ...[
                const SizedBox(height: 6),
                Text(
                  feedback,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: isCorrect ? Colors.green.shade900 : Colors.red.shade900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ===================== TAB 3: CLINICAL CASES (10) =====================
  Widget _buildCasesTab() {
    if (_cases.isEmpty) return const Center(child: Text('جاري تحميل الحالات السريرية...'));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _cases.length,
      itemBuilder: (ctx, i) {
        final c = _cases[i];
        final options = (c['options'] as List?)?.map((e) => e.toString()).toList() ?? [];
        final correct = (c['correct_index'] as num?)?.toInt() ?? 0;
        final picked = _caseAnswers[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text((c['title'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: _navyDark)),
              const SizedBox(height: 8),
              _caseInfoLine('👤 المريض', c['patient']),
              _caseInfoLine('📋 التاريخ', c['history']),
              _caseInfoLine('💓 العلامات الحيوية', c['vitals']),
              _caseInfoLine('🧪 المختبر', c['labs']),
              _caseInfoLine('🧫 المزرعة', c['culture']),
              const Divider(height: 20),
              Text((c['question'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.2, color: _blue)),
              const SizedBox(height: 8),
              ...List.generate(options.length, (idx) => _simOptionTile(
                    label: options[idx],
                    picked: picked == idx,
                    revealed: picked != null,
                    isCorrect: idx == correct,
                    feedback: idx == correct ? '✅ ${c['explanation'] ?? ''}' : '❌ خيار غير أمثل — راجع التفسير الصحيح أعلاه.',
                    onTap: () => setState(() => _caseAnswers[i] = idx),
                  )),
              if (picked != null && (c['pearl'] ?? '').toString().isNotEmpty)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _gold),
                  ),
                  child: Text('💎 قاعدة ذهبية: ${c['pearl']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF92400E))),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _caseInfoLine(String label, dynamic value) {
    final v = (value ?? '').toString();
    if (v.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: _navyDark, fontSize: 12.2, height: 1.45),
          children: [
            TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w900, color: _navy)),
            TextSpan(text: v),
          ],
        ),
      ),
    );
  }

  // ===================== TAB 4: FLASHCARDS (20) =====================
  Widget _buildFlashcardsTab() {
    if (_flashcards.isEmpty) return const Center(child: Text('جاري تحميل البطاقات التعليمية...'));
    final tags = ['الكل', ...{for (final f in _flashcards) (f['tag'] ?? 'عام').toString()}];
    final filtered = _fcTag == 'الكل'
        ? _flashcards
        : _flashcards.where((f) => (f['tag'] ?? '').toString() == _fcTag).toList();
    final safeIdx = _fcIndex.clamp(0, filtered.length - 1);
    final card = filtered[safeIdx];
    final cardId = (card['id'] as num?)?.toInt() ?? safeIdx;
    final mastered = _knownCards.contains(cardId);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: tags.map((t) => Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ChoiceChip(
                selected: _fcTag == t,
                selectedColor: _gold,
                label: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                onSelected: (_) => setState(() {
                  _fcTag = t;
                  _fcIndex = 0;
                  _fcFlipped = false;
                }),
              ),
            )).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'بطاقة ${safeIdx + 1} من ${filtered.length} • المتقنة: ${_knownCards.length} / ${_flashcards.length}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w800, color: _navy),
        ),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setState(() => _fcFlipped = !_fcFlipped),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            constraints: const BoxConstraints(minHeight: 240),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _fcFlipped ? [const Color(0xFF064E3B), const Color(0xFF047857)] : [_navyDark, _navy, _blue],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _gold, width: 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _fcFlipped ? '💡 الإجابة العلمية' : '❓ اضغط لقلب البطاقة (${card['tag'] ?? ''})',
                  style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                Text(
                  (_fcFlipped ? card['back'] : card['front']).toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, height: 1.55),
                ),
                if (_fcFlipped) ...[
                  const SizedBox(height: 12),
                  Text(
                    '📖 ${card['explanation'] ?? ''}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.45),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '💎 ${card['pearl'] ?? ''}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _goldLight, fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: safeIdx > 0 ? () => setState(() { _fcIndex = safeIdx - 1; _fcFlipped = false; }) : null,
                icon: const Icon(Icons.chevron_right),
                label: const Text('السابقة'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => setState(() {
                  if (mastered) _knownCards.remove(cardId);
                  else _knownCards.add(cardId);
                }),
                style: ElevatedButton.styleFrom(
                  backgroundColor: mastered ? Colors.green : _gold,
                  foregroundColor: mastered ? Colors.white : _navyDark,
                ),
                icon: Icon(mastered ? Icons.check_circle : Icons.star_rounded),
                label: Text(mastered ? 'متقنة ✓' : 'أتقنتها'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: safeIdx < filtered.length - 1 ? () => setState(() { _fcIndex = safeIdx + 1; _fcFlipped = false; }) : null,
                icon: const Icon(Icons.chevron_left),
                label: const Text('التالية'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
