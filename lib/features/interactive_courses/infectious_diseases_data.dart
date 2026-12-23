// Course 8 Part 1: 10 Comprehensive Infectious Diseases & Antimicrobial Mastery Modules
const List<Map<String, dynamic>> kInfectiousModules = [
  {
    "id": "id1",
    "title": "الوحدة 01: أساسيات الأمراض المعدية والاستجابة المناعية (Basic Principles & Host Defense)",
    "duration": "50 دقيقة",
    "reference": "Mandell's Principles & Practice of Infectious Diseases & Sepsis-3 (2024)",
    "summary": "المناعة الفطرية والمكتسبة، تصنيف الكائنات الممرضة، فرضيات Koch والفرق بين Colonization وInfection، أنماط الحمى (Typhoid, Malaria, Brucella)، مؤشرات الالتهاب (WBC, CRP, ESR, Procalcitonin)، وتعريفات Sepsis-3.",
    "lessons": [
      {
        "heading": "1. المناعة الفطرية مقابل المكتسبة وتصنيف الممرضات",
        "body": "المناعة الفطرية (Innate) سريعة غير نوعية (الجلد، العدلات Neutrophils، البالعات، المتممة Complement). المكتسبة (Adaptive) نوعية ذات ذاكرة (الخلايا التائية T-cells للفيروسات والفطريات داخل الخلوية، والخلايا البائية B-cells والأجسام المضادة للبكتيريا المحفظة). تصنّف الممرضات إلى: بكتيريا (Gram+ / Gram- / Atypical)، فيروسات، فطريات (Yeasts & Molds)، وطفيليات (Protozoa & Helminths)."
      },
      {
        "heading": "2. Colonization vs Infection وأنماط الحمى",
        "body": "الاستعمار (Colonization) هو وجود ميكروب دون أذية نسيجية (لا يُعالج بمضادات حيوية!)، بينما العدوى (Infection) غزو وتكاثر مع استجابة التهابية. أنماط الحمى: 1) سلمية صاعدة مع تباطؤ نبض نسبي (Typhoid — Faget Sign)، 2) دورية كل 48 ساعة (P. vivax/ovale) أو 72 ساعة (P. malariae) أو غير منتظمة (P. falciparum)، 3) متموجة ليلية مع تعرق غزير (Brucellosis)، 4) متناوبة أسابيع (Pel-Ebstein في هودجكن)."
      },
      {
        "heading": "3. مؤشرات الالتهاب وتعريفات Sepsis-3",
        "body": "WBC الطبيعي 4–11×10^9/L (> 12 أو < 4 = علامة خطر). CRP يرتفع سريعاً في الالتهاب الحاد. Procalcitonin (PCT): < 0.1 ng/mL طبيعي، > 0.5 ng/mL يرجّح عدوى بكتيرية، > 2.0 ng/mL يرجّح إنتاناً بكتيرياً شديداً ويُستخدم لتوجيه إيقاف المضاد الحيوي. Sepsis-3: خلل أعضاء مهدد للحياة (ارتفاع SOFA ≥ 2) بسبب استجابة مضطربة للعدوى. qSOFA (RR ≥ 22، SBP ≤ 100، GCS < 15) أداة فحص سريعة عند السرير."
      }
    ],
    "comparison_table": {
      "headers": [
        "المؤشر",
        "القيمة المرجعية",
        "دلالة الارتفاع السريري"
      ],
      "rows": [
        [
          "Procalcitonin (PCT)",
          "< 0.1 ng/mL",
          "> 0.5 بكتيري | > 2.0 إنتان شديد"
        ],
        [
          "Lactate",
          "< 2.0 mmol/L",
          "> 2.0 نقص تروية | ≥ 4.0 صدمة شديدة"
        ],
        [
          "qSOFA",
          "0–3 نقاط",
          "≥ 2 ينذر بارتفاع خطر الوفاة وتصعيد ICU"
        ]
      ]
    },
    "clinical_pearls": [
      "لا تعالج الاستعمار البكتيري (Colonization) مثل بيلة جرثومية لا عرضية لدى غير الحامل — يولّد مقاومة MDR!",
      "انخفاض Procalcitonin بنسبة ≥ 80% من ذروته أو < 0.5 ng/mL يدعم إيقاف المضاد الحيوي بأمان (تجربتا SAPS/PRORATA).",
      "تباطؤ النبض النسبي مع الحمى العالية (Faget Sign) علامة كلاسيكية في الحمى التيفية (Typhoid) وLegionella."
    ],
    "red_flags": [
      "ارتفاع SOFA ≥ 2 أو qSOFA ≥ 2 (RR ≥ 22، SBP ≤ 100، تغير وعي GCS < 15).",
      "انخفاض كريات الدم البيضاء WBC < 4,000/µL أو حرارة < 36.0°C (إنتان بارد عالي الوفيات!).",
      "ارتفاع اللاكتات > 2.0 mmol/L رغم ضغط دم طبيعي ظاهرياً (Cryptic Shock)."
    ],
    "quick_check": {
      "question": "أي مؤشر مخبري مما يلي هو الأكثر نوعية للتمييز بين العدوى البكتيرية الجهازية والالتهاب الفيروسي وتوجيه مدة المضاد الحيوي؟",
      "options": [
        "ESR",
        "Procalcitonin (PCT)",
        "الهيموغلوبين",
        "الصوديوم"
      ],
      "correct_index": 1,
      "explanation": "Procalcitonin يرتفع نوعياً في العدوى البكتيرية (> 0.5 ng/mL) ويساعد في تقليل الاستخدام المفرط للمضادات."
    }
  },
  {
    "id": "id2",
    "title": "الوحدة 02: المضادات الحيوية ومقاومة المضادات (Antibiotics & AMR)",
    "duration": "55 دقيقة",
    "reference": "Sanford Guide to Antimicrobial Therapy (2024) & IDSA AMR Guidance",
    "summary": "تصنيف المضادات حسب آلية العمل، البيتالاكتام (الجيل 1–5)، Vancomycin بـ AUC/MIC، الأمينوغليكوزيدات، الفلوروكينولونات، Stewardship، بكتيريا MDR (MRSA, VRE, ESBL, CRE)، وPK/PD.",
    "lessons": [
      {
        "heading": "1. تصنيف المضادات حسب آلية العمل وPK/PD",
        "body": "• مثبطات جدار الخلية (قاتلة Bactericidal): Penicillins، Cephalosporins (الجيل 1 Cefazolin لـ Gram+، 2 Cefuroxime، 3 Ceftriaxone لـ Gram-، 4 Cefepime واسع + Pseudomonas، 5 Ceftaroline يشمل MRSA)، Carbapenems (Meropenem لـ ESBL)، Vancomycin.\n• مثبطات البروتين: Aminoglycosides (30S، قاتلة تعتمد على التركيز — جرعة يومية واحدة)، Tetracyclines (30S)، Macrolides/Clindamycin/Linezolid (50S).\n• مثبطات DNA/RNA: Fluoroquinolones (تحذيرات FDA: تمزق وتر أخيل، إطالة QT، تمزق الأبهر)، Metronidazole (لاهوائيات)، Rifampicin.\n• PK/PD: بيتالاكتام = Time-dependent (T > MIC) | أمينوغليكوزيدات = Concentration-dependent (Cmax/MIC) | فانكومايسين = AUC/MIC (الهدف 400–600)."
      },
      {
        "heading": "2. مقاومة المضادات (MDR) وبرامج Stewardship",
        "body": "MRSA: يُعالج بـ Vancomycin أو Daptomycin (ممنوع للرئة!) أو Linezolid. ESBL: الخط الأول Carbapenems (Meropenem/Ertapenem). CRE: Ceftazidime-Avibactam أو Meropenem-Vaborbactam. VRE: Linezolid أو Daptomycin. ركائز Stewardship: تضييق الطيف (De-escalation) بعد 48–72 ساعة، التحويل من IV إلى PO، وأقصر مدة فعّالة."
      }
    ],
    "comparison_table": {
      "headers": [
        "الكائن المقاوم (MDR)",
        "الخط العلاجي الأول (IDSA 2024)",
        "ملاحظة سريرية حرجة"
      ],
      "rows": [
        [
          "MRSA",
          "Vancomycin (AUC/MIC 400–600) أو Linezolid",
          "Daptomycin يتعطل بالـ Surfactant (لا يُستخدم للرئة!)"
        ],
        [
          "ESBL (E. coli/Klebsiella)",
          "Meropenem 1g IV q8h أو Ertapenem",
          "تجنب Ceftriaxone وCefepime في تجرثم الدم"
        ],
        [
          "CRE",
          "Ceftazidime-Avibactam أو Cefiderocol",
          "استشارة أمراض معدية (ID Consult) إلزامية"
        ]
      ]
    },
    "clinical_pearls": [
      "هدف جرعة Vancomycin الحديث (IDSA 2020/2024) هو AUC/MIC بين 400–600 لتقليل سمية الكلى مقارنة بـ Trough وحده.",
      "Daptomycin يُعطّل بواسطة Surfactant الرئة — ممنوع استخدامه في الالتهاب الرئوي (Pneumonia)!",
      "الجيل الخامس من السيفالوسبورينات (Ceftaroline) هو السيفالوسبورين الوحيد الفعّال ضد MRSA."
    ],
    "red_flags": [
      "ارتفاع الكرياتينين ≥ 0.3 mg/dL خلال 48 ساعة أثناء Vancomycin + Piperacillin-Tazobactam (خطر سمية كلوية مضاعف!).",
      "إسهال مائي متكرر > 3 مرات/يوم بعد مضاد حيوي واسع الطيف (اشتباه C. difficile!).",
      "إطالة فترة QTc > 500 ms عند الجمع بين Fluoroquinolones أو Macrolides (خطر Torsades de Pointes)."
    ],
    "quick_check": {
      "question": "لماذا يُمنع استخدام Daptomycin لعلاج الالتهاب الرئوي الناتج عن MRSA؟",
      "options": [
        "لأنه يتعطل بواسطة Surfactant الرئوي",
        "لأنه لا يؤثر على MRSA",
        "لأنه يُعطى فموياً فقط",
        "لأنه يرفع السكر"
      ],
      "correct_index": 0,
      "explanation": "الـ Surfactant في الحويصلات الرئوية يرتبط بـ Daptomycin ويبطل فعاليته؛ يُستخدم Linezolid أو Vancomycin بدلاً منه."
    }
  },
  {
    "id": "id3",
    "title": "الوحدة 03: عدوى الجهاز التنفسي والسل (Respiratory Infections & TB)",
    "duration": "55 دقيقة",
    "reference": "IDSA/ATS CAP & HAP/VAP Guidelines & WHO TB Guidelines (2024)",
    "summary": "الالتهاب الرئوي المكتسب من المجتمع CAP ومقياس CURB-65، التهاب الرئة المكتسب من المستشفى HAP/VAP، الالتهاب الرئوي الاستنشاقي، والسل الحساس والمقاوم (MDR-TB).",
    "lessons": [
      {
        "heading": "1. الالتهاب الرئوي المجتمعي (CAP) ومقياس CURB-65",
        "body": "CURB-65: Confusion، Urea > 7 mmol/L (BUN > 19)، RR ≥ 30، BP (< 90/60)، العمر ≥ 65. الدرجة 0–1 (علاج خارجي: Amoxicillin 1g TID أو Doxycycline 100mg BID)، 2 (تنويم: Ceftriaxone 1–2g IV + Azithromycin 500mg)، ≥ 3 (عناية مركزة ICU). المدة القياسية: 5 أيام على الأقل حتى استقرار المريض 48 ساعة."
      },
      {
        "heading": "2. HAP/VAP والسل (TB & MDR-TB)",
        "body": "HAP (≥ 48 ساعة بعد التنويم) وVAP (≥ 48 ساعة بعد التنبيب): تغطية Pseudomonas + MRSA (Cefepime أو Piperacillin-Tazobactam أو Meropenem + Vancomycin/Linezolid) لمدة 7 أيام. السل الحساس (RIPE): شهران (Rifampicin + Isoniazid + Pyrazinamide + Ethambutol) ثم 4 أشهر (R+I) + فيتامين B6 (Pyridoxine) لمنع اعتلال الأعصاب. MDR-TB (مقاومة INH + Rifampicin): نظام BPaLM الفموي لمدة 6 أشهر (Bedaquiline + Pretomanid + Linezolid + Moxifloxacin)."
      }
    ],
    "comparison_table": {
      "headers": [
        "الحالة",
        "العلاج التجريبي الأول",
        "مدة العلاج"
      ],
      "rows": [
        [
          "CAP (داخلي)",
          "Ceftriaxone 1–2g IV + Azithromycin 500mg",
          "5–7 أيام"
        ],
        [
          "HAP / VAP",
          "Cefepime/Pip-Tazo + Vancomycin (أو Linezolid)",
          "7 أيام"
        ],
        [
          "السل الحساس (TB)",
          "RIPE (2 شهر) ← RI (4 أشهر) + Vit B6",
          "6 أشهر"
        ],
        [
          "MDR-TB",
          "BPaLM (Bedaquiline+Pretomanid+Linezolid+Moxi)",
          "6 أشهر (WHO 2024)"
        ]
      ]
    },
    "clinical_pearls": [
      "درجة CURB-65 ≥ 3 تعني معدل وفاة 22–40% وتستدعي تقييم العناية المركزة ICU فوراً.",
      "إعطاء Pyridoxine (Vit B6 25–50 mg/day) مع Isoniazid يمنع اعتلال الأعصاب المحيطية.",
      "المدة القياسية لعلاج VAP غير المختلط هي 7 أيام فقط (لا تطيلها لـ 14 يوماً إلا عند عدم الاستجابة)."
    ],
    "red_flags": [
      "هبوط SpO2 < 90% أو RR ≥ 30 أو صدمة إنتانية في مريض CAP (قبول ICU فوري).",
      "ارتفاع أنزيمات الكبد AST/ALT ≥ 3× مع أعراض (أو ≥ 5× بدون أعراض) أثناء علاج السل RIPE — أوقف الأدوية الكبدية فوراً!",
      "اضطراب تمييز الألوان (أحمر/أخضر) أثناء Ethambutol (التهاب عصب بصري)."
    ],
    "quick_check": {
      "question": "ما هي مدة العلاج القياسية الموصى بها لـ VAP (الالتهاب الرئوي المرتبط بالتهوية) حسب إرشادات IDSA/ATS؟",
      "options": [
        "7 أيام",
        "28 يوماً",
        "يومان فقط",
        "3 أشهر"
      ],
      "correct_index": 0,
      "explanation": "7 أيام كافية تماماً لمعظم حالات HAP/VAP وتقلل خطر المقاومة وC. difficile مقارنة بـ 14 يوماً."
    }
  },
  {
    "id": "id4",
    "title": "الوحدة 04: عدوى الجهاز البولي والتناسلي (UTI & STIs)",
    "duration": "50 دقيقة",
    "reference": "IDSA UTI Guidelines & CDC STI Treatment Guidelines (2021/2024)",
    "summary": "UTI البسيطة والمختلطة، التهاب الحويضة والكلية، CAUTI، الأمراض المنقولة جنسياً (السيلان، الكلاميديا، الزهري وتفسير RPR/TPHA، PID)، وإدارة الشركاء.",
    "lessons": [
      {
        "heading": "1. UTI والتهاب الحويضة والكلية وCAUTI",
        "body": "التهاب المثانة غير المختلط: Nitrofurantoin 100 mg BID (5 أيام) أو Fosfomycin 3g جرعة واحدة (لا يُستخدمان في التهاب الكلية!). التهاب الحويضة والكلية (Pyelonephritis): Ceftriaxone IV أو Ciprofloxacin (7 أيام). CAUTI: إزالة/تبديل القسطرة البولية أهم خطوة مع مزرعة بول قبل المضاد."
      },
      {
        "heading": "2. الأمراض المنقولة جنسياً (STIs — CDC Guidelines)",
        "body": "السيلان (Gonorrhea): Ceftriaxone 500 mg IM جرعة واحدة (1g إذا الوزن ≥ 150 كجم). الكلاميديا (Chlamydia): Doxycycline 100 mg PO BID لمدة 7 أيام (أو Azithromycin 1g في الحمل). الزهري (Syphilis): قرحة غير مؤلمة (أولي) أو طفح راحة اليدين والقدمين (ثانوي) ← Benzathine Penicillin G 2.4 MU IM جرعة واحدة (و3 جرعات أسبوعية للمتأخر). PID: Ceftriaxone + Doxycycline + Metronidazole لمدة 14 يوماً."
      }
    ],
    "comparison_table": {
      "headers": [
        "العدوى",
        "العلاج الأول (CDC/IDSA)",
        "ملاحظة حاسمة"
      ],
      "rows": [
        [
          "Cystitis بسيط",
          "Nitrofurantoin 5d أو Fosfomycin 3g",
          "ممنوعان في Pyelonephritis!"
        ],
        [
          "Gonorrhea",
          "Ceftriaxone 500 mg IM جرعة واحدة",
          "أضف Doxycycline إذا لم تُستبعد Chlamydia"
        ],
        [
          "Syphilis أولي/ثانوي",
          "Benzathine Penicillin G 2.4 MU IM",
          "تفاعل Jarisch-Herxheimer خلال 24 ساعة"
        ]
      ]
    },
    "clinical_pearls": [
      "Nitrofurantoin لا يحقق تركيزاً علاجياً في أنسجة الكلى — ممنوع استخدامه في Pyelonephritis أو CrCl < 30!",
      "في الزهري، ينخفض عيار RPR بمقدار 4 أضعاف بعد العلاج الناجح، بينما يبقى TPHA إيجابياً مدى الحياة.",
      "إزالة القسطرة البولية غير الضرورية هي أقوى وسيلة للوقاية وعلاج CAUTI."
    ],
    "red_flags": [
      "التهاب حويضة وكلية مع انسداد حوضي/حصوة (Obstructive Pyelonephritis) — طوارئ تصريف بولي فوري (Stent/Nephrostomy)!",
      "حامل مصابة بزهري وحساسية للبنسلين — يُجرى إزالة تحسس (Desensitization) لأن البنسلين هو العلاج الوحيد الفعّال للجنين!",
      "ألم حوضي شديد مع حمى وكتلة ملحقات (Tubo-ovarian Abscess في PID)."
    ],
    "quick_check": {
      "question": "ما العلاج الأول الموصى به لعدوى السيلان (Uncomplicated Gonorrhea) وفق إرشادات CDC الحديثة؟",
      "options": [
        "Ceftriaxone 500 mg IM جرعة واحدة",
        "Nitrofurantoin 5 أيام",
        "Acyclovir",
        "Fluconazole"
      ],
      "correct_index": 0,
      "explanation": "رفعت CDC جرعة Ceftriaxone إلى 500 mg IM جرعة واحدة لتجاوز مقاومة السيلان."
    }
  },
  {
    "id": "id5",
    "title": "الوحدة 05: الإنتان والصدمة الإنتانية (Sepsis & Septic Shock)",
    "duration": "55 دقيقة",
    "reference": "Surviving Sepsis Campaign (SSC) International Guidelines (2021/2024)",
    "summary": "تعريفات Sepsis-3، حزمة الساعة الأولى (Hour-1 Bundle) عنصراً بعنصر، إنعاش السوائل 30 mL/kg، Vasopressors (Norepinephrine أولاً)، السيطرة على المصدر Source Control، وDe-escalation.",
    "lessons": [
      {
        "heading": "1. تعريف الصدمة الإنتانية وحزمة الساعة الأولى (Hour-1 Bundle)",
        "body": "الصدمة الإنتانية (Septic Shock): حاجة لـ Vasopressors لإبقاء MAP ≥ 65 + لاكتات > 2 mmol/L رغم السوائل الكافية (وفياتها > 40%). عناصر Hour-1 Bundle الخمسة: 1) قياس Lactate (وإعادته إذا > 2)، 2) سحب مزارع دم × 2 قبل المضاد (دون تأخير المضاد > 45 دقيقة!)، 3) مضاد حيوي واسع الطيف خلال ساعة (كل ساعة تأخير ترفع الوفيات ~7.6%!)، 4) سوائل بلورية متوازنة 30 mL/kg لهبوط الضغط أو Lactate ≥ 4، 5) بدء Norepinephrine إذا بقي MAP < 65."
      },
      {
        "heading": "2. Vasopressors والسيطرة على المصدر (Source Control)",
        "body": "Norepinephrine هو الخط الأول لرفع MAP ≥ 65؛ يُضاف Vasopressin (0.03 U/min) كخط ثانٍ، وHydrocortisone 200 mg/day IV في الصدمة المعندة. السيطرة على المصدر (تصريف خراج، إزالة قسطرة ملوثة، تنضير جراحي) خلال ≤ 6–12 ساعة إلزامية لنجاح العلاج."
      }
    ],
    "comparison_table": {
      "headers": [
        "الخطوة في Hour-1 Bundle",
        "الهدف الرقمي",
        "أثر التأخير"
      ],
      "rows": [
        [
          "مزارع الدم + مضاد واسع",
          "خلال ≤ 60 دقيقة",
          "زيادة الوفيات ~7.6% لكل ساعة تأخير"
        ],
        [
          "إنعاش السوائل",
          "30 mL/kg Crystalloid",
          "نقص تروية وفشل كلوي حاد"
        ],
        [
          "Norepinephrine",
          "إبقاء MAP ≥ 65 mmHg",
          "نقص تروية دماغي وقلبي وكلوي"
        ]
      ]
    },
    "clinical_pearls": [
      "استخدام المحاليل البلورية المتوازنة (Ringer's Lactate / Plasma-Lyte) يقلل الحماض وإصابة الكلى مقارنة بـ Normal Saline الكبير.",
      "زمن الامتلاء الشعيري (CRT) كل 30 دقيقة وانخفاض اللاكتات (Lactate Clearance) هما أفضل دليلي استجابة للإنعاش (تجربة ANDROMEDA-SHOCK).",
      "لا تؤخر المضاد الحيوي بانتظار أشعة مقطعية CT أبداً في الصدمة الإنتانية!"
    ],
    "red_flags": [
      "MAP < 65 mmHg مستمر مع لاكتات ≥ 4.0 mmol/L (صدمة إنتانية مهددة للحياة).",
      "شح البول < 0.5 mL/kg/hr لأكثر من ساعتين مع تبقع جلدي (Mottling) حول الركبتين.",
      "تأخر إعطاء أول جرعة مضاد حيوي أكثر من 60 دقيقة في الصدمة الإنتانية."
    ],
    "quick_check": {
      "question": "ما هي كمية السوائل البلورية الموصى بها في حزمة الساعة الأولى (SSC Hour-1 Bundle) لإنعاش الصدمة الإنتانية أو Lactate ≥ 4؟",
      "options": [
        "30 mL/kg",
        "5 mL/kg",
        "100 mL/kg",
        "لا تُعطى سوائل"
      ],
      "correct_index": 0,
      "explanation": "الجرعة المبدئية المعيارية هي 30 mL/kg من السوائل البلورية المتوازنة مع إعادة التقييم الديناميكي."
    }
  },
  {
    "id": "id6",
    "title": "الوحدة 06: العدوى الجهازية والحميات المدارية (Systemic & Tropical)",
    "duration": "55 دقيقة",
    "reference": "AHA Infective Endocarditis, IDSA Meningitis & WHO Malaria Guidelines",
    "summary": "التهاب الشغاف العدوائي (Duke Criteria)، التهاب السحايا البكتيري وتحليل CSF، التهاب الدماغ الفيروسي (HSV)، الحمى مجهولة السبب FUO، والملاريا وحمى الضنك والتيفوئيد والبروسيلا.",
    "lessons": [
      {
        "heading": "1. التهاب الشغاف (IE) والتهاب السحايا البكتيري",
        "body": "التهاب الشغاف (Modified Duke Criteria): 3 مجموعات مزارع دم قبل المضاد + إيكو (TTE ثم TEE الأدق). العلاج التجريبي: Vancomycin + Ceftriaxone (أو Cefepime). التهاب السحايا البكتيري: CSF (عدلات > 1000، سكر < 40، بروتين > 100). العلاج التجريبي الفوري: Ceftriaxone 2g IV q12h + Vancomycin + Ampicillin 2g IV q4h (إذا العمر > 50 أو مناعي لـ Listeria) + Dexamethasone 0.15 mg/kg قبل أو مع أول جرعة مضاد! وفي التهاب الدماغ (HSV): Acyclovir 10 mg/kg IV q8h."
      },
      {
        "heading": "2. الأمراض المدارية والحيوانية المنشأ",
        "body": "الملاريا الشديدة (P. falciparum): IV Artesunate هو الخط الأول (WHO). حمى الضنك (Dengue): سوائل حذرة ومراقبة علامات الإنذار (ارتفاع الهيماتوكريت ≥ 20%، نزيف، ألم بطني) — ممنوع NSAIDs/الأسبرين! البروسيلا: Doxycycline + Rifampicin (6 أسابيع). التيفوئيد: Ceftriaxone أو Azithromycin."
      }
    ],
    "comparison_table": {
      "headers": [
        "تحليل CSF",
        "سحايا بكتيري",
        "سحايا فيروسي",
        "سحايا سلّي (TB)"
      ],
      "rows": [
        [
          "الخلايا السائدة",
          "عدلات (PMNs > 1000)",
          "لمفاويات (< 500)",
          "لمفاويات (100–500)"
        ],
        [
          "السكر (Glucose)",
          "منخفض جداً (< 40)",
          "طبيعي",
          "منخفض (< 40)"
        ],
        [
          "البروتين (Protein)",
          "مرتفع (> 100)",
          "طبيعي/خفيف",
          "مرتفع جداً (> 150)"
        ]
      ]
    },
    "clinical_pearls": [
      "إعطاء Dexamethasone مع أو قبل أول جرعة مضاد حيوي في السحايا البكتيري يخفض الوفيات والصمم في S. pneumoniae.",
      "في التهاب الشغاف، اسحب 3 مجموعات مزارع دم من مواقع مختلفة قبل بدء المضادات ما لم يكن المريض في صدمة.",
      "IV Artesunate في الملاريا الشديدة يخفض الوفيات بنسبة 35% مقارنة بالـ Quinine."
    ],
    "red_flags": [
      "حمى + تيبس رقبة + طفح فرفري نزفي غير زائل بالضغط (Neisseria meningitidis — عزل قطيرات ومضاد خلال 30 دقيقة!).",
      "علامات إنذار حمى الضنك: ألم بطني شديد، قيء مستمر، نزيف، وارتفاع Hct ≥ 20% مع هبوط صفائح.",
      "سكتة دماغية أو انسداد شرياني مفاجئ لدى مريض حمى مع نفخة قلبية جديدة (صمات التهاب الشغاف!)."
    ],
    "quick_check": {
      "question": "أي مضاد حيوي يجب إضافته للعلاج التجريبي لالتهاب السحايا البكتيري لدى مريض عمره 62 سنة لتغطية Listeria؟",
      "options": [
        "Ampicillin 2g IV q4h",
        "Metronidazole",
        "Nitrofurantoin",
        "Fluconazole"
      ],
      "correct_index": 0,
      "explanation": "Listeria monocytogenes شائعة فوق سن 50 ولدى المناعيين والحوامل ولا تستجيب للسيفالوسبورينات؛ يُضاف Ampicillin."
    }
  },
  {
    "id": "id7",
    "title": "الوحدة 07: عدوى الجلد والأنسجة الرخوة والعظام والقدم السكرية",
    "duration": "45 دقيقة",
    "reference": "IDSA Skin & Soft Tissue (SSTI) & Diabetic Foot Guidelines (2023/2024)",
    "summary": "التمييز بين Cellulitis وAbscess والتهاب اللفافة الناخر (Necrotizing Fasciitis — طوارئ جراحية)، التهاب العظم والمفصل الإنتاني، والقدم السكرية.",
    "lessons": [
      {
        "heading": "1. التهاب النسيج الخلوي مقابل التهاب اللفافة الناخر",
        "body": "Cellulitis غير قيحي (Streptococci): Cephalexin/Cefazolin. خراج قيحي (MRSA): شق وتصريف (I&D) هو الأساس + TMP-SMX أو Doxycycline. التهاب اللفافة الناخر (Necrotizing Fasciitis): ألم شديد لا يتناسب مع المظهر الجلدي، فرقعة غازية (Crepitus)، فقاعات نزفية، وصدمة ← طوارئ جراحية فورية (STAT Debridement) + Vancomycin + Piperacillin-Tazobactam + Clindamycin (لمنع إفراز السموم!)."
      },
      {
        "heading": "2. التهاب العظم والمفصل الإنتاني والقدم السكرية",
        "body": "التهاب المفصل الإنتاني (Septic Arthritis): بزل مفصل عاجل (WBC > 50,000) + تصريف + Vancomycin + Ceftriaxone. التهاب العظم (Osteomyelitis): MRI هو الأدق، والعلاج 6 أسابيع. القدم السكرية (IDSA 2023): تقييم التروية واختبار Probe-to-Bone، وتغطية اللاهوائيات وPseudomonas/MRSA في الحالات الشديدة."
      }
    ],
    "comparison_table": {
      "headers": [
        "الحالة",
        "العلامة الفارقة",
        "التدخل الأساسي"
      ],
      "rows": [
        [
          "Cellulitis",
          "احمرار وحرارة بدون صدمة أو نخر",
          "Cefazolin / Cephalexin"
        ],
        [
          "Necrotizing Fasciitis",
          "ألم مبرّح + فقاعات/Crepitus + صدمة",
          "تنضير جراحي فوري + Vanc + Pip-Tazo + Clindamycin"
        ],
        [
          "Septic Arthritis",
          "مفصل متورم ساخن، WBC > 50,000",
          "بزل وتصريف + Vancomycin + Ceftriaxone"
        ]
      ]
    },
    "clinical_pearls": [
      "إضافة Clindamycin في Necrotizing Fasciitis يوقف إنتاج السموم البكتيرية (Anti-toxin effect) ويخفض الوفيات.",
      "اختبار Probe-to-Bone الإيجابي في قرحة القدم السكرية يؤكد التهاب العظم (Osteomyelitis) بدقة عالية.",
      "لا تؤخر الجراحة في Necrotizing Fasciitis لإجراء MRI أبداً!"
    ],
    "red_flags": [
      "ألم شديد غير متناسب مع الفحص السطحي للجلد مع انتشار سريع وفرقعة غازية (Necrotizing Fasciitis).",
      "WBC في سائل المفصل > 50,000 خلية/ميكرولتر (تدمير الغضروف خلال 24–48 ساعة!).",
      "قدم سكرية مع غرغرينا رطبة أو حمى ≥ 38.5°C أو غاز في الأشعة."
    ],
    "quick_check": {
      "question": "لماذا يُضاف Clindamycin إلى Vancomycin + Piperacillin-Tazobactam في علاج Necrotizing Fasciitis؟",
      "options": [
        "لتثبيط تصنيع السموم البكتيرية (Anti-toxin effect)",
        "كخافض حرارة",
        "لعلاج الفيروسات",
        "لرفع الضغط"
      ],
      "correct_index": 0,
      "explanation": "Clindamycin يثبط الريبوسوم 50S ويوقف إفراز السموم القاتلة في S. pyogenes وClostridium."
    }
  },
  {
    "id": "id8",
    "title": "الوحدة 08: العدوى في المرضى المناعيين (Immunocompromised & HIV)",
    "duration": "50 دقيقة",
    "reference": "IDSA Febrile Neutropenia & NIH HIV Opportunistic Infections (2024)",
    "summary": "الحمى العدلية (Neutropenic Fever — مضاد خلال 60 دقيقة!)، العدوى الانتهازية في HIV حسب CD4 (< 200 PCP، < 100 Toxo/Crypto، < 50 MAC/CMV)، ومرضى الزراعة.",
    "lessons": [
      {
        "heading": "1. الحمى العدلية (Febrile Neutropenia — طوارئ 60 دقيقة)",
        "body": "التعريف: حرارة واحدة ≥ 38.3°C (أو ≥ 38.0°C لساعة) + ANC < 500 خلية/ميكرولتر. العلاج التجريبي الفوري خلال ≤ 60 دقيقة: مضاد مضاد لـ Pseudomonas وحيد (Cefepime 2g IV q8h أو Piperacillin-Tazobactam 4.5g IV q6h أو Meropenem). أضف Vancomycin فقط عند وجود استطباب (صدمة، عدوى قسطرة، التهاب رئة، MRSA)."
      },
      {
        "heading": "2. العدوى الانتهازية في HIV حسب CD4",
        "body": "• CD4 < 200: التهاب رئة PCP (علاج: TMP-SMX 21 يوماً + Prednisone إذا PaO2 < 70 mmHg؛ وقاية: TMP-SMX).\n• CD4 < 100: Toxoplasmosis (آفات حلقية بالدماغ ← Pyrimethamine + Sulfadiazine) وCryptococcal Meningitis (Amphotericin B + Flucytosine).\n• CD4 < 50: MAC (Azithromycin + Ethambutol) وCMV Retinitis (Ganciclovir/Valganciclovir)."
      }
    ],
    "comparison_table": {
      "headers": [
        "مستوى CD4",
        "العدوى الانتهازية الأهم",
        "العلاج القياسي"
      ],
      "rows": [
        [
          "< 200",
          "PCP (Pneumocystis jirovecii)",
          "TMP-SMX + Steroids (إذا PaO2 < 70)"
        ],
        [
          "< 100",
          "Toxoplasma / Cryptococcus",
          "Pyrimethamine+Sulfa / Ampho B+5-FC"
        ],
        [
          "< 50",
          "MAC / CMV Retinitis",
          "Azithro+Ethambutol / Valganciclovir"
        ]
      ]
    },
    "clinical_pearls": [
      "في الحمى العدلية، يُمنع الفحص الشرجي (Rectal Exam) أو التحاميل لتجنب إدخال بكتيريا الأمعاء للدم!",
      "في PCP لدى مريض HIV، إضافة الستيرويدات عندما يكون PaO2 < 70 mmHg (أو A-a gradient > 35) يخفض الوفيات للنصف.",
      "في مرضى الزراعة، يُعطى Valganciclovir للوقاية من CMV وPosaconazole للوقاية من الفطريات في عالية الخطورة."
    ],
    "red_flags": [
      "مريض علاج كيماوي بحرارة ≥ 38.3°C وANC < 500 — تأخير Cefepime/Pip-Tazo > 60 دقيقة قاتل!",
      "مريض HIV بـ CD4 < 200 مع نقص أكسجة وارتفاع LDH وارتشاحات ثنائية (PCP).",
      "صداع شديد وتغير وعي مع CD4 < 100 (استبعاد Cryptococcus وToxoplasma فوراً)."
    ],
    "quick_check": {
      "question": "متى تُضاف الستيرويدات (Prednisone) إلى TMP-SMX في علاج التهاب الرئة PCP لدى مريض HIV؟",
      "options": [
        "عندما يكون PaO2 < 70 mmHg أو A-a gradient > 35",
        "لا تُضاف أبداً",
        "فقط عند ارتفاع السكر",
        "عندما يكون CD4 > 500"
      ],
      "correct_index": 0,
      "explanation": "الستيرويدات تمنع تفاقم الالتهاب الرئوي عند تحلل فطر PCP وتخفض خطر الفشل التنفسي والوفاة."
    }
  },
  {
    "id": "id9",
    "title": "الوحدة 09: العدوى الفيروسية والفطرية الجهازية (Viral & Fungal)",
    "duration": "50 دقيقة",
    "reference": "IDSA Candidiasis/Aspergillosis & AASLD/WHO Hepatitis Guidelines (2024)",
    "summary": "التهاب الكبد الفيروسي (A–E) وتفسير السيرولوجي، HIV وPEP، الهربس، الفطريات الغازية (Candida, Aspergillus, Mucormycosis)، ومضادات الفطريات والفيروسات.",
    "lessons": [
      {
        "heading": "1. التهاب الكبد الفيروسي وHIV PEP",
        "body": "Hepatitis B: وجود HBsAg = عدوى نشطة، Anti-HBs = مناعة (لقاح أو شفاء)، IgM Anti-HBc = حاد. Hepatitis C: يُشفى بنسبة > 95% بأدوية DAAs الفموية (8–12 أسبوعاً). HIV PEP بعد التعرض: يبدأ خلال ≤ 72 ساعة (الأفضل < 2 ساعة) لمدة 28 يوماً بـ 3 أدوية (TDF/FTC + Dolutegravir)."
      },
      {
        "heading": "2. الفطريات الجهازية ومضادات الفطريات",
        "body": "Candidemia (فطريات الدم): الخط الأول Echinocandins (Caspofungin/Micafungin) + إزالة القسطرة المركزية + فحص قاع العين! Invasive Aspergillosis: الخط الأول Voriconazole (أو Isavuconazole). Mucormycosis (في مرضى DKA — نخر أسود بالأنف والجيوب): Liposomal Amphotericin B + تنضير جراحي فوري!"
      }
    ],
    "comparison_table": {
      "headers": [
        "العدوى الفطرية",
        "الخط العلاجي الأول (IDSA)",
        "ملاحظة حاسمة"
      ],
      "rows": [
        [
          "Candidemia",
          "Echinocandin (Caspofungin/Micafungin)",
          "إزالة القسطرة المركزية + فحص قاع العين"
        ],
        [
          "Invasive Aspergillosis",
          "Voriconazole أو Isavuconazole",
          "علامة الهالة (Halo Sign) على CT الصدر"
        ],
        [
          "Mucormycosis",
          "Liposomal Amphotericin B + جراحة",
          "Voriconazole لا يعمل ضد Mucor!"
        ]
      ]
    },
    "clinical_pearls": [
      "Voriconazole فعّال جداً ضد Aspergillus لكنه غير فعّال إطلاقاً ضد Mucormycosis!",
      "بدء HIV PEP خلال ساعتين من الوخز الملوث (وحتى 72 ساعة كحد أقصى) يمنع العدوى بنسبة > 80%.",
      "في التهاب الكبد C، أدوية DAAs تحقق شفاءً تاماً (SVR) بنسبة > 95% خلال 8–12 أسبوعاً."
    ],
    "red_flags": [
      "مريض DKA مع نخر أسود في سقف الفم أو الأنف وتورم عين (Mucormycosis — طوارئ جراحية ودوائية!).",
      "مزرعة دم إيجابية لـ Candida — ليست تلوثاً أبداً وتعالج فوراً بـ Echinocandin!",
      "ارتفاع INR > 1.5 مع اعتلال دماغي في التهاب كبد حاد (فشل كبدي صاعق Acute Liver Failure)."
    ],
    "quick_check": {
      "question": "ما الخط العلاجي الأول الموصى به لعدوى فطريات الدم (Candidemia) في مريض ICU غير مستقر؟",
      "options": [
        "Echinocandin (مثل Caspofungin أو Micafungin)",
        "Metronidazole",
        "Acyclovir",
        "Amoxicillin"
      ],
      "correct_index": 0,
      "explanation": "Echinocandins قاتلة لفطريات Candida وتغطي السلالات المقاومة للفلوكونازول مثل C. glabrata وC. krusei."
    }
  },
  {
    "id": "id10",
    "title": "الوحدة 10: مكافحة العدوى والوقاية والتطعيمات (Infection Control & Vaccines)",
    "duration": "45 دقيقة",
    "reference": "WHO 5 Moments for Hand Hygiene & CDC Infection Control / ACIP (2024)",
    "summary": "لحظات غسل اليدين الخمس (WHO)، احتياطات العزل (Contact, Droplet, Airborne)، تسلسل ارتداء وخلع PPE، إصابات الوخز بالإبر، والتطعيمات وPEP لداء الكلب والكزاز.",
    "lessons": [
      {
        "heading": "1. غسل اليدين والعزل وPPE",
        "body": "لحظات WHO الخمس: قبل لمس المريض، قبل إجراء معقم، بعد التعرض لسوائل، بعد لمس المريض، بعد لمس محيطه (في C. difficile: الماء والصابون إلزامي لأن الكحول لا يقتل الأبواغ!). العزل: Contact (MRSA, VRE, C. diff — قفازات+مريول)، Droplet (الإنفلونزا، السحايا — كمامة جراحية)، Airborne (السل TB، الحصبة، الجديري — غرفة ضغط سالب + N95). خلع PPE بالترتيب: قفازات ← نظارات ← مريول ← كمامة ← غسل يدين."
      },
      {
        "heading": "2. إصابات الوخز بالإبر والتطعيمات وRabies PEP",
        "body": "عند الوخز: اغسل بالماء والصابون فوراً (لا تعصر الجرح!)، بلّغ، افحص المصدر (HIV/HBV/HCV)، وابدأ HIV PEP خلال < 2 ساعة إن لزم. اللقاحات الحية (MMR, Varicella, BCG) ممنوعة في الحمل ونقص المناعة الشديد! Rabies PEP (عضة فئة III): غسل الجرح 15 دقيقة + لقاح داء الكلب (أيام 0, 3, 7, 14) + حقن RIG حول الجرح (لا تخِط الجرح قبل RIG!)."
      }
    ],
    "comparison_table": {
      "headers": [
        "نوع العزل",
        "الأمراض النموذجية",
        "الوقاية المطلوبة"
      ],
      "rows": [
        [
          "Contact",
          "MRSA, VRE, C. difficile",
          "قفازات + مريول (ماء وصابون لـ C. diff)"
        ],
        [
          "Droplet",
          "Influenza, Meningitis, Pertussis",
          "كمامة جراحية + مسافة > 1–2 متر"
        ],
        [
          "Airborne",
          "TB, Measles, Varicella",
          "غرفة ضغط سالب (AIIR) + كمامة N95"
        ]
      ]
    },
    "clinical_pearls": [
      "المعقم الكحولي لا يقتل أبواغ C. difficile — غسل اليدين بالماء والصابون إلزامي بعد ملامسة المريض!",
      "في عضات الكلاب (Rabies الفئة III)، يجب حقن الغلوبولين المناعي RIG موضعياً داخل وحول الجرح نفسه.",
      "الترتيب الصحيح لخلع PPE يبدأ بالقفازات (الأكثر تلوثاً) وينتهي بالكمامة وغسل اليدين."
    ],
    "red_flags": [
      "دخول غرفة مريض سل رئوي نشط (TB) بدون كمامة N95 محكمة الإغلاق.",
      "إعطاء لقاح حي (MMR أو Varicella) لامرأة حامل أو مريض HIV بـ CD4 < 200.",
      "إغلاق وخياطة جرح عضة كلب عميق قبل حقن Rabies Immunoglobulin (RIG)."
    ],
    "quick_check": {
      "question": "ما الوسيلة الإلزامية لتطهير اليدين بعد التعامل مع مريض مصاب بـ Clostridioides difficile؟",
      "options": [
        "الغسل بالماء والصابون",
        "المعقم الكحولي فقط",
        "مسح اليدين بمنديل جاف",
        "لا حاجة للغسل"
      ],
      "correct_index": 0,
      "explanation": "أبواغ C. difficile مقاومة للكحول، والغسل الميكانيكي بالماء والصابون هو الطريقة الفعالة لإزالتها."
    }
  }
];
