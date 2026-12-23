import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lamhah_academy/features/interactive_courses/drug_interactions_modules_data.dart';
import 'package:lamhah_academy/features/interactive_courses/drug_interactions_assessments_data.dart';
import 'package:lamhah_academy/features/interactive_courses/interactive_exam_widget.dart';
import 'package:lamhah_academy/features/interactive_courses/structured_lesson_view.dart';

/// الدورة 9: إتقان التداخلات الدوائية وتحليل الوصفات الطبية
/// Clinical Drug Interactions & Prescription Analysis Mastery
class DrugInteractionsMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;
  const DrugInteractionsMasteryPage({super.key, required this.course});

  @override
  State<DrugInteractionsMasteryPage> createState() =>
      _DrugInteractionsMasteryPageState();
}

class _DrugInteractionsMasteryPageState
    extends State<DrugInteractionsMasteryPage> with TickerProviderStateMixin {
  static const _navyDark = Color(0xFF07162B);
  static const _navy = Color(0xFF0F2A43);
  static const _navyBright = Color(0xFF173B5E);
  static const _gold = Color(0xFFD4AF37);
  static const _goldLight = Color(0xFFF5D76E);
  static const _surface = Color(0xFFF3F6FB);

  late TabController _tabController;

  // Modules & Progress
  int _selectedModuleIndex = 0;
  int _selectedLessonIndex = 0;
  final Set<String> _completedModules = {};
  final Map<String, int> _lessonReviewAnswers = {};
  final Map<String, int> _quickCheckAnswers = {};

  // Virtual Clinical Pharmacy Simulator State
  int _scenarioIndex = 0;
  double _age = 71;
  bool _isFemale = false;
  double _weight = 78;
  double _height = 172;
  double _cr = 1.1;
  double _alt = 28;
  double _inr = 3.8;
  double _k = 4.2;
  double _mg = 2.0;
  double _qtc = 465;
  bool _pregnant = false;
  final List<String> _rxDrugs = ['Warfarin 5mg Daily', 'Amiodarone 200mg Daily'];
  String _selectedQuickDrug = 'Ibuprofen 600mg TID';
  String _teachingNote = '';

  static const _quickDrugCatalog = [
    'Warfarin 5mg Daily',
    'Amiodarone 200mg Daily',
    'Simvastatin 40mg Daily',
    'Clarithromycin 500mg BID',
    'Clopidogrel 75mg Daily',
    'Omeprazole 40mg Daily',
    'Pantoprazole 40mg Daily',
    'Lisinopril 20mg Daily',
    'Enalapril 10mg BID',
    'Furosemide 40mg Daily',
    'Spironolactone 25mg Daily',
    'Ibuprofen 600mg TID',
    'Fluoxetine 40mg Daily',
    'Tramadol 50mg QID',
    'Linezolid 600mg q12h',
    'Vancomycin 1g q12h',
    'Piperacillin-Tazobactam 4.5g q6h',
    'Levofloxacin 750mg Daily',
    'Ondansetron 4mg q8h',
    'Digoxin 0.25mg Daily',
    'Metformin 1000mg BID',
    'Paracetamol 1000mg QID',
  ];

  // Cases & Flashcards
  final Map<int, int> _caseSelected = {};
  int _flashcardIndex = 0;
  bool _showFlashcardBack = false;
  final Set<int> _reviewFlashcards = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _applyScenario(0);
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _selectedModuleIndex = (prefs.getInt('di9_last_module') ?? 0)
          .clamp(0, kDrugInteractionsModules.length - 1);
      _completedModules
        ..clear()
        ..addAll(prefs.getStringList('di9_completed_modules') ?? const []);
    });
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('di9_last_module', _selectedModuleIndex);
    await prefs.setStringList(
        'di9_completed_modules', _completedModules.toList());
  }

  void _applyScenario(int idx) {
    final sc = kPharmacySimScenarios[idx];
    setState(() {
      _scenarioIndex = idx;
      _age = (sc['age'] as num).toDouble();
      _isFemale = sc['sex'] == 'female';
      _weight = (sc['weight'] as num).toDouble();
      _height = (sc['height'] as num).toDouble();
      _cr = (sc['cr'] as num).toDouble();
      _alt = (sc['alt'] as num).toDouble();
      _inr = (sc['inr'] as num).toDouble();
      _k = (sc['k'] as num).toDouble();
      _mg = (sc['mg'] as num).toDouble();
      _qtc = (sc['qtc'] as num).toDouble();
      _pregnant = sc['pregnant'] == true;
      _rxDrugs
        ..clear()
        ..addAll((sc['drugs'] as List).cast<String>());
      _teachingNote = (sc['teaching_note'] ?? '').toString();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ==================== REAL INTERACTION & DOSING ENGINE ====================
  double get _bmi {
    final hm = _height / 100.0;
    if (hm <= 0) return 0;
    return _weight / (hm * hm);
  }

  double get _crCl {
    if (_cr <= 0) return 0;
    double val = ((140 - _age) * _weight) / (72 * _cr);
    if (_isFemale) val *= 0.85;
    return val.clamp(5, 180);
  }

  bool _hasDrug(String kw) =>
      _rxDrugs.any((d) => d.toLowerCase().contains(kw.toLowerCase()));

  List<Map<String, String>> _runAnalysisEngine() {
    final alerts = <Map<String, String>>[];

    // A. Drug-Drug Interactions
    if (_hasDrug('warfarin') && _hasDrug('amiodarone')) {
      alerts.add({
        'layer': 'Drug-Drug (CYP2C9)',
        'severity': 'حرج (Major)',
        'title': 'Warfarin + Amiodarone',
        'detail': 'تثبيط CYP2C9 يرفع INR بنسبة 30–50% ← خطر نزيف شديد! خيار المراجعة: خفض Warfarin ومراقبة INR أسبوعياً (Stockley\'s / BNF 2024).'
      });
    }
    if (_hasDrug('simvastatin') && _hasDrug('clarithromycin')) {
      alerts.add({
        'layer': 'Drug-Drug (CYP3A4)',
        'severity': 'ممنوع (Contraindicated)',
        'title': 'Simvastatin + Clarithromycin',
        'detail': 'تثبيط قوي لـ CYP3A4 ← خطر انحلال العضلات (Rhabdomyolysis)! خيار المراجعة: إيقاف Simvastatin مؤقتاً أو استخدام Azithromycin (FDA / BNF).'
      });
    }
    if (_hasDrug('clopidogrel') && _hasDrug('omeprazole')) {
      alerts.add({
        'layer': 'Drug-Drug (CYP2C19)',
        'severity': 'مرتفع (Major)',
        'title': 'Clopidogrel + Omeprazole',
        'detail': 'تثبيط CYP2C19 يضعف تنشيط Clopidogrel ← خطر تجلط الدعامة! خيار المراجعة: استبدال Omeprazole بـ Pantoprazole (ACC/AHA).'
      });
    }
    if ((_hasDrug('lisinopril') || _hasDrug('enalapril')) &&
        _hasDrug('furosemide') &&
        _hasDrug('ibuprofen')) {
      alerts.add({
        'layer': 'Drug-Drug (Triple Whammy)',
        'severity': 'حرج (Major)',
        'title': 'ACEi + Diuretic + NSAID (Triple Whammy)',
        'detail': 'هبوط حاد في التروية الكلوية وخطر فشل كلوي حاد (AKI)! خيار المراجعة: إيقاف NSAID ومراقبة Cr وK+ (KDIGO 2024).'
      });
    }
    if (_hasDrug('fluoxetine') && (_hasDrug('tramadol') || _hasDrug('linezolid'))) {
      alerts.add({
        'layer': 'Drug-Drug (Serotonin)',
        'severity': 'حرج (Major)',
        'title': 'SSRI + Tramadol / Linezolid',
        'detail': 'خطر متلازمة السيروتونين (حمى، هياج، Clonus) وخفض عتبة التشنجات! (FDA / Lexicomp).'
      });
    }
    if (_hasDrug('vancomycin') && _hasDrug('piperacillin')) {
      alerts.add({
        'layer': 'Drug-Drug (Nephrotoxicity)',
        'severity': 'مرتفع (Major)',
        'title': 'Vancomycin + Piperacillin-Tazobactam',
        'detail': 'يرفع خطر AKI بمقدار 2–3×! خيار المراجعة: استبدال Pip-Tazo بـ Cefepime ومراقبة AUC/MIC 400–600 (IDSA).'
      });
    }
    if (_hasDrug('amiodarone') && _hasDrug('digoxin')) {
      alerts.add({
        'layer': 'Drug-Drug (P-gp)',
        'severity': 'حرج (Major)',
        'title': 'Amiodarone + Digoxin',
        'detail': 'تثبيط P-gp يرفع Digoxin 70–100% ← خفّض Digoxin 50% وراقب ECG ومستواه (ACC/AHA).'
      });
    }

    // B. Drug-Disease / Pregnancy Interactions
    if (_pregnant && (_hasDrug('enalapril') || _hasDrug('lisinopril') || _hasDrug('warfarin'))) {
      alerts.add({
        'layer': 'Drug-Disease (FDA PLLR)',
        'severity': 'ممنوع (Contraindicated)',
        'title': 'دواء ممنوع في الحمل (ACEi / Warfarin)',
        'detail': 'خطر فشل كلوي جنيني وتشوهات (FDA PLLR Boxed Warning)! خيارات المراجعة للضغط: Labetalol أو Nifedipine XR.'
      });
    }
    if (_crCl < 30 && _hasDrug('metformin')) {
      alerts.add({
        'layer': 'Drug-Disease (Renal)',
        'severity': 'ممنوع (Contraindicated)',
        'title': 'Metformin مع CrCl < 30 mL/min',
        'detail': 'خطر الحماض اللبني القاتل (Lactic Acidosis) — يجب إيقاف Metformin (KDIGO / FDA).'
      });
    }
    if (_crCl < 50 && _hasDrug('vancomycin')) {
      alerts.add({
        'layer': 'Dosing Validator (Renal)',
        'severity': 'تنبيه جرعة',
        'title': 'تعديل جرعة Vancomycin للقصور الكلوي',
        'detail': 'CrCl = ${_crCl.toStringAsFixed(0)} mL/min ← يلزم إطالة الفاصل الزمني ومراقبة AUC/MIC (400–600).'
      });
    }

    // C. Drug-Lab Interactions
    if (_qtc >= 500 || (_qtc >= 460 && (_hasDrug('amiodarone') || _hasDrug('levofloxacin') || _hasDrug('ondansetron')))) {
      alerts.add({
        'layer': 'Drug-Lab (QT Risk)',
        'severity': _qtc >= 500 ? 'حرج (Critical)' : 'متوسط-مرتفع',
        'title': 'خطر إطالة QT (${_qtc.toStringAsFixed(0)} ms) وTorsades de Pointes',
        'detail': 'تحقق من K+ (${_k.toStringAsFixed(1)}) وMg (${_mg.toStringAsFixed(1)})؛ صحّح K+ > 4.0 وMg > 2.0 وراجع الأدوية المطيلة لـ QT (CredibleMeds).'
      });
    }
    if (_k >= 5.2 && (_hasDrug('lisinopril') || _hasDrug('enalapril') || _hasDrug('spironolactone'))) {
      alerts.add({
        'layer': 'Drug-Lab (Hyperkalemia)',
        'severity': 'حرج (Major)',
        'title': 'فرط بوتاسيوم الدم (K+ = ${_k.toStringAsFixed(1)} mEq/L)',
        'detail': 'خطر اضطراب نظم قاتل مع ACEi/Spironolactone! افحص ECG فوراً وراجع الجرعات.'
      });
    }
    if (_inr >= 3.5 && _hasDrug('warfarin')) {
      alerts.add({
        'layer': 'Drug-Lab (Bleeding)',
        'severity': 'مرتفع (Major)',
        'title': 'ارتفاع INR فوق المدى العلاجي (${_inr.toStringAsFixed(1)})',
        'detail': 'خطر نزيف متزايد مع Warfarin — راجع التداخلات وجرعة Warfarin وافحص علامات النزيف.'
      });
    }

    // D. Drug-Food Interactions
    if (_hasDrug('warfarin')) {
      alerts.add({
        'layer': 'Drug-Food (Vitamin K)',
        'severity': 'إرشادي (Counseling)',
        'title': 'Warfarin + الأغذية الغنية بفيتامين K',
        'detail': 'انصح المريض بالثبات اليومي في تناول الخضار الورقية (وليس المنع التام!) للحفاظ على استقرار INR.'
      });
    }
    if (_hasDrug('simvastatin') || _hasDrug('amiodarone')) {
      alerts.add({
        'layer': 'Drug-Food (Grapefruit)',
        'severity': 'تنبيه غذائي',
        'title': 'تجنب عصير الجريب فروت (CYP3A4)',
        'detail': 'يثبط CYP3A4 المعوي لمدة 24–72 ساعة ويرفع سمية Simvastatin وAmiodarone.'
      });
    }

    if (alerts.isEmpty) {
      alerts.add({
        'layer': 'تقييم أولي',
        'severity': 'آمن نسبياً',
        'title': 'لا توجد تداخلات حرجة مكتشفة في القائمة الحالية',
        'detail': 'راجع دائماً الجرعة والمدة ووظائف الكلى والكبد حسب المرجع المعتمد وحالة المريض.'
      });
    }
    return alerts;
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.course['title'] ??
            'إتقان التداخلات الدوائية وتحليل الوصفات الطبية')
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
                '💊 $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: _goldLight,
                    fontWeight: FontWeight.w900,
                    fontSize: 14),
              ),
              const Text(
                'أكاديمية لمحة الطبية — 14 وحدة • محاكي الصيدلة السريرية • 20 حالة • 40 بطاقة • 50 سؤالاً',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white70, fontSize: 10),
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
                const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
            tabs: [
              Tab(text: '📚 الوحدات (${kDrugInteractionsModules.length})'),
              const Tab(text: '🧪 محاكي الصيدلة الحي'),
              Tab(text: '🩺 الحالات (${kDrugInteractionsCases.length})'),
              Tab(text: '🃏 البطاقات (${kDrugInteractionsFlashcards.length})'),
              Tab(text: '🏆 الاختبار (${kDrugInteractionsFinalExam.length})'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildModulesTab(),
            _buildPharmacySimulatorTab(),
            _buildCasesTab(),
            _buildFlashcardsTab(),
            _buildExamTab(),
          ],
        ),
      ),
    );
  }

  // ==================== TAB 1: 14 MODULES ====================
  Widget _buildModulesTab() {
    final mod = kDrugInteractionsModules[_selectedModuleIndex];
    final modId = mod['id'] as String;
    final lessons = (mod['lessons'] as List).cast<Map<String, dynamic>>();
    final table = mod['comparison_table'] as Map<String, dynamic>?;
    final pearls = (mod['clinical_pearls'] as List).cast<String>();
    final redFlags = (mod['red_flags'] as List).cast<String>();
    final qc = mod['quick_check'] as Map<String, dynamic>;
    final qcAns = _quickCheckAnswers[modId];
    final isDone = _completedModules.contains(modId);

    return Column(
      children: [
        Container(
          height: 54,
          color: _navy,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            itemCount: kDrugInteractionsModules.length,
            itemBuilder: (ctx, i) {
              final selected = i == _selectedModuleIndex;
              final done = _completedModules
                  .contains(kDrugInteractionsModules[i]['id']);
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  selected: selected,
                  label: Text(
                    '${done ? '✅ ' : ''}وحدة ${i + 1}',
                    style: TextStyle(
                      color: selected ? _navyDark : Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  selectedColor: _goldLight,
                  backgroundColor: _navyBright,
                  onSelected: (_) {
                    setState(() => _selectedModuleIndex = i);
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
              // Hero Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_navyDark, _navy, _navyBright],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _gold.withOpacity(0.75), width: 1.4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                            '${mod['duration']} | التقدم: ${_completedModules.length}/${kDrugInteractionsModules.length}',
                            style: const TextStyle(
                                color: _goldLight,
                                fontWeight: FontWeight.w800,
                                fontSize: 11),
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            setState(() {
                              if (isDone) {
                                _completedModules.remove(modId);
                              } else {
                                _completedModules.add(modId);
                              }
                            });
                            _saveProgress();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isDone
                                  ? Colors.green.withOpacity(0.25)
                                  : Colors.white12,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color:
                                      isDone ? Colors.greenAccent : _goldLight),
                            ),
                            child: Text(
                              isDone ? '✅ مكتملة' : 'تحديد كمكتملة',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      mod['title'] ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'المرجع: ${mod['reference']}',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    const SizedBox(height: 10),
                    StructuredLessonView(
                      text: mod['summary'] ?? '',
                      textColor: Colors.white,
                      bulletColor: _goldLight,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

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
                      border: Border.all(color: _gold.withOpacity(0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l['heading'] ?? '',
                          style: const TextStyle(
                              color: _navyDark,
                              fontSize: 15,
                              fontWeight: FontWeight.w900),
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
                      const Text('📊 جدول المقارنة الصيدلانية السريرية',
                          style: TextStyle(
                              color: _navyDark,
                              fontWeight: FontWeight.w900,
                              fontSize: 14)),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(_navyDark),
                          columns: (table['headers'] as List)
                              .map((h) => DataColumn(
                                    label: Text(h.toString(),
                                        style: const TextStyle(
                                            color: _goldLight,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12)),
                                  ))
                              .toList(),
                          rows: (table['rows'] as List)
                              .map((r) => DataRow(
                                    cells: (r as List)
                                        .map((c) => DataCell(Text(c.toString(),
                                            style: const TextStyle(
                                                color: _navyDark,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600))))
                                        .toList(),
                                  ))
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),

              _callout('💡 لآلئ صيدلانية (Clinical Pearls)', pearls,
                  const Color(0xFF9A7B0A), const Color(0xFFFFFBEB)),
              _callout('🚨 علامات الخطر (Red Flags)', redFlags,
                  const Color(0xFFB91C1C), const Color(0xFFFEF2F2)),

              // Quick Check
              Container(
                margin: const EdgeInsets.only(bottom: 24),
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
                            fontSize: 13.5)),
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
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: border),
                          ),
                          child: Text((qc['options'] as List)[idx].toString(),
                              style: const TextStyle(
                                  color: _navyDark,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                        ),
                      );
                    }),
                    if (qcAns != null)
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
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _callout(String title, List<String> items, Color accent, Color bg) {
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

  // ==================== TAB 2: VIRTUAL CLINICAL PHARMACY SIMULATOR ====================
  Widget _buildPharmacySimulatorTab() {
    final alerts = _runAnalysisEngine();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Educational Disclaimer Banner
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _gold),
          ),
          child: const Text(
            '⚠️ تنبيه سلامة طبية: هذا المحاكي مخصص للتعليم والتدريب الصيدلاني السريري فقط، ولا يُستخدم لاتخاذ قرارات علاجية نهائية للمريض الحقيقي دون الرجوع للمراجع المعتمدة والمختص.',
            style: TextStyle(
                color: _navyDark, fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),

        // Scenario Selector Dropdown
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
              const Text(
                '🧪 VIRTUAL CLINICAL PHARMACY SIMULATOR — اختر سيناريو تدريبياً (10 سيناريوهات):',
                style: TextStyle(
                    color: _goldLight,
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: _scenarioIndex,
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
                  kPharmacySimScenarios.length,
                  (i) => DropdownMenuItem(
                    value: i,
                    child: Text(kPharmacySimScenarios[i]['name'].toString(),
                        overflow: TextOverflow.ellipsis),
                  ),
                ),
                onChanged: (v) {
                  if (v != null) _applyScenario(v);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Live Patient Parameters & Dosing Validator Panel
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF040D18),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold, width: 1.6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('📊 لوحة بيانات المريض وحاسبة الجرعات (Dosing Validator)',
                  style: TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.w900,
                      fontSize: 12)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip('BMI', _bmi.toStringAsFixed(1), Colors.cyanAccent),
                  _chip('Cockcroft-Gault CrCl',
                      '${_crCl.toStringAsFixed(0)} mL/min',
                      _crCl < 30 ? Colors.redAccent : Colors.greenAccent),
                  _chip('Cr', '${_cr.toStringAsFixed(1)} mg/dL', _goldLight),
                  _chip('INR', _inr.toStringAsFixed(1),
                      _inr >= 3.5 ? Colors.redAccent : Colors.white),
                  _chip('K+', '${_k.toStringAsFixed(1)} mEq/L',
                      _k >= 5.2 || _k < 3.5 ? Colors.redAccent : Colors.greenAccent),
                  _chip('QTc', '${_qtc.toStringAsFixed(0)} ms',
                      _qtc >= 500 ? Colors.redAccent : Colors.orangeAccent),
                ],
              ),
              const SizedBox(height: 8),
              _paramSlider('العمر (سنة)', _age, 5, 95,
                  (v) => setState(() => _age = v)),
              _paramSlider('الوزن (كجم)', _weight, 10, 140,
                  (v) => setState(() => _weight = v)),
              _paramSlider('Creatinine (mg/dL)', _cr, 0.4, 5.0,
                  (v) => setState(() => _cr = v)),
              _paramSlider('Potassium (mEq/L)', _k, 2.5, 6.8,
                  (v) => setState(() => _k = v)),
              _paramSlider('QTc Interval (ms)', _qtc, 380, 560,
                  (v) => setState(() => _qtc = v)),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('حامل (تفعيل فحص FDA PLLR)',
                    style: TextStyle(color: Colors.white, fontSize: 12)),
                value: _pregnant,
                activeColor: _gold,
                onChanged: (v) => setState(() => _pregnant = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Prescription Pad (Add / Remove Drugs)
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
              const Text('📝 لوحة الوصفة الطبية (Prescription Pad):',
                  style: TextStyle(
                      color: _navyDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedQuickDrug,
                      isExpanded: true,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      items: _quickDrugCatalog
                          .map((d) => DropdownMenuItem(
                              value: d,
                              child: Text(d,
                                  style: const TextStyle(fontSize: 12),
                                  overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedQuickDrug = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: _navyDark,
                        foregroundColor: _goldLight),
                    onPressed: () {
                      if (!_rxDrugs.contains(_selectedQuickDrug)) {
                        setState(() => _rxDrugs.add(_selectedQuickDrug));
                      }
                    },
                    child: const Text('+ إضافة'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _rxDrugs
                    .map((d) => Chip(
                          label: Text(d,
                              style: const TextStyle(
                                  fontSize: 11.5, fontWeight: FontWeight.w700)),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted: () => setState(() => _rxDrugs.remove(d)),
                        ))
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 4-Layer Interaction Engine Results
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '🔍 نتائج محرك التحليل ذي الـ 4 طبقات (${alerts.length} تنبيه):',
                  style: const TextStyle(
                      color: _navyDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 14)),
              const SizedBox(height: 8),
              ...alerts.map((a) {
                final isCrit = a['severity']!.contains('حرج') ||
                    a['severity']!.contains('ممنوع');
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isCrit
                        ? const Color(0xFFFEF2F2)
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: isCrit ? Colors.redAccent : _gold),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('[${a['layer']}] • ${a['severity']} — ${a['title']}',
                          style: TextStyle(
                              color: isCrit
                                  ? const Color(0xFFB91C1C)
                                  : _navyDark,
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5)),
                      const SizedBox(height: 4),
                      Text(a['detail'] ?? '',
                          style: const TextStyle(
                              color: _navyDark, fontSize: 12, height: 1.45)),
                    ],
                  ),
                );
              }),
              if (_teachingNote.isNotEmpty) ...[
                const Divider(),
                Text('🎓 خلاصة السيناريو التعليمية: $_teachingNote',
                    style: const TextStyle(
                        color: _navyBright,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        height: 1.5)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _chip(String l, String v, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.withOpacity(0.45)),
        ),
        child: Text('$l: $v',
            style: TextStyle(
                color: c, fontWeight: FontWeight.w800, fontSize: 11)),
      );

  Widget _paramSlider(String label, double val, double min, double max,
      ValueChanged<double> onChanged) {
    return Row(
      children: [
        SizedBox(
          width: 120,
          child: Text('$label: ${val.toStringAsFixed(val < 10 ? 1 : 0)}',
              style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ),
        Expanded(
          child: Slider(
            value: val.clamp(min, max),
            min: min,
            max: max,
            activeColor: _gold,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  // ==================== TAB 3: 20 CLINICAL CASES ====================
  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: kDrugInteractionsCases.length,
      itemBuilder: (ctx, i) {
        final c = kDrugInteractionsCases[i];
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
              Text('المريض: ${c['patient']}',
                  style: const TextStyle(
                      color: _navyBright,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5)),
              Text('المشكلة الدوائية: ${c['problem']}',
                  style: const TextStyle(
                      color: Color(0xFFB91C1C),
                      fontWeight: FontWeight.w700,
                      fontSize: 12)),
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
                  child: Text(
                    'التفسير: ${c['explanation']}\nالمراقبة: ${c['monitoring']} | المرجع: ${c['reference']}',
                    style: const TextStyle(
                        color: _navyDark, fontSize: 12, height: 1.5),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ==================== TAB 4: 40 FLASHCARDS ====================
  Widget _buildFlashcardsTab() {
    final card = kDrugInteractionsFlashcards[_flashcardIndex];
    final marked = _reviewFlashcards.contains(_flashcardIndex);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'بطاقة ${_flashcardIndex + 1} من ${kDrugInteractionsFlashcards.length} (للمراجعة: ${_reviewFlashcards.length})',
              style: const TextStyle(
                  color: _navyDark, fontWeight: FontWeight.w900, fontSize: 14),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () =>
                  setState(() => _showFlashcardBack = !_showFlashcardBack),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 240),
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
                      _showFlashcardBack
                          ? 'التداخلات والمراقبة (Clinical Pearl)'
                          : '${card['category']}',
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
                        fontSize: 17.5,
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
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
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
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    if (marked) {
                      _reviewFlashcards.remove(_flashcardIndex);
                    } else {
                      _reviewFlashcards.add(_flashcardIndex);
                    }
                  }),
                  icon: Icon(marked ? Icons.bookmark : Icons.bookmark_border,
                      color: _gold),
                  label: Text(marked ? 'محددة للمراجعة' : 'تحديد للمراجعة'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _gold, foregroundColor: _navyDark),
                  onPressed:
                      _flashcardIndex < kDrugInteractionsFlashcards.length - 1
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

  // ==================== TAB 5: FINAL EXAM (50 QUESTIONS) ====================
  Widget _buildExamTab() {
    return InteractiveExamWidget(
      course: widget.course,
      exam: kDrugInteractionsFinalExam,
      certificateNote:
          'أتمّ بنجاح دورة إتقان التداخلات الدوائية وتحليل الوصفات الطبية (Clinical Drug Interactions & Prescription Analysis Mastery) بدرجة النجاح المطلوبة (70% فأكثر).',
    );
  }
}
