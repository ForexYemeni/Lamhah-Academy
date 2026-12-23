import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lamhah_academy/features/interactive_courses/icu_ventilation_data.dart';
import 'package:lamhah_academy/features/interactive_courses/icu_ventilation_assessments_data.dart';
import 'package:lamhah_academy/features/interactive_courses/interactive_exam_widget.dart';
import 'package:lamhah_academy/features/interactive_courses/structured_lesson_view.dart';

class IcuVentilationMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;
  const IcuVentilationMasteryPage({super.key, required this.course});

  @override
  State<IcuVentilationMasteryPage> createState() =>
      _IcuVentilationMasteryPageState();
}

class _IcuVentilationMasteryPageState extends State<IcuVentilationMasteryPage>
    with TickerProviderStateMixin {
  static const Color _bgDark = Color(0xFF07162B);
  static const Color _navyCard = Color(0xFF0F2A43);
  static const Color _navyLight = Color(0xFF173B5E);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _goldBright = Color(0xFFF5D76E);

  late TabController _tabController;
  late AnimationController _waveController;

  // Modules state
  int _selectedModuleIndex = 0;
  final Map<String, int> _quickCheckAnswers = {};

  // Live ICU Simulator state
  int _simIndex = 0;
  final Map<int, int> _simSelected = {};
  int _simScore = 0;

  // Clinical cases state
  final Map<int, int> _caseSelected = {};

  // Flashcards state
  int _flashcardIndex = 0;
  bool _showFlashcardBack = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _navyCard,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Row(
            children: [
              Icon(Icons.monitor_heart_rounded, color: _goldBright, size: 22),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'إتقان تمريض العناية المركزة والتنفس الصناعي',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            indicatorColor: _goldBright,
            indicatorWeight: 3,
            labelColor: _goldBright,
            unselectedLabelColor: Colors.white70,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            tabs: const [
              Tab(
                  icon: Icon(Icons.menu_book_rounded, size: 18),
                  text: 'الوحدات (12)'),
              Tab(
                  icon: Icon(Icons.monitor_heart_outlined, size: 18),
                  text: 'محاكي ICU الحي (10)'),
              Tab(
                  icon: Icon(Icons.medical_information_rounded, size: 18),
                  text: 'الحالات السريرية (12)'),
              Tab(
                  icon: Icon(Icons.style_rounded, size: 18),
                  text: 'البطاقات (25)'),
              Tab(
                  icon: Icon(Icons.workspace_premium_rounded, size: 18),
                  text: 'الاختبار والشهادة (40)'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildModulesTab(),
            _buildLiveSimulatorTab(),
            _buildCasesTab(),
            _buildFlashcardsTab(),
            _buildExamTab(),
          ],
        ),
      ),
    );
  }

  // ==================== TAB 1: 12 MODULES ====================
  Widget _buildModulesTab() {
    final mod = kIcuVentModules[_selectedModuleIndex];
    final lessons = (mod['lessons'] as List).cast<Map<String, dynamic>>();
    final table = mod['comparison_table'] as Map<String, dynamic>?;
    final pearls = (mod['clinical_pearls'] as List).cast<String>();
    final redFlags = (mod['red_flags'] as List).cast<String>();
    final mistakes = (mod['common_mistakes'] as List).cast<String>();
    final qc = mod['quick_check'] as Map<String, dynamic>;
    final modId = mod['id'] as String;
    final qcAns = _quickCheckAnswers[modId];

    return Column(
      children: [
        // Module selector strip
        Container(
          height: 54,
          color: _navyCard,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            itemCount: kIcuVentModules.length,
            itemBuilder: (ctx, i) {
              final selected = i == _selectedModuleIndex;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  selected: selected,
                  label: Text(
                    'وحدة ${i + 1}',
                    style: TextStyle(
                      color: selected ? _bgDark : Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  selectedColor: _goldBright,
                  backgroundColor: _navyLight,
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
              // Header card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_navyLight, _navyCard],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _gold.withOpacity(0.55)),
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
                            color: _gold.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _gold),
                          ),
                          child: Text(
                            mod['duration'] ?? '',
                            style: const TextStyle(
                              color: _goldBright,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'المرجع: ${mod['reference']}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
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
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    StructuredLessonView(
                      text: mod['summary'] ?? '',
                      textColor: Colors.white,
                      bulletColor: _goldBright,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Lessons
              ...lessons.map((l) => Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _navyCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l['heading'] ?? '',
                          style: const TextStyle(
                            color: _goldBright,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        StructuredLessonView(
                          text: l['body'] ?? '',
                          textColor: Colors.white,
                          bulletColor: _gold,
                        ),
                      ],
                    ),
                  )),

              // Comparison Table
              if (table != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _navyCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _gold.withOpacity(0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '📊 جدول المقارنة السريرية السريع',
                        style: TextStyle(
                          color: _goldBright,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor:
                              WidgetStateProperty.all(_navyLight),
                          columns: (table['headers'] as List)
                              .map((h) => DataColumn(
                                    label: Text(
                                      h.toString(),
                                      style: const TextStyle(
                                        color: _goldBright,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ))
                              .toList(),
                          rows: (table['rows'] as List)
                              .map((r) => DataRow(
                                    cells: (r as List)
                                        .map((c) => DataCell(Text(
                                              c.toString(),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                              ),
                                            )))
                                        .toList(),
                                  ))
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Clinical Pearls, Red Flags, Mistakes
              _buildCalloutCard(
                  '💡 لؤلؤة سريرية (Clinical Pearl)', pearls, _gold),
              _buildCalloutCard(
                  '🚨 علامات الخطر (Red Flags)', redFlags, Colors.redAccent),
              _buildCalloutCard(
                  '⚠️ أخطاء شائعة يجب تجنبها', mistakes, Colors.orangeAccent),

              // Quick Check
              Container(
                margin: const EdgeInsets.only(top: 6, bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _navyLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _gold),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '✅ اختبار الفهم السريع',
                      style: TextStyle(
                        color: _goldBright,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      qc['question'] ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...List.generate((qc['options'] as List).length, (idx) {
                      final isPicked = qcAns == idx;
                      final isCorrect = idx == qc['correct_index'];
                      Color bg = _navyCard;
                      Color border = Colors.white24;
                      if (qcAns != null) {
                        if (isCorrect) {
                          bg = Colors.green.withOpacity(0.25);
                          border = Colors.greenAccent;
                        } else if (isPicked) {
                          bg = Colors.red.withOpacity(0.25);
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
                                color: Colors.white, fontSize: 13),
                          ),
                        ),
                      );
                    }),
                    if (qcAns != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        qc['explanation'] ?? '',
                        style: const TextStyle(
                          color: _goldBright,
                          fontSize: 12,
                          height: 1.5,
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

  Widget _buildCalloutCard(String title, List<String> items, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 6),
          ...items.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• $e',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 13, height: 1.5)),
              )),
        ],
      ),
    );
  }

  // ==================== TAB 2: ICU LIVE CLINICAL SIMULATOR ====================
  Widget _buildLiveSimulatorTab() {
    final sim = kIcuSimulatorScenarios[_simIndex];
    final picked = _simSelected[_simIndex];
    final isSolvedCorrectly = picked != null && picked == sim['correct_index'];

    final monitor = (isSolvedCorrectly ? sim['after_monitor'] : sim['monitor'])
        as Map<String, dynamic>;
    final vent =
        (isSolvedCorrectly ? sim['after_ventilator'] : sim['ventilator'])
            as Map<String, dynamic>;
    final abg = sim['abg'] as Map<String, dynamic>;
    final ecgType =
        isSolvedCorrectly ? 'normal' : (sim['ecg_type'] as String? ?? 'normal');
    final ventWave = isSolvedCorrectly
        ? 'normal'
        : (sim['vent_wave'] as String? ?? 'normal');
    final alarmText = vent['alarm']?.toString() ?? 'NORMAL';
    final isAlarm = alarmText != 'NORMAL' && alarmText != 'MONITOR ONLY';

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Top Simulator Header & Score
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_navyLight, _navyCard]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold),
          ),
          child: Row(
            children: [
              const Icon(Icons.monitor_heart_rounded,
                  color: _goldBright, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ICU LIVE CLINICAL SIMULATOR',
                      style: TextStyle(
                        color: _goldBright,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Text(
                      'سيناريو ${_simIndex + 1} من ${kIcuSimulatorScenarios.length}  •  الدرجة: $_simScore / ${kIcuSimulatorScenarios.length}',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _simIndex > 0
                    ? () => setState(() => _simIndex--)
                    : null,
                icon: const Icon(Icons.arrow_back_ios_rounded,
                    color: _goldBright, size: 18),
              ),
              IconButton(
                onPressed: _simIndex < kIcuSimulatorScenarios.length - 1
                    ? () => setState(() => _simIndex++)
                    : null,
                icon: const Icon(Icons.arrow_forward_ios_rounded,
                    color: _goldBright, size: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 1. LIVE ICU PATIENT MONITOR SCREEN
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF040D18),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSolvedCorrectly
                  ? Colors.greenAccent
                  : (isAlarm ? Colors.redAccent : _gold),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '🖥️ ICU PATIENT MONITOR — شاشة المراقبة الحية',
                    style: TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isSolvedCorrectly
                          ? Colors.green.withOpacity(0.25)
                          : Colors.red.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isSolvedCorrectly ? 'STABILIZED ✓' : 'CRITICAL ALERT',
                      style: TextStyle(
                        color: isSolvedCorrectly
                            ? Colors.greenAccent
                            : Colors.redAccent,
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Animated ECG Waveform
              SizedBox(
                height: 62,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _waveController,
                  builder: (_, __) => CustomPaint(
                    painter: _LiveEcgPainter(
                      phase: _waveController.value,
                      ecgType: ecgType,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _vitalTile('HR', '${monitor['hr']} bpm', Colors.greenAccent),
                  _vitalTile('BP', '${monitor['bp']}', Colors.redAccent),
                  _vitalTile(
                      'MAP', '${monitor['map']} mmHg', Colors.orangeAccent),
                  _vitalTile('SpO2', '${monitor['spo2']}%', Colors.cyanAccent),
                  _vitalTile('RR', '${monitor['rr']}/m', Colors.yellowAccent),
                  _vitalTile(
                      'EtCO2', '${monitor['etco2']} mmHg', Colors.white),
                  _vitalTile('CVP', '${monitor['cvp']} mmHg', Colors.purpleAccent),
                  _vitalTile('Temp', '${monitor['temp']}°C', _goldBright),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. LIVE MECHANICAL VENTILATOR SCREEN
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF061322),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isAlarm ? Colors.redAccent : Colors.cyanAccent,
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '🫁 VENTILATOR (${vent['mode']})',
                    style: const TextStyle(
                      color: Colors.cyanAccent,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isAlarm
                          ? Colors.redAccent.withOpacity(0.25)
                          : Colors.green.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      alarmText,
                      style: TextStyle(
                        color: isAlarm ? Colors.redAccent : Colors.greenAccent,
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 58,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _waveController,
                  builder: (_, __) => CustomPaint(
                    painter: _LiveVentWavePainter(
                      phase: _waveController.value,
                      waveType: ventWave,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _vitalTile('FiO2', '${vent['fio2']}%', Colors.cyanAccent),
                  _vitalTile('PEEP', '${vent['peep']}', Colors.lightBlueAccent),
                  _vitalTile('Vt', '${vent['vt']} mL', Colors.white),
                  _vitalTile('PIP', '${vent['pip']}',
                      (vent['pip'] as num) > 35 ? Colors.redAccent : Colors.greenAccent),
                  _vitalTile('Pplat', '${vent['pplat']}',
                      (vent['pplat'] as num) > 30 ? Colors.redAccent : _goldBright),
                  _vitalTile('MV', '${vent['mv']} L/m', Colors.yellowAccent),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3. ABG BAR
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _navyCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _gold.withOpacity(0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '🩸 ABG:  pH ${abg['ph']}  |  PaCO2 ${abg['paco2']}  |  HCO3 ${abg['hco3']}  |  PaO2 ${abg['pao2']}',
                style: const TextStyle(
                  color: _goldBright,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'التفسير السريري: ${abg['interp']}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 4. CLINICAL DECISION CARD
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _navyCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sim['title'] ?? '',
                style: const TextStyle(
                  color: _goldBright,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                sim['summary'] ?? '',
                style: const TextStyle(
                    color: Colors.white, fontSize: 13, height: 1.6),
              ),
              const SizedBox(height: 10),
              Text(
                sim['question'] ?? '',
                style: const TextStyle(
                  color: Colors.cyanAccent,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              ...List.generate((sim['options'] as List).length, (idx) {
                final isPicked = picked == idx;
                final isCorrect = idx == sim['correct_index'];
                Color bg = _navyLight;
                Color border = Colors.white24;
                if (picked != null) {
                  if (isCorrect) {
                    bg = Colors.green.withOpacity(0.25);
                    border = Colors.greenAccent;
                  } else if (isPicked) {
                    bg = Colors.red.withOpacity(0.25);
                    border = Colors.redAccent;
                  }
                }
                return InkWell(
                  onTap: picked == null
                      ? () {
                          setState(() {
                            _simSelected[_simIndex] = idx;
                            if (idx == sim['correct_index']) _simScore++;
                          });
                        }
                      : null,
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
                      (sim['options'] as List)[idx].toString(),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 13, height: 1.4),
                    ),
                  ),
                );
              }),
              if (picked != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _gold.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _gold),
                  ),
                  child: Text(
                    'التعليل السريري: ${sim['rationale']}',
                    style: const TextStyle(
                      color: _goldBright,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _vitalTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  color: color.withOpacity(0.85),
                  fontSize: 10,
                  fontWeight: FontWeight.bold)),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  // ==================== TAB 3: 12 CLINICAL CASES ====================
  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: kIcuClinicalCases.length,
      itemBuilder: (ctx, i) {
        final c = kIcuClinicalCases[i];
        final picked = _caseSelected[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _navyCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c['title'] ?? '',
                  style: const TextStyle(
                      color: _goldBright,
                      fontWeight: FontWeight.w900,
                      fontSize: 15)),
              const SizedBox(height: 6),
              Text(c['scenario'] ?? '',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 13, height: 1.5)),
              const SizedBox(height: 8),
              Text(c['question'] ?? '',
                  style: const TextStyle(
                      color: Colors.cyanAccent,
                      fontWeight: FontWeight.w700,
                      fontSize: 13)),
              const SizedBox(height: 10),
              ...List.generate((c['options'] as List).length, (idx) {
                final isPicked = picked == idx;
                final isCorrect = idx == c['correct_index'];
                Color bg = _navyLight;
                Color border = Colors.white24;
                if (picked != null) {
                  if (isCorrect) {
                    bg = Colors.green.withOpacity(0.25);
                    border = Colors.greenAccent;
                  } else if (isPicked) {
                    bg = Colors.red.withOpacity(0.25);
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
                        style:
                            const TextStyle(color: Colors.white, fontSize: 13)),
                  ),
                );
              }),
              if (picked != null)
                Text('الشرح: ${c['explanation']}',
                    style: const TextStyle(
                        color: _goldBright, fontSize: 12, height: 1.5)),
            ],
          ),
        );
      },
    );
  }

  // ==================== TAB 4: 25 FLASHCARDS ====================
  Widget _buildFlashcardsTab() {
    final card = kIcuFlashcards[_flashcardIndex];
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'بطاقة ${_flashcardIndex + 1} من ${kIcuFlashcards.length}',
              style: const TextStyle(
                  color: _goldBright,
                  fontWeight: FontWeight.w800,
                  fontSize: 14),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () =>
                  setState(() => _showFlashcardBack = !_showFlashcardBack),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 220),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _showFlashcardBack
                        ? [_navyCard, _navyLight]
                        : [_navyLight, _navyCard],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _gold, width: 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _showFlashcardBack ? 'الإجابة النموذجية' : 'سؤال المراجعة',
                      style: const TextStyle(
                          color: _goldBright,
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
                    const Text(
                      'اضغط على البطاقة لقلبها',
                      style: TextStyle(color: Colors.white54, fontSize: 11),
                    ),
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
                    backgroundColor: _navyLight,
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
                    foregroundColor: _bgDark,
                  ),
                  onPressed: _flashcardIndex < kIcuFlashcards.length - 1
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

  // ==================== TAB 5: FINAL EXAM (40 QUESTIONS) ====================
  Widget _buildExamTab() {
    return InteractiveExamWidget(
      course: widget.course,
      exam: kIcuFinalExam,
      certificateNote:
          'أتمّ بنجاح دورة إتقان تمريض العناية المركزة وأجهزة المراقبة والتنفس الصناعي (ICU Nursing, Patient Monitoring & Mechanical Ventilation Mastery) بدرجة النجاح المطلوبة (70% فأكثر).',
    );
  }
}

// ==================== LIVE ECG WAVEFORM PAINTER ====================
class _LiveEcgPainter extends CustomPainter {
  final double phase;
  final String ecgType;

  _LiveEcgPainter({required this.phase, required this.ecgType});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ecgType == 'vtach' ? Colors.redAccent : Colors.greenAccent
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final path = Path();
    final midY = size.height * 0.55;
    final cycles = ecgType == 'vtach'
        ? 6.0
        : (ecgType == 'sinus_tachy' ? 4.5 : (ecgType == 'brady' ? 1.8 : 3.0));

    for (double x = 0; x <= size.width; x += 2) {
      final t = ((x / size.width) * cycles + phase * cycles) % 1.0;
      double y = midY;
      if (ecgType == 'vtach') {
        y = midY - math.sin(t * 2 * math.pi) * (size.height * 0.38);
      } else {
        if (t > 0.10 && t < 0.18) {
          y = midY - math.sin((t - 0.10) / 0.08 * math.pi) * 6;
        } else if (t >= 0.24 && t < 0.27) {
          y = midY + 5;
        } else if (t >= 0.27 && t < 0.31) {
          y = midY - size.height * 0.42;
        } else if (t >= 0.31 && t < 0.34) {
          y = midY + 10;
        } else if (t > 0.45 && t < 0.62) {
          y = midY - math.sin((t - 0.45) / 0.17 * math.pi) * 10;
        }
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
  bool shouldRepaint(covariant _LiveEcgPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.ecgType != ecgType;
}

// ==================== LIVE VENTILATOR WAVEFORM PAINTER ====================
class _LiveVentWavePainter extends CustomPainter {
  final double phase;
  final String waveType;

  _LiveVentWavePainter({required this.phase, required this.waveType});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = waveType == 'disconnect'
          ? Colors.redAccent
          : (waveType == 'high_pip' ? Colors.orangeAccent : Colors.cyanAccent)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final path = Path();
    final baseY = size.height * 0.80;

    for (double x = 0; x <= size.width; x += 2) {
      final t = ((x / size.width) * 2.5 + phase * 2.5) % 1.0;
      double y = baseY;
      if (waveType == 'disconnect') {
        y = baseY - 2;
      } else if (waveType == 'high_pip') {
        if (t < 0.35) {
          y = baseY - (t / 0.35) * (size.height * 0.72);
        } else if (t < 0.50) {
          y = baseY - size.height * 0.42;
        } else {
          y = baseY - (1 - (t - 0.50) / 0.50) * (size.height * 0.30);
        }
      } else if (waveType == 'auto_peep') {
        if (t < 0.30) {
          y = baseY - (t / 0.30) * (size.height * 0.55);
        } else {
          // Never returns to baseline (Auto-PEEP)
          y = baseY -
              size.height * 0.18 -
              (1 - (t - 0.30) / 0.70) * (size.height * 0.35);
        }
      } else {
        if (t < 0.35) {
          y = baseY - math.sin((t / 0.35) * math.pi * 0.5) * (size.height * 0.52);
        } else if (t < 0.50) {
          y = baseY - size.height * 0.42;
        } else {
          y = baseY - (1 - (t - 0.50) / 0.50) * (size.height * 0.42);
        }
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
  bool shouldRepaint(covariant _LiveVentWavePainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.waveType != waveType;
}
