import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'built_in_course_content_registry.dart';
import 'interactive_exam_widget.dart';
import 'nursing_night_shift_data.dart';
import 'rich_medical_lesson_renderer.dart';
import '../lesson_questions/lesson_questions_feature.dart';

/// Royal Midnight-Indigo × 24K Gold Interactive Simulator:
/// «محاكي طوارئ الشيفت الليلي للتمريض — 12-Hour Nursing Night Shift Simulator»
class NursingNightShiftPage extends StatefulWidget {
  final Map<String, dynamic> course;
  const NursingNightShiftPage({super.key, required this.course});

  @override
  State<NursingNightShiftPage> createState() => _NursingNightShiftPageState();
}

class _NursingNightShiftPageState extends State<NursingNightShiftPage>
    with SingleTickerProviderStateMixin {
  static const Color _midnight = Color(0xFF0B1120);
  static const Color _indigoDeep = Color(0xFF172554);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _goldLight = Color(0xFFF5D76E);
  static const Color _bg = Color(0xFFF4F6FA);

  late final TabController _tabs;
  bool _soundEnabled = true;

  // Live 4-Bed Ward State
  int _selectedBedIdx = 0;
  final Map<int, int> _bedAnswers = {};
  final Set<int> _resolvedBeds = {};
  int _wardSafety = 100;

  // IV Drip Rate Calculator State
  final TextEditingController _volCtrl = TextEditingController(text: '500');
  final TextEditingController _hoursCtrl = TextEditingController(text: '4');
  int _dropFactor = 20; // 20 = Macro, 60 = Micro, 15 = Blood

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _volCtrl.dispose();
    _hoursCtrl.dispose();
    _tabs.dispose();
    super.dispose();
  }

  void _playAlarmFeedback({required bool positive}) {
    if (!_soundEnabled) return;
    SystemSound.play(SystemSoundType.click);
    if (positive) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  void _answerBed(int bedIdx, int optIdx) {
    if (_bedAnswers.containsKey(bedIdx)) return;
    final bed = nursingNightShiftBeds[bedIdx];
    final ok = optIdx == bed.correctActionIdx;
    _playAlarmFeedback(positive: ok);
    setState(() {
      _bedAnswers[bedIdx] = optIdx;
      if (ok) {
        _resolvedBeds.add(bedIdx);
      } else {
        _wardSafety = (_wardSafety - 15).clamp(0, 100);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final title =
        (widget.course['title'] ?? 'محاكي طوارئ الشيفت الليلي للتمريض')
            .toString();
    final mergedModules = BuiltInCourseContentRegistry.resolveList(
      widget.course,
      'modules_json',
      nursingNightShiftModules,
    );
    final mergedExam = BuiltInCourseContentRegistry.resolveList(
      widget.course,
      'exam_json',
      nursingNightShiftExam,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: _midnight,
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
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_off_rounded,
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
              Tab(text: '🛏️ جناح المناوبة (4 أسرّة)'),
              Tab(text: '📚 المنهج الموسوعي'),
              Tab(text: '🧮 حاسبة المغذّيات'),
              Tab(text: '🎓 الاختبار والشهادة'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            _buildWardMonitorTab(),
            _buildCurriculumTab(mergedModules),
            _buildIvDripCalculatorTab(),
            InteractiveExamWidget(
              course: widget.course,
              exam: mergedExam,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWardMonitorTab() {
    final bed = nursingNightShiftBeds[_selectedBedIdx];
    final answered = _bedAnswers.containsKey(_selectedBedIdx);
    final picked = _bedAnswers[_selectedBedIdx];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Live Night Shift HUD
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_midnight, _indigoDeep]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.75), width: 1.4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _hudItem('🌙 الساعة', bed.shiftHour),
              _hudItem('🛡️ السلامة', '$_wardSafety%'),
              _hudItem(
                '✅ أسرّة مستقرة',
                '${_resolvedBeds.length}/${nursingNightShiftBeds.length}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4-Bed Live Ward Selector Strip
        SizedBox(
          height: 82,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: nursingNightShiftBeds.length,
            itemBuilder: (context, i) {
              final b = nursingNightShiftBeds[i];
              final isSel = i == _selectedBedIdx;
              final isOk = _resolvedBeds.contains(i);
              return GestureDetector(
                onTap: () => setState(() => _selectedBedIdx = i),
                child: Container(
                  width: 128,
                  margin: const EdgeInsets.only(left: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isSel ? _indigoDeep : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isOk
                          ? Colors.green
                          : (isSel ? _gold : Colors.red.shade300),
                      width: isSel ? 2 : 1.3,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isOk
                                ? Icons.check_circle_rounded
                                : Icons.warning_amber_rounded,
                            size: 16,
                            color: isOk ? Colors.green : Colors.redAccent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            b.bedNumber,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: isSel ? _goldLight : _midnight,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'SpO₂ ${b.spo2}% • HR ${b.hr}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isSel ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // Selected Bed Live Vitals Monitor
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
                '${bed.bedNumber} — ${bed.patientName}',
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  color: _midnight,
                ),
              ),
              Text(
                'التشخيص: ${bed.diagnosis}',
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _vitalChip('BP', bed.bp),
                  _vitalChip('HR', '${bed.hr}/min'),
                  _vitalChip('SpO₂', '${bed.spo2}%'),
                  _vitalChip('RBS', bed.rbs),
                  _vitalChip('Temp', bed.temp),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Text(
                  bed.urgentAlert,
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
          'اختر التدخل التمريضي الإسعافي الصحيح فوراً:',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 14.5,
            color: _midnight,
          ),
        ),
        const SizedBox(height: 10),

        ...List.generate(bed.actionOptions.length, (i) {
          final isCorrect = i == bed.correctActionIdx;
          final isPicked = picked == i;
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
            onTap: () => _answerBed(_selectedBedIdx, i),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: 1.4),
              ),
              child: Text(
                bed.actionOptions[i],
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
                  '🩺 التحليل التمريضي السريري:',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: _indigoDeep,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(bed.clinicalRationale, style: const TextStyle(height: 1.6)),
                const Divider(height: 18),
                Text(
                  '📋 توثيق التسليم: ${bed.sbarNote}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _midnight,
                    fontSize: 13,
                    height: 1.5,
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
                color: _midnight,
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
                  color: const Color(0xFFF8FAFC),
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
                        color: _indigoDeep,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    RichMedicalLessonRenderer(
                      rawContent: (l['content'] ?? '').toString(),
                      accentColor: _indigoDeep,
                    ),
                    LessonAskQuestionCard(
                      courseType: 'simulator',
                      courseId: 'nursing-night-shift-simulator',
                      courseTitle: 'محاكي طوارئ الشفت الليلي للتمريض',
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

  Widget _buildIvDripCalculatorTab() {
    final vol = double.tryParse(_volCtrl.text.trim()) ?? 0;
    final hrs = double.tryParse(_hoursCtrl.text.trim()) ?? 0;
    final mlPerHr = hrs > 0 ? (vol / hrs) : 0.0;
    final dropsPerMin = hrs > 0 ? ((vol * _dropFactor) / (hrs * 60)) : 0.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_midnight, _indigoDeep]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold),
          ),
          child: Column(
            children: [
              const Text(
                '🧮 حاسبة تقطير المغذّيات الوريدية الفورية (IV Drip)',
                style: TextStyle(
                  color: _goldLight,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _hudItem('نقطة / دقيقة', dropsPerMin.toStringAsFixed(1)),
                  _hudItem('مل / ساعة', mlPerHr.toStringAsFixed(1)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _volCtrl,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'حجم المحلول الكلي (ml)',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _hoursCtrl,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'المدة الزمنية (ساعات)',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('جهاز عادي (20 gtt/ml)'),
              selected: _dropFactor == 20,
              onSelected: (_) => setState(() => _dropFactor = 20),
            ),
            ChoiceChip(
              label: const Text('أطفال Micro (60 gtt/ml)'),
              selected: _dropFactor == 60,
              onSelected: (_) => setState(() => _dropFactor = 60),
            ),
            ChoiceChip(
              label: const Text('نقل دم (15 gtt/ml)'),
              selected: _dropFactor == 15,
              onSelected: (_) => setState(() => _dropFactor = 15),
            ),
          ],
        ),
      ],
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

  Widget _vitalChip(String k, String v) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blueGrey.shade200),
      ),
      child: Text(
        '$k: $v',
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
          color: _midnight,
        ),
      ),
    );
  }
}
