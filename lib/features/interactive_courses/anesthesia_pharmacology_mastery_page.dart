import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/app_core.dart';
import 'interactive_exam_widget.dart';
import 'anesthesia_100_scenarios_data.dart';

class AnesthesiaPharmacologyMasteryPage extends StatefulWidget {
  final Map<String, dynamic> course;

  const AnesthesiaPharmacologyMasteryPage({super.key, required this.course});

  @override
  State<AnesthesiaPharmacologyMasteryPage> createState() =>
      _AnesthesiaPharmacologyMasteryPageState();
}

class _AnesthesiaPharmacologyMasteryPageState
    extends State<AnesthesiaPharmacologyMasteryPage>
    with TickerProviderStateMixin {
  static const _navyDark = Color(0xFF07162B);
  static const _navy = Color(0xFF0F2A43);
  static const _blue = Color(0xFF173B5E);
  static const _gold = Color(0xFF06B6D4);
  static const _goldLight = Color(0xFF22D3EE);

  late final TabController _tabs;
  late final AnimationController _ecgAnim;

  // Progress state
  final Set<int> _completedModules = {};
  int _selectedScenario = 0;
  int _patientAge = 48;
  int _patientWeight = 75;
  int _hr = 82;
  int _sbp = 118;
  int _dbp = 74;
  int _spo2 = 99;
  int _rr = 14;
  int _etco2 = 36;
  double _temp = 36.7;
  String _simFeedback =
      'اختر سيناريو غرفة العمليات ثم طبّق الدواء المناسب لمراقبة الاستجابة الفسيولوجية التعليمية والتقييم الفوري.';
  Color _simFeedbackColor = _gold;
  String _selectedDrugClass = 'الكل';

  // Cases state
  final Map<int, int> _caseStage = {}; // 0=patient, 1=labs, 2=question
  final Map<int, int> _caseAnswers = {};

  // Flashcards state
  int _fcIndex = 0;
  bool _fcFlipped = false;
  String _fcTag = 'الكل';
  final Set<int> _knownCards = {};
  final Set<int> _reviewCards = {};

  // Exam state
  final Map<int, int> _examAnswers = {};
  bool _examSubmitted = false;

  List<Map<String, dynamic>> get _modules =>
      List<Map<String, dynamic>>.from((widget.course['modules_json'] as List?) ?? const []);

  List<Map<String, dynamic>> get _cases =>
      List<Map<String, dynamic>>.from((widget.course['cases_json'] as List?) ?? const []);

  List<Map<String, dynamic>> get _flashcards =>
      List<Map<String, dynamic>>.from((widget.course['flashcards_json'] as List?) ?? const []);

  List<Map<String, dynamic>> get _exam =>
      List<Map<String, dynamic>>.from((widget.course['exam_json'] as List?) ?? const []);

  static const _scenarios = [
    (
      title: '1. هبوط ضغط مع تسرع قلب بعد التحريض',
      desc: 'مريض 58 سنة بعد جرعة Propofol: ضغط 78/46 ونبض 118.',
      hr: 118,
      sbp: 78,
      dbp: 46,
      spo2: 98,
      rr: 14,
      etco2: 33,
      temp: 36.6,
      bestDrugs: ['Phenylephrine'],
      avoidDrugs: ['Propofol', 'Bupivacaine'],
    ),
    (
      title: '2. بطء قلب عرضي أثناء الجراحة',
      desc: 'مريض 44 سنة أثناء شد البريتون: نبض 42 وضغط 84/52.',
      hr: 42,
      sbp: 84,
      dbp: 52,
      spo2: 98,
      rr: 14,
      etco2: 35,
      temp: 36.5,
      bestDrugs: ['Atropine', 'Ephedrine'],
      avoidDrugs: ['Phenylephrine', 'Propofol'],
    ),
    (
      title: '3. تثبيط تنفسي بالأفيونات (PACU)',
      desc: 'مريض 60 سنة بعد Morphine: RR 5، SpO2 84%، EtCO2 58.',
      hr: 68,
      sbp: 112,
      dbp: 70,
      spo2: 84,
      rr: 5,
      etco2: 58,
      temp: 36.7,
      bestDrugs: ['Naloxone'],
      avoidDrugs: ['Fentanyl', 'Propofol'],
    ),
    (
      title: '4. صدمة تأقية (Anaphylaxis) أثناء التخدير',
      desc: 'هبوط حاد 58/34، تسرع قلب 138، تشنج قصبي، SpO2 87%.',
      hr: 138,
      sbp: 58,
      dbp: 34,
      spo2: 87,
      rr: 20,
      etco2: 26,
      temp: 36.8,
      bestDrugs: ['Epinephrine'],
      avoidDrugs: ['Propofol', 'Rocuronium'],
    ),
    (
      title: '5. فرط الحرارة الخبيث (Malignant Hyperthermia)',
      desc: 'بعد Sevoflurane وSuccinylcholine: EtCO2 74، HR 144، Temp 39.2°C.',
      hr: 144,
      sbp: 136,
      dbp: 86,
      spo2: 93,
      rr: 22,
      etco2: 74,
      temp: 39.2,
      bestDrugs: ['Dantrolene'],
      avoidDrugs: ['Sevoflurane', 'Succinylcholine'],
    ),
    (
      title: '6. تسمم المخدر الموضعي (LAST)',
      desc: 'بعد Bupivacaine: اختلاجات، هبوط ضغط 64/38، QRS واسع.',
      hr: 132,
      sbp: 64,
      dbp: 38,
      spo2: 90,
      rr: 10,
      etco2: 30,
      temp: 36.7,
      bestDrugs: ['Lipid Emulsion 20%'],
      avoidDrugs: ['Bupivacaine', 'Propofol'],
    ),
    (
      title: '7. حصار عصبي عضلي متبقٍ (TOF 0.50)',
      desc: 'بعد Rocuronium: تنفس سطحي RR 24، SpO2 90%، EtCO2 52.',
      hr: 108,
      sbp: 138,
      dbp: 84,
      spo2: 90,
      rr: 24,
      etco2: 52,
      temp: 36.6,
      bestDrugs: ['Sugammadex'],
      avoidDrugs: ['Rocuronium', 'Fentanyl'],
    ),
    (
      title: '8. سمية أفيونية مع صلابة جدار الصدر',
      desc: 'بعد جرعة سريعة من Fentanyl: صعوبة تهوية، SpO2 85%، RR 4.',
      hr: 62,
      sbp: 104,
      dbp: 66,
      spo2: 85,
      rr: 4,
      etco2: 60,
      temp: 36.6,
      bestDrugs: ['Naloxone', 'Rocuronium'],
      avoidDrugs: ['Fentanyl'],
    ),
    (
      title: '9. تشنج قصبي حاد أثناء التخدير',
      desc: 'مريض ربو: أزيز شديد، SpO2 88%، EtCO2 54 بموجة Shark-fin.',
      hr: 124,
      sbp: 128,
      dbp: 80,
      spo2: 88,
      rr: 18,
      etco2: 54,
      temp: 36.7,
      bestDrugs: ['Ketamine', 'Sevoflurane', 'Epinephrine'],
      avoidDrugs: ['Bupivacaine'],
    ),
    (
      title: '10. عدم استقرار هيموديناميكي في الصدمة الإنتانية',
      desc: 'ضغط 74/44، نبض 126، بحاجة لتحريض آمن ودعم وعائي.',
      hr: 126,
      sbp: 74,
      dbp: 44,
      spo2: 95,
      rr: 18,
      etco2: 31,
      temp: 38.4,
      bestDrugs: ['Etomidate', 'Norepinephrine', 'Ketamine'],
      avoidDrugs: ['Propofol'],
    ),
  ];

  static const _drugs = [
    (name: 'Propofol', cls: 'وريدي', mech: 'معزز GABA-A', dHr: -6, dSbp: -24, dSpo2: -2, dEt: 2, dTemp: 0.0),
    (name: 'Etomidate', cls: 'وريدي', mech: 'معزز GABA-A (مستقر دورياً)', dHr: 0, dSbp: -2, dSpo2: 0, dEt: 0, dTemp: 0.0),
    (name: 'Ketamine', cls: 'وريدي', mech: 'مضاد NMDA + موسع قصبات', dHr: 12, dSbp: 16, dSpo2: 4, dEt: -4, dTemp: 0.0),
    (name: 'Sevoflurane', cls: 'استنشاقي', mech: 'مخدر متطاير موسع قصبات', dHr: -2, dSbp: -8, dSpo2: 5, dEt: -6, dTemp: 0.0),
    (name: 'Rocuronium', cls: 'مرخي عضلات', mech: 'مرخي غير مستقطب (RSI)', dHr: 2, dSbp: 0, dSpo2: 4, dEt: -4, dTemp: 0.0),
    (name: 'Succinylcholine', cls: 'مرخي عضلات', mech: 'مرخي مستقطب (ممنوع في MH/حروق)', dHr: -4, dSbp: 0, dSpo2: 0, dEt: 6, dTemp: 0.4),
    (name: 'Sugammadex', cls: 'مرخي عضلات', mech: 'مغلف مباشر لـ Rocuronium', dHr: -10, dSbp: -8, dSpo2: 8, dEt: -14, dTemp: 0.0),
    (name: 'Fentanyl', cls: 'أفيونات', mech: 'ناهض Mu مسكن قوي', dHr: -10, dSbp: -6, dSpo2: -4, dEt: 6, dTemp: 0.0),
    (name: 'Naloxone', cls: 'أفيونات', mech: 'مضاد تنافسي لمستقبلات الأفيونات', dHr: 10, dSbp: 10, dSpo2: 12, dEt: -18, dTemp: 0.0),
    (name: 'Bupivacaine', cls: 'موضعي', mech: 'حاصر قنوات الصوديوم (أعلى سمية قلبية)', dHr: -8, dSbp: -14, dSpo2: -2, dEt: 2, dTemp: 0.0),
    (name: 'Phenylephrine', cls: 'رافع ضغط', mech: 'ناهض Alpha-1 نقي', dHr: -18, dSbp: 28, dSpo2: 1, dEt: 2, dTemp: 0.0),
    (name: 'Ephedrine', cls: 'رافع ضغط', mech: 'ناهض Alpha + Beta', dHr: 18, dSbp: 22, dSpo2: 1, dEt: 1, dTemp: 0.0),
    (name: 'Norepinephrine', cls: 'رافع ضغط', mech: 'رافع ضغط أول في الصدمة الإنتانية', dHr: -6, dSbp: 30, dSpo2: 2, dEt: 3, dTemp: 0.0),
    (name: 'Epinephrine', cls: 'طوارئ', mech: 'منقذ الحياة في التأق وتوقف القلب', dHr: 10, dSbp: 36, dSpo2: 9, dEt: 6, dTemp: 0.0),
    (name: 'Atropine', cls: 'طوارئ', mech: 'مضاد كولين لبطء القلب العرضي', dHr: 32, dSbp: 16, dSpo2: 1, dEt: 1, dTemp: 0.0),
    (name: 'Dantrolene', cls: 'طوارئ', mech: 'حاصر RyR1 لعلاج فرط الحرارة الخبيث', dHr: -30, dSbp: -10, dSpo2: 5, dEt: -28, dTemp: -1.6),
    (name: 'Lipid Emulsion 20%', cls: 'طوارئ', mech: 'مصيدة دهنية لعلاج LAST (ASRA)', dHr: -24, dSbp: 32, dSpo2: 7, dEt: 5, dTemp: 0.0),
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
    _ecgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _applyScenario(0);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _ecgAnim.dispose();
    super.dispose();
  }

  String _selectedScenarioCat = 'الكل';
  final Set<int> _solvedScenarioIds = {};

  List<Map<String, dynamic>> get _filteredScenarios =>
      _selectedScenarioCat == 'الكل'
          ? kAnesthesia100Scenarios
          : kAnesthesia100Scenarios
              .where((s) => s['category'] == _selectedScenarioCat)
              .toList();

  String _wrongDrugClinicalEffect(String drugName) {
    switch (drugName) {
      case 'Propofol':
        return 'إعطاء Propofol هنا يسبب توسعاً وعائياً شريانياً ووريدياً حاداً وتثبيطاً مباشراً لانقباض عضلة القلب والتنفس، مما يعمّق هبوط الضغط ونقص تروية الدماغ والتاجيات!';
      case 'Etomidate':
        return 'إعطاء Etomidate لا يعالج الخلل الفسيولوجي الحاد القائم هنا (ولا يرفع الضغط أو يعكس التسمم/التشنج) كما قد يثبط قشرة الكظر دون حل المشكلة الأساسية.';
      case 'Ketamine':
        return 'إعطاء Ketamine يطلق الكاتيكولامينات ويرفع معدل النبض واستهلاك الأكسجين القلبي والضغط داخل القحف، مما قد يفاقم نقص التروية القلبية أو الضغط الدماغي هنا!';
      case 'Sevoflurane':
        return 'إعطاء Sevoflurane يوسّع الأوعية الدموية ويخفض الضغط، كما أنه محفّز قاتل لفرط الحرارة الخبيث (MH) ويرخي عضلة الرحم بجرعات عالية!';
      case 'Rocuronium':
        return 'إعطاء Rocuronium يُشلّ عضلات التنفس دون معالجة السبب الفسيولوجي، مما يعرض المريض لتوقف التنفس ونقص الأكسجة الحاد!';
      case 'Succinylcholine':
        return 'إعطاء Succinylcholine قد يسبب ارتفاعاً قاتلاً في البوتاسيوم (في الحروق/الشلل/الفشل الكلوي) أو يحفّز فرط الحرارة الخبيث (MH) وبطء القلب الشديد!';
      case 'Sugammadex':
        return 'Sugammadex يغلّف فقط المرخيات الستيرويدية (Rocuronium/Vecuronium) ولا يملك أي تأثير على الأفيونات أو الضغط أو التشنج أو السمية!';
      case 'Fentanyl':
        return 'إعطاء Fentanyl هنا يعمّق التثبيط التنفسي ويرفع EtCO2 ويبطئ النبض أو يخفض الضغط دون معالجة السبب الرئيسي للحالة!';
      case 'Naloxone':
        return 'Naloxone يعكس مستقبلات الأفيونات فقط؛ إعطاؤه لغير التسمم الأفيوني لا يحل المشكلة وقد يسبب ألماً ساحقاً وقفزة ضغط وتسرع قلب ووذمة رئوية!';
      case 'Bupivacaine':
        return 'إعطاء Bupivacaine هنا يغلق قنوات الصوديوم القلبية بقوة («Fast-in, Slow-out») مما يفاقم هبوط الضغط واضطرابات النظم البطينية القاتلة!';
      case 'Phenylephrine':
        return 'Phenylephrine ناهض Alpha-1 نقي يسبب تبطؤ قلب انعكاسياً شديداً (Reflex Bradycardia) عبر العصب المبهم ويخفض النتاج القلبي في حالات بطء القلب أو الصدمة القلبية!';
      case 'Ephedrine':
        return 'إعطاء Ephedrine يرفع معدل النبض واستهلاك الأكسجين القلبي (Beta-1) وقد يفاقم تسرع القلب أو نقص التروية التاجية أو الحماض الجنيني!';
      case 'Norepinephrine':
        return 'Norepinephrine يسبب تضيقاً وعائياً شديداً وارتفاعاً حاداً في العبء البعدي (Afterload) دون معالجة السبب الحقيقي للحالة الحالية!';
      case 'Epinephrine':
        return 'إعطاء Epinephrine دون استطباب طارئ يطلق عاصفة أدرينرجية (تسرع قلب عنيف، ارتفاع ضغط حاد، واضطرابات نظم بطينية)!';
      case 'Atropine':
        return 'إعطاء Atropine يرفع النبض بشدة ويزيد استهلاك الأكسجين القلبي ويجفف الإفرازات دون معالجة الخلل الأساسي في هذا السيناريو!';
      case 'Dantrolene':
        return 'Dantrolene يعمل حصراً على قنوات الكالسيوم العضلية RyR1 لفرط الحرارة الخبيث (MH) ويسبب ضعفاً عضلياً دون أن يعالج هذه الحالة!';
      case 'Lipid Emulsion 20%':
        return 'Lipid Emulsion 20% ترياق نوعي للسمية الجهازية للمخدرات الموضعية (LAST) ولا يعالج هذا الاضطراب الفسيولوجي!';
      default:
        return 'هذا الدواء غير مناسب للخلل الفسيولوجي الحالي وقد يفاقم تدهور العلامات الحيوية للمريض!';
    }
  }

  void _applyScenario(int idx) {
    final list = _filteredScenarios;
    final safeIdx = idx.clamp(0, list.length - 1);
    final s = list[safeIdx];
    setState(() {
      _selectedScenario = safeIdx;
      _hr = s['hr'] as int;
      _sbp = s['sbp'] as int;
      _dbp = s['dbp'] as int;
      _spo2 = s['spo2'] as int;
      _rr = s['rr'] as int;
      _etco2 = s['etco2'] as int;
      _temp = (s['temp'] as num).toDouble();
      _simFeedback = '📋 الحالة #${s['id']} (${s['category']}): ${s['desc']} — راقب شاشة المونيتور واختر الدواء الأنسب من عربة التخدير.';
      _simFeedbackColor = _gold;
    });
  }

  void _administerDrug(dynamic d) {
    final list = _filteredScenarios;
    final s = list[_selectedScenario.clamp(0, list.length - 1)];
    final bestDrugs = (s['bestDrugs'] as List).cast<String>();
    final avoidDrugs = (s['avoidDrugs'] as List).cast<String>();
    final isBest = bestDrugs.contains(d.name);
    final isAvoid = avoidDrugs.contains(d.name);

    setState(() {
      _hr = (_hr + (d.dHr as int)).clamp(30, 180);
      _sbp = (_sbp + (d.dSbp as int)).clamp(45, 200);
      _dbp = (_dbp + ((d.dSbp as int) ~/ 2)).clamp(25, 120);
      _spo2 = (_spo2 + (d.dSpo2 as int)).clamp(70, 100);
      _etco2 = (_etco2 + (d.dEt as int)).clamp(20, 90);
      _temp = (_temp + (d.dTemp as double)).clamp(35.0, 41.5);

      if (isBest) {
        _solvedScenarioIds.add(s['id'] as int);
        _simFeedback =
            '✅ قرار تخديري مثالي (${d.name} — ${d.mech})!\n'
            '🧬 التفسير العلمي المعتمد 100%:\n${s['correctReason']}';
        _simFeedbackColor = const Color(0xFF10B981);
      } else if (isAvoid) {
        _simFeedback =
            '⛔ تحذير خطير — ماذا حدث للمريض عند إعطاء ${d.name}؟\n'
            '${_wrongDrugClinicalEffect(d.name as String)}\n'
            '🔄 راقب تدهور شاشة المونيتور وأعد التفكير لاختيار الدواء الصحيح (يمكنك إعادة ضبط العلامات والمحاولة مجدداً).';
        _simFeedbackColor = const Color(0xFFEF4444);
      } else {
        _simFeedback =
            '⚠️ دواء غير مناسب للحالة (${d.name}) — التأثير السريري على المريض:\n'
            '${_wrongDrugClinicalEffect(d.name as String)}\n'
            '🔄 لم تتحسن المشكلة الأساسية؛ راجع العلامات الحيوية والسيناريو وحاول اختيار الدواء الأنسب!';
        _simFeedbackColor = const Color(0xFFF59E0B);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          title: const Text(
            'إتقان أدوية التخدير التفاعلية',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            indicatorColor: _gold,
            indicatorWeight: 3,
            labelColor: _goldLight,
            unselectedLabelColor: Colors.white,
            labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
            tabs: const [
              Tab(text: 'الوحدات (8)'),
              Tab(text: 'المحاكي الدوائي'),
              Tab(text: 'الحالات (10)'),
              Tab(text: 'البطاقات (20)'),
              Tab(text: 'الاختبار والشهادة'),
            ],
          ),
        ),
        body: TabBarView(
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
                  'شهادة إتمام تعليمية — LAMHAH ACADEMY • Anesthesia Pharmacology Mastery',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModulesTab() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: _modules.length + 1,
      itemBuilder: (_, idx) {
        if (idx == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_navyDark, _navy, _blue]),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _gold.withValues(alpha: 0.7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'تنبيه علمي وسلامة المريض',
                  style: TextStyle(
                    color: _goldLight,
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'جميع المعلومات والجرعات في هذه الدورة لأغراض التعليم الطبي الأكاديمي (Miller\'s, Barash, Stoelting, ASRA, ASA, AHA)، ويجب الرجوع إلى البروتوكولات المحلية والمراجع الدوائية المعتمدة قبل الاستخدام السريري.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        }
        final i = idx - 1;
        final m = _modules[i];
        final done = _completedModules.contains(i);
        final content = List<String>.from((m['content'] as List?) ?? const []);
        final pearls = List<String>.from((m['pearls'] as List?) ?? const []);
        final redFlags = List<String>.from((m['red_flags'] as List?) ?? const []);
        final refs = (m['references'] ?? '').toString();

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: done ? const Color(0xFF10B981) : _gold.withValues(alpha: 0.45),
            ),
          ),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: CircleAvatar(
              backgroundColor: done ? const Color(0xFF10B981) : _navyDark,
              child: Text(
                '${i + 1}',
                style: TextStyle(
                  color: done ? Colors.white : _goldLight,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            title: Text(
              (m['title'] ?? '').toString(),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: _navyDark,
                fontSize: 14,
              ),
            ),
            subtitle: Text(
              (m['summary'] ?? '').toString(),
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final p in content) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '• $p',
                          style: const TextStyle(fontSize: 13, height: 1.6),
                        ),
                      ),
                    ],
                    if (pearls.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _gold.withValues(alpha: 0.5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'نقاط سريرية ذهبية (Clinical Pearls)',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: _navyDark,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            for (final x in pearls)
                              Text('★ $x', style: const TextStyle(fontSize: 12.2, height: 1.5)),
                          ],
                        ),
                      ),
                    ],
                    if (redFlags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFEF4444)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'تحذيرات حرجة (Red Flags)',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF991B1B),
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            for (final x in redFlags)
                              Text('⚠ $x', style: const TextStyle(fontSize: 12.2, height: 1.5)),
                          ],
                        ),
                      ),
                    ],
                    if (refs.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'المراجع: $refs',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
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
                      ),
                      icon: Icon(done ? Icons.check_circle : Icons.check_circle_outline),
                      label: Text(done ? 'تم إكمال الوحدة ✓' : 'تحديد الوحدة كمكتملة'),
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

  Widget _buildSimulatorTab() {
    final classes = ['الكل', 'وريدي', 'استنشاقي', 'مرخي عضلات', 'أفيونات', 'موضعي', 'رافع ضغط', 'طوارئ'];
    final visibleDrugs = _selectedDrugClass == 'الكل'
        ? _drugs
        : _drugs.where((d) => d.cls == _selectedDrugClass).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        // Live OR Patient Monitor
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF050B14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.monitor_heart_rounded, color: _goldLight, size: 18),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'OR MONITOR • محاكي غرفة العمليات التعليمي',
                      style: TextStyle(
                        color: _goldLight,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    'العمر $_patientAge • الوزن $_patientWeight كغ',
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 44,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _ecgAnim,
                  builder: (_, __) => CustomPaint(
                    painter: _EcgWavePainter(
                      phase: _ecgAnim.value,
                      hr: _hr,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceEvenly,
                children: [
                  _vitalBox('HR', '$_hr', 'bpm', const Color(0xFF22C55E)),
                  _vitalBox('BP', '$_sbp/$_dbp', 'mmHg', const Color(0xFFF59E0B)),
                  _vitalBox('SpO2', '$_spo2%', '', const Color(0xFF38BDF8)),
                  _vitalBox('EtCO2', '$_etco2', 'mmHg', const Color(0xFFEAB308)),
                  _vitalBox('RR', '$_rr', '/m', Colors.white),
                  _vitalBox('Temp', '${_temp.toStringAsFixed(1)}°', 'C', const Color(0xFFF472B6)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Feedback Banner
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _simFeedbackColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _simFeedbackColor),
          ),
          child: Text(
            _simFeedback,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: _navyDark,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Scenario Picker (100 Real OR Cases + Specialty Filters + Prev/Next Navigator)
        Builder(
          builder: (context) {
            const scCats = [
              'الكل',
              'تحريض وريدي',
              'ضغط ونبض',
              'مجرى هواء ورئة',
              'مرخيات وعكسها',
              'طوارئ قاتلة',
              'تخدير توليد',
              'تخدير قلب وأعصاب',
              'تخدير أطفال ومسنين',
              'تخدير موضعي وألم',
              'إفاقة ومضاعفات',
            ];
            final list = _filteredScenarios;
            final safeIdx = _selectedScenario.clamp(0, list.length - 1);
            final current = list[safeIdx];
            final isSolved = _solvedScenarioIds.contains(current['id'] as int);
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _gold.withValues(alpha: 0.7), width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: _navyDark.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '🏥 سيناريوهات غرفة العمليات الحقيقية (100 حالة)',
                          style: TextStyle(fontWeight: FontWeight.w900, color: _navyDark, fontSize: 13.5),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _navyDark,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _gold),
                        ),
                        child: Text(
                          '🏆 ${_solvedScenarioIds.length} / ${kAnesthesia100Scenarios.length}',
                          style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: scCats.map((cat) {
                        final active = _selectedScenarioCat == cat;
                        return Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: ChoiceChip(
                            label: Text(
                              cat,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: active ? _goldLight : _navyDark,
                              ),
                            ),
                            selected: active,
                            selectedColor: _navyDark,
                            backgroundColor: const Color(0xFFF1F5F9),
                            onSelected: (_) {
                              setState(() {
                                _selectedScenarioCat = cat;
                                _selectedScenario = 0;
                              });
                              _applyScenario(0);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSolved ? const Color(0xFF10B981) : const Color(0xFFCBD5E1),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '#${current['id']} • ${current['title']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  color: _navyDark,
                                ),
                              ),
                            ),
                            if (isSolved)
                              const Icon(Icons.verified_rounded, color: Color(0xFF10B981), size: 18),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          current['desc'] as String,
                          style: const TextStyle(fontSize: 12, color: Colors.black87, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: safeIdx > 0 ? () => _applyScenario(safeIdx - 1) : null,
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 13),
                        label: const Text('السابقة'),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () => _applyScenario(safeIdx),
                          icon: const Icon(Icons.refresh_rounded, size: 16, color: _navyDark),
                          label: Text(
                            'الحالة ${safeIdx + 1} / ${list.length} (إعادة ضبط)',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5, color: _navyDark),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: _navyDark),
                        onPressed: safeIdx < list.length - 1 ? () => _applyScenario(safeIdx + 1) : null,
                        icon: const Icon(Icons.arrow_forward_ios_rounded, size: 13),
                        label: const Text('التالية'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        // Drug class filter
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: classes.map((c) {
              final sel = _selectedDrugClass == c;
              return Padding(
                padding: const EdgeInsets.only(left: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: () => setState(() => _selectedDrugClass = c),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: sel ? _gold : Colors.white,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: _navyDark.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      c,
                      style: TextStyle(
                        color: _navyDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: visibleDrugs.map((d) {
            return ElevatedButton(
              onPressed: () => _administerDrug(d),
              style: ElevatedButton.styleFrom(
                backgroundColor: _navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: _gold.withValues(alpha: 0.6)),
                ),
              ),
              child: Text(
                '${d.name} (${d.cls})',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        // Patient sliders
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تعديل خصائص المريض: العمر ($_patientAge سنة) • الوزن ($_patientWeight كغ)',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                ),
                Slider(
                  value: _patientAge.toDouble(),
                  min: 5,
                  max: 90,
                  activeColor: _navyDark,
                  onChanged: (v) => setState(() => _patientAge = v.round()),
                ),
                Slider(
                  value: _patientWeight.toDouble(),
                  min: 18,
                  max: 140,
                  activeColor: _gold,
                  onChanged: (v) => setState(() => _patientWeight = v.round()),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _vitalBox(String label, String val, String unit, Color color) {
    return Container(
      width: 96,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800)),
          Text(val, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w900)),
          if (unit.isNotEmpty)
            Text(unit, style: const TextStyle(color: Colors.white54, fontSize: 9.5)),
        ],
      ),
    );
  }

  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: _cases.length,
      itemBuilder: (_, idx) {
        final c = _cases[idx];
        final stage = _caseStage[idx] ?? 0;
        final chosen = _caseAnswers[idx];
        final correct = (c['correct_index'] as num?)?.toInt() ?? 0;
        final options = List<String>.from((c['options'] as List?) ?? const []);

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: _gold.withValues(alpha: 0.55)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  (c['title'] ?? '').toString(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                    color: _navyDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text('المريض: ${c['patient'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                const SizedBox(height: 4),
                Text(
                  'العلامات الحيوية: ${c['vitals'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF991B1B),
                  ),
                ),
                if (stage >= 1) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _navyDark.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'الفحوصات: ${c['labs'] ?? ''}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
                if (stage < 2) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => setState(() => _caseStage[idx] = stage + 1),
                    child: Text(stage == 0 ? 'عرض الفحوصات السريرية' : 'الانتقال لاتخاذ القرار الدوائي'),
                  ),
                ] else ...[
                  const SizedBox(height: 10),
                  Text(
                    (c['question'] ?? '').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  for (var oi = 0; oi < options.length; oi++) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: InkWell(
                        onTap: () => setState(() => _caseAnswers[idx] = oi),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: chosen == null
                                ? Colors.white
                                : oi == correct
                                    ? const Color(0xFFD1FAE5)
                                    : chosen == oi
                                        ? const Color(0xFFFEE2E2)
                                        : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: chosen == oi ? _navyDark : Colors.black12,
                            ),
                          ),
                          child: Text(options[oi], style: const TextStyle(fontSize: 12.5)),
                        ),
                      ),
                    ),
                  ],
                  if (chosen != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        (c['explanation'] ?? '').toString(),
                        style: const TextStyle(fontSize: 12.2, height: 1.5),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFlashcardsTab() {
    if (_flashcards.isEmpty) {
      return const Center(child: Text('لا توجد بطاقات'));
    }
    final tags = <String>{'الكل', ..._flashcards.map((f) => (f['tag'] ?? 'عام').toString())};
    final list = _fcTag == 'الكل'
        ? _flashcards
        : _flashcards.where((f) => (f['tag'] ?? 'عام').toString() == _fcTag).toList();
    final safeIdx = _fcIndex.clamp(0, list.length - 1);
    final card = list[safeIdx];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: tags.map((t) {
                final sel = _fcTag == t;
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: InkWell(
                    onTap: () => setState(() {
                      _fcTag = t;
                      _fcIndex = 0;
                      _fcFlipped = false;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: sel ? _navyDark : Colors.white,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: sel ? _gold : Colors.black12),
                      ),
                      child: Text(
                        t,
                        style: TextStyle(
                          color: sel ? _goldLight : _navyDark,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _fcFlipped = !_fcFlipped),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _fcFlipped
                        ? const [Color(0xFF0F2A43), Color(0xFF173B5E)]
                        : const [Color(0xFF07162B), Color(0xFF0F2A43)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _gold, width: 1.6),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _fcFlipped ? 'الإجابة العلمية' : 'اضغط لقلب البطاقة (${safeIdx + 1}/${list.length})',
                      style: const TextStyle(
                        color: _goldLight,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      (_fcFlipped ? card['back'] : card['front']).toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    _reviewCards.add(safeIdx);
                    _fcIndex = (safeIdx + 1) % list.length;
                    _fcFlipped = false;
                  }),
                  child: Text('أحتاج مراجعة (${_reviewCards.length})'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => setState(() {
                    _knownCards.add(safeIdx);
                    _fcIndex = (safeIdx + 1) % list.length;
                    _fcFlipped = false;
                  }),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _navyDark,
                    foregroundColor: _goldLight,
                  ),
                  child: Text('أعرف الإجابة (${_knownCards.length})'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExamTab() {
    var correctCount = 0;
    for (var i = 0; i < _exam.length; i++) {
      final ans = _examAnswers[i];
      final corr = (_exam[i]['correct_index'] as num?)?.toInt() ?? 0;
      if (ans != null && ans == corr) correctCount++;
    }
    final pct = _exam.isEmpty ? 0.0 : (correctCount / _exam.length) * 100;
    final passed = _examSubmitted && pct >= 70;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        if (_examSubmitted) ...[
          Container(
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: passed
                    ? const [Color(0xFF064E3B), Color(0xFF047857)]
                    : const [Color(0xFF7F1D1D), Color(0xFF991B1B)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _gold, width: 1.5),
            ),
            child: Column(
              children: [
                Icon(
                  passed ? Icons.workspace_premium_rounded : Icons.refresh_rounded,
                  color: _goldLight,
                  size: 42,
                ),
                const SizedBox(height: 8),
                Text(
                  passed
                      ? 'مبروك! اجتزت اختبار إتقان أدوية التخدير بنسبة ${pct.toStringAsFixed(0)}%'
                      : 'نتيجتك ${pct.toStringAsFixed(0)}% (النجاح من 70%) — يمكنك المحاولة مجدداً',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                if (passed) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'شهادة إتمام — LAMHAH ACADEMY • Anesthesia Pharmacology Mastery',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _goldLight, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
        ],
        for (var i = 0; i < _exam.length; i++) ...[
          Builder(builder: (_) {
            final q = _exam[i];
            final opts = List<String>.from((q['options'] as List?) ?? const []);
            final corr = (q['correct_index'] as num?)?.toInt() ?? 0;
            final sel = _examAnswers[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${i + 1}. ${q['question'] ?? ''}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _navyDark,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var oi = 0; oi < opts.length; oi++)
                      RadioListTile<int>(
                        dense: true,
                        value: oi,
                        groupValue: sel,
                        activeColor: _navyDark,
                        onChanged: _examSubmitted
                            ? null
                            : (v) => setState(() => _examAnswers[i] = v!),
                        title: Text(
                          opts[oi],
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: _examSubmitted && oi == corr
                                ? FontWeight.w900
                                : FontWeight.normal,
                            color: _examSubmitted && oi == corr
                                ? const Color(0xFF047857)
                                : null,
                          ),
                        ),
                      ),
                    if (_examSubmitted)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'التفسير: ${q['explanation'] ?? ''}',
                          style: const TextStyle(fontSize: 11.8, color: Colors.black87),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
        ElevatedButton.icon(
          onPressed: () => setState(() {
            if (_examSubmitted) {
              _examSubmitted = false;
              _examAnswers.clear();
            } else {
              _examSubmitted = true;
            }
          }),
          style: ElevatedButton.styleFrom(
            backgroundColor: _navyDark,
            foregroundColor: _goldLight,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          icon: Icon(_examSubmitted ? Icons.refresh : Icons.check_circle_rounded),
          label: Text(
            _examSubmitted ? 'إعادة الاختبار' : 'اعتماد الإجابات وإصدار النتيجة',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
          ),
        ),
      ],
    );
  }
}

class _EcgWavePainter extends CustomPainter {
  final double phase;
  final int hr;

  _EcgWavePainter({required this.phase, required this.hr});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF22C55E)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    final cycles = (hr / 35).clamp(1.5, 5.0);
    final midY = size.height * 0.55;
    for (double x = 0; x <= size.width; x += 2) {
      final t = ((x / size.width) * cycles + phase) % 1.0;
      double y = midY;
      if (t > 0.15 && t < 0.22) {
        y -= math.sin((t - 0.15) / 0.07 * math.pi) * 6;
      } else if (t >= 0.30 && t < 0.34) {
        y += 5;
      } else if (t >= 0.34 && t < 0.40) {
        y -= 20;
      } else if (t >= 0.40 && t < 0.45) {
        y += 8;
      } else if (t >= 0.55 && t < 0.72) {
        y -= math.sin((t - 0.55) / 0.17 * math.pi) * 9;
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
  bool shouldRepaint(covariant _EcgWavePainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.hr != hr;
}
