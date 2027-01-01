import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'clinical_toxicology_modules_data.dart';
import 'clinical_toxicology_assessments_data.dart';
import 'interactive_exam_widget.dart';
import 'structured_lesson_view.dart';

class ClinicalToxicologyMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;
  const ClinicalToxicologyMasteryPage({super.key, required this.course});

  @override
  State<ClinicalToxicologyMasteryPage> createState() =>
      _ClinicalToxicologyMasteryPageState();
}

class _ClinicalToxicologyMasteryPageState
    extends State<ClinicalToxicologyMasteryPage>
    with SingleTickerProviderStateMixin {
  static const _obsidian = Color(0xFF0B1120);
  static const _indigoDeep = Color(0xFF1E1B4B);
  static const _cyan = Color(0xFF06B6D4);
  static const _emerald = Color(0xFF10B981);
  static const _surface = Color(0xFFF1F5F9);
  static const _prefsKey = 'course10_clinical_toxicology_completed';

  late TabController _tabController;
  int _selectedModuleIndex = 0;
  final Set<String> _completedModules = {};
  final Map<String, int> _lessonReviewAnswers = {};
  final Map<String, int> _quickCheckAnswers = {};

  // Simulator state
  int _simIndex = 0;
  int? _simPicked;

  // Cases state
  final Map<String, int> _caseAnswers = {};

  // Flashcards state
  int _flashIndex = 0;
  bool _flashFlipped = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_prefsKey) ?? [];
    if (mounted) setState(() => _completedModules.addAll(saved));
  }

  Future<void> _toggleComplete(String id) async {
    setState(() {
      if (_completedModules.contains(id)) {
        _completedModules.remove(id);
      } else {
        _completedModules.add(id);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey, _completedModules.toList());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _completedModules.length / kClinicalToxicologyModules.length;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _surface,
        appBar: AppBar(
          backgroundColor: _obsidian,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إتقان علم السموم السريري وطوارئ التسمم',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900),
              ),
              Text(
                'Clinical Toxicology & Overdose Mastery',
                style: TextStyle(fontSize: 11, color: Color(0xFF22D3EE)),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            indicatorColor: _cyan,
            indicatorWeight: 3,
            labelColor: const Color(0xFF22D3EE),
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            tabs: const [
              Tab(text: '📚 الوحدات (10)'),
              Tab(text: '🧪 محاكي السموم'),
              Tab(text: '🩺 الحالات (15)'),
              Tab(text: '🃏 البطاقات (30)'),
              Tab(text: '🎓 الامتحان (40)'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildModulesTab(progress),
            _buildSimulatorTab(),
            _buildCasesTab(),
            _buildFlashcardsTab(),
            InteractiveExamWidget(
              course: widget.course,
              exam: kClinicalToxicologyFinalExam,
              certificateNote: 'أكاديمية لمحة الطبية — LAMHAH ACADEMY',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModulesTab(double progress) {
    final mod = kClinicalToxicologyModules[_selectedModuleIndex];
    final modId = mod['id'].toString();
    final isDone = _completedModules.contains(modId);
    final lessons = List<Map<String, dynamic>>.from(mod['lessons'] as List);
    final qc = mod['quick_check'] as Map<String, dynamic>?;
    final qcAns = _quickCheckAnswers[modId];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_obsidian, _indigoDeep]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _cyan.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'التقدم الأكاديمي: ${_completedModules.length}/${kClinicalToxicologyModules.length} وحدة',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      color: Color(0xFF34D399),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: Colors.white12,
                  color: _emerald,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: kClinicalToxicologyModules.length,
            itemBuilder: (_, i) {
              final m = kClinicalToxicologyModules[i];
              final sel = i == _selectedModuleIndex;
              final done = _completedModules.contains(m['id'].toString());
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  selected: sel,
                  selectedColor: _obsidian,
                  backgroundColor: Colors.white,
                  label: Text(
                    '${done ? "✓ " : ""}وحدة ${i + 1}',
                    style: TextStyle(
                      color: sel ? const Color(0xFF22D3EE) : _obsidian,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  onSelected: (_) => setState(() => _selectedModuleIndex = i),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _cyan.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                mod['title'] ?? '',
                style: const TextStyle(
                  color: _obsidian,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'المرجع: ${mod['reference'] ?? ''}',
                style: const TextStyle(
                  color: Color(0xFF475569),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () => _toggleComplete(modId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDone ? _emerald : _obsidian,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: Icon(isDone ? Icons.check_circle : Icons.bookmark_add),
                label: Text(
                  isDone ? 'تم إتمام الوحدة ✓' : 'تحديد الوحدة كمكتملة',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...lessons.asMap().entries.map((entry) {
          final li = entry.key;
          final l = entry.value;
          final lKey = '${modId}_L$li';
          final revQ = l['review_question'] as Map<String, dynamic>?;
          final revAns = _lessonReviewAnswers[lKey];
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _cyan.withValues(alpha: 0.28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l['heading'] ?? '',
                  style: const TextStyle(
                    color: _obsidian,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                StructuredLessonView(text: l['body'] ?? ''),
                if (revQ != null) ...[
                  const Divider(height: 22),
                  const Text(
                    '📝 سؤال مراجعة نهاية الدرس:',
                    style: TextStyle(
                      color: Color(0xFF4F46E5),
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    revQ['question'] ?? '',
                    style: const TextStyle(
                      color: _obsidian,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...List.generate((revQ['options'] as List).length, (idx) {
                    final isPicked = revAns == idx;
                    final isCorrect = idx == revQ['correct_index'];
                    Color bg = _surface;
                    Color border = Colors.black12;
                    if (revAns != null) {
                      if (isCorrect) {
                        bg = const Color(0xFFDCFCE7);
                        border = _emerald;
                      } else if (isPicked) {
                        bg = const Color(0xFFFEE2E2);
                        border = Colors.redAccent;
                      }
                    }
                    return InkWell(
                      onTap: () =>
                          setState(() => _lessonReviewAnswers[lKey] = idx),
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
                            color: _obsidian,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  }),
                  if (revAns != null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _emerald),
                      ),
                      child: Text(
                        'التعليل: ${revQ['explanation'] ?? ''}',
                        style: const TextStyle(
                          color: _obsidian,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          );
        }),
        if (qc != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _emerald.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '⚡ اختبار سريع للوحدة',
                  style: TextStyle(
                    color: _emerald,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  qc['question'] ?? '',
                  style: const TextStyle(
                    color: _obsidian,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 10),
                ...List.generate((qc['options'] as List).length, (idx) {
                  final picked = qcAns == idx;
                  final correct = idx == qc['correct_index'];
                  return InkWell(
                    onTap: () => setState(() => _quickCheckAnswers[modId] = idx),
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: qcAns == null
                            ? _surface
                            : correct
                                ? const Color(0xFFDCFCE7)
                                : picked
                                    ? const Color(0xFFFEE2E2)
                                    : _surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text((qc['options'] as List)[idx].toString()),
                    ),
                  );
                }),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSimulatorTab() {
    final s = kToxSimScenarios[_simIndex];
    final opts = List<String>.from(s['options'] as List);
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF050B14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _cyan.withValues(alpha: 0.65), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.monitor_heart_rounded, color: Color(0xFF34D399)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'محاكي طوارئ السموم والترياقات (${_simIndex + 1}/${kToxSimScenarios.length})',
                      style: const TextStyle(
                        color: Color(0xFF22D3EE),
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                s['title'] ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _emerald.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'العلامات الحيوية: ${s['vitals']}',
                      style: const TextStyle(
                        color: Color(0xFF34D399),
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'المخبر/التقييم: ${s['labs']}',
                      style: const TextStyle(
                        color: Color(0xFFFBBF24),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                s['prompt'] ?? '',
                style: const TextStyle(
                  color: Color(0xFFE2E8F0),
                  fontSize: 13.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              ...List.generate(opts.length, (i) {
                final picked = _simPicked == i;
                final correct = i == s['correct_index'];
                return InkWell(
                  onTap: () => setState(() => _simPicked = i),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _simPicked == null
                          ? const Color(0xFF1E293B)
                          : correct
                              ? const Color(0xFF065F46)
                              : picked
                                  ? const Color(0xFF7F1D1D)
                                  : const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _simPicked != null && correct
                            ? _emerald
                            : Colors.white12,
                      ),
                    ),
                    child: Text(
                      opts[i],
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }),
              if (_simPicked != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F2922),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _emerald),
                  ),
                  child: Text(
                    'التحليل السريري: ${s['explanation']}',
                    style: const TextStyle(
                      color: Color(0xFFA7F3D0),
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _simIndex > 0
                          ? () => setState(() {
                                _simIndex--;
                                _simPicked = null;
                              })
                          : null,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white30),
                      ),
                      child: const Text('السيناريو السابق'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _simIndex < kToxSimScenarios.length - 1
                          ? () => setState(() {
                                _simIndex++;
                                _simPicked = null;
                              })
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _cyan,
                        foregroundColor: _obsidian,
                      ),
                      child: const Text(
                        'السيناريو التالي',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: kClinicalToxicologyCases.length,
      itemBuilder: (_, i) {
        final c = kClinicalToxicologyCases[i];
        final cid = c['id'].toString();
        final ans = _caseAnswers[cid];
        final opts = List<String>.from(c['options'] as List);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _cyan.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'حالة ${i + 1}: ${c['title']}',
                style: const TextStyle(
                  color: _obsidian,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                c['scenario'] ?? '',
                style: const TextStyle(fontSize: 12.5, height: 1.5),
              ),
              const SizedBox(height: 10),
              ...List.generate(opts.length, (idx) {
                final picked = ans == idx;
                final correct = idx == c['correct_index'];
                return InkWell(
                  onTap: () => setState(() => _caseAnswers[cid] = idx),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ans == null
                          ? _surface
                          : correct
                              ? const Color(0xFFDCFCE7)
                              : picked
                                  ? const Color(0xFFFEE2E2)
                                  : _surface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(opts[idx], style: const TextStyle(fontSize: 12.5)),
                  ),
                );
              }),
              if (ans != null)
                Text(
                  'التعليل: ${c['explanation']}',
                  style: const TextStyle(
                    color: Color(0xFF047857),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFlashcardsTab() {
    final fc = kClinicalToxicologyFlashcards[_flashIndex];
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'البطاقة ${_flashIndex + 1} من ${kClinicalToxicologyFlashcards.length}',
            style: const TextStyle(fontWeight: FontWeight.w900, color: _obsidian),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: () => setState(() => _flashFlipped = !_flashFlipped),
            borderRadius: BorderRadius.circular(24),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 220),
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _flashFlipped
                      ? [const Color(0xFF065F46), const Color(0xFF0F766E)]
                      : [_obsidian, _indigoDeep],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _cyan.withValues(alpha: 0.6), width: 1.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _flashFlipped ? 'الإجابة والترياق الذهبي' : 'اضغط لقلب البطاقة',
                    style: const TextStyle(
                      color: Color(0xFF22D3EE),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _flashFlipped ? (fc['back'] ?? '') : (fc['front'] ?? ''),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              OutlinedButton.icon(
                onPressed: _flashIndex > 0
                    ? () => setState(() {
                          _flashIndex--;
                          _flashFlipped = false;
                        })
                    : null,
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('السابقة'),
              ),
              ElevatedButton.icon(
                onPressed: _flashIndex < kClinicalToxicologyFlashcards.length - 1
                    ? () => setState(() {
                          _flashIndex++;
                          _flashFlipped = false;
                        })
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _obsidian,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('التالية'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
