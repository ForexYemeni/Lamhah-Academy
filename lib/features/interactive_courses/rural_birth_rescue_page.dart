import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'built_in_course_content_registry.dart';
import 'interactive_exam_widget.dart';
import 'rich_medical_lesson_renderer.dart';
import '../lesson_questions/lesson_questions_feature.dart';
import 'rural_birth_rescue_data.dart';

/// Royal Burgundy-Rose × 24K Gold Interactive Simulator:
/// «محاكي إنقاذ الولادة المنزلية والريفية — Rural & Home Birth Rescue Simulator»
class RuralBirthRescuePage extends StatefulWidget {
  final Map<String, dynamic> course;
  const RuralBirthRescuePage({super.key, required this.course});

  @override
  State<RuralBirthRescuePage> createState() => _RuralBirthRescuePageState();
}

class _RuralBirthRescuePageState extends State<RuralBirthRescuePage>
    with SingleTickerProviderStateMixin {
  static const Color _burgundy = Color(0xFF3B0A1E);
  static const Color _roseDeep = Color(0xFF5E1230);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _goldLight = Color(0xFFF5D76E);
  static const Color _bg = Color(0xFFFDF7F9);

  late final TabController _tabs;
  bool _soundEnabled = true;

  // Live Rescue Case State (starts instantaneously with 5 built-in cases, upgrades seamlessly to all 100 Supabase cases)
  List<BirthRescueCase> _allCases = List<BirthRescueCase>.from(ruralBirthRescueCases);
  List<BirthRescueCase> _filteredCases = List<BirthRescueCase>.from(ruralBirthRescueCases);
  final List<String> _categories = ['الكل'];
  String _selectedCategory = 'الكل';
  final Map<String, List<BirthRescueCase>> _byCategory = {};

  int _caseIdx = 0;
  int? _pickedOption;
  int _savedLives = 0;
  int _motherSafety = 100;

  // Interactive APGAR Score Calculator (0, 1, or 2 each)
  int _apgarAppearance = 2;
  int _apgarPulse = 2;
  int _apgarGrimace = 2;
  int _apgarActivity = 2;
  int _apgarRespiration = 2;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _loadSupabaseCases();
  }

  Future<void> _loadSupabaseCases() async {
    try {
      final rows = await Supabase.instance.client
          .from('rural_birth_rescue_cases')
          .select()
          .order('case_number', ascending: true);
      if (!mounted || rows.isEmpty) return;
      final loaded = <BirthRescueCase>[];
      final cats = <String>{'الكل'};
      _byCategory.clear();
      for (final raw in rows) {
        final r = Map<String, dynamic>.from(raw as Map);
        final cat = (r['category'] ?? 'عام').toString();
        cats.add(cat);
        final opts = ((r['options'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList();
        final c = BirthRescueCase(
          title: 'حالة ${r['case_number'] ?? loaded.length + 1}: ${(r['title'] ?? '').toString()}',
          setting: (r['setting'] ?? '').toString(),
          motherVitals: (r['mother_vitals'] ?? '').toString(),
          babyStatus: (r['baby_status'] ?? '').toString(),
          emergencyAlert: (r['emergency_alert'] ?? '').toString(),
          options: opts,
          correctIdx: (r['correct_idx'] as num?)?.toInt() ?? 0,
          clinicalRationale: (r['clinical_rationale'] ?? '').toString(),
          referralRule: (r['referral_rule'] ?? '').toString(),
        );
        loaded.add(c);
        _byCategory.putIfAbsent(cat, () => []).add(c);
      }
      if (!mounted) return;
      setState(() {
        _allCases = loaded;
        _categories
          ..clear()
          ..addAll(cats);
        _applyCategory(_selectedCategory);
      });
    } catch (_) {
      // Offline fallback: built-in cases already visible at 0ms
    }
  }

  void _applyCategory(String cat) {
    _selectedCategory = cat;
    _filteredCases = cat == 'الكل'
        ? _allCases
        : (_byCategory[cat] ?? _allCases);
    _caseIdx = 0;
    _pickedOption = null;
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _feedback({required bool ok}) {
    if (!_soundEnabled) return;
    SystemSound.play(SystemSoundType.click);
    if (ok) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  void _answerCase(int idx) {
    if (_pickedOption != null) return;
    final c = _filteredCases[_caseIdx];
    final ok = idx == c.correctIdx;
    _feedback(ok: ok);
    setState(() {
      _pickedOption = idx;
      if (ok) {
        _savedLives++;
      } else {
        _motherSafety = (_motherSafety - 15).clamp(0, 100);
      }
    });
  }

  void _nextCase() {
    setState(() {
      _caseIdx = (_caseIdx + 1) % _filteredCases.length;
      _pickedOption = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.course['title'] ??
            'محاكي إنقاذ الولادة المنزلية والريفية (للقبالة)')
        .toString();
    final mergedModules = BuiltInCourseContentRegistry.resolveList(
      widget.course,
      'modules_json',
      ruralBirthRescueModules,
    );
    final mergedExam = BuiltInCourseContentRegistry.resolveList(
      widget.course,
      'exam_json',
      ruralBirthRescueExam,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: _burgundy,
          foregroundColor: Colors.white,
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
          ),
          actions: [
            IconButton(
              tooltip: _soundEnabled ? 'كتم التنبيهات' : 'تفعيل التنبيهات',
              icon: Icon(
                _soundEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                color: _goldLight,
              ),
              onPressed: () => setState(() => _soundEnabled = !_soundEnabled),
            ),
          ],
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            indicatorColor: _goldLight,
            indicatorWeight: 3,
            labelColor: _goldLight,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: const [
              Tab(text: '🤱 محاكي الإنقاذ الحيّ'),
              Tab(text: '📚 المنهج الموسوعي'),
              Tab(text: '🧮 حاسبة APGAR'),
              Tab(text: '🎓 الاختبار والشهادة'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            _buildRescueTab(),
            _buildCurriculumTab(mergedModules),
            _buildApgarTab(),
            InteractiveExamWidget(
              course: widget.course,
              exam: mergedExam,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRescueTab() {
    final c = _filteredCases[_caseIdx];
    final answered = _pickedOption != null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_burgundy, _roseDeep]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.8), width: 1.4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _hudItem('🛡️ سلامة الأم', '$_motherSafety%'),
              _hudItem('🤱 حالات منقذة', '$_savedLives'),
              _hudItem(
                '🚑 الحالة',
                '${_caseIdx + 1}/${_filteredCases.length}',
              ),
            ],
          ),
        ),
        if (_categories.length > 1) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final cat = _categories[i];
                final sel = cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(
                    cat == 'الكل' ? 'الكل (${_allCases.length})' : cat,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: sel ? _goldLight : _burgundy,
                    ),
                  ),
                  selected: sel,
                  selectedColor: _burgundy,
                  backgroundColor: Colors.white,
                  onSelected: (_) => setState(() => _applyCategory(cat)),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                c.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: _burgundy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '📍 المكان: ${c.setting}',
                style: const TextStyle(fontSize: 12.5, color: Colors.black54),
              ),
              const SizedBox(height: 10),
              Text(
                '🩺 الأم: ${c.motherVitals}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: _roseDeep,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '👶 المولود/الجنين: ${c.babyStatus}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Text(
                  c.emergencyAlert,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Colors.red.shade900,
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        const Text(
          'اختر التدخل الإسعافي المنقذ للحياة فوراً:',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 14.5,
            color: _burgundy,
          ),
        ),
        const SizedBox(height: 10),

        ...List.generate(c.options.length, (i) {
          final isCorrect = i == c.correctIdx;
          final isPicked = _pickedOption == i;
          Color borderColor = Colors.grey.shade300;
          Color bgColor = Colors.white;
          if (answered) {
            if (isCorrect) {
              borderColor = Colors.green;
              bgColor = Colors.green.withOpacity(0.08);
            } else if (isPicked) {
              borderColor = Colors.red;
              bgColor = Colors.red.withOpacity(0.08);
            }
          }
          return GestureDetector(
            onTap: () => _answerCase(i),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: 1.4),
              ),
              child: Text(
                c.options[i],
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.5,
                ),
              ),
            ),
          );
        }),

        if (answered) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🩺 التحليل السريري (WHO / FIGO):',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: _burgundy,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(c.clinicalRationale, style: const TextStyle(height: 1.6)),
                const Divider(height: 18),
                Text(
                  '🚑 قاعدة التحويل: ${c.referralRule}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _roseDeep,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _nextCase,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _burgundy,
                      foregroundColor: _goldLight,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text(
                      'الحالة الإسعافية التالية',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCurriculumTab(List<Map<String, dynamic>> modules) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: modules.length,
      itemBuilder: (context, i) {
        final m = modules[i];
        final lessons =
            List<Map<String, dynamic>>.from((m['lessons'] as List?) ?? []);
        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: _gold.withOpacity(0.35)),
          ),
          child: ExpansionTile(
            initiallyExpanded: i == 0,
            title: Text(
              (m['title'] ?? '').toString(),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: _burgundy,
                fontSize: 14.5,
              ),
            ),
            subtitle: Text(
              (m['summary'] ?? '').toString(),
              style: const TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            children: lessons.map((l) {
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBFB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (l['title'] ?? '').toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _roseDeep,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    RichMedicalLessonRenderer(
                      rawContent: (l['content'] ?? '').toString(),
                      accentColor: _burgundy,
                    ),
                    LessonAskQuestionCard(
                      courseType: 'simulator',
                      courseId: 'rural-birth-rescue-simulator',
                      courseTitle: 'محاكي إنقاذ الولادة المنزلية والريفية',
                      lessonId: (l['title'] ?? 'lesson').toString(),
                      lessonTitle: (l['title'] ?? 'درس المحاكي').toString(),
                      instructorId: null,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildApgarTab() {
    final total = _apgarAppearance +
        _apgarPulse +
        _apgarGrimace +
        _apgarActivity +
        _apgarRespiration;
    final status = total >= 7
        ? '✅ طبيعي ومستقر (رعاية روتينية وتدفئة)'
        : (total >= 4
            ? '⚠️ اختناق متوسط (تحفيز + تهوية Ambu Bag ومراقبة)'
            : '🚨 اختناق شديد (إنعاش فوري متكامل!)');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_burgundy, _roseDeep]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold),
          ),
          child: Column(
            children: [
              const Text(
                '🧮 حاسبة تقييم المولود الفورية (APGAR Score)',
                style: TextStyle(
                  color: _goldLight,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '$total / 10',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 30,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                status,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _goldLight,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _apgarRow('A — اللون (Appearance)', _apgarAppearance,
            (v) => setState(() => _apgarAppearance = v)),
        _apgarRow('P — النبض (Pulse)', _apgarPulse,
            (v) => setState(() => _apgarPulse = v)),
        _apgarRow('G — الاستجابة (Grimace)', _apgarGrimace,
            (v) => setState(() => _apgarGrimace = v)),
        _apgarRow('A — التوتر العضلي (Activity)', _apgarActivity,
            (v) => setState(() => _apgarActivity = v)),
        _apgarRow('R — التنفس (Respiration)', _apgarRespiration,
            (v) => setState(() => _apgarRespiration = v)),
      ],
    );
  }

  Widget _apgarRow(String label, int val, ValueChanged<int> onChanged) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _burgundy,
                ),
              ),
            ),
            Wrap(
              spacing: 6,
              children: [0, 1, 2].map((n) {
                return ChoiceChip(
                  label: Text('$n'),
                  selected: val == n,
                  onSelected: (_) => onChanged(n),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hudItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: _goldLight,
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }
}
