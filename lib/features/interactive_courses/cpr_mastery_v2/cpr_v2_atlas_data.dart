import 'cpr_v2_models.dart';

/// All 12 imported CPR images from `assets/images/cpr_v2/`,
/// scientifically annotated and mapped to the 10-module curriculum.
const List<CprV2AtlasImage> cprV2AtlasImages = [
  CprV2AtlasImage(
    index: 1,
    assetPath: 'assets/images/cpr_v2/01_chain_of_survival.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/01_chain_of_survival.webp',
    titleAr: 'سلسلة البقاء (Chain of Survival)',
    categoryAr: 'أساسيات الإنعاش',
    moduleNumber: 1,
    scientificExplanationAr:
        'توضح هذه اللوحة الحلقات الخمس لسلسلة البقاء التي تحدد فرص النجاة من التوقف القلبي.\n'
        '• الحلقة 1: التعرف المبكر على التوقف وطلب المساعدة.\n'
        '• الحلقة 2: بدء CPR عالي الجودة فوراً.\n'
        '• الحلقة 3: الصدمة المبكرة (AED) خلال 3-5 دقائق.\n'
        '• الحلقة 4: الرعاية المتقدمة (ACLS).\n'
        '• الحلقة 5: الرعاية بعد ROSC والتعافي.',
    keyMeasurementsAr: [
      'كل دقيقة تأخير في الصدمة تخفض البقاء 7-10%.',
      'CPR من متفرج + AED مبكر يضاعفان البقاء 3-4 أضعاف.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: سلسلة البقاء ليست خطاً بل حلقات متكاملة — كسر أي حلقة يهدم النجاة.',
  ),
  CprV2AtlasImage(
    index: 2,
    assetPath: 'assets/images/cpr_v2/02_chest_compression_point.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/02_chest_compression_point.webp',
    titleAr: 'نقطة الضغط الصدري الصحيحة',
    categoryAr: 'جودة الضغطات',
    moduleNumber: 1,
    scientificExplanationAr:
        'توضح هذه اللوحة نقطة الضغط الصحيحة: منتصف عظمة القص (Lower Half of Sternum) مع وضعية اليدين والذراعين.\n'
        '• اليدان متعانقتان على منتصف القص.\n'
        '• الذراعان عموديتان على الصدر.\n'
        '• الظهر مستقيم والكتفان فوق اليدين.\n'
        '• الضغط من الوركين لا من الذراعين.',
    keyMeasurementsAr: [
      'السرعة: 100-120/دقيقة.',
      'العمق: 5-6 سم للبالغ.',
      'الارتداد: كامل دون اتكاء.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: الضغط على الأضلاع أو البطن يسبب إصابات كبدية وكسوراً — التزم بمنتصف القص.',
  ),
  CprV2AtlasImage(
    index: 3,
    assetPath: 'assets/images/cpr_v2/03_airway_opening.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/03_airway_opening.webp',
    titleAr: 'فتح مجرى الهواء (Head Tilt-Chin Lift)',
    categoryAr: 'مجرى الهواء',
    moduleNumber: 7,
    scientificExplanationAr:
        'توضح هذه اللوحة تقنية فتح مجرى الهواء: إمالة الرأس للخلف ورفع الذقن.\n'
        '• اليد على الجبهة تميل الرأس للخلف.\n'
        '• أصابع اليد الأخرى ترفع الذقن من العظم.\n'
        '• اللسان يبتعد عن الجدار الخلفي للحلق.\n'
        '• عند إصابة رقبة: Jaw Thrust دون إمالة.',
    keyMeasurementsAr: [
      'OPA: من زاوية الفم للأذن.',
      'النفخة: 500-600 مل خلال ثانية.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: اللسان هو العائق الأول لمجرى الهواء — فتح المجرى يزيله قبل أي وسيلة.',
  ),
  CprV2AtlasImage(
    index: 4,
    assetPath: 'assets/images/cpr_v2/04_aed_pads_placement.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/04_aed_pads_placement.webp',
    titleAr: 'مواضع أقطاب AED على الصدر',
    categoryAr: 'جهاز AED',
    moduleNumber: 4,
    scientificExplanationAr:
        'توضح هذه اللوحة المواضع القياسية لأقطاب AED:\n'
        '• القطب العلوي الأيمن: تحت الترقوة اليمنى.\n'
        '• القطب السفلي الأيسر: جانب الصدر الأيسر أسفل الإبط.\n'
        '• المواضع البديلة: أمامي-خلفي عند وجود ناظم قلب.\n'
        '• الجلد الجاف تماماً قبل اللصق.',
    keyMeasurementsAr: [
      'طاقة البالغ: 120-200J.',
      'طاقة الطفل: 50J.',
      'بعيداً عن ناظم القلب 8 سم.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: الأقطاب على جلد رطب أو مغطى بالشعر تعطي قراءة خاطئة — جفف واحلق.',
  ),
  CprV2AtlasImage(
    index: 5,
    assetPath: 'assets/images/cpr_v2/05_bls_adult_algorithm.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/05_bls_adult_algorithm.webp',
    titleAr: 'خوارزمية BLS للبالغين',
    categoryAr: 'خوارزميات الإنعاش',
    moduleNumber: 2,
    scientificExplanationAr:
        'توضح هذه اللوحة خوارزمية BLS للبالغين خطوة بخطوة:\n'
        '• فحص الاستجابة ثم التنفس والنبض (10 ثوانٍ).\n'
        '• 30 ضغطة ثم نفختان (30:2).\n'
        '• AED فور توفره: تحليل ثم صدمة إن وُصيت.\n'
        '• بعد الصدمة: ضغطات دقيقتين دون فحص نبض.',
    keyMeasurementsAr: [
      'النسبة: 30:2.',
      'الانقطاع: أقل من 10 ثوانٍ.',
      'التبديل: كل دقيقتين.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: الأولوية للضغطات (C-A-B) — لا تبدأ بالتهوية.',
  ),
  CprV2AtlasImage(
    index: 6,
    assetPath: 'assets/images/cpr_v2/06_shockable_algorithm.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/06_shockable_algorithm.webp',
    titleAr: 'خوارزمية النظم القابلة للصدمة (VF/pVT)',
    categoryAr: 'خوارزميات ACLS',
    moduleNumber: 5,
    scientificExplanationAr:
        'توضح هذه اللوحة دورة النظم القابلة للصدمة:\n'
        '• صدمة ثم ضغطات دقيقتين ثم صدمة.\n'
        '• إبينفرين 1mg كل 3-5 دقائق.\n'
        '• أميودارون 300mg ثم 150mg.\n'
        '• مغنيسيوم عند تورساد دي بوانت.',
    keyMeasurementsAr: [
      'الصدمة: 120-200J.',
      'الإبينفرين: 1mg كل 3-5 دقائق.',
      'الأميودارون: 300mg ثم 150mg.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: الصدمة المبكرة أقوى من أي دواء — لا تؤخرها.',
  ),
  CprV2AtlasImage(
    index: 7,
    assetPath: 'assets/images/cpr_v2/07_nonshockable_algorithm.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/07_nonshockable_algorithm.webp',
    titleAr: 'خوارزمية النظم غير القابلة للصدمة (Asystole/PEA)',
    categoryAr: 'خوارزميات ACLS',
    moduleNumber: 5,
    scientificExplanationAr:
        'توضح هذه اللوحة خوارزمية النظم غير القابلة للصدمة:\n'
        '• لا صدمة أبداً.\n'
        '• إبينفرين 1mg مبكراً كل 3-5 دقائق.\n'
        '• البحث الحثيث عن السبب (Hs & Ts).\n'
        '• PEA: ابحث عن السبب أولاً.',
    keyMeasurementsAr: [
      'الإبينفرين: مبكراً قدر الإمكان.',
      'لا أميودارون ولا أتروبين.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: الصدمة في Asystole/PEA ضارة وبلا فائدة — لا تُعطى أبداً.',
  ),
  CprV2AtlasImage(
    index: 8,
    assetPath: 'assets/images/cpr_v2/08_resuscitation_drugs.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/08_resuscitation_drugs.webp',
    titleAr: 'جرعات أدوية الإنعاش الأساسية',
    categoryAr: 'أدوية الإنعاش',
    moduleNumber: 6,
    scientificExplanationAr:
        'توضح هذه اللوحة جرعات أدوية الإنعاش الأساسية:\n'
        '• الإبينفرين: 1mg كل 3-5 دقائق.\n'
        '• الأميودارون: 300mg ثم 150mg.\n'
        '• الأتروبين: 1mg لبطء القلب (بحد أقصى 3mg).\n'
        '• المغنيسيوم: 1-2g لتورساد دي بوانت.\n'
        '• الكالسيوم: لفرط البوتاسيوم.',
    keyMeasurementsAr: [
      'إبينفرين أطفال: 0.01mg/kg.',
      'ليدوكائين: 1-1.5mg/kg.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: الإبينفرين هو الدواء الأول في كل الخوارزميات — لا بديل عنه.',
  ),
  CprV2AtlasImage(
    index: 9,
    assetPath: 'assets/images/cpr_v2/09_hs_ts.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/09_hs_ts.webp',
    titleAr: 'الأسباب القابلة للعكس (Hs & Ts)',
    categoryAr: 'الأسباب القابلة للعكس',
    moduleNumber: 8,
    scientificExplanationAr:
        'توضح هذه اللوحة الأسباب القابلة للعكس في التوقف:\n'
        '• Hs: نقص الأكسجة، نقص الحجم، اضطراب البوتاسيوم، انخفاض الحرارة.\n'
        '• Ts: السموم، الدك القلبي، التوتر الصدري، التجلط الإكليلي، التجلط الرئوي.\n'
        '• PEA غير المستجيب: فكر في الدك والتوتر أولاً.',
    keyMeasurementsAr: [
      'فرط البوتاسيوم: كالسيوم أولاً.',
      'التوتر: فك ضغط بالإبرة.',
      'الصمة: حالّات تجلط.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: PEA عرض وليس تشخيصاً — السبب هو العلاج.',
  ),
  CprV2AtlasImage(
    index: 10,
    assetPath: 'assets/images/cpr_v2/10_team_roles.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/10_team_roles.webp',
    titleAr: 'أدوار فريق الإنعاش الستة',
    categoryAr: 'فرق الإنعاش',
    moduleNumber: 9,
    scientificExplanationAr:
        'توضح هذه اللوحة أدوار فريق الإنعاش الستة:\n'
        '• القائد: ينسق ويتخذ القرارات.\n'
        '• الضاغط: 100-120/دقيقة بعمق 5-6 سم.\n'
        '• مجرى الهواء: يفتح ويهوّي ويراقب EtCO2.\n'
        '• المراقبة/AED: يحلل ويصدم.\n'
        '• الأدوية: يفتح IV/IO ويجهز الأدوية.\n'
        '• المسجل: يضبط المؤقت ويوثق.',
    keyMeasurementsAr: [
      'التبديل: كل دقيقتين.',
      'التواصل: مغلق دائماً.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: القائد لا يضغط الصدر — دوره التفكير والتنسيق فقط.',
  ),
  CprV2AtlasImage(
    index: 11,
    assetPath: 'assets/images/cpr_v2/11_etco2_monitor.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/11_etco2_monitor.webp',
    titleAr: 'مراقبة EtCO2 أثناء الإنعاش',
    categoryAr: 'المراقبة السريرية',
    moduleNumber: 7,
    scientificExplanationAr:
        'توضح هذه اللوحة شاشة مراقبة EtCO2 أثناء الإنعاش:\n'
        '• أقل من 10 mmHg: ضغطات غير فعالة.\n'
        '• 10-20 mmHg: ضغطات مقبولة.\n'
        '• ارتفاع مفاجئ فوق 35-40: ROSC.\n'
        '• الكابنوغرافيا الموجية أفضل من الرقمية.',
    keyMeasurementsAr: [
      'الطبيعي: 35-45 mmHg.',
      'أثناء CPR الفعال: 10-20 mmHg.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: EtCO2 هو مقياس جودة الضغطات اللحظي — راقبه باستمرار.',
  ),
  CprV2AtlasImage(
    index: 12,
    assetPath: 'assets/images/cpr_v2/12_post_rosc_care.webp',
    supabaseTargetPath: 'course-media/cpr-mastery-v2/12_post_rosc_care.webp',
    titleAr: 'الرعاية بعد عودة الدوران (Post-ROSC)',
    categoryAr: 'ما بعد ROSC',
    moduleNumber: 10,
    scientificExplanationAr:
        'توضح هذه اللوحة الرعاية بعد عودة الدوران التلقائي:\n'
        '• تأمين مجرى الهواء والأكسجة (SpO2 94-98%).\n'
        '• الضغط: متوسط 65 mmHg (نورإبينفرين).\n'
        '• تخطيط 12 اشتقاقاً لاكتشاف STEMI.\n'
        '• التبريد العلاجي (TTM) 32-36 درجة لمدة 24 ساعة.',
    keyMeasurementsAr: [
      'TTM: 32-36 درجة / 24 ساعة.',
      'SpO2: 94-98%.',
      'متوسط الضغط: 65 mmHg.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: TTM يحسن النجاة العصبية — لا تؤخره، والحكم على الإنذار بعد 72 ساعة.',
  ),
];
