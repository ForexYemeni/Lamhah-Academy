import 'package:flutter/material.dart';
import 'interactive_exam_widget.dart';
import 'nursing_daily_practice_data.dart';

/// الدورة 1: الممارسة التمريضية اليومية الشاملة | Nursing Daily Practice Mastery
/// Authentic Field Content + Real Interactive Nursing Shift Simulator
class NursingDailyPracticeMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;

  const NursingDailyPracticeMasteryPage({super.key, required this.course});

  @override
  State<NursingDailyPracticeMasteryPage> createState() =>
      _NursingDailyPracticeMasteryPageState();
}

class _NursingDailyPracticeMasteryPageState
    extends State<NursingDailyPracticeMasteryPage>
    with TickerProviderStateMixin {
  static const _navyDark = Color(0xFF07162B);
  static const _navy = Color(0xFF0F2A43);
  static const _blue = Color(0xFF173B5E);
  static const _gold = Color(0xFFD4AF37);
  static const _goldLight = Color(0xFFF5D76E);

  late final TabController _tabs;

  // Modules & Cases & Flashcards state
  final Set<int> _completedModules = {};
  final Map<int, int> _quickChecks = {};
  final Map<int, int> _caseAnswers = {};
  int _fcIndex = 0;
  bool _fcFlipped = false;
  String _fcTag = 'الكل';
  final Set<int> _knownCards = {};

  // ===== REAL NURSING SHIFT SIMULATOR STATE (4 Ward Patients) =====
  int? _activePatientIdx;
  int _shiftScore = 0;
  int _visitOrder = 0;
  final Map<int, bool> _patientResolved = {};
  final Map<int, String> _patientFeedback = {};
  final List<String> _shiftLog = [];

  final List<Map<String, dynamic>> _wardPatients = [
    {
      'bed': 'سرير 101',
      'name': 'فاطمة محمد (64 سنة)',
      'dx': 'التهاب رئوي حاد (CAP)',
      'priority': 1, // Highest ABC priority
      'status': 'حرج — ضيق نفس حاد',
      'bp': '138/84',
      'hr': '118',
      'rr': '28',
      'spo2': '87%',
      'spo2_fixed': '95%',
      'temp': '38.5°C',
      'actions': [
        {
          'label': 'رفع رأس السرير (High-Fowler\'s) + بدء الأكسجين حسب البروتوكول + إبلاغ الطبيب فوراً',
          'ok': true,
          'fb': '✅ ممتاز! استجابة ABC مثالية — ارتفعت الأكسجة إلى 95% واستقر التنفس.',
        },
        {
          'label': 'تأجيل زيارتها حتى الانتهاء من الأوراق الروتينية',
          'ok': false,
          'fb': '❌ خطر شديد! SpO2 87% وRR 28 أولوية B قصوى ولا تحتمل التأجيل.',
        },
      ],
    },
    {
      'bed': 'سرير 102',
      'name': 'سعيد علي (56 سنة)',
      'dx': 'سكري نوع 2 + عدوى قدم',
      'priority': 2,
      'status': 'عاجل — تعرق ورجفة (سكر 52)',
      'bp': '130/78',
      'hr': '112',
      'rr': '20',
      'spo2': '97%',
      'spo2_fixed': '98%',
      'temp': '37.1°C',
      'actions': [
        {
          'label': 'تطبيق قاعدة 15-15 (15g عصير فوري للمريض الواعي + إعادة فحص بعد 15 دقيقة + إبلاغ الطبيب)',
          'ok': true,
          'fb': '✅ قرار ميداني دقيق! ارتفع السكر إلى 104 mg/dL وزال التعرق والرجفة.',
        },
        {
          'label': 'إعطاؤه جرعة الأنسولين الصباحية الآن',
          'ok': false,
          'fb': '❌ خطأ قاتل! الأنسولين عند سكر 52 يسبب غيبوبة هبوط سكر.',
        },
      ],
    },
    {
      'bed': 'سرير 103',
      'name': 'عبدالله حسن (80 سنة)',
      'dx': 'فشل قلب — يتناول مدر بول',
      'priority': 3,
      'status': 'متوسط — يحاول النهوض للحمام وحده',
      'bp': '104/64',
      'hr': '88',
      'rr': '18',
      'spo2': '95%',
      'spo2_fixed': '96%',
      'temp': '36.8°C',
      'actions': [
        {
          'label': 'مساعدته للجلوس دقيقتين (Dangling) + مرافقته بأمان + خفض السرير وتفعيل جرس النداء',
          'ok': true,
          'fb': '✅ رائع! منعتَ حادث سقوط محتمل وكسر ورك بحزمة الوقاية الصحيحة.',
        },
        {
          'label': 'رفع حواجز السرير الأربعة جميعها وتركه',
          'ok': false,
          'fb': '❌ خطأ! رفع الحواجز الأربعة لمريض يحاول النهوض يدفعه لتسلقها والسقوط.',
        },
      ],
    },
    {
      'bed': 'سرير 104',
      'name': 'خالد ناصر (34 سنة)',
      'dx': 'ما بعد استئصال زائدة — جاهز للخروج',
      'priority': 4,
      'status': 'مستقر — ينتظر تعليمات الخروج',
      'bp': '118/74',
      'hr': '76',
      'rr': '16',
      'spo2': '99%',
      'spo2_fixed': '99%',
      'temp': '36.9°C',
      'actions': [
        {
          'label': 'مراجعة علامات الخطر المنزلية، شرح الأدوية، وتسليم ملخص الخروج بعد تأمين المرضى الحرجين',
          'ok': true,
          'fb': '✅ ممتاز! تثقيف خروج متكامل في التوقيت الصحيح بعد استقرار الحالات الحرجة.',
        },
        {
          'label': 'تسليمه الأوراق دون التحقق من فهمه لطريقة أخذ الأدوية',
          'ok': false,
          'fb': '❌ غير كافٍ: التثقيف قبل الخروج (Teach-Back) يمنع إعادة التنويم.',
        },
      ],
    },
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

  void _resetShift() {
    setState(() {
      _activePatientIdx = null;
      _shiftScore = 0;
      _visitOrder = 0;
      _patientResolved.clear();
      _patientFeedback.clear();
      _shiftLog.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.course['title'] ?? 'الممارسة التمريضية اليومية الشاملة').toString();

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
                '👩‍⚕️ $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14.5),
              ),
              const Text(
                'أكاديمية لمحة الطبية — محتوى ميداني حقيقي ومحاكي إدارة الوردية',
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
            labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.2),
            tabs: [
              Tab(text: '📚 الوحدات (${kNursingDailyModules.length})'),
              const Tab(text: '🏥 محاكي الوردية'),
              Tab(text: '🩺 الحالات (${kNursingDailyCases.length})'),
              Tab(text: '🃏 البطاقات (${kNursingDailyFlashcards.length})'),
              Tab(text: '🏆 الاختبار (${kNursingDailyExam.length})'),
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
                '⚠️ تنبيه تعليمي طبي: هذه الدورة ومحاكي الوردية أداة تعليمية ولا تغني عن التدريب العملي المعتمد أو الإشراف السريري وبروتوكولات المنشأة الصحية.',
                style: TextStyle(color: Color(0xFF92400E), fontSize: 10.5, fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _buildModulesTab(),
                  _buildShiftSimulatorTab(),
                  _buildCasesTab(),
                  _buildFlashcardsTab(),
                  InteractiveExamWidget(
                    course: widget.course,
                    exam: kNursingDailyExam,
                    certificateNote:
                        'شهادة إتمام تعليمية في الممارسة التمريضية اليومية الشاملة — أكاديمية لمحة الطبية (ليست اعتماداً وزارياً أو مهنياً رسمياً)',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===================== TAB 1: 10 AUTHENTIC MODULES =====================
  Widget _buildModulesTab() {
    final progress = _completedModules.length / kNursingDailyModules.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_navyDark, _navy, _blue]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold, width: 1.3),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('📊 تقدمك في الوحدات الميدانية العشر',
                      style: TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14)),
                  Text('${_completedModules.length} / ${kNursingDailyModules.length}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: progress, minHeight: 8, backgroundColor: Colors.white12, color: _gold),
              ),
            ],
          ),
        ),
        ...List.generate(kNursingDailyModules.length, (i) {
          final m = kNursingDailyModules[i];
          final done = _completedModules.contains(i);
          final objectives = (m['objectives'] as List?) ?? [];
          final sections = (m['sections'] as List?)?.whereType<Map>().toList() ?? [];
          final table = m['comparison_table'] as Map?;
          final pearls = (m['clinical_pearls'] as List?) ?? [];
          final redFlags = (m['red_flags'] as List?) ?? [];
          final mistakes = (m['common_mistakes'] as List?) ?? [];
          final qc = m['quick_check'] as Map?;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: done ? Colors.green.shade400 : _gold.withValues(alpha: 0.4)),
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              leading: CircleAvatar(
                backgroundColor: done ? Colors.green : _navy,
                child: Text('${i + 1}', style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900)),
              ),
              title: Text(m['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _navyDark)),
              subtitle: Text('⏱️ ${m['duration']} • 📖 ${m['reference']}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFF0F4FA), borderRadius: BorderRadius.circular(12)),
                  child: Text(m['summary'].toString(), style: const TextStyle(fontSize: 12.6, height: 1.6, color: _navyDark)),
                ),
                const SizedBox(height: 10),
                if (objectives.isNotEmpty) ...[
                  const Align(alignment: Alignment.centerRight, child: Text('🎯 الأهداف التعليمية:', style: TextStyle(fontWeight: FontWeight.w900, color: _navy))),
                  ...objectives.map((o) => Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text('• $o', style: const TextStyle(fontSize: 12.2, height: 1.45)),
                      )),
                  const SizedBox(height: 10),
                ],
                ...sections.map((sec) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFFFAFBFD), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blueGrey.shade100)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sec['heading'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: _blue)),
                          const SizedBox(height: 5),
                          Text(sec['body'].toString(), style: const TextStyle(fontSize: 12.4, height: 1.6)),
                        ],
                      ),
                    )),
                if (table != null) _buildTable(table),
                if (pearls.isNotEmpty) _callout('💎 نقاط ميدانية ذهبية (Clinical Pearls)', pearls, const Color(0xFFFFFBEB), const Color(0xFFB45309)),
                if (redFlags.isNotEmpty) _callout('🚨 علامات خطر (Red Flags)', redFlags, const Color(0xFFFEF2F2), const Color(0xFFB91C1C)),
                if (mistakes.isNotEmpty) _callout('⚠️ أخطاء شائعة في الجناح', mistakes, const Color(0xFFF3F4F6), const Color(0xFF374151)),
                if (qc != null) _buildQuickCheck(i, qc),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() {
                      if (done) _completedModules.remove(i);
                      else _completedModules.add(i);
                    }),
                    style: ElevatedButton.styleFrom(backgroundColor: done ? Colors.green : _navy, foregroundColor: Colors.white),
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

  Widget _buildTable(Map table) {
    final headers = (table['headers'] as List).map((e) => e.toString()).toList();
    final rows = (table['rows'] as List).whereType<List>().toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: _gold.withValues(alpha: 0.45))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(_navy),
          headingTextStyle: const TextStyle(color: _goldLight, fontWeight: FontWeight.w800, fontSize: 12),
          dataTextStyle: const TextStyle(color: _navyDark, fontSize: 11.8),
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
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: fg.withValues(alpha: 0.3))),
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
      decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('⚡ سؤال تحقق: ${qc['question']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: _navy)),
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
            Text('💡 ${qc['explanation']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _navyDark)),
        ],
      ),
    );
  }

  // ===================== TAB 2: REAL NURSING SHIFT SIMULATOR =====================
  Widget _buildShiftSimulatorTab() {
    final resolvedCount = _patientResolved.values.where((v) => v).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Shift Control Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_navyDark, _navy, _blue]),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _gold, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text('🏥 محاكي إدارة الوردية التمريضية (07:00 – 15:00)',
                        style: TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14.5)),
                  ),
                  IconButton(
                    onPressed: _resetShift,
                    tooltip: 'إعادة الوردية',
                    icon: const Icon(Icons.refresh_rounded, color: _goldLight),
                  ),
                ],
              ),
              const Text(
                'استلمتَ الآن 4 مرضى في الجناح الباطني. رتّب زيارتهم حسب الأولوية السريرية (ABC) واتخذ التدخل الصحيح لكل مريض!',
                style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.45),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _shiftBadge('🏆 النقاط', '$_shiftScore / 100'),
                  const SizedBox(width: 8),
                  _shiftBadge('✅ استقروا', '$resolvedCount / 4'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4 Live Ward Patient Cards
        ...List.generate(_wardPatients.length, (i) {
          final p = _wardPatients[i];
          final resolved = _patientResolved[i] == true;
          final isOpen = _activePatientIdx == i;
          final actions = (p['actions'] as List).cast<Map<String, dynamic>>();
          final isCritical = (p['priority'] as int) == 1 && !resolved;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: resolved ? Colors.green : (isCritical ? Colors.red.shade400 : _gold.withValues(alpha: 0.6)),
                width: isCritical ? 2 : 1.3,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => setState(() => _activePatientIdx = isOpen ? null : i),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${p['bed']} • ${p['name']}',
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: _navyDark)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: resolved ? Colors.green.shade50 : (isCritical ? Colors.red.shade50 : const Color(0xFFFFFBEB)),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                resolved ? 'مستقر ✓' : p['status'].toString(),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  color: resolved ? Colors.green.shade800 : (isCritical ? Colors.red.shade800 : const Color(0xFF92400E)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('التشخيص: ${p['dx']}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _vitalChip('BP ${p['bp']}'),
                            _vitalChip('HR ${p['hr']}'),
                            _vitalChip('RR ${p['rr']}'),
                            _vitalChip('SpO2 ${resolved ? p['spo2_fixed'] : p['spo2']}'),
                            _vitalChip('T ${p['temp']}'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (isOpen) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('اختر التدخل التمريضي الميداني المناسب:',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.8, color: _blue)),
                        const SizedBox(height: 8),
                        ...actions.map((a) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: ElevatedButton(
                                onPressed: resolved
                                    ? null
                                    : () => setState(() {
                                          final ok = a['ok'] == true;
                                          _patientFeedback[i] = a['fb'].toString();
                                          if (ok) {
                                            _patientResolved[i] = true;
                                            _visitOrder++;
                                            final expectedOrder = p['priority'] as int;
                                            final bonus = (_visitOrder == expectedOrder) ? 25 : 20;
                                            _shiftScore = (_shiftScore + bonus).clamp(0, 100);
                                            _shiftLog.add('✓ ${p['bed']}: تم التدخل بنجاح (+$bonus نقطة)');
                                          } else {
                                            _shiftScore = (_shiftScore - 10).clamp(0, 100);
                                            _shiftLog.add('⚠️ ${p['bed']}: قرار غير آمن (-10 نقاط)');
                                          }
                                        }),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _navy,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: Text(a['label'].toString(), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700)),
                              ),
                            )),
                        if (_patientFeedback[i] != null)
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: resolved ? Colors.green.shade50 : Colors.red.shade50,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(_patientFeedback[i]!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        }),

        if (_shiftLog.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _gold.withValues(alpha: 0.4))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('📝 سجل قرارات الوردية:', style: TextStyle(fontWeight: FontWeight.w900, color: _navy)),
                const SizedBox(height: 6),
                ..._shiftLog.map((e) => Text(e, style: const TextStyle(fontSize: 12, height: 1.5))),
              ],
            ),
          ),
      ],
    );
  }

  Widget _shiftBadge(String title, String val) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: _gold.withValues(alpha: 0.5))),
        child: Column(
          children: [
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            Text(val, style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _vitalChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: const Color(0xFFF0F4FA), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _navy)),
    );
  }

  // ===================== TAB 3: 10 AUTHENTIC CLINICAL CASES =====================
  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: kNursingDailyCases.length,
      itemBuilder: (ctx, i) {
        final c = kNursingDailyCases[i];
        final opts = (c['options'] as List).map((e) => e.toString()).toList();
        final correct = (c['correct_index'] as num).toInt();
        final picked = _caseAnswers[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _gold.withValues(alpha: 0.45))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.2, color: _navyDark)),
              const SizedBox(height: 6),
              Text('👤 ${c['patient']}', style: const TextStyle(fontSize: 12.3, height: 1.45)),
              const SizedBox(height: 4),
              Text('💓 ${c['vitals']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _blue)),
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
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: picked != null && idx == correct ? Colors.green : Colors.grey.shade300),
                        ),
                        child: Text(opts[idx], style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  )),
              if (picked != null) ...[
                const SizedBox(height: 6),
                Text('💡 ${c['explanation']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _navyDark)),
                const SizedBox(height: 4),
                Text('💎 ${c['pearl']}', style: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w800, color: Color(0xFFB45309))),
              ],
            ],
          ),
        );
      },
    );
  }

  // ===================== TAB 4: 20 UNIQUE FLASHCARDS =====================
  Widget _buildFlashcardsTab() {
    final tags = ['الكل', ...{for (final f in kNursingDailyFlashcards) f['tag'].toString()}];
    final filtered = _fcTag == 'الكل'
        ? kNursingDailyFlashcards
        : kNursingDailyFlashcards.where((f) => f['tag'] == _fcTag).toList();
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
                      decoration: BoxDecoration(
                        color: _fcTag == t ? _gold : _navy,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(t, style: TextStyle(color: _fcTag == t ? _navyDark : Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                  ),
                )).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Text('بطاقة ${safeIdx + 1} من ${filtered.length} • المتقنة: ${_knownCards.length} / ${kNursingDailyFlashcards.length}',
            textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, color: _navy)),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setState(() => _fcFlipped = !_fcFlipped),
          child: Container(
            constraints: const BoxConstraints(minHeight: 230),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: _fcFlipped ? [const Color(0xFF064E3B), const Color(0xFF047857)] : [_navyDark, _navy, _blue]),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _gold, width: 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_fcFlipped ? '💡 الإجابة الميدانية' : '❓ اضغط لقلب البطاقة (${card['tag']})', style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900)),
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
                style: ElevatedButton.styleFrom(backgroundColor: mastered ? Colors.green : _gold, foregroundColor: mastered ? Colors.white : _navyDark),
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
