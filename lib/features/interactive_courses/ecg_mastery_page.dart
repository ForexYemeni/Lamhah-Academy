import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/app_core.dart';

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

  // Tab 2: Selected rhythm
  int _selectedRhythmIdx = 0;

  // Tab 3: Interactive Clinical Cases
  int _caseIdx = 0;
  int? _selectedAnswer;
  int _score = 0;
  final Set<int> _answeredCases = {};

  // Tab 4: Flashcards
  int _cardIdx = 0;
  bool _cardFlipped = false;
  final Set<int> _masteredCards = {};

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

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _monitorAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _monitorAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('إتقان تخطيط القلب التفاعلي (ECG Mastery)'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          indicatorColor: LamhahColors.gold,
          labelColor: LamhahColors.gold,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.auto_graph_rounded, size: 18), text: 'المخطط والخوارزمية'),
            Tab(icon: Icon(Icons.monitor_heart_rounded, size: 18), text: 'محاكي ECG الحي'),
            Tab(icon: Icon(Icons.local_hospital_rounded, size: 18), text: 'حالات الطوارئ (5)'),
            Tab(icon: Icon(Icons.style_rounded, size: 18), text: 'بطاقات الاستذكار (10)'),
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
                'assets/images/course_covers/ecg_mastery.png',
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
                        color: LamhahColors.gold,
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
            border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.7), width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: LamhahColors.gold, size: 18),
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
                  'assets/images/ecg/ecg_waveform_guide.png',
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
                child: Icon(Icons.timeline_rounded, color: LamhahColors.gold, size: 18),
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
                labelStyle: TextStyle(color: _selectedRhythmIdx == i ? LamhahColors.gold : LamhahColors.navy),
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
            border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'بطاقة المقارنة البصرية للنظم الستة:',
                style: TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset('assets/images/ecg/ecg_rhythms_chart.png', width: double.infinity, fit: BoxFit.cover),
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
            border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.7)),
          ),
          child: Row(
            children: [
              const Icon(Icons.emoji_events_rounded, color: LamhahColors.gold),
              const SizedBox(width: 8),
              Text(
                'الحالة ${_caseIdx + 1} من ${_cases.length}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Text(
                'النقاط: $_score / ${_cases.length}',
                style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 14),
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
                  icon: const Icon(Icons.arrow_forward_rounded, color: LamhahColors.gold),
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
            color: LamhahColors.gold,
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
              border: Border.all(color: LamhahColors.gold, width: 1.6),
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
                    color: _cardFlipped ? LamhahColors.navy : LamhahColors.gold,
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
                icon: Icon(mastered ? Icons.check_circle_rounded : Icons.star_border_rounded, color: LamhahColors.gold),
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
