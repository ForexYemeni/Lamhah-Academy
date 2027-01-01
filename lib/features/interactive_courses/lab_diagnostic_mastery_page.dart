import 'package:flutter/material.dart';
import 'interactive_exam_widget.dart';
import 'lab_diagnostic_mastery_data.dart';
import 'rich_medical_lesson_renderer.dart';
import '../lesson_questions/lesson_questions_feature.dart';

/// Complete Laboratory & Diagnostic Investigations Mastery
/// الإتقان الشامل للفحوصات المخبرية والتشخيصية والتفسير السريري
class LabDiagnosticMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;
  const LabDiagnosticMasteryPage({super.key, required this.course});

  @override
  State<LabDiagnosticMasteryPage> createState() =>
      _LabDiagnosticMasteryPageState();
}

class _LabDiagnosticMasteryPageState extends State<LabDiagnosticMasteryPage>
    with SingleTickerProviderStateMixin {
  static const _navyDark = Color(0xFF061529);
  static const _navy = Color(0xFF0C2442);
  static const _teal = Color(0xFF0E4D64);
  static const _gold = Color(0xFFD4AF37);
  static const _goldSoft = Color(0xFFF3E5AB);
  static const _emerald = Color(0xFF10B981);
  static const _crimson = Color(0xFFDC2626);

  late final TabController _tabController;
  String _search = '';
  int _selectedReportIdx = 0;
  final Map<String, int> _reportAnswers = {};
  final Map<int, int> _abgAnswers = {};

  // Live ABG & Anion Gap interactive calculator state
  final _phCtrl = TextEditingController(text: '7.22');
  final _co2Ctrl = TextEditingController(text: '24');
  final _hco3Ctrl = TextEditingController(text: '10');
  final _naCtrl = TextEditingController(text: '138');
  final _clCtrl = TextEditingController(text: '102');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _phCtrl.dispose();
    _co2Ctrl.dispose();
    _hco3Ctrl.dispose();
    _naCtrl.dispose();
    _clCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF2F6FA),
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'الإتقان الشامل للفحوصات المخبرية والتشخيصية',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              Text(
                'Complete Laboratory & Diagnostic Investigations Mastery',
                style: TextStyle(fontSize: 10.5, color: _goldSoft),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            indicatorColor: _gold,
            indicatorWeight: 3,
            labelColor: _goldSoft,
            unselectedLabelColor: Colors.white70,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            tabs: const [
              Tab(icon: Icon(Icons.menu_book_rounded, size: 18), text: 'الفصول (20)'),
              Tab(icon: Icon(Icons.biotech_rounded, size: 18), text: 'المختبر الافتراضي'),
              Tab(icon: Icon(Icons.air_rounded, size: 18), text: 'إتقان ABG'),
              Tab(icon: Icon(Icons.science_rounded, size: 18), text: 'سحب العينات'),
              Tab(icon: Icon(Icons.medical_information_rounded, size: 18), text: '12 حالة سريرية'),
              Tab(icon: Icon(Icons.workspace_premium_rounded, size: 18), text: 'الاختبار والشهادة'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildChaptersTab(),
            _buildVirtualLabTab(),
            _buildAbgMasteryTab(),
            _buildPhlebotomyTab(),
            _buildClinicalCasesTab(),
            InteractiveExamWidget(
              course: widget.course,
              exam: labMasteryExam,
              certificateNote:
                  'Complete Laboratory & Diagnostic Investigations Mastery — LAMHAH ACADEMY',
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // TAB 1: 20 COMPREHENSIVE CHAPTERS
  // =========================================================================
  Widget _buildChaptersTab() {
    final filtered = labMasteryChapters.where((ch) {
      if (_search.trim().isEmpty) return true;
      final q = _search.trim().toLowerCase();
      return (ch['title_ar'] ?? '').toString().toLowerCase().contains(q) ||
          (ch['title_en'] ?? '').toString().toLowerCase().contains(q) ||
          (ch['summary'] ?? '').toString().toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _buildLuxuryBanner(
          badge: '✦ DIAGNOSTIC MASTERY — 20 ENCYCLOPEDIC CHAPTERS',
          title: 'موسوعة الفحوصات المخبرية والتشخيصية والتفسير السريري',
          subtitle:
              '20 فصلاً جامعياً مدققاً وفق WHO • CLSI • KDIGO • ADA • AHA/ACC مع جداول مقارنة وقيم مرجعية وحرجة',
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: (v) => setState(() => _search = v),
          decoration: InputDecoration(
            hintText: 'ابحث عن فحص (CBC, ABG, Troponin, D-dimer, Lipase...)',
            prefixIcon: const Icon(Icons.search_rounded, color: _teal),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: _gold.withOpacity(0.4)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...filtered.map((ch) => _buildChapterCard(ch)),
      ],
    );
  }

  Widget _buildChapterCard(Map<String, dynamic> ch) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold.withOpacity(0.35)),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openChapterDetail(ch),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_navyDark, _teal]),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _gold, width: 1.2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${ch['id']}',
                  style: const TextStyle(
                    color: _goldSoft,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (ch['title_ar'] ?? '').toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: _navyDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (ch['summary'] ?? '').toString(),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF475569),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _chip(Icons.science_outlined, (ch['tube'] ?? '').toString(), _teal),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: _gold),
            ],
          ),
        ),
      ),
    );
  }

  void _openChapterDetail(Map<String, dynamic> ch) {
    final table = ch['table'] as Map<String, dynamic>?;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: const Color(0xFFF2F6FA),
            appBar: AppBar(
              backgroundColor: _navyDark,
              foregroundColor: Colors.white,
              title: Text(
                (ch['title_ar'] ?? '').toString(),
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildLuxuryBanner(
                  badge: '${ch['code']} • ${ch['organ']}',
                  title: (ch['title_ar'] ?? '').toString(),
                  subtitle: 'الأنبوب / التحضير: ${ch['tube']}',
                ),
                const SizedBox(height: 14),
                _buildChapterMindMapCard(ch),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _gold.withOpacity(0.3)),
                  ),
                  child: RichMedicalLessonRenderer(
                    rawContent: (ch['content'] ?? '').toString(),
                    accentColor: _teal,
                  ),
                ),
                if (table != null) ...[
                  const SizedBox(height: 16),
                  _buildComparisonTableCard(table),
                ],
                const SizedBox(height: 16),
                LessonAskQuestionCard(
                  courseId: (widget.course['id'] ?? 'lab-diagnostic-mastery').toString(),
                  courseTitle: (widget.course['title'] ?? 'Complete Lab Mastery').toString(),
                  courseType: 'interactive',
                  lessonId: 'lab_ch_${ch['id']}',
                  lessonTitle: (ch['title_ar'] ?? '').toString(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChapterMindMapCard(Map<String, dynamic> ch) {
    final steps = [
      {'icon': Icons.science_rounded, 'label': '1. العينة والأنبوب', 'val': (ch['tube'] ?? '').toString(), 'color': _teal},
      {'icon': Icons.monitor_heart_rounded, 'label': '2. العضو المستهدف', 'val': (ch['organ'] ?? '').toString(), 'color': _navy},
      {'icon': Icons.analytics_rounded, 'label': '3. الربط التشخيصي', 'val': (ch['summary'] ?? '').toString(), 'color': const Color(0xFF0369A1)},
      {'icon': Icons.emergency_rounded, 'label': '4. القرار التمريضي', 'val': 'تقييم المريض سريرياً -> التحقق من العينة -> إبلاغ الطبيب بـ SBAR عند القيم الحرجة', 'color': _crimson},
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.account_tree_rounded, color: _teal, size: 18),
              SizedBox(width: 8),
              Text(
                'الخريطة الذهنية ومسار التفسير السريري للفحص',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _navyDark),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...steps.map((s) {
            final c = s['color'] as Color;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.withOpacity(0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.withOpacity(0.35)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(s['icon'] as IconData, color: c, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s['label'].toString(),
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: c)),
                        const SizedBox(height: 2),
                        Text(s['val'].toString(),
                            style: const TextStyle(fontSize: 12, color: _navyDark, height: 1.35)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildComparisonTableCard(Map<String, dynamic> table) {
    final headers = List<String>.from(table['headers'] as List? ?? []);
    final rows = List<List<dynamic>>.from(table['rows'] as List? ?? []);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [_navyDark, _teal]),
              borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                const Icon(Icons.table_chart_rounded, color: _goldSoft, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    (table['title'] ?? 'جدول المقارنة السريري').toString(),
                    style: const TextStyle(
                      color: _goldSoft,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: MaterialStateProperty.all(const Color(0xFFEFF6FF)),
              columns: headers
                  .map((h) => DataColumn(
                        label: Text(h,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, color: _navyDark)),
                      ))
                  .toList(),
              rows: rows
                  .map((r) => DataRow(
                        cells: r
                            .map((c) => DataCell(
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 220),
                                    child: Text(c.toString(),
                                        style: const TextStyle(fontSize: 12.5)),
                                  ),
                                ))
                            .toList(),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // TAB 2: VIRTUAL LABORATORY INTERPRETATION SIMULATOR
  // =========================================================================
  Widget _buildVirtualLabTab() {
    final report = labVirtualReports[_selectedReportIdx];
    final reportId = report['id'].toString();
    final rows = List<Map<String, dynamic>>.from(report['rows'] as List);
    final options = List<String>.from(report['options'] as List);
    final chosen = _reportAnswers[reportId];
    final correctIdx = report['answer'] as int;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _buildLuxuryBanner(
          badge: '✦ VIRTUAL LABORATORY INTERPRETATION SIMULATOR',
          title: 'المختبر الافتراضي التفاعلي لقراءة التقارير المخبرية',
          subtitle: 'اختر تقريراً، حدد القيم غير الطبيعية والحرجة، واتخذ القرار التمريضي الصحيح',
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: labVirtualReports.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final sel = i == _selectedReportIdx;
              return ChoiceChip(
                selected: sel,
                selectedColor: _navyDark,
                label: Text(
                  'تقرير #${i + 1} (${labVirtualReports[i]['level']})',
                  style: TextStyle(
                    color: sel ? _goldSoft : _navyDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onSelected: (_) => setState(() => _selectedReportIdx = i),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withOpacity(0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(report['title'].toString(),
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 15, color: _navyDark)),
              const SizedBox(height: 4),
              Text('المريض: ${report['patient']}',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
              const Divider(height: 20),
              ...rows.map((r) {
                final flag = r['flag'].toString();
                Color badgeColor = _emerald;
                if (flag == 'CRITICAL') badgeColor = _crimson;
                if (flag == 'HIGH' || flag == 'LOW') badgeColor = const Color(0xFFD97706);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(r['test'].toString(),
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(r['val'].toString(),
                            style: TextStyle(
                                fontWeight: FontWeight.w900, color: badgeColor)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('(${r['ref']})',
                            style: const TextStyle(
                                fontSize: 11.5, color: Color(0xFF64748B))),
                      ),
                      Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: badgeColor),
                        ),
                        child: Text(flag,
                            style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: badgeColor)),
                      ),
                    ],
                  ),
                );
              }),
              const Divider(height: 22),
              Text(report['question'].toString(),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 14, color: _navyDark)),
              const SizedBox(height: 10),
              ...List.generate(options.length, (idx) {
                final isSelected = chosen == idx;
                final isCorrect = idx == correctIdx;
                Color bg = const Color(0xFFF8FAFC);
                Color border = const Color(0xFFCBD5E1);
                if (chosen != null) {
                  if (isCorrect) {
                    bg = _emerald.withOpacity(0.12);
                    border = _emerald;
                  } else if (isSelected) {
                    bg = _crimson.withOpacity(0.12);
                    border = _crimson;
                  }
                }
                return GestureDetector(
                  onTap: () => setState(() => _reportAnswers[reportId] = idx),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border, width: 1.3),
                    ),
                    child: Text(options[idx],
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                );
              }),
              if (chosen != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _navyDark.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _gold),
                  ),
                  child: Text(
                    'التفسير العلمي: ${report['rationale']}',
                    style: const TextStyle(
                        fontSize: 12.5, height: 1.5, color: _navyDark),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // TAB 3: ABG INTERPRETATION MASTERY + LIVE ANALYZER
  // =========================================================================
  Widget _buildAbgMasteryTab() {
    final ph = double.tryParse(_phCtrl.text) ?? 7.4;
    final co2 = double.tryParse(_co2Ctrl.text) ?? 40;
    final hco3 = double.tryParse(_hco3Ctrl.text) ?? 24;
    final na = double.tryParse(_naCtrl.text) ?? 140;
    final cl = double.tryParse(_clCtrl.text) ?? 104;
    final ag = na - (cl + hco3);
    final winterLow = (1.5 * hco3) + 8 - 2;
    final winterHigh = (1.5 * hco3) + 8 + 2;

    String primary = 'توازن حمضي قاعدي طبيعي';
    if (ph < 7.35) {
      primary = co2 > 45 ? 'حماض تنفسي (Respiratory Acidosis)' : 'حماض استقلابي (Metabolic Acidosis)';
    } else if (ph > 7.45) {
      primary = co2 < 35 ? 'قلاء تنفسي (Respiratory Alkalosis)' : 'قلاء استقلابي (Metabolic Alkalosis)';
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _buildLuxuryBanner(
          badge: '✦ ABG INTERPRETATION MASTERY',
          title: 'محلل غازات الدم الشرياني وفجوة الأنيون ومعادلة Winter',
          subtitle: 'أدخل قيم ABG للتحليل الفوري، ثم اختبر مهارتك في التمارين السريرية',
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('المحلل الفوري لـ ABG & Anion Gap',
                  style: TextStyle(fontWeight: FontWeight.w900, color: _navyDark)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _numField('pH', _phCtrl),
                  _numField('PaCO2', _co2Ctrl),
                  _numField('HCO3-', _hco3Ctrl),
                  _numField('Na+', _naCtrl),
                  _numField('Cl-', _clCtrl),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_navyDark, _teal]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('النتيجة: $primary',
                        style: const TextStyle(
                            color: _goldSoft, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(
                      'فجوة الأنيون (Anion Gap): ${ag.toStringAsFixed(1)} mEq/L (${ag > 12 ? "مرتفعة > 12" : "طبيعية 8-12"})',
                      style: const TextStyle(color: Colors.white, fontSize: 12.5),
                    ),
                    Text(
                      'معادلة Winter (PaCO2 المتوقع في الحماض الاستقلابي): ${winterLow.toStringAsFixed(1)} – ${winterHigh.toStringAsFixed(1)} mmHg',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...List.generate(labAbgExercises.length, (i) {
          final ex = labAbgExercises[i];
          final chosen = _abgAnswers[i];
          final opts = List<String>.from(ex['options'] as List);
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withOpacity(0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ex['title'].toString(),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: _navyDark)),
                const SizedBox(height: 6),
                Text(
                  'pH: ${ex['pH']}  |  PaCO2: ${ex['paco2']}  |  HCO3: ${ex['hco3']}  |  PaO2: ${ex['pao2']}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: _teal, fontSize: 13),
                ),
                const SizedBox(height: 8),
                ...List.generate(opts.length, (idx) {
                  final correct = idx == ex['answer'];
                  Color c = const Color(0xFFF8FAFC);
                  if (chosen != null && correct) c = _emerald.withOpacity(0.14);
                  if (chosen == idx && !correct) c = _crimson.withOpacity(0.14);
                  return GestureDetector(
                    onTap: () => setState(() => _abgAnswers[i] = idx),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: c,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Text(opts[idx], style: const TextStyle(fontSize: 12.5)),
                    ),
                  );
                }),
                if (chosen != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('التفسير: ${ex['rationale']}',
                        style: const TextStyle(
                            fontSize: 12, color: _navyDark, height: 1.4)),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _numField(String label, TextEditingController ctrl) {
    return SizedBox(
      width: 92,
      child: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  // =========================================================================
  // TAB 4: PHLEBOTOMY & CLSI ORDER OF DRAW
  // =========================================================================
  Widget _buildPhlebotomyTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _buildLuxuryBanner(
          badge: '✦ PHLEBOTOMY & SPECIMEN COLLECTION MASTERY',
          title: 'الدليل البصري لتسلسل سحب الأنابيب (CLSI Order of Draw)',
          subtitle: 'منع تلوث المواد المضافة وانحلال الدم (Hemolysis) ورفض العينات المخبرية',
        ),
        const SizedBox(height: 12),
        ...labPhlebotomyTubes.map((t) {
          final tubeColor = Color(t['colorHex'] as int);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tubeColor.withOpacity(0.6), width: 1.5),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 64,
                  decoration: BoxDecoration(
                    color: tubeColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '#${t['order']}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t['name'].toString(),
                          style: const TextStyle(
                              fontWeight: FontWeight.w900, color: _navyDark)),
                      const SizedBox(height: 3),
                      Text('المادة المضافة: ${t['additive']}',
                          style: const TextStyle(fontSize: 12.5, color: _teal)),
                      Text('الفحوصات: ${t['tests']}',
                          style: const TextStyle(fontSize: 12.5)),
                      Text('القلب اللطيف: ${t['inversions']}',
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF475569))),
                      const SizedBox(height: 4),
                      Text('تنبيه: ${t['note']}',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _crimson)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // =========================================================================
  // TAB 5: 12 CLINICAL CASE-BASED LEARNING SCENARIOS
  // =========================================================================
  Widget _buildClinicalCasesTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _buildLuxuryBanner(
          badge: '✦ CLINICAL CASE-BASED LEARNING (12 CASES)',
          title: 'الربط السريري والحالات الواقعية للنتائج المخبرية',
          subtitle: 'ربط العلامات الحيوية بنتائج المختبر وتحديد الأولويات التمريضية الفورية',
        ),
        const SizedBox(height: 12),
        ...labClinicalCases.map((c) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _gold.withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c['title'].toString(),
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                          color: _navyDark)),
                  const SizedBox(height: 6),
                  Text('العلامات الحيوية: ${c['vitals']}',
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _crimson)),
                  const SizedBox(height: 4),
                  Text('نتائج المختبر: ${c['labs']}',
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _teal)),
                  const Divider(height: 16),
                  Text('الأولوية التمريضية: ${c['priority']}',
                      style: const TextStyle(
                          fontSize: 13, height: 1.45, color: _navyDark)),
                ],
              ),
            )),
      ],
    );
  }

  Widget _buildLuxuryBanner({
    required String badge,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_navyDark, _navy, _teal],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _gold, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(badge,
              style: const TextStyle(
                  color: _goldSoft,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6)),
          const SizedBox(height: 6),
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(subtitle,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 12.5, height: 1.4)),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(text,
                style: TextStyle(
                    fontSize: 11, color: color, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
