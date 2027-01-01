import 'ecg_v2_models.dart';

/// All 13 imported ECG images from Google Drive (`ECG_Mastery_13_Images_Arabic_Pack.zip`),
/// inspected, classified, scientifically annotated, and mapped to the 12-module curriculum.
const List<EcgV2AtlasImage> ecgV2AtlasImages = [
  EcgV2AtlasImage(
    index: 1,
    assetPath: 'assets/images/ecg_v2/01_electrode_placement.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/01_electrode_placement.webp',
    titleAr: 'مواضع أقطاب تخطيط القلب 12 اشتقاقاً (12-Lead Electrode Placement)',
    categoryAr: 'التجهيز ووضع الأقطاب',
    moduleNumber: 2,
    scientificExplanationAr:
        'توضح هذه اللوحة التوزيع التشريحي الدقيق للأقطاب الصدرية الستة (V1–V6) وأقطاب الأطراف الأربعة (RA, LA, RL, LL).\n'
        '• V1: المسافة الوربية الرابعة على الحافة اليمنى لعظم القص.\n'
        '• V2: المسافة الوربية الرابعة على الحافة اليسرى لعظم القص.\n'
        '• V3: في المنتصف تماماً بين V2 و V4.\n'
        '• V4: المسافة الوربية الخامسة على خط منتصف الترقوة الأيسر (MCL).\n'
        '• V5: على نفس المستوى الأفقي لـ V4 عند الخط الإبطي الأمامي الأيسر.\n'
        '• V6: على نفس المستوى الأفقي لـ V4 عند الخط الإبطي المتوسط الأيسر.',
    keyMeasurementsAr: [
      'أقطاب الأطراف: RA أحمر (IEC) / أبيض (AHA)، LA أصفر (IEC) / أسود (AHA)، LL أخضر (IEC) / أحمر (AHA)، RL أسود (أرضي).',
      'وضع V1–V2 في المسافة الوربية الثانية بدلاً من الرابعة يُحدث تشوهاً كاذباً يشبه نمط Brugada أو احتشاءً أمامياً قديماً.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: يجب دائماً التحقق من نظام الألوان المعتمد في جهازك (الأوروبي IEC أم الأمريكي AHA) وعدم الاعتماد على اللون وحده بل على الرمز (RA/LA/RL/LL).',
  ),
  EcgV2AtlasImage(
    index: 2,
    assetPath: 'assets/images/ecg_v2/02_bedside_monitor.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/02_bedside_monitor.webp',
    titleAr: 'شاشة المراقبة السريرية (ECG + SpO2 + EtCO2 + NIBP)',
    categoryAr: 'المراقبة السريرية والطوارئ',
    moduleNumber: 12,
    scientificExplanationAr:
        'تُبيّن شاشة المراقبة متعددة المعلمات (Multiparameter Bedside Monitor) التكامل الحيوي بين النظم القلبي الكهربائي (Lead II)، وتشبع الأكسجين المحيطي (SpO2)، وموجة ثاني أكسيد الكربون الزفيري (Capnography — EtCO2)، وضغط الدم.\n'
        '• في الإنعاش القلبي الرئوي (ACLS)، يُعد ارتفاع EtCO2 المفاجئ فوق 35–40 mmHg أول مؤشر موثوق على عودة الدوران التلقائي (ROSC).',
    keyMeasurementsAr: [
      'معدل النبض الطبيعي للبالغين: 60–100 نبضة/دقيقة.',
      'SpO2 الطبيعي: 95–100% (و 88–92% في مرضى COPD المحتبسين لـ CO2).',
      'EtCO2 الطبيعي: 35–45 mmHg.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: لا تُشخّص STEMI من شاشة المراقبة ذات الاشتقاق الواحد أبداً؛ لأن فلاتر شاشة المراقبة تشوّه قطعة ST — يجب دائماً إجراء تخطيط 12 اشتقاقاً معيارياً.',
  ),
  EcgV2AtlasImage(
    index: 3,
    assetPath: 'assets/images/ecg_v2/03_twelve_lead_simulator.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/03_twelve_lead_simulator.webp',
    titleAr: 'محاكاة تخطيط القلب الكامل 12 اشتقاقاً (12-Lead Layout)',
    categoryAr: 'مختبر المحاكاة',
    moduleNumber: 12,
    scientificExplanationAr:
        'يعرض التخطيط القياسي ذو 12 اشتقاقاً النشاط الكهربائي للقلب من 12 زاوية مختلفة: 6 اشتقاقات طرفية في المستوى الجبهي (I, II, III, aVR, aVL, aVF) و 6 اشتقاقات صدرية في المستوى الأفقي (V1–V6)، مع شريط نظم سفلي مستمر (عادة Lead II) لتقييم الانتظام وموجات P.',
    keyMeasurementsAr: [
      'السرعة المعيارية لورق التخطيط: 25 mm/sec.',
      'المعايرة المعيارية للجهد: 10 mm/mV (مربعان كبيران = 1 mV).',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: تحقق دائماً من علامة المعايرة (Calibration Box: ارتفاع 10 mm وعرض 5 mm) قبل الحكم على تضخم البطينين (LVH) أو انخفاض الجهد.',
  ),
  EcgV2AtlasImage(
    index: 4,
    assetPath: 'assets/images/ecg_v2/04_electrode_body_map.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/04_electrode_body_map.webp',
    titleAr: 'خريطة الجسم ومناطق النظر الكهربائي للاشتقاقات',
    categoryAr: 'التجهيز ووضع الأقطاب',
    moduleNumber: 2,
    scientificExplanationAr:
        'تربط هذه الخريطة بين المواقع التشريحية على الصدر وبين جدران البطين الأيسر التي يراقبها كل اشتقاق، بما في ذلك الاشتقاقات اليمنى (V4R للاحتشاء البطيني الأيمن) والخلفية (V7–V9 للاحتشاء الخلفي).',
    keyMeasurementsAr: [
      'الاشتقاقات السفلية: II, III, aVF.',
      'الاشتقاقات الحاجزية والأمامية: V1–V4.',
      'الاشتقاقات الجانبية: I, aVL, V5, V6.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: في كل احتشاء سفلي (II, III, aVF) يجب فوراً تسجيل اشتقاق V4R لاستبعاد احتشاء البطين الأيمن قبل إعطاء النيتروجليسرين.',
  ),
  EcgV2AtlasImage(
    index: 5,
    assetPath: 'assets/images/ecg_v2/05_basic_rhythm_atlas.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/05_basic_rhythm_atlas.webp',
    titleAr: 'أطلس النظم الأساسية والحرجة (NSR, AF, Flutter, SVT, PVC, VT, VF, Torsades, STEMI)',
    categoryAr: 'أطلس اضطرابات النظم',
    moduleNumber: 5,
    scientificExplanationAr:
        'مرجع بصري شامل للمقارنة المباشرة بين النظم الجيبي الطبيعي (NSR) واضطرابات النظم فوق البطينية (AFib، AFlutter، SVT) والبطينية المهددة للحياة (VT، VF، Torsades de Pointes) بالإضافة إلى ارتفاع قطعة ST الحاد (STEMI).',
    keyMeasurementsAr: [
      'AFib: عدم انتظام غير منتظم (Irregularly Irregular) مع غياب موجات P واستبدالها بموجات رجفانية f.',
      'AFlutter: موجات أسنان المنشار (Sawtooth) بمعدل أذيني ~300/دقيقة.',
      'VT: مركبات QRS عريضة (>120 ms) ومنتظمة بمعدل >100/دقيقة.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: أي تسرع بمركب QRS عريض ومنتظم يُعامل سريرياً على أنه تسرع بطيني (VT) حتى يثبت العكس (قاعدة السلامة الذهبية في الطوارئ).',
  ),
  EcgV2AtlasImage(
    index: 6,
    assetPath: 'assets/images/ecg_v2/06_systematic_interpretation.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/06_systematic_interpretation.webp',
    titleAr: 'منهج القراءة المنهجية السريرية ومقاييس PR و QRS و QTc',
    categoryAr: 'القراءة المنهجية والقياسات',
    moduleNumber: 3,
    scientificExplanationAr:
        'تُقدّم هذه اللوحة خوارزمية القراءة المنهجية ذات الخطوات السبع لمنع إغفال أي علامة خطرة: (1) المعايرة والسرعة، (2) معدل النبض، (3) الانتظام، (4) موجة P وعلاقتها بـ QRS، (5) فترة PR، (6) عرض ومحور QRS، (7) قطعة ST وموجة T وفترة QTc.',
    keyMeasurementsAr: [
      'فترة PR الطبيعية: 120–200 ms (3–5 مربعات صغيرة).',
      'عرض QRS الطبيعي: < 120 ms (أقل من 3 مربعات صغيرة).',
      'QTc الطبيعي: < 450 ms للرجال، < 460 ms للنساء (و > 500 ms خطر عالٍ لـ Torsades).',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: معادلة Bazett (QTc = QT / √RR) قد تُبالغ في تقدير QTc عند النبض السريع (>100)، ويُفضّل عندها معادلة Fridericia أو Framingham.',
  ),
  EcgV2AtlasImage(
    index: 7,
    assetPath: 'assets/images/ecg_v2/07_ecg_wave_anatomy.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/07_ecg_wave_anatomy.webp',
    titleAr: 'تشريح موجات ECG وعلاقتها بالنشاط الكهربائي للقلب',
    categoryAr: 'الفيزيولوجيا الكهربائية والموجات',
    moduleNumber: 1,
    scientificExplanationAr:
        'تربط هذه اللوحة كل موجة على شريط التخطيط بحدثها الفيزيولوجي الدقيق:\n'
        '• موجة P: إزالة استقطاب الأذينين (الأيمن أولاً ثم الأيسر).\n'
        '• قطعة PR: التأخير الفسيولوجي في العقدة الأذينية البطينية (AV Node) للسماح بامتلاء البطينين.\n'
        '• مركب QRS: إزالة استقطاب البطينين السريعة.\n'
        '• قطعة ST وموجة T: إعادة استقطاب البطينين (تتأثر فوراً بنقص التروية والشوارد).',
    keyMeasurementsAr: [
      'موجة P الطبيعية: عرضها < 120 ms وارتفاعها < 2.5 mm في Lead II.',
      'موجة U: قد تظهر بعد موجة T وتصبح بارزة جداً في نقص البوتاسيوم (Hypokalemia).',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: إعادة استقطاب الأذينين تحدث في نفس توقيت مركب QRS ولذلك لا تُرى عادة لأنها مخفية خلف الجهد العالي لـ QRS.',
  ),
  EcgV2AtlasImage(
    index: 8,
    assetPath: 'assets/images/ecg_v2/08_stemi_territories.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/08_stemi_territories.webp',
    titleAr: 'خريطة مناطق الاحتشاء القلبي والشرايين التاجية المسؤولة',
    categoryAr: 'نقص التروية والاحتشاء (ACS/STEMI)',
    moduleNumber: 8,
    scientificExplanationAr:
        'تُوضح العلاقة التشريحية الدقيقة بين الاشتقاقات المتجاورة والشريان التاجي المسدود:\n'
        '• V1–V4 (أمامي/حاجزي): الشريان الأمامي النازل الأيسر (LAD).\n'
        '• I, aVL, V5, V6 (جانبي): الشريان المنعطف الأيسر (LCx) أو الفرع القطري لـ LAD.\n'
        '• II, III, aVF (سفلي): الشريان التاجي الأيمن (RCA في 80–85% من البشر) أو LCx.',
    keyMeasurementsAr: [
      'ارتفاع ST في aVR ≥ 1 mm مع انخفاض ST منتشر في ≥ 6 اشتقاقات يُنذر بانسداد الجذع الأيسر (LMCA) أو مرض ثلاثة شرايين.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: معايير STEMI الحديثة (ESC/AHA Fourth Universal Definition) تشترط ارتفاع ST في اشتقاقين متجاورين: ≥ 2 mm في V2–V3 للرجال ≥ 40 سنة (≥ 2.5 mm لمن < 40 سنة، و ≥ 1.5 mm للنساء)، و ≥ 1 mm في باقي الاشتقاقات.',
  ),
  EcgV2AtlasImage(
    index: 9,
    assetPath: 'assets/images/ecg_v2/09_conduction_pathway.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/09_conduction_pathway.webp',
    titleAr: 'مسار التوصيل الكهربائي الزمني وتزامنه مع شريط التخطيط',
    categoryAr: 'الفيزيولوجيا الكهربائية والموجات',
    moduleNumber: 1,
    scientificExplanationAr:
        'تتبع سرعة انتقال الإشارة الكهربائية من العقدة الجيبية (SA Node) عبر المسالك بين العقدية إلى العقدة الأذينية البطينية (AV Node) ثم حزمة هيس (Bundle of His) والغصنين الأيمن والأيسر وألياف بوركنجي السريعة جداً (4 m/s) لتأمين انقباض بطيني متزامن.',
    keyMeasurementsAr: [
      'معدل الإطلاق الذاتي: SA Node (60–100/دقيقة)، AV Junction (40–60/دقيقة)، ألياف بوركنجي البطينية (20–40/دقيقة).',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: التأخير في العقدة AV هو الذي يمنع انتقال الرجفان الأذيني السريع (400–600 نبضة/دقيقة) مباشرة إلى البطينين.',
  ),
  EcgV2AtlasImage(
    index: 10,
    assetPath: 'assets/images/ecg_v2/10_conduction_system.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/10_conduction_system.webp',
    titleAr: 'تشريح نظام التوصيل القلبي: العقدة الجيبية وحزمة هيس وفروعها',
    categoryAr: 'الفيزيولوجيا الكهربائية والموجات',
    moduleNumber: 1,
    scientificExplanationAr:
        'تفصّل البنية التشريحية لنظام التوصيل داخل عضلة القلب، بما في ذلك انقسام الغصن الأيسر (LBB) إلى حزيمة أمامية علوية (LAF) وحزيمة خلفية سفلية (LPF)، وهو ما يفسّر ظهور إحصار الحزيمات (Fascicular Blocks) وانحراف المحور الكهربائي.',
    keyMeasurementsAr: [
      'التروية الدموية: الشريان التاجي الأيمن (RCA) يروّي العقدة SA في ~60% والعقدة AV في ~85–90% من الناس.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: هذا يفسر لماذا يترافق الاحتشاء السفلي (انسداد RCA) بكثرة مع بطء القلب الجيبي وإحصار AV بدرجاته.',
  ),
  EcgV2AtlasImage(
    index: 11,
    assetPath: 'assets/images/ecg_v2/11_normal_ecg_intervals.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/11_normal_ecg_intervals.webp',
    titleAr: 'الموجات والفترات والقطع الطبيعية على شبكة ورق ECG',
    categoryAr: 'القراءة المنهجية والقياسات',
    moduleNumber: 3,
    scientificExplanationAr:
        'تُوضح القيم الزمنية والجهدية الدقيقة على شبكة ورق ECG القياسية:\n'
        '• المربع الصغير (1 mm): 0.04 ثانية (40 ms) أفقياً، و 0.1 mV عمودياً.\n'
        '• المربع الكبير (5 mm = 5 مربعات صغيرة): 0.20 ثانية (200 ms) أفقياً، و 0.5 mV عمودياً.\n'
        '• كل 5 مربعات كبيرة = 1.0 ثانية كاملة (300 مربع كبير = دقيقة واحدة).',
    keyMeasurementsAr: [
      'حساب النبض للنظم المنتظم: 300 ÷ عدد المربعات الكبيرة بين R–R (أو 1500 ÷ عدد المربعات الصغيرة).',
      'حساب النبض للنظم غير المنتظم: عدد مركبات QRS في 6 ثوانٍ (30 مربعاً كبيراً) × 10.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: فرّق دائماً بين «الفترة Interval» التي تشمل موجة + قطعة (مثل PR Interval)، وبين «القطعة Segment» وهي الخط المستوي بين موجتين (مثل ST Segment).',
  ),
  EcgV2AtlasImage(
    index: 12,
    assetPath: 'assets/images/ecg_v2/12_stemi_localization.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/12_stemi_localization.webp',
    titleAr: 'دليل توطين STEMI والتغيرات الانعكاسية (Reciprocal Changes)',
    categoryAr: 'نقص التروية والاحتشاء (ACS/STEMI)',
    moduleNumber: 8,
    scientificExplanationAr:
        'يُعد وجود الانخفاض الانعكاسي لقطعة ST (Reciprocal ST Depression) في الاشتقاقات المقابلة أقوى دليل تأكيدي على أن ارتفاع ST ناتج عن احتشاء قلبي حاد حقيقي (STEMI) وليس التهاب تأمور (Pericarditis) أو إعادة استقطاب مبكرة.\n'
        '• في الاحتشاء السفلي (II, III, aVF): يظهر انخفاض انعكاسي مبكر جداً في aVL و I.\n'
        '• في الاحتشاء الخلفي الحقيقي: يظهر انخفاض ST أفقي مع موجة R عالية في V1–V3 (كصورة مرآة للاحتشاء الخلفي في V7–V9).',
    keyMeasurementsAr: [
      'إذا كان ارتفاع ST في III أكبر من II مع انخفاض في I و aVL ← يُرجّح انسداد الشريان التاجي الأيمن (RCA).',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: في وجود إحصار الغصن الأيسر (LBBB) أو ناظم خطى بطيني، نُطبّق معايير Sgarbossa المعدّلة (Smith-Modified Sgarbossa Criteria) لتشخيص STEMI.',
  ),
  EcgV2AtlasImage(
    index: 13,
    assetPath: 'assets/images/ecg_v2/13_rhythm_strips.webp',
    supabaseTargetPath: 'course-media/ecg-mastery-v2/13_rhythm_strips.webp',
    titleAr: 'شرائط النظم الحرجة: الرجفان الأذيني (AFib) والتسرع البطيني (VT) والرجفان البطيني (VF)',
    categoryAr: 'أطلس اضطرابات النظم',
    moduleNumber: 6,
    scientificExplanationAr:
        'مقارنة سريرية مباشرة بين ثلاثة من أهم النظم التي يواجهها الممارس في الطوارئ والعناية المركزة:\n'
        '• الرجفان الأذيني (AFib): غياب P، عدم انتظام تام في R–R، خطر الخثرات والسكتة (تقييم CHA2DS2-VASc).\n'
        '• التسرع البطيني (VT): QRS عريض منتظم؛ إذا كان المريض غير مستقر ← تقويم نظم كهربائي متزامن فوراً، وإذا كان بلا نبض ← إزالة رجفان غير متزامن (Defibrillation) + CPR.\n'
        '• الرجفان البطيني (VF): نشاط كهربائي فوضوي بلا مركبات QRS ولا نتاج قلبي ← إزالة رجفان فورية + CPR عالي الجودة.',
    keyMeasurementsAr: [
      'الصدمة الكهربائية في VF / Pulseless VT: ثنائية الطور 120–200 جول غير متزامنة فوراً دون تأخير.',
    ],
    accuracyReviewNoteAr:
        'مراجعة علمية: افحص المريض والنبض السباتي دائماً (Treat the patient, not just the monitor) لاستبعاد التداخل الحركي (Artifact) الذي قد يشبه VF.',
  ),
];
