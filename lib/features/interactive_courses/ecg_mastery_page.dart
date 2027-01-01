import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/app_core.dart';
import '../subscriptions/feature_subscriptions_page.dart';
import 'structured_lesson_view.dart';
import 'ecg_mastery_modules_data.dart';
import 'interactive_exam_widget.dart';

/// Interactive Course #1: ECG Mastery (إتقان قراءة تخطيط القلب التفاعلي)
/// Goes far beyond static text:
/// 1. Visual P-QRS-T Infographic + 5-Step Reading Algorithm
/// 2. Live Animated ICU ECG Monitor Simulator (6 clinical rhythms via CustomPainter)
/// 3. Interactive Patient Emergency Simulator (5 clinical cases with instant scoring)
/// 4. Interactive Flashcards with Mastery Progress Tracker
class EcgMasteryInteractivePage extends StatefulWidget {
  const EcgMasteryInteractivePage({super.key});

  @override
  State<EcgMasteryInteractivePage> createState() => _EcgMasteryInteractivePageState();
}

class _EcgMasteryInteractivePageState extends State<EcgMasteryInteractivePage>
    with TickerProviderStateMixin {
  late TabController _tabs;
  late AnimationController _monitorAnim;
  bool _loadingAccess = false;
  FeatureAccessState _access = const FeatureAccessState();
  bool _courseIsPaid = false;
  double _coursePriceUsd = 0;
  Map<String, dynamic> _courseRow = {
    'id': '56ca936a-804b-45c1-aaa2-ef62e2b4aad9',
    'title': 'إتقان قراءة تخطيط القلب (ECG Mastery)',
    'pass_percentage': 70,
    'retake_fee_yer': 500,
  };

  // Tab 2: Selected rhythm
  int _selectedRhythmIdx = 0;
  final Map<String, int> _ecgLessonReviewAnswers = {};

  // Tab 3: Interactive Clinical Cases
  int _caseIdx = 0;
  int? _selectedAnswer;
  int _score = 0;
  final Set<int> _answeredCases = {};

  // Tab 4: Flashcards
  int _cardIdx = 0;
  bool _cardFlipped = false;
  final Set<int> _masteredCards = {};

  // Tab 5: Comprehensive 15-Question Final Exam
  int _examIdx = 0;
  int? _examSelected;
  final Map<int, int> _examAnswers = {};
  bool _examFinished = false;

  static const List<_EcgRhythm> _rhythms = [
    _EcgRhythm(
      id: 'nsr',
      nameAr: 'النظم الجيبي الطبيعي',
      nameEn: 'Normal Sinus Rhythm (NSR)',
      bpm: 75,
      accent: Color(0xFF10B981),
      severity: 'طبيعي',
      features: [
        'معدل النبض بين 60 و 100 نبضة/دقيقة وبإيقاع منتظم تماماً.',
        'موجة P واضحة وموجبة قبل كل مركب QRS.',
        'فترة PR ثابتة (0.12 – 0.20 ثانية) ومركب QRS ضيق (< 0.12 ثانية).',
      ],
      action: 'نظم طبيعي — لا يحتاج تدخلاً إسعافياً. استمر بالمراقبة الروتينية حسب حالة المريض.',
    ),
    _EcgRhythm(
      id: 'afib',
      nameAr: 'الرجفان الأذيني',
      nameEn: 'Atrial Fibrillation (AFib)',
      bpm: 132,
      accent: Color(0xFFF59E0B),
      severity: 'عاجل — خطر جلطة',
      features: [
        'عدم انتظام تام في المسافات R-R (Irregularly Irregular).',
        'غياب تام لموجات P واستبدالها بتموجات رجفانية عشوائية (f waves).',
        'مركب QRS عادة ضيق ما لم يوجد إحصار غصن مرافق.',
      ],
      action: 'إذا كان المريض غير مستقر: صدمة كهربائية متزامنة (Synchronized Cardioversion). إذا كان مستقراً: ضبط المعدل (Beta-blocker أو Diltiazem) وتقييم مضادات التخثر (CHA2DS2-VASc).',
    ),
    _EcgRhythm(
      id: 'vtach',
      nameAr: 'التسرع البطيني',
      nameEn: 'Ventricular Tachycardia (VTach)',
      bpm: 178,
      accent: Color(0xFFEF4444),
      severity: 'حرج — مهدد للحياة',
      features: [
        'معدل نبض سريع جداً (> 150 نبضة/دقيقة) بإيقاع منتظم غالباً.',
        'مركبات QRS عريضة جداً (> 0.12 ثانية) ومتشابهة الشكل (Monomorphic).',
        'غياب موجات P واضحة (انفصال أذيني بطيني).',
      ],
      action: 'تحقق من النبض فوراً! بدون نبض: إنعاش قلبي رئوي CPR + صدمة غير متزامنة (Defibrillation) فوراً. مع نبض وغير مستقر: صدمة متزامنة. مع نبض ومستقر: Amiodarone وريدي.',
    ),
    _EcgRhythm(
      id: 'stemi',
      nameAr: 'احتشاء عضلة القلب الحاد',
      nameEn: 'Acute STEMI (ST-Elevation)',
      bpm: 96,
      accent: Color(0xFFDC2626),
      severity: 'طوارئ قصوى — قسطرة فورية',
      features: [
        'ارتفاع واضح في قطعة ST (≥ 1 mm في مشتقين متجاورين) بشكل "شاهد القبر" (Tombstone).',
        'موجات T عالية وحادة وقد تظهر موجات Q مرضية لاحقاً.',
        'تغيرات انعكاسية (Reciprocal ST depression) في المشتقات المقابلة.',
      ],
      action: 'تفعيل بروتوكول القسطرة القلبية الفورية (Door-to-Balloon < 90 دقيقة) + الأسبرين 300mg مضغاً + مضاد صفيحات (P2Y12) + هيبارين + نيتروجليسرين (إن لم يكن هناك هبوط ضغط أو احتشاء بطين أيمن).',
    ),
    _EcgRhythm(
      id: 'chb',
      nameAr: 'الإحصار القلبي التام (الدرجة الثالثة)',
      nameEn: '3rd Degree (Complete) Heart Block',
      bpm: 36,
      accent: Color(0xFF8B5CF6),
      severity: 'حرج — بطء قلب شديد',
      features: [
        'انفصال تام بين الأذينين والبطينين (لا علاقة بين موجات P ومركبات QRS).',
        'موجات P منتظمة بمعدلها الخاص، ومركبات QRS منتظمة بمعدل بطيء جداً (30–45 BPM).',
        'المسافات PR متغيرة باستمرار في كل نبضة.',
      ],
      action: 'تحضير ناظم خطى خارجي عبر الجلد (Transcutaneous Pacing) فوراً خاصة مع الإغماء أو هبوط الضغط، ثم تركيب ناظم خطى دائم (Permanent Pacemaker). Atropine غالباً غير فعال في الإحصار تحت العقدي.',
    ),
    _EcgRhythm(
      id: 'svt',
      nameAr: 'التسرع فوق البطيني',
      nameEn: 'Supraventricular Tachycardia (SVT)',
      bpm: 185,
      accent: Color(0xFF06B6D4),
      severity: 'عاجل',
      features: [
        'معدل نبض سريع جداً (160 – 220 نبضة/دقيقة) وبإيقاع منتظم تماماً.',
        'مركبات QRS ضيقة (< 0.12 ثانية).',
        'موجات P مخفية داخل موجة T السابقة أو غير مرئية.',
      ],
      action: 'إذا كان المريض مستقراً: مناورة فالسالفا المعدّلة (Modified Valsalva)، فإن لم تنجح ← Adenosine 6mg حقن وريدي سريع جداً (ثم 12mg). إذا كان غير مستقر: صدمة كهربائية متزامنة.',
    ),
    _EcgRhythm(
      id: 'brady',
      nameAr: 'بطء القلب الجيبي',
      nameEn: 'Sinus Bradycardia',
      bpm: 44,
      accent: Color(0xFF3B82F6),
      severity: 'مراقبة / عاجل مع الأعراض',
      features: [
        'معدل نبض أقل من 60 نبضة/دقيقة وبإيقاع منتظم تماماً.',
        'موجة P طبيعية وموجبة قبل كل QRS وفترة PR طبيعية ثابتة.',
        'قد يكون طبيعياً لدى الرياضيين أو ناتجاً عن حاصرات بيتا أو احتشاء سفلي.',
      ],
      action: 'بدون أعراض: مراقبة فقط. مع أعراض (دوخة، هبوط ضغط، إغماء): Atropine 1mg وريدي كل 3–5 دقائق (حد أقصى 3mg)، وإن لم يستجب ← ناظم خطى خارجي أو Dopamine/Epinephrine.',
    ),
    _EcgRhythm(
      id: 'tachy',
      nameAr: 'تسرع القلب الجيبي',
      nameEn: 'Sinus Tachycardia',
      bpm: 128,
      accent: Color(0xFFFB923C),
      severity: 'ابحث عن السبب الكامن',
      features: [
        'معدل نبض بين 100 و 150 نبضة/دقيقة بإيقاع منتظم.',
        'موجة P طبيعية قبل كل QRS، ومركب QRS ضيق (< 0.12s).',
        'رد فعل فسيولوجي للحمى، الجفاف، النزيف، فقر الدم، الألم، القلق، أو فرط الدرقية.',
      ],
      action: 'لا تعالج الرقم بل عالج السبب الكامن! (سوائل للجفاف، خافض حرارة للحمى، أكسجين لنقص الأكسجة، تعويض دم للنزيف).',
    ),
    _EcgRhythm(
      id: 'aflutter',
      nameAr: 'الرفرفة الأذينية (أسنان المنشار)',
      nameEn: 'Atrial Flutter (Sawtooth)',
      bpm: 150,
      accent: Color(0xFFEAB308),
      severity: 'عاجل — خطر جلطة',
      features: [
        'موجات رفرفة مميزة تشبه "أسنان المنشار" (Sawtooth F-waves) خاصة في II, III, aVF.',
        'معدل أذيني ~300/دقيقة، ومع توصيل 2:1 يكون النبض البطيني 150 نبضة/دقيقة تماماً!',
        'الإيقاع البطيني غالباً منتظم (عكس الرجفان الأذيني).',
      ],
      action: 'القاعدة الذهبية: أي نظم منتظم بـ 150 BPM فكّر فوراً في Atrial Flutter! العلاج: ضبط المعدل (Beta-blocker / Diltiazem) + مضادات تخثر مثل AFib، أو صدمة متزامنة (50–100J) إذا كان غير مستقر.',
    ),
    _EcgRhythm(
      id: 'vfib',
      nameAr: 'الرجفان البطيني (توقف قلب!)',
      nameEn: 'Ventricular Fibrillation (VFib)',
      bpm: 0,
      accent: Color(0xFFEF4444),
      severity: 'طوارئ قصوى — توقف قلب فوري',
      features: [
        'موجات فوضوية عشوائية تماماً دون أي موجات P أو مركبات QRS حقيقية.',
        'لا يوجد ضخ للدم ولا يوجد نبض (Cardiac Arrest).',
        'السبب الأشيع للوفاة المفاجئة خلال الساعات الأولى من احتشاء عضلة القلب.',
      ],
      action: 'إنعاش قلبي رئوي CPR فوري + صدمة كهربائية غير متزامنة (Defibrillation 200J Biphasic) بأسرع ثانية + Epinephrine 1mg كل 3–5 دقائق + Amiodarone 300mg للرجفان المعند.',
    ),
  ];

  static const List<_ClinicalCase> _cases = [
    _ClinicalCase(
      title: 'الحالة 1: ألم صدر ضاغط في الطوارئ',
      rhythmId: 'stemi',
      scenario: 'رجل عمره 58 سنة وصل للطوارئ بألم صدر ضاغط يمتد للذراع الأيسر منذ 40 دقيقة مع تعرق بارد.\nالعلامات الحيوية: BP 135/85 • HR 96 • SpO2 97%.',
      question: 'أظهر تخطيط القلب ارتفاع ST بمقدار 3mm في المشتقات V2–V4. ما هو التشخيص والتصرف الأهم فوراً؟',
      options: [
        'التهاب تامور حاد — إعطاء إيبوبروفين فقط وتخريج المريض',
        'احتشاء أمامي حاد (Anterior STEMI) — أسبرين 300mg مضغاً وتفعيل القسطرة القلبية الفورية',
        'رجفان أذيني — إعطاء ديجوكسين فموي',
        'تسرع جيبي طبيعي بسبب القلق — طمأنة المريض',
      ],
      correctIndex: 1,
      explanation: 'ارتفاع ST في المشتقات الأمامية V2–V4 مع ألم صدر نموذجي يشخص Anterior STEMI. الوقت = عضلة قلبية (Time is Muscle): الأسبرين الفوري وتفعيل القسطرة (PCI) خلال أقل من 90 دقيقة ينقذ حياة المريض.',
    ),
    _ClinicalCase(
      title: 'الحالة 2: خفقان مفاجئ لدى شابة',
      rhythmId: 'svt',
      scenario: 'شابة عمرها 26 سنة تشكو من خفقان مفاجئ بدأ قبل 20 دقيقة، واعية ومستقرة.\nالعلامات الحيوية: BP 118/74 • HR 188 • SpO2 99%.',
      question: 'التخطيط يظهر نظماً منتظماً سريعاً جداً (188 BPM) بمركب QRS ضيق دون موجات P واضحة. ما هو الخط العلاجي الأول؟',
      options: [
        'صدمة كهربائية غير متزامنة (Defibrillation) فوراً',
        'مناورة فالسالفا المعدّلة (Modified Valsalva) ثم Adenosine 6mg وريدي سريع',
        'إعطاء Atropine 1mg وريدي',
        'تركيب ناظم خطى دائم',
      ],
      correctIndex: 1,
      explanation: 'هذا نظم SVT نموذجي لدى مريضة مستقرة ديناميكياً. الخط الأول هو المناورات المبهمية (Modified Valsalva)، وإذا فشلت ننتقل إلى Adenosine 6mg حقن وريدي سريع يتبعه دفع محلول ملحي.',
    ),
    _ClinicalCase(
      title: 'الحالة 3: إغماء متكرر لدى مسن',
      rhythmId: 'chb',
      scenario: 'رجل عمره 74 سنة أحضر بعد نوبتي إغماء ودوخة شديدة.\nالعلامات الحيوية: BP 82/50 • HR 36 • SpO2 95%.',
      question: 'يظهر التخطيط موجات P منتظمة بمعدل 85/دقيقة ومركبات QRS مستقلة بمعدل 36/دقيقة دون أي علاقة بينهما. ما هو التشخيص والتدخل الأهم؟',
      options: [
        'إحصار قلبي من الدرجة الأولى — لا يحتاج علاجاً',
        'إحصار قلبي تام (3rd Degree Heart Block) — ناظم خطى خارجي (Transcutaneous Pacing) فوراً',
        'رجفان أذيني — إعطاء Beta-blocker',
        'احتشاء سفلي — إعطاء نيتروجليسرين',
      ],
      correctIndex: 1,
      explanation: 'الانفصال التام بين P و QRS مع بطء قلب شديد وهبوط ضغط يشخص Complete Heart Block. المريض غير مستقر ويحتاج Transcutaneous Pacing فوراً ريثما يُركَّب ناظم خطى دائم.',
    ),
    _ClinicalCase(
      title: 'الحالة 4: مريض عناية مركزة بدون نبض!',
      rhythmId: 'vtach',
      scenario: 'مريض عمره 66 سنة في العناية المركزة فقد وعيه فجأة، فحصت النبض السباتي: لا يوجد نبض!\nالشاشة تعرض مركبات QRS عريضة سريعة جداً (180 BPM).',
      question: 'ما هو التصرف الإسعافي الفوري المنقذ للحياة (Pulseless VTach)؟',
      options: [
        'إعطاء Adenosine 6mg وريدي',
        'بدء الإنعاش القلبي الرئوي (CPR) + صدمة كهربائية غير متزامنة (Defibrillation) فوراً',
        'إجراء تخطيط قلب كامل بـ 12 مشتقاً والانتظار',
        'إعطاء أسبرين عن طريق الفم',
      ],
      correctIndex: 1,
      explanation: 'التسرع البطيني بدون نبض (Pulseless VTach) يُعامل تماماً مثل الرجفان البطيني (VFib): نظم قابل للصدمة يتطلب CPR فوري وصدمة غير متزامنة (Defibrillation) بأسرع ثانية.',
    ),
    _ClinicalCase(
      title: 'الحالة 5: نبض غير منتظم تماماً',
      rhythmId: 'afib',
      scenario: 'مريضة عمرها 68 سنة مصابة بارتفاع ضغط الدم تشكو من خفقان وضيق نفس خفيف منذ يومين.\nالعلامات الحيوية: BP 142/86 • HR 130 (غير منتظم) • SpO2 96%.',
      question: 'التخطيط يظهر مسافات R-R غير منتظمة تماماً وغياباً تاماً لموجات P. ما التشخيص وما أولوية الإدارة؟',
      options: [
        'رجفان أذيني (AFib) — ضبط معدل النبض وتقييم مضادات التخثر للوقاية من السكتة الدماغية',
        'نظم جيبي طبيعي — لا حاجة لعلاج',
        'إحصار قلبي تام — تركيب ناظم خطى',
        'تسرع بطيني — صدمة فورية',
      ],
      correctIndex: 0,
      explanation: 'المسافات R-R غير المنتظمة تماماً مع غياب موجة P هي البصمة الذهبية للرجفان الأذيني (AFib). عند الاستقرار نضبط المعدل (Rate Control) ونحسب درجة CHA2DS2-VASc للوقاية من الجلطات.',
    ),
  ];

  static const List<Map<String, String>> _flashcards = [
    {'q': 'كيف تحسب معدل النبض السريع (Rate) للنظم المنتظم؟', 'a': 'اقسم 300 على عدد المربعات الكبيرة بين موجتي R متتاليتين (300، 150، 100، 75، 60، 50).'},
    {'q': 'ما هي القيمة الطبيعية لفترة PR؟', 'a': 'من 0.12 إلى 0.20 ثانية (3 إلى 5 مربعات صغيرة). إطالتها تعني إحصاراً أذينياً بطينياً.'},
    {'q': 'ما هي القيمة الطبيعية لعرض مركب QRS؟', 'a': 'أقل من 0.12 ثانية (أقل من 3 مربعات صغيرة). اتساعه يشير إلى مصدر بطيني أو إحصار غصن (BBB).'},
    {'q': 'ما هي البصمة الذهبية للرجفان الأذيني (AFib)؟', 'a': 'عدم انتظام تام في المسافات R-R (Irregularly Irregular) + غياب تام لموجات P.'},
    {'q': 'ما هي المشتقات التي تكشف الاحتشاء السفلي (Inferior STEMI)؟', 'a': 'المشتقات II و III و aVF (غالباً انسداد الشريان التاجي الأيمن RCA).'},
    {'q': 'ما هي المشتقات التي تكشف الاحتشاء الأمامي (Anterior STEMI)؟', 'a': 'المشتقات V1 – V4 (انسداد الشريان الأمامي النازل LAD — يُسمى صانع الأرامل).'},
    {'q': 'ما هو الدواء الأول لـ SVT المستقر بعد فشل مناورة فالسالفا؟', 'a': 'Adenosine 6mg حقن وريدي سريع جداً يتبعه دفع محلول ملحي (ثم 12mg إن لزم).'},
    {'q': 'ما الفرق الحاسم بين VTach مع نبض و VTach بدون نبض؟', 'a': 'بدون نبض = CPR + Defibrillation فوري. مع نبض وغير مستقر = Synchronized Cardioversion.'},
    {'q': 'ما هي العلامة المميزة لفرط البوتاسيوم (Hyperkalemia) على ECG؟', 'a': 'موجات T عالية وحادة مثل الخيمة (Peaked T waves)، ثم اتساع QRS وتسطح P.'},
    {'q': 'ما هي خطوات قراءة أي تخطيط قلب بـ 5 خطوات ذهبية؟', 'a': '1) Rate المعدل ← 2) Rhythm الإيقاع ← 3) Axis المحور ← 4) Intervals الفترات ← 5) ST/T التروية.'},
  ];

  static const List<_ClinicalCase> _finalExamQuestions = [
    _ClinicalCase(
      title: 'السؤال 1 / 15 — ورق تخطيط القلب',
      rhythmId: 'nsr',
      scenario: 'عند سرعة الورق القياسية (25 mm/s) والمعايرة القياسية (10 mm/mV):',
      question: 'كم يساوي عرض المربع الصغير الواحد والمربع الكبير الواحد على المحور الزمني؟',
      options: ['0.02 ثانية و 0.10 ثانية', '0.04 ثانية و 0.20 ثانية', '0.08 ثانية و 0.40 ثانية', '0.10 ثانية و 0.50 ثانية'],
      correctIndex: 1,
      explanation: 'المربع الصغير (1 mm) = 0.04 ثانية، والمربع الكبير (5 mm) = 0.20 ثانية، و5 مربعات كبيرة = ثانية واحدة كاملة.',
    ),
    _ClinicalCase(
      title: 'السؤال 2 / 15 — حساب معدل النبض',
      rhythmId: 'nsr',
      scenario: 'في تخطيط قلب منتظم، كانت المسافة بين موجتي R متتاليتين تساوي 4 مربعات كبيرة تماماً.',
      question: 'كم يبلغ معدل نبض القلب (Heart Rate)؟',
      options: ['60 نبضة/دقيقة', '75 نبضة/دقيقة', '100 نبضة/دقيقة', '150 نبضة/دقيقة'],
      correctIndex: 1,
      explanation: 'القاعدة: 300 ÷ عدد المربعات الكبيرة = 300 ÷ 4 = 75 نبضة/دقيقة.',
    ),
    _ClinicalCase(
      title: 'السؤال 3 / 15 — المحور القلبي (Axis)',
      rhythmId: 'nsr',
      scenario: 'بقاعدة الإبهامين السريعة: المشتق Lead I موجب (+) والمشتق aVF سالب (−).',
      question: 'ما هو اتجاه المحور القلبي؟',
      options: ['محور طبيعي (Normal Axis)', 'انحراف المحور لليسار (Left Axis Deviation)', 'انحراف المحور لليمين (Right Axis Deviation)', 'محور غير محدد (Extreme Axis)'],
      correctIndex: 1,
      explanation: 'Lead I موجب + aVF سالب = انحراف المحور لليسار (LAD) مثل حالات LVH أو LBBB أو LAFB.',
    ),
    _ClinicalCase(
      title: 'السؤال 4 / 15 — تشخيص الشريان في STEMI',
      rhythmId: 'stemi',
      scenario: 'مريض لديه ارتفاع ST واضح في المشتقات II و III و aVF مع هبوط ضغط وبطء قلب.',
      question: 'ما هو موقع الاحتشاء والشريان التاجي المسدود غالباً؟',
      options: ['احتشاء أمامي — LAD', 'احتشاء سفلي (Inferior STEMI) — الشريان التاجي الأيمن RCA', 'احتشاء جانبي — LCX', 'احتشاء حاجزي — Diagonal'],
      correctIndex: 1,
      explanation: 'المشتقات II, III, aVF تراقب الجدار السفلي الذي يرويه RCA في 80–85% من البشر، وغالباً يرافقه بطء قلب وهبوط ضغط (تجنب النيتروجليسرين!).',
    ),
    _ClinicalCase(
      title: 'السؤال 5 / 15 — الرفرفة الأذينية',
      rhythmId: 'aflutter',
      scenario: 'تخطيط قلب منتظم بمعدل 150 نبضة/دقيقة تماماً مع موجات تشبه "أسنان المنشار" (Sawtooth) في II, III, aVF.',
      question: 'ما هو التشخيص الدقيق؟',
      options: ['رجفان أذيني (AFib)', 'رفرفة أذينية (Atrial Flutter) بتوصيل 2:1', 'تسرع جيبي بسيط', 'إحصار قلبي تام'],
      correctIndex: 1,
      explanation: 'موجات أسنان المنشار + معدل بطيني منتظم 150 BPM هي البصمة الكلاسيكية للرفرفة الأذينية (300 ÷ 2 = 150).',
    ),
    _ClinicalCase(
      title: 'السؤال 6 / 15 — الرجفان الأذيني',
      rhythmId: 'afib',
      scenario: 'غياب تام لموجات P مع عدم انتظام عشوائي تماماً في المسافات R-R (Irregularly Irregular).',
      question: 'ما هو التشخيص؟',
      options: ['تسرع فوق بطيني SVT', 'رجفان أذيني (Atrial Fibrillation)', 'رفرفة أذينية', 'تسرع بطيني'],
      correctIndex: 1,
      explanation: 'Irregularly Irregular + غياب موجة P = Atrial Fibrillation 100%.',
    ),
    _ClinicalCase(
      title: 'السؤال 7 / 15 — إحصار القلب Mobitz I',
      rhythmId: 'chb',
      scenario: 'فترة PR تطول تدريجياً في كل نبضة (0.18 ← 0.24 ← 0.30) ثم تسقط نبضة QRS وتعود الدورة من جديد.',
      question: 'ما هو نوع هذا الإحصار القلبي؟',
      options: ['إحصار درجة أولى', 'إحصار درجة ثانية نوع أول (Mobitz I / Wenckebach)', 'إحصار درجة ثانية نوع ثاني (Mobitz II)', 'إحصار درجة ثالثة تام'],
      correctIndex: 1,
      explanation: '"Longer, longer, longer, drop — then you have a Wenckebach!" (Mobitz Type I).',
    ),
    _ClinicalCase(
      title: 'السؤال 8 / 15 — إحصار الغصن الأيمن والأيسر',
      rhythmId: 'vtach',
      scenario: 'لتفريق RBBB عن LBBB بقاعدة (WiLLiaM MaRRoW) عند وجود QRS عريض (> 0.12s):',
      question: 'أين يظهر شكل أذني الأرنب (RSR\' — حرف M) في إحصار الغصن الأيمن (RBBB)؟',
      options: ['في المشتق V1 (MaRRoW)', 'في المشتق V6 فقط', 'في المشتق aVR فقط', 'لا يظهر في أي مشتق صدري'],
      correctIndex: 0,
      explanation: 'في RBBB (MaRRoW): شكل M (RSR\') في V1 وشكل W (موجة S عريضة) في V6.',
    ),
    _ClinicalCase(
      title: 'السؤال 9 / 15 — فرط بوتاسيوم الدم',
      rhythmId: 'stemi',
      scenario: 'مريض فشل كلوي مزمن وصل للطوارئ وبوتاسيوم المصل 7.2 mEq/L.',
      question: 'ما هي أول علامة مبكرة مميزة لفرط البوتاسيوم على تخطيط القلب وما أول دواء لحماية القلب؟',
      options: ['موجات U بارزة — كلوريد البوتاسيوم', 'موجات T عالية وحادة كالخيمة (Peaked T) — Calcium Gluconate وريدي فوراً', 'ارتفاع ST — أسبرين', 'قصر فترة QT — ديجوكسين'],
      correctIndex: 1,
      explanation: 'Peaked T waves هي العلامة المبكرة لـ Hyperkalemia، و Calcium Gluconate 10% وريدي هو الدواء الأول لتثبيت غشاء عضلة القلب ومنع VFib.',
    ),
    _ClinicalCase(
      title: 'السؤال 10 / 15 — نقص بوتاسيوم الدم',
      rhythmId: 'nsr',
      scenario: 'مريضة تستخدم مدرات بول ثيازيدية وبوتاسيوم المصل لديها 2.4 mEq/L.',
      question: 'ما هي الموجة الإضافية الكلاسيكية التي تظهر بعد موجة T المسطحة في نقص البوتاسيوم؟',
      options: ['موجة Osborne (J wave)', 'موجة U بارزة (Prominent U wave)', 'موجة Delta', 'موجة Epsilon'],
      correctIndex: 1,
      explanation: 'نقص البوتاسيوم يسبب تسطح T وظهور موجة U بارزة مع انخفاض ST وخطر Torsades de Pointes.',
    ),
    _ClinicalCase(
      title: 'السؤال 11 / 15 — متلازمة وولف باركنسون وايت (WPW)',
      rhythmId: 'svt',
      scenario: 'شاب لديه فترة PR قصيرة جداً (< 0.12s) مع انحدار صاعد مائل في بداية QRS يُسمى "موجة دلتا" (Delta Wave).',
      question: 'ما هو التشخيص؟',
      options: ['متلازمة بروجادا', 'متلازمة WPW (طريق توصيل إضافي)', 'إحصار غصن أيسر', 'احتشاء قديم'],
      correctIndex: 1,
      explanation: 'PR قصيرة + Delta wave + QRS عريض = ثلاثي متلازمة Wolff-Parkinson-White.',
    ),
    _ClinicalCase(
      title: 'السؤال 12 / 15 — الرجفان البطيني (VFib)',
      rhythmId: 'vfib',
      scenario: 'مريض فاقد للوعي وبدون نبض، والشاشة تعرض موجات فوضوية عشوائية تماماً دون أي QRS.',
      question: 'ما هو التدخل الفوري المنقذ للحياة؟',
      options: ['إعطاء Adenosine 6mg', 'CPR فوري + صدمة كهربائية غير متزامنة (Defibrillation) فوراً', 'إعطاء Atropine 1mg', 'تركيب ناظم خطى فموي'],
      correctIndex: 1,
      explanation: 'VFib هو توقف قلب قابل للصدمة: كل دقيقة تأخير في الصدمة تقلل فرص النجاة بنسبة 10%.',
    ),
    _ClinicalCase(
      title: 'السؤال 13 / 15 — تضخم البطين الأيسر (LVH)',
      rhythmId: 'nsr',
      scenario: 'باستخدام معيار Sokolow-Lyon الشهير لتشخيص تضخم البطين الأيسر (LVH):',
      question: 'متى يكون المعيار موجباً لتشخيص LVH؟',
      options: ['مجموع موجة S في V1 + موجة R في V5 أو V6 ≥ 35 mm (7 مربعات كبيرة)', 'موجة P > 2.5 mm في Lead II', 'فترة PR > 0.20s', 'معدل نبض < 50'],
      correctIndex: 0,
      explanation: 'معيار Sokolow-Lyon: S(V1) + R(V5 or V6) ≥ 35 mm يشخص تضخم البطين الأيسر (LVH).',
    ),
    _ClinicalCase(
      title: 'السؤال 14 / 15 — بطء القلب الجيبي المصحوب بأعراض',
      rhythmId: 'brady',
      scenario: 'مريض عمره 62 سنة يعاني من دوخة وهبوط ضغط (BP 80/50) مع بطء قلب جيبي منتظم (HR 40 BPM).',
      question: 'ما هو الدواء الإسعافي الأول حسب بروتوكول ACLS؟',
      options: ['Adenosine 6mg', 'Atropine 1mg وريدي سريع', 'Amiodarone 300mg', 'Metoprolol 5mg'],
      correctIndex: 1,
      explanation: 'في Symptomatic Sinus Bradycardia: الخط الأول هو Atropine 1mg IV كل 3–5 دقائق (حد أقصى 3mg).',
    ),
    _ClinicalCase(
      title: 'السؤال 15 / 15 — التسرع فوق البطيني SVT',
      rhythmId: 'svt',
      scenario: 'مريض مستقر لديه SVT بمعدل 190 BPM ولم تنجح مناورة فالسالفا المعدّلة.',
      question: 'ما هو الدواء الأول والجرعة وطريقة الإعطاء الصحيحة؟',
      options: ['Adenosine 6mg حقن وريدي سريع جداً يتبعه دفع محلول ملحي', 'Digoxin 0.25mg فموياً', 'Atropine 1mg وريدي', 'Lidocaine 100mg'],
      correctIndex: 0,
      explanation: 'عمر النصف لـ Adenosine أقل من 10 ثوانٍ، لذلك يجب حقنه بسرعة فائقة في وريد قريب متبوعاً بدفع فوري لـ 20mL محلول ملحي.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
    _monitorAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _loadAccess();
  }

  Future<void> _loadAccess() async {
    final acc = await FeatureAccessService.load();
    bool coursePaid = false;
    double courseUsd = 0;
    Map<String, dynamic> fetchedCourse = {
      'id': '56ca936a-804b-45c1-aaa2-ef62e2b4aad9',
      'title': 'إتقان قراءة تخطيط القلب (ECG Mastery)',
      'pass_percentage': 70,
      'retake_fee_yer': 500,
    };
    try {
      final row = await supabase
          .from('interactive_courses')
          .select('id, title, is_paid, price_usd, pass_percentage, retake_fee_yer')
          .eq('slug', 'ecg-mastery')
          .maybeSingle();
      if (row != null) {
        fetchedCourse = Map<String, dynamic>.from(row);
        coursePaid = row['is_paid'] == true;
        courseUsd = double.tryParse('${row['price_usd'] ?? 0}') ?? 0;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _access = acc;
      _courseRow = fetchedCourse;
      _courseIsPaid = coursePaid;
      _coursePriceUsd = courseUsd;
      _loadingAccess = false;
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _monitorAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingAccess) {
      return Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          title: const Text('إتقان تخطيط القلب التفاعلي (ECG Mastery)'),
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
        ),
        body: Center(child: CircularProgressIndicator(color: LamhahColors.navy)),
      );
    }

    if (!_access.interactiveCoursesEnabled && !_access.isAdmin) {
      return Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          title: const Text('إتقان تخطيط القلب التفاعلي (ECG Mastery)'),
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'الدورات التفاعلية متوقفة حالياً من قبل الإدارة.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      );
    }

    // Access control (is_paid + interactive_course_enrollments approval) is already enforced
    // by CoursesHubPage before opening EcgMasteryInteractivePage.
    const canEnter = true;
    if (!canEnter) {
      final priceStr = _coursePriceUsd > 0
          ? PlatformConfig.instance.formatPriceUsd(_coursePriceUsd)
          : 'اشتراك VIP';
      return Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          title: const Text('إتقان تخطيط القلب التفاعلي (ECG Mastery)'),
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Color(0xFF22D3EE), width: 1.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_rounded, size: 54, color: LamhahColors.navy),
                  const SizedBox(height: 12),
                  const Text(
                    'هذه الدورة التفاعلية مدفوعة',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: LamhahColors.navy),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'سعر الدورة: $priceStr\nاشترك الآن لفتح جميع الوحدات الـ 7 ومحاكي ECG الحي والاختبار النهائي فوراً.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13.5, height: 1.55, color: Colors.black87),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SubscriptionPlansPage()),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: LamhahColors.navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
                    ),
                    icon: const Icon(Icons.workspace_premium, color: Color(0xFF22D3EE)),
                    label: const Text('الاشتراك وفتح الدورة الآن', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('إتقان تخطيط القلب التفاعلي (ECG Mastery)'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          indicatorColor: Color(0xFF22D3EE),
          labelColor: Color(0xFF22D3EE),
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.menu_book_rounded, size: 18), text: 'المنهج الشامل (7 وحدات)'),
            Tab(icon: Icon(Icons.monitor_heart_rounded, size: 18), text: 'محاكي ECG الحي (10 نظم)'),
            Tab(icon: Icon(Icons.local_hospital_rounded, size: 18), text: 'حالات الطوارئ (5)'),
            Tab(icon: Icon(Icons.style_rounded, size: 18), text: 'البطاقات (10)'),
            Tab(icon: Icon(Icons.quiz_rounded, size: 18), text: 'الاختبار النهائي (15)'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildOverviewTab(),
          _buildMonitorTab(),
          _buildCasesTab(),
          _buildFlashcardsTab(),
          _buildFinalExamTab(),
        ],
      ),
    );
  }

  // ==================== TAB 1: VISUAL GUIDE & 5-STEP ALGORITHM ====================
  Widget _buildOverviewTab() {
    const waves = [
      ('موجة P', '0.08–0.11 ثانية', 'تمثل إزالة استقطاب الأذينين (انقباض الأذينين). غيابها مع عدم انتظام = رجفان أذيني.'),
      ('فترة PR', '0.12–0.20 ثانية', 'الوقت من بداية P حتى بداية QRS. إطالتها (> 5 مربعات صغيرة) = إحصار أذيني بطيني.'),
      ('مركب QRS', '< 0.12 ثانية', 'يمثل إزالة استقطاب البطينين. اتساعه (> 3 مربعات صغيرة) = مصدر بطيني أو إحصار غصن.'),
      ('قطعة ST', 'على خط الأساس', 'ارتفاعها ≥ 1mm في مشتقين متجاورين = احتشاء حاد (STEMI). انخفاضها = نقص تروية.'),
      ('موجة T', 'موجبة ومتناظرة', 'تمثل إعادة استقطاب البطينين. ارتفاعها الحاد كالخيمة = فرط بوتاسيوم الدم (Hyperkalemia).'),
    ];

    const steps = [
      ('1. المعدل (Rate)', 'للنظم المنتظم: 300 ÷ عدد المربعات الكبيرة بين R-R. الطبيعي 60–100 نبضة/دقيقة.'),
      ('2. الإيقاع (Rhythm)', 'هل المسافات R-R منتظمة؟ وهل توجد موجة P قبل كل QRS؟'),
      ('3. المحور (Axis)', 'افحص المشتقين I و aVF: كلاهما موجب = محور طبيعي (Normal Axis).'),
      ('4. الفترات (Intervals)', 'تحقق من طول PR (3–5 مربعات صغيرة) وعرض QRS (< 3 مربعات صغيرة) و QTc.'),
      ('5. التروية (ST & T)', 'ابحث عن أي ارتفاع أو انخفاض في ST أو انقلاب في T وحدد المنطقة التشريحية للقلب.'),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Hero Banner
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Image.asset(
                'assets/images/course_covers/ecg_mastery.webp',
                height: 175,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
              Container(
                height: 175,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF07162B).withValues(alpha: 0.88),
                      const Color(0xFF0F2A43).withValues(alpha: 0.35),
                    ],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
              ),
              Positioned(
                right: 16,
                left: 16,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Color(0xFF22D3EE),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'دورة تفاعلية متقدمة • المستوى السريري',
                        style: TextStyle(color: Color(0xFF07162B), fontWeight: FontWeight.w900, fontSize: 11),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'إتقان قراءة تخطيط القلب الكهربائي (ECG Mastery)',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'محاكي مونيتور حي + إنفوجرافيك بصري + 5 حالات طوارئ + 10 بطاقات استذكار',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Visual Infographic Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF0A192F),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Color(0xFF22D3EE).withValues(alpha: 0.7), width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: Color(0xFF22D3EE), size: 18),
                  SizedBox(width: 8),
                  Text(
                    'المخطط البصري لموجة تخطيط القلب (P-QRS-T)',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14.5),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/ecg/ecg_waveform_guide.webp',
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 5-Step Algorithm
        const Text(
          'خوارزمية القراءة الذهبية بـ 5 خطوات',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: LamhahColors.navy),
        ),
        const SizedBox(height: 10),
        for (final s in steps)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: LamhahColors.navy.withValues(alpha: 0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.$1, style: const TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy, fontSize: 14)),
                const SizedBox(height: 4),
                Text(s.$2, style: const TextStyle(fontSize: 12.8, height: 1.5, color: Colors.black87)),
              ],
            ),
          ),

        const SizedBox(height: 10),
        const Text(
          'تشريح الموجات والفترات (اضغط للتفاصيل)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: LamhahColors.navy),
        ),
        const SizedBox(height: 8),
        for (final w in waves)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ExpansionTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF0F2A43),
                child: Icon(Icons.timeline_rounded, color: Color(0xFF22D3EE), size: 18),
              ),
              title: Text(w.$1, style: const TextStyle(fontWeight: FontWeight.w800, color: LamhahColors.navy)),
              subtitle: Text('الطبيعي: ${w.$2}', style: const TextStyle(fontSize: 12, color: Color(0xFF0F766E), fontWeight: FontWeight.w700)),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Text(w.$3, style: const TextStyle(height: 1.55, fontSize: 13)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        const Text(
          'المنهج الأكاديمي والسريري الموسّع (7 وحدات بالمحاور الـ 19 الكاملة)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: LamhahColors.navy),
        ),
        const SizedBox(height: 8),
        for (int ui = 0; ui < kEcgMasteryDeepUnits.length; ui++)
          Builder(
            builder: (_) {
              final unit = kEcgMasteryDeepUnits[ui];
              final unitId = (unit['id'] ?? 'ecg${ui + 1}').toString();
              final lessons =
                  List<Map<String, dynamic>>.from(unit['lessons'] as List);
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF0B1120),
                    child: Text(
                      '${ui + 1}'.padLeft(2, '0'),
                      style: const TextStyle(
                        color: Color(0xFF22D3EE),
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  title: Text(
                    (unit['title'] ?? '').toString(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: LamhahColors.navy,
                      fontSize: 13.5,
                    ),
                  ),
                  subtitle: Text(
                    '${lessons.length} دروس • المرجع: ${unit['reference'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: lessons.asMap().entries.map((entry) {
                          final li = entry.key;
                          final l = entry.value;
                          final lKey = '${unitId}_L$li';
                          final revQ =
                              l['review_question'] as Map<String, dynamic>?;
                          final revAns = _ecgLessonReviewAnswers[lKey];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFF06B6D4)
                                    .withValues(alpha: 0.25),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (l['heading'] ?? '').toString(),
                                  style: const TextStyle(
                                    color: Color(0xFF0B1120),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                StructuredLessonView(
                                  text: (l['body'] ?? '').toString(),
                                ),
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
                                      color: Color(0xFF0B1120),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ...List.generate(
                                    (revQ['options'] as List).length,
                                    (idx) {
                                      final isPicked = revAns == idx;
                                      final isCorrect =
                                          idx == revQ['correct_index'];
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
                                        onTap: () => setState(
                                          () => _ecgLessonReviewAnswers[lKey] =
                                              idx,
                                        ),
                                        child: Container(
                                          width: double.infinity,
                                          margin:
                                              const EdgeInsets.only(bottom: 6),
                                          padding: const EdgeInsets.all(9),
                                          decoration: BoxDecoration(
                                            color: bg,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(color: border),
                                          ),
                                          child: Text(
                                            (revQ['options'] as List)[idx]
                                                .toString(),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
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
                                        border: Border.all(
                                          color: const Color(0xFF10B981),
                                        ),
                                      ),
                                      child: Text(
                                        'التعليل: ${revQ['explanation'] ?? ''}',
                                        style: const TextStyle(
                                          fontSize: 11.8,
                                          height: 1.45,
                                        ),
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  // ==================== TAB 2: LIVE ANIMATED ICU ECG MONITOR ====================
  Widget _buildMonitorTab() {
    final r = _rhythms[_selectedRhythmIdx];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Live ICU Monitor Screen
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF050D1A),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: r.accent.withValues(alpha: 0.8), width: 1.6),
            boxShadow: [
              BoxShadow(
                color: r.accent.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: r.accent, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${r.nameAr} • ${r.nameEn}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: r.accent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: r.accent),
                    ),
                    child: Text(
                      '♥ ${r.bpm} BPM',
                      style: TextStyle(color: r.accent, fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 155,
                child: AnimatedBuilder(
                  animation: _monitorAnim,
                  builder: (_, __) => CustomPaint(
                    painter: _EcgMonitorPainter(
                      rhythmId: r.id,
                      phase: _monitorAnim.value,
                      lineColor: r.accent,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: r.accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'التصنيف: ${r.severity}',
                      style: TextStyle(color: r.accent, fontWeight: FontWeight.w800, fontSize: 11.5),
                    ),
                  ),
                  const Spacer(),
                  const Text('Lead II • 25 mm/s', style: TextStyle(color: Colors.white54, fontSize: 11)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Rhythm Selector Chips
        const Text(
          'اختر النظم القلبي لمحاكاته حياً على الشاشة:',
          style: TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (int i = 0; i < _rhythms.length; i++)
              ChoiceChip(
                label: Text(_rhythms[i].nameAr, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                selected: _selectedRhythmIdx == i,
                selectedColor: LamhahColors.navy,
                labelStyle: TextStyle(color: _selectedRhythmIdx == i ? Color(0xFF22D3EE) : LamhahColors.navy),
                onSelected: (_) => setState(() => _selectedRhythmIdx = i),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Diagnostic Features + Emergency Action
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: LamhahColors.navy.withValues(alpha: 0.14)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('العلامات التشخيصية على التخطيط:', style: TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy, fontSize: 14)),
              const SizedBox(height: 8),
              for (final f in r.features)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle_rounded, color: r.accent, size: 17),
                      const SizedBox(width: 8),
                      Expanded(child: Text(f, style: const TextStyle(fontSize: 13, height: 1.45))),
                    ],
                  ),
                ),
              const Divider(height: 20),
              const Text('التدخل السريري والإسعافي الفوري:', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFB91C1C), fontSize: 14)),
              const SizedBox(height: 6),
              Text(r.action, style: const TextStyle(fontSize: 13, height: 1.55, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Reference Comparison Chart
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF0A192F),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Color(0xFF22D3EE).withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'بطاقة المقارنة البصرية للنظم الستة:',
                style: TextStyle(color: Color(0xFF22D3EE), fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset('assets/images/ecg/ecg_rhythms_chart.webp', width: double.infinity, fit: BoxFit.cover),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== TAB 3: INTERACTIVE CLINICAL CASES ====================
  Widget _buildCasesTab() {
    final c = _cases[_caseIdx];
    final isAnswered = _selectedAnswer != null;
    final isCorrect = _selectedAnswer == c.correctIndex;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Score Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF07162B), Color(0xFF0F2A43)]),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Color(0xFF22D3EE).withValues(alpha: 0.7)),
          ),
          child: Row(
            children: [
              const Icon(Icons.emoji_events_rounded, color: Color(0xFF22D3EE)),
              const SizedBox(width: 8),
              Text(
                'الحالة ${_caseIdx + 1} من ${_cases.length}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Text(
                'النقاط: $_score / ${_cases.length}',
                style: const TextStyle(color: Color(0xFF22D3EE), fontWeight: FontWeight.w900, fontSize: 14),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Case Card + Mini Live Strip
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: LamhahColors.navy.withValues(alpha: 0.14)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(c.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: LamhahColors.navy)),
              const SizedBox(height: 8),
              Text(c.scenario, style: const TextStyle(fontSize: 13.5, height: 1.55)),
              const SizedBox(height: 12),
              Container(
                height: 95,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF050D1A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AnimatedBuilder(
                  animation: _monitorAnim,
                  builder: (_, __) => CustomPaint(
                    painter: _EcgMonitorPainter(
                      rhythmId: c.rhythmId,
                      phase: _monitorAnim.value,
                      lineColor: const Color(0xFF10B981),
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(c.question, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: LamhahColors.navy)),
              const SizedBox(height: 10),
              for (int i = 0; i < c.options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: isAnswered
                        ? null
                        : () {
                            setState(() {
                              _selectedAnswer = i;
                              if (!_answeredCases.contains(_caseIdx)) {
                                _answeredCases.add(_caseIdx);
                                if (i == c.correctIndex) _score++;
                              }
                            });
                          },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: !isAnswered
                            ? const Color(0xFFF8FAFC)
                            : i == c.correctIndex
                                ? const Color(0xFFDCFCE7)
                                : i == _selectedAnswer
                                    ? const Color(0xFFFEE2E2)
                                    : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: !isAnswered
                              ? Colors.grey.shade300
                              : i == c.correctIndex
                                  ? const Color(0xFF16A34A)
                                  : i == _selectedAnswer
                                      ? const Color(0xFFDC2626)
                                      : Colors.grey.shade300,
                          width: 1.4,
                        ),
                      ),
                      child: Text(c.options[i], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                  ),
                ),
              if (isAnswered) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isCorrect ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isCorrect ? 'إجابة صحيحة! أحسنت يا دكتور ✅' : 'إجابة غير دقيقة — راجع التفسير السريري:',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isCorrect ? const Color(0xFF047857) : const Color(0xFFB91C1C),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(c.explanation, style: const TextStyle(fontSize: 12.8, height: 1.5)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _caseIdx = (_caseIdx + 1) % _cases.length;
                      _selectedAnswer = null;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LamhahColors.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF22D3EE)),
                  label: Text(
                    _caseIdx + 1 < _cases.length ? 'الانتقال للحالة التالية' : 'إعادة استعراض الحالات من البداية',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ==================== TAB 4: INTERACTIVE FLASHCARDS ====================
  Widget _buildFlashcardsTab() {
    final card = _flashcards[_cardIdx];
    final mastered = _masteredCards.contains(_cardIdx);
    final progress = _masteredCards.length / _flashcards.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Text(
              'بطاقة ${_cardIdx + 1} من ${_flashcards.length}',
              style: const TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy),
            ),
            const Spacer(),
            Text(
              'المُتقَنة: ${_masteredCards.length} / ${_flashcards.length}',
              style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0F766E)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Colors.grey.shade300,
            color: Color(0xFF22D3EE),
          ),
        ),
        const SizedBox(height: 20),

        // Interactive Flip Card
        GestureDetector(
          onTap: () => setState(() => _cardFlipped = !_cardFlipped),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            constraints: const BoxConstraints(minHeight: 240),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _cardFlipped
                    ? [const Color(0xFFFDF6E3), const Color(0xFFF8E8C1)]
                    : [const Color(0xFF07162B), const Color(0xFF0F2A43), const Color(0xFF173B5E)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Color(0xFF22D3EE), width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: LamhahColors.navy.withValues(alpha: 0.2),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _cardFlipped ? 'الإجابة الذهبية ✨' : 'سؤال استذكار سريع (اضغط للقلب)',
                  style: TextStyle(
                    color: _cardFlipped ? LamhahColors.navy : Color(0xFF22D3EE),
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _cardFlipped ? card['a']! : card['q']!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _cardFlipped ? LamhahColors.navy : Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() {
                  _cardIdx = (_cardIdx - 1 + _flashcards.length) % _flashcards.length;
                  _cardFlipped = false;
                }),
                icon: const Icon(Icons.chevron_right_rounded),
                label: const Text('السابقة'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: () => setState(() {
                  if (mastered) {
                    _masteredCards.remove(_cardIdx);
                  } else {
                    _masteredCards.add(_cardIdx);
                  }
                }),
                style: ElevatedButton.styleFrom(
                  backgroundColor: mastered ? const Color(0xFF0F766E) : LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: Icon(mastered ? Icons.check_circle_rounded : Icons.star_border_rounded, color: Color(0xFF22D3EE)),
                label: Text(mastered ? 'تم الإتقان ✅' : 'علّمها كمُتقَنة'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() {
                  _cardIdx = (_cardIdx + 1) % _flashcards.length;
                  _cardFlipped = false;
                }),
                icon: const Icon(Icons.chevron_left_rounded),
                label: const Text('التالية'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== TAB 5: COMPREHENSIVE 15-QUESTION FINAL EXAM ====================
  Widget _buildFinalExamTab() {
    final mappedExam = _finalExamQuestions
        .map((q) => {
              'question': q.question,
              'options': q.options,
              'correct_index': q.correctIndex,
              'explanation': q.explanation,
            })
        .toList();
    return InteractiveExamWidget(
      course: _courseRow,
      exam: mappedExam,
    );
  }

  // Legacy exam helper kept unused for reference
  Widget _buildLegacyFinalExamTab() {
    final total = _finalExamQuestions.length;
    if (_examFinished) {
      int correct = 0;
      for (int i = 0; i < total; i++) {
        if (_examAnswers[i] == _finalExamQuestions[i].correctIndex) correct++;
      }
      final pct = ((correct / total) * 100).round();
      final passed = pct >= 80;
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF07162B), Color(0xFF0F2A43), Color(0xFF173B5E)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Color(0xFF22D3EE), width: 1.6),
            ),
            child: Column(
              children: [
                Icon(
                  passed ? Icons.workspace_premium_rounded : Icons.refresh_rounded,
                  color: Color(0xFF22D3EE),
                  size: 62,
                ),
                const SizedBox(height: 12),
                Text(
                  passed ? 'مبروك! أتقنت قراءة تخطيط القلب بنجاح 🏆' : 'حاول مجدداً للوصول لدرجة الإتقان (80%)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                ),
                const SizedBox(height: 10),
                Text(
                  '$correct / $total ($pct%)',
                  style: const TextStyle(color: Color(0xFF22D3EE), fontWeight: FontWeight.w900, fontSize: 32),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () => setState(() {
                    _examIdx = 0;
                    _examSelected = null;
                    _examAnswers.clear();
                    _examFinished = false;
                  }),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF22D3EE),
                    foregroundColor: const Color(0xFF07162B),
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  ),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('إعادة الاختبار الشامل', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final q = _finalExamQuestions[_examIdx];
    final answered = _examSelected != null;
    final isCorrect = _examSelected == q.correctIndex;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: LamhahColors.navy,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Color(0xFF22D3EE).withValues(alpha: 0.7)),
          ),
          child: Row(
            children: [
              const Icon(Icons.quiz_rounded, color: Color(0xFF22D3EE)),
              const SizedBox(width: 8),
              Text(
                'الاختبار النهائي الشامل • سؤال ${_examIdx + 1} من $total',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const Spacer(),
              const Text('النجاح: 80%', style: TextStyle(color: Color(0xFF22D3EE), fontWeight: FontWeight.w800, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: LamhahColors.navy.withValues(alpha: 0.14)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(q.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: LamhahColors.navy)),
              const SizedBox(height: 6),
              Text(q.scenario, style: const TextStyle(fontSize: 13.2, height: 1.5)),
              const SizedBox(height: 10),
              Container(
                height: 82,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFF050D1A),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: AnimatedBuilder(
                  animation: _monitorAnim,
                  builder: (_, __) => CustomPaint(
                    painter: _EcgMonitorPainter(
                      rhythmId: q.rhythmId,
                      phase: _monitorAnim.value,
                      lineColor: const Color(0xFF10B981),
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(q.question, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: LamhahColors.navy)),
              const SizedBox(height: 10),
              for (int i = 0; i < q.options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: answered
                        ? null
                        : () => setState(() {
                              _examSelected = i;
                              _examAnswers[_examIdx] = i;
                            }),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: !answered
                            ? const Color(0xFFF8FAFC)
                            : i == q.correctIndex
                                ? const Color(0xFFDCFCE7)
                                : i == _examSelected
                                    ? const Color(0xFFFEE2E2)
                                    : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: !answered
                              ? Colors.grey.shade300
                              : i == q.correctIndex
                                  ? const Color(0xFF16A34A)
                                  : i == _examSelected
                                      ? const Color(0xFFDC2626)
                                      : Colors.grey.shade300,
                          width: 1.4,
                        ),
                      ),
                      child: Text(q.options[i], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                  ),
                ),
              if (answered) ...[
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: isCorrect ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444)),
                  ),
                  child: Text(
                    '${isCorrect ? '✅ صحيح: ' : '❌ التفسير الصحيح: '}${q.explanation}',
                    style: const TextStyle(fontSize: 12.6, height: 1.5, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => setState(() {
                    if (_examIdx + 1 < total) {
                      _examIdx++;
                      _examSelected = null;
                    } else {
                      _examFinished = true;
                    }
                  }),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LamhahColors.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF22D3EE)),
                  label: Text(
                    _examIdx + 1 < total ? 'السؤال التالي' : 'عرض النتيجة النهائية للاختبار',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _EcgRhythm {
  final String id;
  final String nameAr;
  final String nameEn;
  final int bpm;
  final Color accent;
  final String severity;
  final List<String> features;
  final String action;
  const _EcgRhythm({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.bpm,
    required this.accent,
    required this.severity,
    required this.features,
    required this.action,
  });
}

class _ClinicalCase {
  final String title;
  final String rhythmId;
  final String scenario;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  const _ClinicalCase({
    required this.title,
    required this.rhythmId,
    required this.scenario,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}

/// Real-time clinical ECG waveform painter for 6 distinct rhythms.
class _EcgMonitorPainter extends CustomPainter {
  final String rhythmId;
  final double phase;
  final Color lineColor;

  _EcgMonitorPainter({
    required this.rhythmId,
    required this.phase,
    required this.lineColor,
  });

  double _sample(double t) {
    // t in [0, 1) represents one cycle
    switch (rhythmId) {
      case 'vfib':
        return sin(t * 53.0) * 0.35 + cos(t * 89.0) * 0.28 + sin(t * 131.0) * 0.20;
      case 'aflutter':
        final saw = 0.22 * (1.0 - 2.0 * ((t * 8.0) % 1.0));
        final q = (t * 2.66) % 1.0;
        double spike = 0;
        if (q > 0.28 && q < 0.34) spike = 0.85;
        if (q >= 0.34 && q < 0.39) spike = -0.22;
        return saw + spike;
      case 'brady':
        final u = (t * 1.1) % 1.0;
        if (u > 0.14 && u < 0.24) return 0.15 * sin((u - 0.14) / 0.10 * pi);
        if (u >= 0.30 && u < 0.325) return -0.14;
        if (u >= 0.325 && u < 0.365) return 0.88;
        if (u >= 0.365 && u < 0.395) return -0.20;
        if (u >= 0.50 && u < 0.66) return 0.25 * sin((u - 0.50) / 0.16 * pi);
        return 0.0;
      case 'tachy':
        final u = (t * 3.4) % 1.0;
        if (u > 0.10 && u < 0.20) return 0.16 * sin((u - 0.10) / 0.10 * pi);
        if (u >= 0.25 && u < 0.28) return -0.14;
        if (u >= 0.28 && u < 0.33) return 0.88;
        if (u >= 0.33 && u < 0.37) return -0.22;
        if (u >= 0.48 && u < 0.66) return 0.24 * sin((u - 0.48) / 0.18 * pi);
        return 0.0;
      case 'vtach':
        return sin(t * 2 * pi * 3.0) * 0.72 + sin(t * 2 * pi * 6.0) * 0.18;
      case 'afib':
        final base = sin(t * 43.0) * 0.06 + cos(t * 71.0) * 0.05;
        final beatPositions = [0.12, 0.34, 0.67, 0.86];
        double spike = 0;
        for (final bp in beatPositions) {
          final d = (t - bp).abs();
          if (d < 0.018) spike += 0.85 * (1 - d / 0.018);
          if (d >= 0.018 && d < 0.03) spike -= 0.25;
        }
        return base + spike;
      case 'stemi':
        final u = (t * 2.0) % 1.0;
        if (u > 0.12 && u < 0.22) return 0.14 * sin((u - 0.12) / 0.10 * pi);
        if (u >= 0.28 && u < 0.31) return -0.18;
        if (u >= 0.31 && u < 0.36) return 0.88;
        if (u >= 0.36 && u < 0.56) return 0.42 * sin((u - 0.36) / 0.20 * pi * 0.85 + 0.3); // Tombstone ST elevation
        return 0.0;
      case 'chb':
        final p = (t * 3.0) % 1.0;
        final q = (t * 1.15) % 1.0;
        double v = 0;
        if (p > 0.1 && p < 0.24) v += 0.16 * sin((p - 0.1) / 0.14 * pi);
        if (q > 0.45 && q < 0.55) v += 0.78 * sin((q - 0.45) / 0.10 * pi) - 0.15;
        return v;
      case 'svt':
        final u = (t * 4.5) % 1.0;
        if (u > 0.20 && u < 0.26) return -0.15;
        if (u >= 0.26 && u < 0.33) return 0.85;
        if (u >= 0.33 && u < 0.40) return -0.22;
        if (u >= 0.50 && u < 0.72) return 0.22 * sin((u - 0.50) / 0.22 * pi);
        return 0.0;
      case 'nsr':
      default:
        final u = (t * 2.0) % 1.0;
        if (u > 0.12 && u < 0.22) return 0.15 * sin((u - 0.12) / 0.10 * pi); // P
        if (u >= 0.28 && u < 0.305) return -0.14; // Q
        if (u >= 0.305 && u < 0.345) return 0.90; // R
        if (u >= 0.345 && u < 0.375) return -0.22; // S
        if (u >= 0.50 && u < 0.66) return 0.26 * sin((u - 0.50) / 0.16 * pi); // T
        return 0.0;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Draw clinical grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 0.8;
    const step = 20.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Draw moving ECG waveform
    final wavePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    final midY = size.height * 0.58;
    final amp = size.height * 0.42;
    const samples = 220;
    for (int i = 0; i <= samples; i++) {
      final nx = i / samples;
      final t = (nx + phase) % 1.0;
      final x = nx * size.width;
      final y = midY - _sample(t) * amp;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant _EcgMonitorPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.rhythmId != rhythmId || oldDelegate.lineColor != lineColor;
}

/// Dedicated Admin Control Page for Interactive Courses (Enable/Disable + Free/Paid VIP).
class AdminInteractiveCoursesPage extends StatefulWidget {
  const AdminInteractiveCoursesPage({super.key});

  @override
  State<AdminInteractiveCoursesPage> createState() => _AdminInteractiveCoursesPageState();
}

class _AdminInteractiveCoursesPageState extends State<AdminInteractiveCoursesPage> {
  bool _loading = true;
  bool _saving = false;
  bool _enabled = true;
  bool _paid = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final row = await supabase
          .from('academy_feature_controls')
          .select('interactive_courses_enabled, interactive_courses_paid')
          .eq('id', 'global')
          .maybeSingle();
      if (row != null) {
        _enabled = row['interactive_courses_enabled'] != false;
        _paid = row['interactive_courses_paid'] == true;
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save({bool? enabled, bool? paid}) async {
    final nextEnabled = enabled ?? _enabled;
    final nextPaid = paid ?? _paid;
    setState(() {
      _enabled = nextEnabled;
      _paid = nextPaid;
      _saving = true;
    });
    try {
      await supabase.from('academy_feature_controls').update({
        'interactive_courses_enabled': nextEnabled,
        'interactive_courses_paid': nextPaid,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', 'global');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ إعدادات الدورات التفاعلية بنجاح ✅'),
            backgroundColor: Color(0xFF0F766E),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر الحفظ: $e'), backgroundColor: Colors.red.shade700),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('إدارة الدورات التفاعلية'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(tooltip: 'تحديث', onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF07162B), Color(0xFF0F2A43), Color(0xFF173B5E)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Color(0xFF22D3EE).withValues(alpha: 0.78), width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.monitor_heart_rounded, color: Color(0xFF22D3EE), size: 28),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'التحكم الإداري بالدورات التفاعلية المتقدمة',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                            ),
                          ),
                          if (_saving)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF22D3EE)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'الحالة للطلاب: ${_enabled ? 'مفعّلة وتظهر في قسم الدورات' : 'متوقفة عن الطلاب'} • ${_paid ? 'مدفوعة (VIP / النظام الآخر)' : 'مجانية لجميع الطلاب'}',
                        style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('تفعيل الدورات التفاعلية للطلاب', style: TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: const Text('عند الإيقاف تبقى مفتوحة للأدمن دائماً وتُخفى/تتوقف للطلاب.'),
                        activeThumbColor: LamhahColors.navy,
                        value: _enabled,
                        onChanged: (v) => _save(enabled: v),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text('جعل الدورات التفاعلية مدفوعة (باقات VIP)', style: TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: const Text('عند التفعيل يتطلب فتحها اشتراكاً فعالاً أو فترة تجربة/اشتراك في النظام الآخر.'),
                        activeThumbColor: Color(0xFF22D3EE),
                        value: _paid,
                        onChanged: (v) => _save(paid: v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const EcgMasteryInteractivePage()),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LamhahColors.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.play_circle_filled_rounded, color: Color(0xFF22D3EE)),
                  label: const Text('معاينة الدورة #1: إتقان تخطيط القلب (ECG Mastery)', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
    );
  }
}
