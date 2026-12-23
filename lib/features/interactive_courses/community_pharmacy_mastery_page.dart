import 'package:flutter/material.dart';
import 'community_pharmacy_assessments_data.dart';
import 'community_pharmacy_modules_data.dart';
import 'interactive_exam_widget.dart';
import 'structured_lesson_view.dart';

/// إتقان الصيدلة المجتمعية والأدوية اللاوصفية وإدارة الصيدليات | Community Pharmacy & OTC Mastery
class CommunityPharmacyMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;

  const CommunityPharmacyMasteryPage({super.key, required this.course});

  @override
  State<CommunityPharmacyMasteryPage> createState() =>
      _CommunityPharmacyMasteryPageState();
}

class _CommunityPharmacyMasteryPageState
    extends State<CommunityPharmacyMasteryPage>
    with SingleTickerProviderStateMixin {
  static const _obsidian = Color(0xFF0B1120);
  static const _indigo = Color(0xFF1E1B4B);
  static const _emerald = Color(0xFF10B981);
  static const _cyan = Color(0xFF06B6D4);
  static const _cyanLight = Color(0xFF22D3EE);

  late final TabController _tabs;
  final Set<int> _completedUnits = {};
  final Map<String, int> _lessonReviewAnswers = {};

  // Simulator state
  int _simIdx = 0;
  int? _simPicked;
  int _simScore = 0;
  final Set<int> _simAnswered = {};

  // Flashcards state
  int _fcIdx = 0;
  bool _fcFlipped = false;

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

  @override
  Widget build(BuildContext context) {
    final title = (widget.course['title'] ?? 'إتقان الصيدلة المجتمعية و OTC').toString();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _obsidian,
          foregroundColor: Colors.white,
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            indicatorColor: _cyanLight,
            labelColor: _cyanLight,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
            tabs: const [
              Tab(icon: Icon(Icons.menu_book_rounded, size: 18), text: 'المنهج (20 درساً)'),
              Tab(icon: Icon(Icons.local_pharmacy_rounded, size: 18), text: 'محاكي الكاونتر'),
              Tab(icon: Icon(Icons.medical_services_rounded, size: 18), text: 'الحالات السريرية'),
              Tab(icon: Icon(Icons.style_rounded, size: 18), text: 'البطاقات الذكية'),
              Tab(icon: Icon(Icons.workspace_premium_rounded, size: 18), text: 'الاختبار والشهادة'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            _buildCurriculumTab(),
            _buildSimulatorTab(),
            _buildCasesTab(),
            _buildFlashcardsTab(),
            InteractiveExamWidget(
              course: widget.course,
              questions: kCommunityPharmacyExamQuestions,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurriculumTab() {
    final total = kCommunityPharmacyDeepUnits.length;
    final progress = total == 0 ? 0.0 : _completedUnits.length / total;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_obsidian, _indigo, Color(0xFF0F172A)]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _cyan.withValues(alpha: 0.55)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '💊 تقدمك في الصيدلة المجتمعية (10 وحدات • 20 درساً)',
                    style: TextStyle(color: _cyanLight, fontWeight: FontWeight.w900, fontSize: 13),
                  ),
                  Text(
                    '${_completedUnits.length} / $total',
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
                  color: _emerald,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '⚠️ ملاحظة تعليمية: هذه الدورة والمحاكي لأغراض التدريب الصيدلاني السريري ولا تُغني عن المراجعة الطبية المباشرة.',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ),
        ...List.generate(total, (ui) {
          final unit = kCommunityPharmacyDeepUnits[ui];
          final uid = (unit['id'] ?? 'cp$ui').toString();
          final lessons = List<Map<String, dynamic>>.from(unit['lessons'] as List);
          final done = _completedUnits.contains(ui);
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: done ? _emerald : _cyan.withValues(alpha: 0.3),
                width: 1.2,
              ),
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
              leading: CircleAvatar(
                backgroundColor: done ? _emerald : _obsidian,
                child: done
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : Text(
                        '${ui + 1}'.padLeft(2, '0'),
                        style: const TextStyle(color: _cyanLight, fontWeight: FontWeight.w900, fontSize: 12),
                      ),
              ),
              title: Text(
                (unit['title'] ?? '').toString(),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _obsidian),
              ),
              subtitle: Text(
                '${lessons.length} دروس عميقة • ${unit['reference'] ?? ''}',
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
              children: [
                ...lessons.asMap().entries.map((entry) {
                  final li = entry.key;
                  final l = entry.value;
                  final lKey = '${uid}_L$li';
                  final revQ = l['review_question'] as Map<String, dynamic>?;
                  final revAns = _lessonReviewAnswers[lKey];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _cyan.withValues(alpha: 0.25)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (l['heading'] ?? '').toString(),
                          style: const TextStyle(color: _obsidian, fontSize: 14, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        StructuredLessonView(text: (l['body'] ?? '').toString()),
                        if (revQ != null) ...[
                          const Divider(height: 20),
                          const Text(
                            '📝 سؤال مراجعة نهاية الدرس:',
                            style: TextStyle(color: Color(0xFF4F46E5), fontWeight: FontWeight.w900, fontSize: 12.5),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            (revQ['question'] ?? '').toString(),
                            style: const TextStyle(color: _obsidian, fontWeight: FontWeight.w800, fontSize: 12.5),
                          ),
                          const SizedBox(height: 8),
                          ...List.generate((revQ['options'] as List).length, (idx) {
                            final isPicked = revAns == idx;
                            final isCorrect = idx == revQ['correct_index'];
                            Color bg = Colors.white;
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
                              onTap: () => setState(() => _lessonReviewAnswers[lKey] = idx),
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
                          }),
                          if (revAns != null)
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: _emerald),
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
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() {
                      if (done) {
                        _completedUnits.remove(ui);
                      } else {
                        _completedUnits.add(ui);
                      }
                    }),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: done ? _emerald : _obsidian,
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

  Widget _buildSimulatorTab() {
    final s = kCommunityPharmacySimScenarios[_simIdx];
    final opts = List<String>.from(s['options'] as List);
    final correct = s['correct_index'] as int;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_obsidian, _indigo]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _cyan.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '💊 سيناريو ${_simIdx + 1} من ${kCommunityPharmacySimScenarios.length}',
                style: const TextStyle(color: _cyanLight, fontWeight: FontWeight.w900, fontSize: 14),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: _emerald.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: _emerald),
                ),
                child: Text(
                  'النقاط: $_simScore / ${kCommunityPharmacySimScenarios.length}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s['title'].toString(),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5, color: _obsidian),
                ),
                const SizedBox(height: 8),
                Text(
                  s['prompt'].toString(),
                  style: const TextStyle(fontSize: 13.5, height: 1.6, color: Color(0xFF334155)),
                ),
                const SizedBox(height: 14),
                ...List.generate(opts.length, (i) {
                  final picked = _simPicked == i;
                  final isRight = i == correct;
                  Color bg = const Color(0xFFF8FAFC);
                  Color border = Colors.black12;
                  if (_simPicked != null) {
                    if (isRight) {
                      bg = const Color(0xFFDCFCE7);
                      border = _emerald;
                    } else if (picked) {
                      bg = const Color(0xFFFEE2E2);
                      border = Colors.redAccent;
                    }
                  }
                  return InkWell(
                    onTap: _simPicked != null
                        ? null
                        : () => setState(() {
                              _simPicked = i;
                              if (!_simAnswered.contains(_simIdx)) {
                                _simAnswered.add(_simIdx);
                                if (i == correct) _simScore++;
                              }
                            }),
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border, width: 1.2),
                      ),
                      child: Text(opts[i], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                  );
                }),
                if (_simPicked != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _emerald),
                    ),
                    child: Text(
                      '💡 القرار الصيدلاني الصحيح: ${s['explanation']}',
                      style: const TextStyle(fontSize: 12.5, height: 1.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _simIdx > 0
                            ? () => setState(() {
                                  _simIdx--;
                                  _simPicked = null;
                                })
                            : null,
                        child: const Text('السابق'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _obsidian,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _simIdx < kCommunityPharmacySimScenarios.length - 1
                            ? () => setState(() {
                                  _simIdx++;
                                  _simPicked = null;
                                })
                            : null,
                        child: const Text('السيناريو التالي'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: kCommunityPharmacyCases.length,
      itemBuilder: (_, i) {
        final c = kCommunityPharmacyCases[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: _obsidian,
              child: Text(
                '${i + 1}',
                style: const TextStyle(color: _cyanLight, fontWeight: FontWeight.w900, fontSize: 12),
              ),
            ),
            title: Text(
              c['title'].toString(),
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _obsidian),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(c['scenario'].toString(), style: const TextStyle(fontSize: 13, height: 1.55)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _emerald),
                      ),
                      child: Text(
                        '✅ التدخل الصيدلاني: ${c['resolution']}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.5),
                      ),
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

  Widget _buildFlashcardsTab() {
    final fc = kCommunityPharmacyFlashcards[_fcIdx];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'بطاقة ${_fcIdx + 1} من ${kCommunityPharmacyFlashcards.length} (اضغط للقلب)',
            style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: () => setState(() => _fcFlipped = !_fcFlipped),
            borderRadius: BorderRadius.circular(24),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 220),
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _fcFlipped
                      ? [const Color(0xFF065F46), const Color(0xFF0F766E)]
                      : [_obsidian, _indigo],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _cyanLight.withValues(alpha: 0.6), width: 1.5),
              ),
              child: Text(
                (_fcFlipped ? fc['back'] : fc['front']).toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  height: 1.6,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _fcIdx > 0
                      ? () => setState(() {
                            _fcIdx--;
                            _fcFlipped = false;
                          })
                      : null,
                  child: const Text('البطاقة السابقة'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: _obsidian, foregroundColor: Colors.white),
                  onPressed: _fcIdx < kCommunityPharmacyFlashcards.length - 1
                      ? () => setState(() {
                            _fcIdx++;
                            _fcFlipped = false;
                          })
                      : null,
                  child: const Text('البطاقة التالية'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
