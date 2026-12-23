// Course 9 Part 1: 14 Comprehensive Clinical Drug Interactions & Prescription Analysis Modules
const List<Map<String, dynamic>> kDrugInteractionsModules = [
  {
    "id": "di1",
    "title": "الوحدة 01: أساسيات علم الأدوية السريري (Clinical Pharmacology Fundamentals)",
    "duration": "65 دقيقة",
    "reference": "Goodman & Gilman's (14th Ed), BNF (2024) & ASHP TDM Guidelines",
    "summary": "الأساس الأكاديمي لـ Pharmacokinetics (ADME)، Pharmacodynamics، عمر النصف (Half-Life) وحالة الثبات (Steady State)، التوافر الحيوي (Bioavailability)، النافذة العلاجية الضيقة (Narrow Therapeutic Index)، المستقبلات (Agonists/Antagonists)، والمراقبة الدوائية (TDM).",
    "lessons": [
      {
        "heading": "1.1 حركية الدواء (Pharmacokinetics — ADME) وعمر النصف وSteady State",
        "body": "• الامتصاص (Absorption) والتوافر الحيوي (Bioavailability — F): نسبة الدواء التي تصل للدوران الجهازي (IV = 100%؛ الفموي يتأثر بـ First-Pass Metabolism بالكبد!).\n• التوزيع (Distribution — Vd): يتأثر بارتباط البروتينات (Albumin) والذوبانية بالدهون؛ في الإنتان يزداد Vd للأدوية المحبة للماء (مثل Aminoglycosides وVancomycin).\n• الاستقلاب (Metabolism — Phase I CYP450 & Phase II Conjugation) والإطراح (Elimination — كلوي/صفراوي).\n• عمر النصف (t½) وحالة الثبات (Steady State): يستغرق الدواء 4–5 أعمار نصف (4–5 × t½) للوصول إلى حالة الثبات؛ ولتجاوز هذا الانتظار في الحالات الحرجة (مثل Amiodarone أو Vancomycin) نستخدم جرعة تحميل (Loading Dose = Vd × Target C)!"
      },
      {
        "heading": "1.2 ديناميكية الدواء (Pharmacodynamics)، النافذة العلاجية، وTDM",
        "body": "• المستقبلات: الناهض الكامل (Full Agonist)، الناهض الجزئي (Partial Agonist — مثل Buprenorphine)، والمضاد التنافسي/غير التنافسي (Antagonist — مثل Naloxone لـ Opioids).\n• المؤشر العلاجي (Therapeutic Index — TD50/ED50): الأدوية ذات النافذة العلاجية الضيقة (NTI: Warfarin, Digoxin, Lithium, Phenytoin, Carbamazepine, Theophylline, Vancomycin, Aminoglycosides, Tacrolimus) أي تداخل بسيط يرفعها للسمية أو يُهبطها للفشل العلاجي!\n• المراقبة الدوائية (TDM): سحب مستوى القاع (Trough) قبل الجرعة بـ 30 دقيقة عند الوصول لـ Steady State (مثلاً Digoxin 0.5–0.9 ng/mL في قصور القلب، Lithium 0.6–1.2 mEq/L، Vancomycin AUC/MIC 400–600)."
      }
    ],
    "comparison_table": {
      "headers": [
        "الدواء (NTI)",
        "المدى العلاجي المرجعي",
        "أهم علامات السمية",
        "المرجع"
      ],
      "rows": [
        [
          "Digoxin",
          "0.5–0.9 ng/mL (HF)",
          "غثيان، هالات صفراء، بطء قلب/AV block",
          "ACC/AHA & BNF 2024"
        ],
        [
          "Lithium",
          "0.6–1.2 mEq/L",
          "رعشة، رنح، تشوش، سمية كلوية",
          "NICE & Lexicomp 2024"
        ],
        [
          "Phenytoin",
          "10–20 mcg/mL (مصحح للألبومين)",
          "رأرأة (Nystagmus)، رنح، تشوش",
          "Stockley's & BNF 2024"
        ],
        [
          "Vancomycin",
          "AUC/MIC 400–600",
          "سمية كلوية (AKI)، Infusion Reaction",
          "IDSA/ASHP 2020/2024"
        ]
      ]
    },
    "clinical_pearls": [
      "الوصول لـ Steady State يستغرق 4–5 × t½؛ لذا لا تسحب مستوى TDM مبكراً قبل الثبات!",
      "في نقص الألبومين (Hypoalbuminemia)، يجب تصحيح مستوى Phenytoin باستخدام معادلة Sheiner-Tozer!",
      "الأدوية ذات النافذة الضيقة (NTI) هي الأكثر عرضة للتداخلات الدوائية القاتلة."
    ],
    "red_flags": [
      "سحب مستوى Digoxin خلال أقل من 6 ساعات من الجرعة (يعطي قراءة مرتفعة كاذبة قبل اكتمال التوزيع!).",
      "إعطاء جرعة تحميل لـ Lithium (سمية عصبية وكلوية فورية!)."
    ],
    "quick_check": {
      "question": "كم عمر نصف (Half-Lives) يحتاج الدواء تقريباً للوصول إلى حالة الثبات (Steady State) عند إعطائه بجرعة منتظمة دون Loading Dose؟",
      "options": [
        "4 إلى 5 أعمار نصف",
        "نصف عمر نصف واحد",
        "20 عمر نصف",
        "يصل فوراً من أول قرص"
      ],
      "correct_index": 0,
      "explanation": "بعد 4–5 أعمار نصف يصل تركيز الدواء إلى > 94–97% من حالة الثبات."
    }
  },
  {
    "id": "di2",
    "title": "الوحدة 02: كتابة وتحليل الوصفات الطبية (Prescription Writing & Analysis)",
    "duration": "60 دقيقة",
    "reference": "ISMP List of Error-Prone Abbreviations (2024) & WHO Guide to Good Prescribing",
    "summary": "مكونات الوصفة النظامية، الاختصارات الخطرة الممنوعة (ISMP: U, QD, QOD, .5mg)، تحليل الجرعات وطرق الإعطاء، Maximum Daily Dose، اكتشاف التكرار العلاجي (Therapeutic Duplication)، وقائمة مراجعة الصرف.",
    "lessons": [
      {
        "heading": "2.1 مكونات الوصفة الطبية والاختصارات الخطرة الممنوعة (ISMP)",
        "body": "• المكونات الإلزامية: بيانات المريض (الاسم، العمر، الوزن خاصة للأطفال، الحساسية)، التاريخ، الاسم العلمي، التركيز، الشكل الصيدلاني، الجرعة، طريق الإعطاء، التكرار، المدة، الاستطباب، وتوقيع الواصف.\n• اختصارات ISMP الممنوعة لأنها تسببت بوفيات: 'U' (تُقرأ 0 أو 4 — اكتب 'Units'!)، 'QD/QOD' (تُقرأ QID — اكتب 'Daily'!)، الصفر اللاحق '5.0 mg' (يُقرأ 50 mg!)، وغياب الصفر السابق '.5 mg' (يُقرأ 5 mg — اكتب '0.5 mg'!)."
      },
      {
        "heading": "2.2 تحليل الجرعات، Maximum Daily Dose، واكتشاف التكرار العلاجي",
        "body": "• التحقق من الحد الأقصى اليومي (Max Daily Dose): مثلاً Acetaminophen/Paracetamol ≤ 4 g/day في البالغ السليم (و≤ 2 g/day في أمراض الكبد المزمنة!).\n• التكرار العلاجي (Therapeutic Duplication): وصف دوائين من نفس الفئة أو نفس المادة الفعالة بأسماء تجارية مختلفة (مثل وصف Ibuprofen + Diclofenac معاً ← يضاعف خطر نزيف المعدة والفشل الكلوي دون فائدة إضافية!).\n• مراجعة الوصفة قبل الصرف (5 Rights + التحقق من التداخلات والكلى والكبد والحساسية)."
      }
    ],
    "comparison_table": {
      "headers": [
        "الاختصار الخطر (ممنوع)",
        "الخطأ المحتمل",
        "الكتابة الآمنة (ISMP 2024)"
      ],
      "rows": [
        [
          "U / IU (مثل 10U Insulin)",
          "يُقرأ 100 أو 104!",
          "اكتب 'Units' كاملة"
        ],
        [
          "QD / QOD",
          "يُقرأ QID (4 مرات يومياً!)",
          "اكتب 'Once daily' / 'Every other day'"
        ],
        [
          "5.0 mg / .5 mg",
          "يُقرأ 50 mg أو 5 mg (خطأ 10×!)",
          "اكتب '5 mg' و'0.5 mg'"
        ]
      ]
    },
    "clinical_pearls": [
      "كتابة الصفر السابق (0.5 mg) ومنع الصفر اللاحق (5 mg وليس 5.0 mg) يمنع أخطاء الجرعة بعشرة أضعاف!",
      "الحد الأقصى اليومي للباراسيتامول هو 4 غرام للبالغ السليم و2 غرام في أمراض الكبد.",
      "دائماً ابحث عن الباراسيتامول المخفي في أدوية الزكام المركبة لمنع السمية الكبدية بالتكرار!"
    ],
    "red_flags": [
      "وصف دوائين من فئة NSAIDs معاً أو ACEi + ARB معاً (تكرار علاجي خطير!).",
      "وصفة أطفال بدون كتابة الوزن بالكيلوغرام."
    ],
    "quick_check": {
      "question": "لماذا تمنع منظمة ISMP كتابة الاختصار 'U' بدلاً من كلمة 'Units' في وصفة الإنسولين؟",
      "options": [
        "لأنه قد يُقرأ خطأً كرقم 0 أو 4 مسبباً جرعة قاتلة بـ 10 أضعاف",
        "لأنه أطول في الكتابة",
        "لأنه غير مفهوم بالإنجليزية",
        "لا يوجد سبب"
      ],
      "correct_index": 0,
      "explanation": "كتابة '10U' قد تُقرأ '100' وحدة إنسولين وتسبب هبوط سكر قاتلاً؛ يجب كتابة 'Units' كاملة."
    }
  },
  {
    "id": "di3",
    "title": "الوحدة 03: آليات التداخلات الدوائية (Drug Interactions: Types & Mechanisms)",
    "duration": "70 دقيقة",
    "reference": "Stockley's Drug Interactions (13th Ed), FDA CYP Table (2024) & Lexicomp",
    "summary": "التمييز بين التداخلات الحركية (PK) والديناميكية (PD)، نظام CYP450 (CYP3A4, CYP2D6, CYP2C9)، التثبيط السريع (Inhibition) مقابل التحفيز البطيء (Induction)، ناقل P-glycoprotein، وارتباط البروتينات.",
    "lessons": [
      {
        "heading": "3.1 نظام CYP450: التثبيط الإنزيمي (Inhibition) مقابل التحفيز (Induction)",
        "body": "• التثبيط (Enzyme Inhibition): يحدث سريعاً (خلال 24–48 ساعة!)، يرفع مستوى الدواء المتأثر (Substrate) ويسبب سمية! أهم المثبطات القوية (SICKFACES.COM): Clarithromycin, Erythromycin, Ketoconazole/Itraconazole/Voriconazole, Ritonavir, Amiodarone, Ciprofloxacin, Fluoxetine, Grapefruit.\n• التحفيز (Enzyme Induction): يحدث ببطء (يستغرق 1–2 أسبوع لتصنيع إنزيمات جديدة!)، يُهبط مستوى الدواء ويسبب فشل العلاج! أهم المحفزات (CRAP GPS): Carbamazepine, Rifampicin (الأقوى!), Phenytoin, Phenobarbital, St. John's Wort.\n• الإنزيمات الثلاثة الأهم: CYP3A4 (يستقلب ~50% من الأدوية: Statins, CCBs, Tacrolimus, Apixaban)، CYP2D6 (Codeine → Morphine، Tamoxifen)، CYP2C9 (Warfarin S-isomer، Phenytoin)."
      },
      {
        "heading": "3.2 ناقل P-glycoprotein (P-gp) والتداخلات الديناميكية (PD)",
        "body": "• P-gp: مضخة طرد في الأمعاء والكلى؛ تثبيطه (Amiodarone, Verapamil, Clarithromycin, Ketoconazole) يرفع مستويات Digoxin وDabigatran وEdoxaban بشكل خطير!\n• التداخلات الديناميكية (PD): تآزر (Synergism — مثل Opioids + Benzodiazepines → تثبيط تنفس قاتل!) أو تضاد (Antagonism — مثل Beta-blocker غير انتقائي + Salbutamol)."
      }
    ],
    "comparison_table": {
      "headers": [
        "الآلية",
        "سرعة البدء",
        "الأثر على الدواء (Substrate)",
        "أمثلة رئيسية"
      ],
      "rows": [
        [
          "CYP Inhibition",
          "سريع (24–48 ساعة)",
          "ارتفاع التركيز ← خطر سمية!",
          "Clarithromycin, Azoles, Amiodarone, Ritonavir"
        ],
        [
          "CYP Induction",
          "بطيء (1–2 أسبوع)",
          "هبوط التركيز ← فشل العلاج!",
          "Rifampicin, Carbamazepine, Phenytoin, St. John's Wort"
        ],
        [
          "P-gp Inhibition",
          "سريع",
          "ارتفاع Digoxin / DOACs",
          "Verapamil, Amiodarone, Clarithromycin"
        ]
      ]
    },
    "clinical_pearls": [
      "التثبيط الإنزيمي سريع (ساعات–أيام) ويسبب سمية؛ التحفيز بطيء (أسابيع) ويسبب فشل العلاج!",
      "في الأدوية الأولية (Prodrugs) مثل Clopidogrel (يحتاج CYP2C19) وCodeine (يحتاج CYP2D6)، التثبيط الإنزيمي يسبب فشل العلاج لا السمية!",
      "Rifampicin أقوى محفّز لـ CYP450 — يُبطل مفعول Warfarin وTacrolimus وحبوب منع الحمل!"
    ],
    "red_flags": [
      "إضافة Clarithromycin أو Azole لمريض يتناول Simvastatin أو Colchicine أو Tacrolimus (سمية قاتلة!).",
      "إيقاف محفّز إنزيمي (مثل Rifampicin) فجأة دون خفض جرعة Warfarin ← نزيف قاتل بعد أسبوعين!"
    ],
    "quick_check": {
      "question": "ما الفرق الزمني الرئيسي بين التثبيط الإنزيمي (CYP Inhibition) والتحفيز الإنزيمي (CYP Induction)؟",
      "options": [
        "التثبيط سريع (24–48 ساعة) بينما التحفيز بطيء (1–2 أسبوع)",
        "كلاهما يستغرق 6 أشهر",
        "التحفيز يحدث خلال دقيقة واحدة",
        "لا فرق بينهما"
      ],
      "correct_index": 0,
      "explanation": "التثبيط يعطّل الإنزيم الموجود فوراً، بينما التحفيز يتطلب نسخ وتصنيع إنزيمات جديدة في الكبد خلال 1–2 أسبوع."
    }
  },
  {
    "id": "di4",
    "title": "الوحدة 04: التداخلات الدوائية عالية الخطورة (Critical Drug Interactions)",
    "duration": "70 دقيقة",
    "reference": "Lexicomp (2024), Stockley's, FDA Boxed Warnings & CredibleMeds QT List",
    "summary": "أخطر 10 تداخلات قاتلة في المستشفيات: Warfarin، DOACs، Insulin، Opioids + Benzodiazepines، متلازمة السيروتونين، إطالة QT، فرط البوتاسيوم (Hyperkalemia)، النزيف، والسمية الكلوية والكبدية.",
    "lessons": [
      {
        "heading": "4.1 Warfarin وDOACs وخطر النزيف وإطالة QT",
        "body": "• Warfarin + Amiodarone / Metronidazole / TMP-SMX / Fluconazole: تثبيط CYP2C9 يرفع INR بشدة ويسبب نزيفاً دماغياً أو هضمياً ← خفّض جرعة Warfarin بـ 25–50% وراقب INR خلال 3–5 أيام!\n• DOACs (Apixaban/Rivaroxaban/Dabigatran): تجنب المثبطات القوية المزدوجة لـ CYP3A4 + P-gp (Ketoconazole, Ritonavir) والمحفزات القوية (Rifampicin, Carbamazepine).\n• إطالة QT (Torsades de Pointes): الجمع بين Amiodarone / Haloperidol / Ondansetron / Macrolides / Fluoroquinolones خاصة مع نقص K+ أو Mg2+!"
      },
      {
        "heading": "4.2 Opioids + Benzodiazepines، السيروتونين، فرط البوتاسيوم، وTriple Whammy",
        "body": "• Opioids + Benzodiazepines (تحذير FDA المربع الأسود!): تثبيط تنفس قاتل — تجنب الجمع إلا عند الضرورة القصوى مع توفير Naloxone!\n• Serotonin Syndrome: SSRIs/SNRIs + Tramadol / Linezolid / MAOIs (حمى، رعشة، رمع عضلي Clonus).\n• فرط البوتاسيوم القاتل: ACEi/ARB + Spironolactone + مكملات K+ أو TMP-SMX.\n• السمية الكلوية الثلاثية (Triple Whammy): ACEi/ARB + Diuretic + NSAID → فشل كلوي حاد!"
      }
    ],
    "comparison_table": {
      "headers": [
        "التداخل الحرج",
        "الخطر الرئيسي",
        "الإجراء للمراجعة مع المختص"
      ],
      "rows": [
        [
          "Warfarin + Amiodarone",
          "ارتفاع INR ونزيف قاتل",
          "خفض Warfarin 30–50% + مراقبة INR أسبوعياً"
        ],
        [
          "ACEi/ARB + Diuretic + NSAID",
          "فشل كلوي حاد (Triple Whammy)",
          "إيقاف NSAID ومراقبة Cr وK+"
        ],
        [
          "SSRI + Tramadol / Linezolid",
          "متلازمة السيروتونين",
          "تجنب الجمع أو استبدال المسكن/المضاد"
        ],
        [
          "Opioids + Benzodiazepines",
          "تثبيط تنفس ووفاة",
          "تجنب الجمع + وصف Naloxone للوقاية"
        ]
      ]
    },
    "clinical_pearls": [
      "الجمع الثلاثي (Triple Whammy: ACEi/ARB + مدّر + NSAID) من أشيع أسباب الفشل الكلوي الحاد الممكن الوقاية منه!",
      "تصحيح البوتاسيوم (> 4.0) والمغنيسيوم (> 2.0) ضروري لتقليل خطر Torsades de Pointes مع الأدوية المطيلة لـ QT.",
      "TMP-SMX يشبه Amiloride في الكلية — يرفع البوتاسيوم بشدة عند جمعه مع ACEi أو Spironolactone!"
    ],
    "red_flags": [
      "QTc > 500 ms أو زيادة > 60 ms عن خط الأساس.",
      "بوتاسيوم الدم > 5.5 mEq/L مع تغيرات ECG (موجات T مؤنفة)."
    ],
    "quick_check": {
      "question": "ما هي الأدوية الثلاثة التي تشكل ظاهرة 'Triple Whammy' المسببة للفشل الكلوي الحاد؟",
      "options": [
        "ACEi/ARB + Diuretic + NSAID",
        "Paracetamol + Vitamin C + Zinc",
        "Metformin + Insulin + Statin",
        "Amoxicillin + Omeprazole + Iron"
      ],
      "correct_index": 0,
      "explanation": "NSAID يقبض الشريان الوارد، وACEi/ARB يوسّع الصادر، والمدرّ ينقص الحجم ← هبوط حاد في GFR."
    }
  },
  {
    "id": "di5",
    "title": "الوحدة 05: تداخلات أدوية القلب والأوعية الدموية (Cardiovascular Drug Interactions)",
    "duration": "65 دقيقة",
    "reference": "ACC/AHA Guidelines (2023/2024), ESC & BNF (2024)",
    "summary": "تداخلات ACEi/ARBs، حاصرات بيتا مع CCBs غير الديهيدروبيريدينية (Verapamil/Diltiazem)، الستاتينات مع مثبطات CYP3A4، Clopidogrel + Omeprazole، وAmiodarone + Digoxin.",
    "lessons": [
      {
        "heading": "5.1 Beta-Blockers + Verapamil/Diltiazem وStatins + CYP3A4",
        "body": "• Beta-blocker + Verapamil/Diltiazem: بطء قلب شديد وإحصار أذيني بطيني كامل (Complete AV Block) وهبوط ضغط — تجنب الجمع خاصة وريدياً!\n• Simvastatin / Lovastatin + Clarithromycin / Itraconazole / Amiodarone: تثبيط CYP3A4 يرفع الستاتين بشدة ويسبب انحلال العضلات المخططة (Rhabdomyolysis — ألم عضلي + CK > 10× + فشل كلوي!). مع Amiodarone الحد الأقصى لـ Simvastatin هو 20 mg/day، والأكثر أماناً Rosuvastatin أو Pravastatin!"
      },
      {
        "heading": "5.2 Clopidogrel + Omeprazole وAmiodarone + Digoxin",
        "body": "• Clopidogrel (دواء أولي يحتاج CYP2C19) + Omeprazole/Esomeprazole (مثبطات CYP2C19): يُضعف التأثير المضاد للصفيحات ويرفع خطر تجلط الدعامة القلبية ← استبدل Omeprazole بـ Pantoprazole!\n• Amiodarone + Digoxin: تثبيط P-gp يرفع Digoxin بنسبة 70–100% ← خفّض جرعة Digoxin للنصف (50%) فوراً!"
      }
    ],
    "comparison_table": {
      "headers": [
        "الجمع القلبي",
        "الآلية والتأثير",
        "الخيار الآمن للمراجعة"
      ],
      "rows": [
        [
          "Clopidogrel + Omeprazole",
          "تثبيط CYP2C19 ← فشل Clopidogrel",
          "استبدال Omeprazole بـ Pantoprazole"
        ],
        [
          "Simvastatin + Clarithromycin",
          "تثبيط CYP3A4 ← Rhabdomyolysis",
          "إيقاف Simvastatin مؤقتاً أو استخدام Azithromycin"
        ],
        [
          "Amiodarone + Digoxin",
          "تثبيط P-gp ← سمية Digoxin",
          "خفض جرعة Digoxin بنسبة 50% + TDM"
        ]
      ]
    },
    "clinical_pearls": [
      "Pantoprazole هو مثبط مضخة البروتون المفضل مع Clopidogrel لعدم تثبيطه لـ CYP2C19.",
      "عند إضافة Amiodarone لمريض يتناول Digoxin، خفّض جرعة Digoxin بنسبة 50% منذ اليوم الأول!",
      "Rosuvastatin وPravastatin لا يعتمدان على CYP3A4 لذا هما الأكثر أماناً مع مثبطات CYP3A4."
    ],
    "red_flags": [
      "ألم عضلي شديد مع بول داكن (لون الشاي) وارتفاع CK في مريض ستاتين + ماكرولايد (Rhabdomyolysis!).",
      "الجمع بين Beta-blocker وVerapamil IV (توقف قلب/إحصار كامل!)."
    ],
    "quick_check": {
      "question": "أي مثبط لمضخة البروتون (PPI) يُعد الخيار الأكثر أماناً مع Clopidogrel لتجنب تثبيط إنزيم CYP2C19؟",
      "options": [
        "Pantoprazole",
        "Omeprazole",
        "Esomeprazole",
        "لا يوجد فرق"
      ],
      "correct_index": 0,
      "explanation": "Omeprazole وEsomeprazole يثبطان CYP2C19 ويضعفان تنشيط Clopidogrel، بينما Pantoprazole تأثيره ضئيل جداً."
    }
  },
  {
    "id": "di6",
    "title": "الوحدة 06: المضادات الحيوية ومضادات العدوى (Antibiotics & Stewardship)",
    "duration": "65 دقيقة",
    "reference": "Sanford Guide (2024), IDSA & BNF (2024)",
    "summary": "تداخلات Macrolides، Fluoroquinolones (التمخلب مع الكالسيوم والحديد والمغنيسيوم)، Linezolid + SSRIs، Metronidazole + Alcohol/Warfarin، Vancomycin + Pip-Tazo، وAzoles.",
    "lessons": [
      {
        "heading": "6.1 تداخلات الامتصاص (Chelation) وتداخلات الأيض في المضادات",
        "body": "• التمخلب (Chelation): Fluoroquinolones (Ciprofloxacin, Levofloxacin) وTetracyclines (Doxycycline) ترتبط بأيونات الكالسيوم والحديد والمغنيسيوم والألمنيوم (مضادات الحموضة/الحليب) مما يُهبط امتصاصها بنسبة > 50–80%! الحل: الفصل الزمني (2 ساعة قبل أو 4–6 ساعات بعد!).\n• Macrolides: Clarithromycin وErythromycin مثبطان قويان لـ CYP3A4 (عكس Azithromycin الأقل تداخلاً!)، وجميعها تطيل QT.\n• Metronidazole + Warfarin (يرفع INR بشدة!) و+ Alcohol (تفاعل شبيه بـ Disulfiram)."
      },
      {
        "heading": "6.2 السميات التآزرية (Vancomycin + Pip-Tazo) ومضادات الفطريات (Azoles)",
        "body": "• Vancomycin + Piperacillin-Tazobactam: يضاعف خطر الإصابة الكلوية الحادة (AKI) مقارنة بـ Vancomycin + Cefepime!\n• Azoles (Voriconazole, Fluconazole, Itraconazole): مثبطات قوية لـ CYP3A4/2C9 — ترفع Warfarin وTacrolimus وStatins وتطيل QT.\n• Rifampicin: محفّز جبار لـ CYP450 يخفض مستويات معظم الأدوية المرافقة."
      }
    ],
    "comparison_table": {
      "headers": [
        "المضاد الحيوي",
        "التداخل الأشيع",
        "التدبير الصيدلاني"
      ],
      "rows": [
        [
          "Ciprofloxacin / Doxycycline",
          "الكالسيوم/الحديد/مضادات الحموضة (Chelation)",
          "فصل الجرعات (2س قبل أو 4–6س بعد)"
        ],
        [
          "Vancomycin + Pip-Tazo",
          "ارتفاع خطر AKI بمقدار 2–3×",
          "مراجعة استبدال Pip-Tazo بـ Cefepime"
        ],
        [
          "Linezolid + SSRIs",
          "متلازمة السيروتونين (تثبيط MAO)",
          "تجنب الجمع أو المراقبة اللصيقة"
        ]
      ]
    },
    "clinical_pearls": [
      "Azithromycin هو الماكرولايد الأكثر أماناً من حيث تداخلات CYP3A4 مقارنة بـ Clarithromycin.",
      "افصل دائماً بين Ciprofloxacin/Doxycycline ومكملات الحديد والكالسيوم بفاصل 2–6 ساعات!",
      "استبدال Pip-Tazo بـ Cefepime عند الجمع مع Vancomycin يقلل الفشل الكلوي الحاد بشكل ملموس."
    ],
    "red_flags": [
      "ارتفاع Creatinine ≥ 0.3 mg/dL خلال 48 ساعة أثناء Vancomycin + Pip-Tazo.",
      "فشل علاج التهاب رئوي أو بولي بـ Ciprofloxacin بسبب تناوله مع مكمل حديد أو كالسيوم!"
    ],
    "quick_check": {
      "question": "كيف نمنع تداخل التمخلب (Chelation) بين Ciprofloxacin ومكملات الحديد أو الكالسيوم؟",
      "options": [
        "الفصل الزمني (إعطاء Ciprofloxacin قبل المكمل بساعتين أو بعده بـ 4–6 ساعات)",
        "إعطاؤهما معاً مع كوب حليب",
        "مضاعفة جرعة الحديد",
        "إيقاف Ciprofloxacin دائماً"
      ],
      "correct_index": 0,
      "explanation": "الأيونات ثنائية/ثلاثية التكافؤ ترتبط بـ Ciprofloxacin في الأمعاء وتمنع امتصاصه؛ الفصل الزمني يحل المشكلة تماماً."
    }
  },
  {
    "id": "di7",
    "title": "الوحدة 07: التداخلات العصبية والنفسية (Neuropsychiatric Drug Interactions)",
    "duration": "60 دقيقة",
    "reference": "Maudsley Prescribing Guidelines (14th Ed), FDA & Lexicomp (2024)",
    "summary": "تداخلات SSRIs/SNRIs/TCAs، مضادات الذهان، البنزوديازيبينات، مضادات الصرع، متلازمة السيروتونين (Hunter Criteria)، تثبيط CNS، وعبء مضادات الكولين (Anticholinergic Burden).",
    "lessons": [
      {
        "heading": "7.1 متلازمة السيروتونين (Serotonin Syndrome) وعبء مضادات الكولين",
        "body": "• متلازمة السيروتونين (معايير Hunter): تحدث عند جمع SSRIs/SNRIs مع Tramadol أو Linezolid أو MAOIs أو Triptans ← ثلاثي: تغير وعي + فرط نشاط ذاتي (حمى، تعرق، تسرع قلب) + فرط نشاط عصبي عضلي (رمع عضلي Clonus وفرط منعكسات — يميزها عن NMS!).\n• عبء مضادات الكولين (Anticholinergic Burden — ACB): جمع TCAs (Amitriptyline) + مضادات هستامين جيل 1 + Oxybutynin + مضادات ذهان ← هذيان وسقوط واحتباس بول وإمساك لدى المسنين (معايير Beers!)."
      },
      {
        "heading": "7.2 تداخلات مضادات الصرع (Antiepileptics) وLithium",
        "body": "• Carbamazepine وPhenytoin محفزات قوية لـ CYP450؛ بينما Valproate مثبط قوي يرفع مستويات Lamotrigine بمقدار الضعف مسبباً متلازمة Stevens-Johnson القاتلة (يجب خفض جرعة Lamotrigine للنصف!).\n• Lithium + NSAIDs / Thiazides / ACEi: تقلل إطراح Lithium الكلوي وترفعه للسمية العصبية!"
      }
    ],
    "comparison_table": {
      "headers": [
        "الجمع النفسي/العصبي",
        "الخطر السريري",
        "التدبير للمراجعة"
      ],
      "rows": [
        [
          "Valproate + Lamotrigine",
          "ارتفاع Lamotrigine 2× ← Stevens-Johnson",
          "خفض جرعة Lamotrigine 50% والزيادة ببطء شديد"
        ],
        [
          "Lithium + NSAID / Thiazide",
          "سمية Lithium العصبية والكلوية",
          "تجنب NSAIDs واستخدام Paracetamol + مراقبة Lithium"
        ],
        [
          "SSRI + Tramadol",
          "متلازمة السيروتونين + خفض عتبة التشنج",
          "مراجعة بديل مسكن غير سيروتونيني"
        ]
      ]
    },
    "clinical_pearls": [
      "الرمع العضلي (Clonus) وفرط المنعكسات يميزان متلازمة السيروتونين عن NMS (التي تتميز بتصلب أنبوب الرصاص Lead-pipe Rigidity).",
      "جمع Valproate مع Lamotrigine يتطلب خفض جرعة Lamotrigine للنصف لمنع طفح Stevens-Johnson القاتل!",
      "معايير Beers تحذّر من عبء مضادات الكولين العالي لدى كبار السن (≥ 65 سنة) لخطر الهذيان والسقوط."
    ],
    "red_flags": [
      "طفح جلدي جديد مع تقرحات فموية بعد بدء Lamotrigine (أوقفه فوراً — اشتباه SJS/TEN!).",
      "حمى + هياج + Clonus بعد إضافة Tramadol أو Linezolid لمريض SSRI."
    ],
    "quick_check": {
      "question": "ما الخطر الجسيم عند إضافة Valproate لمريض يتناول Lamotrigine دون خفض جرعة Lamotrigine؟",
      "options": [
        "ارتفاع مستوى Lamotrigine وخطر متلازمة Stevens-Johnson القاتلة",
        "نقص فيتامين B12",
        "هبوط السكر",
        "لا يوجد تداخل"
      ],
      "correct_index": 0,
      "explanation": "Valproate يثبط غلوكورونيد Lamotrigine ويرفع مستواه للضعف، مما يرفع خطر الطفح الجلدي القاتل SJS/TEN."
    }
  },
  {
    "id": "di8",
    "title": "الوحدة 08: تداخلات الطعام والأعشاب والمكملات (Food, Herbal & Supplements)",
    "duration": "55 دقيقة",
    "reference": "Stockley's Herbal Medicines Interactions, Natural Medicines & FDA (2024)",
    "summary": "عصير الجريب فروت (تثبيط CYP3A4 المعوي)، فيتامين K وWarfarin، الكالسيوم والحديد والمغنيسيوم، الكحول والكافيين، وعشبة سانت جون (St. John's Wort) والجنكة والثوم.",
    "lessons": [
      {
        "heading": "8.1 الجريب فروت (Grapefruit)، فيتامين K، والكحول",
        "body": "• Grapefruit Juice: يثبط إنزيم CYP3A4 في جدار الأمعاء بشكل غير عكوس لمدة 24–72 ساعة! يرفع مستويات Simvastatin وAtorvastatin وFelodipine وAmiodarone وTacrolimus بشكل خطير.\n• Vitamin K (السبانخ، البروكلي، الجرجير) مع Warfarin: لا نمنع المريض من الخضروات، بل ننصحه بالثبات اليومي في الكمية (Consistency) للحفاظ على استقرار INR!\n• الكحول: مع Metronidazole (تفاعل Disulfiram)، ومع Paracetamol المزمن (سمية كبدية عبر CYP2E1)، ومع Opioids/Benzos (تثبيط تنفس)."
      },
      {
        "heading": "8.2 الأعشاب الطبية: St. John's Wort، Ginkgo Biloba، والثوم",
        "body": "• St. John's Wort (عشبة القديس يوحنا): محفّز قوي لـ CYP3A4 وP-gp (يُبطل مفعول حبوب منع الحمل وWarfarin وTacrolimus وDOACs!)، كما يرفع السيروتونين مع SSRIs!\n• Ginkgo Biloba وGarlic Supplements بجرعات عالية: تثبط تكدس الصفيحات وترفع خطر النزيف مع Warfarin وDOACs وAspirin!"
      }
    ],
    "comparison_table": {
      "headers": [
        "الغذاء/العشبة",
        "الدواء المتأثر",
        "التأثير والنصيحة الصيدلانية"
      ],
      "rows": [
        [
          "Grapefruit Juice",
          "Simvastatin, Felodipine, Tacrolimus",
          "تثبيط CYP3A4 معوي ← تجنبه تماماً!"
        ],
        [
          "Vitamin K (الخضار الورقية)",
          "Warfarin",
          "الحفاظ على كمية ثابتة يومياً (وليس المنع التام!)"
        ],
        [
          "St. John's Wort",
          "Warfarin, DOACs, OCPs, SSRIs",
          "فشل العلاج أو متلازمة السيروتونين ← تجنبه!"
        ]
      ]
    },
    "clinical_pearls": [
      "النصيحة الذهبية لمريض Warfarin بخصوص فيتامين K هي «الثبات في الكمية» وليس الحرمان التام!",
      "اسأل المريض دائماً عن الأعشاب والمكملات لأن معظم المرضى لا يعتبرونها «أدوية»!",
      "تأثير كوب واحد من عصير الجريب فروت على CYP3A4 المعوي يستمر حتى 72 ساعة."
    ],
    "red_flags": [
      "انخفاض مفاجئ في INR أو رفض عضو مزروع بعد بدء المريض عشبة St. John's Wort!",
      "نزيف غير مفسر لدى مريض Warfarin يتناول مكملات Ginkgo أو ثوم عالي الجرعة."
    ],
    "quick_check": {
      "question": "ما هي النصيحة الغذائية الصحيحة لمريض يتناول Warfarin بخصوص الخضروات الورقية الغنية بفيتامين K؟",
      "options": [
        "الحفاظ على تناول كمية ثابتة ومنتظمة يومياً دون تذبذب مفاجئ",
        "منعها منعاً باتاً مدى الحياة",
        "مضاعفتها يومياً دون فحص INR",
        "لا علاقة لها بـ Warfarin"
      ],
      "correct_index": 0,
      "explanation": "التذبذب المفاجئ في فيتامين K يخل بتوازن INR؛ الثبات اليومي يتيح ضبط جرعة Warfarin بأمان."
    }
  },
  {
    "id": "di9",
    "title": "الوحدة 09: الجرعات في الفئات الخاصة (Dosing in Special Populations)",
    "duration": "70 دقيقة",
    "reference": "KDIGO CKD Guidelines (2024), FDA PLLR, BNF for Children & Lexicomp",
    "summary": "جرعات الأطفال وحديثي الولادة (mg/kg)، كبار السن (Beers Criteria)، الحمل والرضاعة وفق نظام FDA PLLR الحديث، القصور الكلوي (Cockcroft-Gault CrCl vs eGFR)، القصور الكبدي (Child-Pugh)، والسمنة.",
    "lessons": [
      {
        "heading": "9.1 القصور الكلوي (Cockcroft-Gault vs eGFR) والكبدي (Child-Pugh)",
        "body": "• معادلة Cockcroft-Gault لحساب CrCl = [(140 - العمر) × الوزن(كجم)] / (72 × Cr) [× 0.85 للإناث]: هي المعيار التاريخي المعتمد في نشرات معظم الأدوية لتعديل الجرعة الكلوية (مثل DOACs وVancomycin وEnoxaparin)، بينما CKD-EPI eGFR يُستخدم لتصنيف مراحل CKD.\n• تصنيف Child-Pugh (A: 5–6، B: 7–9، C: 10–15) يقيّم القصور الكبدي بناءً على Bilirubin, Albumin, INR, Ascites, Encephalopathy.\n• تنبيه حاسم: تعديل الجرعة يعتمد دائماً على الدواء نفسه والاستطباب ومرجع الجرعات المعتمد، ولا يُعمّم بقانون واحد على جميع الأدوية!"
      },
      {
        "heading": "9.2 الأطفال، المسنون، والحمل والرضاعة (نظام FDA PLLR الحديث)",
        "body": "• الأطفال: تُحسب الجرعات بالوزن (mg/kg/day) مع التحقق دائماً من عدم تجاوز الجرعة القصوى للبالغين (Adult Max Cap)!\n• الحمل (نظام FDA PLLR — استبدل تصنيفات A/B/C/D/X القديمة!): يقدم وصفاً سردياً مبنياً على الدليل لمخاطر الجنين والأم والرضاعة. أمثلة ممنوعة قطعياً في الحمل: ACEi/ARBs (سمية كلوية جنينية وتشوهات)، Warfarin (خاصة الثلث الأول)، Valproate، وIsotretinoin!\n• المسنون: قاعدة 'Start Low, Go Slow' ومراجعة معايير Beers 2023."
      }
    ],
    "comparison_table": {
      "headers": [
        "الفئة الخاصة",
        "الأداة/المعيار المعتمد",
        "مثال دوائي حرج"
      ],
      "rows": [
        [
          "القصور الكلوي",
          "Cockcroft-Gault CrCl / KDIGO",
          "Enoxaparin & Dabigatran & Metformin (ممنوع < 30)"
        ],
        [
          "القصور الكبدي",
          "Child-Pugh (A/B/C)",
          "Paracetamol ≤ 2g/d؛ تجنب Rivaroxaban في Child-Pugh B/C"
        ],
        [
          "الحمل",
          "FDA PLLR (بديل A/B/C/D/X)",
          "ممنوع ACEi/ARBs وValproate (استخدم Labetalol/Methyldopa)"
        ],
        [
          "الأطفال",
          "mg/kg/day + Adult Max Cap",
          "تحقق من الوزن بالكيلوغرام (وليس الباوند!)"
        ]
      ]
    },
    "clinical_pearls": [
      "استبدلت FDA تصنيفات الحمل القديمة (A/B/C/D/X) بنظام PLLR السردي المبني على الدليل!",
      "في جرعات الأطفال، تحقق دائماً ألا تتجاوز الجرعة المحسوبة بالوزن الحد الأقصى للبالغين!",
      "تعديل الجرعة الكلوية في نشرات الأدوية يعتمد غالباً على Cockcroft-Gault CrCl وليس eGFR وحده."
    ],
    "red_flags": [
      "وصف ACEi أو ARB لامرأة حامل (فشل كلوي جنيني وOligohydramnios!).",
      "إعطاء Metformin لمريض eGFR < 30 mL/min (خطر الحماض اللبني Lactic Acidosis!)."
    ],
    "quick_check": {
      "question": "ما هو النظام الحديث المعتمد من FDA لتقييم سلامة الأدوية في الحمل والرضاعة بدلاً من تصنيفات A/B/C/D/X القديمة؟",
      "options": [
        "نظام PLLR (Pregnancy and Lactation Labeling Rule)",
        "مقياس Glasgow",
        "مقياس CURB-65",
        "تصنيف Child-Pugh"
      ],
      "correct_index": 0,
      "explanation": "نظام PLLR يوفر معلومات سريرية مفصّلة حول مخاطر الحمل والرضاعة والخصوبة بدلاً من الأحرف المبسطة القديمة."
    }
  },
  {
    "id": "di10",
    "title": "الوحدة 10: التداخلات في الأمراض المزمنة (Chronic Diseases & Polypharmacy)",
    "duration": "60 دقيقة",
    "reference": "ADA (2024), GINA, GOLD, KDIGO & NICE Multimorbidity Guidelines",
    "summary": "إدارة التداخلات في السكري والضغط وقصور القلب والربو/COPD والصرع والغدة الدرقية والقرحة، والتعامل مع تعدد الأدوية (Polypharmacy) والمطابقة الدوائية (Medication Reconciliation).",
    "lessons": [
      {
        "heading": "10.1 التداخلات الحرجة في الأمراض المزمنة (الربو، القرحة، الغدة، والسكري)",
        "body": "• الربو (Asthma): تجنب حاصرات بيتا غير الانتقائية (Propranolol) وNSAIDs في مرضى الربو المتحسس للأسبرين (تشنج قصبي قاتل!).\n• الغدة الدرقية (Levothyroxine): يُؤخذ على معدة فارغة قبل الإفطار بـ 30–60 دقيقة، ويُفصل 4 ساعات عن الكالسيوم والحديد وPPIs!\n• السكري: Beta-blockers قد تُخفي أعراض هبوط السكر (الرعشة وتسرع القلب) عدا التعرق! وFluoroquinolones تسبب تذبذباً شديداً بسكر الدم."
      },
      {
        "heading": "10.2 تعدد الأدوية (Polypharmacy) وDeprescribing والمطابقة الدوائية",
        "body": "• Polypharmacy (≥ 5 أدوية يومياً): يضاعف خطر التداخلات والـ Prescribing Cascade (وصف دواء جديد لعلاج عرض جانبي لدواء قديم — مثل وصف مدّر بول لعلاج وذمة الكاحل الناتجة عن Amlodipine!).\n• Medication Reconciliation: مطابقة قائمة أدوية المريض الكاملة عند الدخول، النقل، والخروج لمنع الإغفال والتكرار."
      }
    ],
    "comparison_table": {
      "headers": [
        "المرض المزمن",
        "الدواء المتداخل/الممنوع",
        "الخطر والبديل الآمن"
      ],
      "rows": [
        [
          "الربو (Asthma)",
          "Non-selective Beta-blockers (Propranolol)",
          "تشنج قصبي حاد ← تجنبها"
        ],
        [
          "قصور الغدة الدرقية",
          "Levothyroxine + Iron/Calcium",
          "فشل الامتصاص ← فصل 4 ساعات"
        ],
        [
          "قرحة المعدة (PUD)",
          "NSAIDs / Steroids + Anticoagulants",
          "نزيف هضمي ← إضافة PPI أو تجنب NSAID"
        ]
      ]
    },
    "clinical_pearls": [
      "ابحث دائماً عن 'Prescribing Cascade' في مرضى Polypharmacy قبل إضافة دواء جديد!",
      "افصل Levothyroxine عن الحديد والكالسيوم بمقدار 4 ساعات على الأقل!",
      "التعرق هو العلامة الوحيدة لهبوط السكر التي لا تخفيها حاصرات بيتا (Beta-blockers)."
    ],
    "red_flags": [
      "إعطاء Propranolol لمريض ربو قصبي (نوبة ربو قاتلة!).",
      "إغفال أدوية مزمنة حرجة (مثل مضادات الصرع أو التخثر) عند الخروج من المستشفى بسبب غياب Medication Reconciliation."
    ],
    "quick_check": {
      "question": "كم ساعة يجب الفصل بين Levothyroxine ومكملات الحديد أو الكالسيوم لضمان الامتصاص الأمثل؟",
      "options": [
        "4 ساعات على الأقل",
        "5 دقائق",
        "يُؤخذان معاً في نفس اللحظة",
        "لا يوجد تداخل"
      ],
      "correct_index": 0,
      "explanation": "الحديد والكالسيوم يرتبطان بـ Levothyroxine في الأمعاء ويقللان امتصاصه بشكل كبير."
    }
  },
  {
    "id": "di11",
    "title": "الوحدة 11: الأدوية عالية الخطورة (High-Alert Medications — ISMP)",
    "duration": "60 دقيقة",
    "reference": "ISMP List of High-Alert Medications in Acute Care Settings (2024)",
    "summary": "بروتوكولات السلامة للأدوية عالية الخطورة: الإنسولين، مضادات التخثر، الأفيونيات، الكيماوي، الإلكترولايت المركزة (KCl)، المرخيات العضلية، وMethotrexate الأسبوعي!",
    "lessons": [
      {
        "heading": "11.1 الإلكترولايت المركزة (KCl) وMethotrexate الأسبوعي",
        "body": "• Potassium Chloride (KCl) المركز: ممنوع إعطاؤه IV Push أبداً (يسبب توقف قلب فوري!)، ويجب سحبه من وحدات التمريض وتوفيره مخففاً جاهزاً فقط!\n• Methotrexate (للروماتويد والصدفية): يُؤخذ مرة واحدة أسبوعياً (Once WEEKLY) وليس يومياً! إعطاؤه يومياً بالخطأ يسبب تثبيط نخاع عظم قاتل (Pancytopenia) وتقرحات فموية شديدة!"
      },
      {
        "heading": "11.2 الإنسولين، الهيبارين، والمرخيات العضلية (NMBAs)",
        "body": "• Independent Double Check: فحص مزدوج مستقل من ممارسَين قبل إعطاء الإنسولين الوريدي، الهيبارين، الكيماوي، وPCA Opioids.\n• المرخيات العضلية (Rocuronium, Succinylcholine): تُخزّن منفصلة بملصق تحذيري واضح 'WARNING: PARALYZING AGENT — CAUSES RESPIRATORY ARREST'."
      }
    ],
    "comparison_table": {
      "headers": [
        "الدواء عالي الخطورة",
        "الخطأ الكارثي الأشيع",
        "حاجز السلامة (ISMP 2024)"
      ],
      "rows": [
        [
          "Concentrated KCl",
          "حقن وريدي مباشر (IV Push)",
          "إزالته من الأقسام + أكياس مخففة جاهزة فقط"
        ],
        [
          "Oral Methotrexate",
          "صرفه يومياً بدلاً من أسبوعياً",
          "تحديد يوم ثابت بالأسبوع + تنبيه إلكتروني إجباري"
        ],
        [
          "Insulin / Heparin",
          "خطأ جرعة 10× أو خلط الأنواع",
          "Independent Double Check + كتابة Units كاملة"
        ]
      ]
    },
    "clinical_pearls": [
      "Methotrexate لأمراض المناعة يُعطى مرة واحدة في الأسبوع فقط (مع Folic Acid في بقية الأيام)!",
      "لا يُعطى KCl المركز حقناً وريدياً مباشراً أبداً — توقف قلب فوري!",
      "الفحص المزدوج المستقل (Independent Double Check) يعني أن يحسب كل ممارس الجرعة بمعزل عن الآخر."
    ],
    "red_flags": [
      "وجود أمبولة KCl مركزة مفتوحة بجانب سرير المريض أو في عربة الطوارئ!",
      "وصفة Methotrexate فموي مكتوب عليها 'Daily' لمريض روماتويد!"
    ],
    "quick_check": {
      "question": "ما هو التكرار الصحيح لتناول Methotrexate الفموي لعلاج التهاب المفاصل الروماتويدي (Rheumatoid Arthritis)؟",
      "options": [
        "مرة واحدة أسبوعياً (Once Weekly)",
        "ثلاث مرات يومياً",
        "كل 6 ساعات",
        "مرتين يومياً"
      ],
      "correct_index": 0,
      "explanation": "الجرعة اليومية من Methotrexate في الروماتويد خطأ قاتل يسبب تثبيط نخاع عظم وتسمماً شديداً."
    }
  },
  {
    "id": "di12",
    "title": "الوحدة 12: الحساسية وموانع الاستخدام وتكرار العلاج (Allergy & Contraindications)",
    "duration": "55 دقيقة",
    "reference": "AAAAI Drug Allergy Practice Parameter (2022/2024) & BNF",
    "summary": "التمييز بين الحساسية الحقيقية (IgE / Type I–IV) والآثار الجانبية، التصالب بين البيتالاكتام (Cross-Reactivity والسلاسل الجانبية R1)، موانع الاستخدام المطلقة والنسبية، وتقييم الحساسية.",
    "lessons": [
      {
        "heading": "12.1 التمييز بين الحساسية الحقيقية والآثار الجانبية (ADR vs Allergy)",
        "body": "• الحساسية الحقيقية: استجابة مناعية (Type I IgE: شرى، وذمة وعائية، صدمة تأقية؛ Type IV: SJS/TEN وDRESS — ممنوع إعادة التعرض أبداً!).\n• الآثار الجانبية/عدم التحمل: مثل الغثيان مع Erythromycin أو الإسهال مع Amox-Clav — ليست حساسية حقيقية ولا تمنع استخدام الفئة!"
      },
      {
        "heading": "12.2 التصالب بين البنسلين والسيفالوسبورينات (R1 Side Chain)",
        "body": "• المعلومة القديمة «تصالب 10%» ثبت خطؤها! التصالب الحقيقي يعتمد على تشابه السلسلة الجانبية R1 وهو < 1–2% مع السيفالوسبورينات من الجيل 3/4 (مثل Ceftriaxone وCefepime) و< 1% مع الكاربابينيمات (Meropenem) و0% مع Aztreonam!"
      }
    ],
    "comparison_table": {
      "headers": [
        "نوع التفاعل",
        "مثال سريري",
        "هل يُعاد التعرض للدواء؟"
      ],
      "rows": [
        [
          "عدم تحمل/أثر جانبي",
          "غثيان مع Erythromycin",
          "نعم (ليس حساسية مناعية)"
        ],
        [
          "Type I (IgE)",
          "شرى/صفير/صدمة مع Penicillin",
          "تجنب البنسلين؛ Ceftriaxone/Meropenem آمنان غالباً"
        ],
        [
          "Type IV (SCAR)",
          "SJS / TEN / DRESS",
          "ممنوع منعاً باتاً مدى الحياة (Absolute Contraindication)!"
        ]
      ]
    },
    "clinical_pearls": [
      "أكثر من 90% ممن يُسجّل في ملفهم «حساسية بنسلين» ليس لديهم حساسية حقيقية عند التقييم (Penicillin Delabeling)!",
      "Ceftriaxone وCefepime وMeropenem تملك سلاسل جانبية R1 مختلفة عن البنسلين وتصالبها < 1–2%.",
      "بعد SJS/TEN أو DRESS يُمنع إعادة إعطاء الدواء المسبب مدى الحياة حتى مع إزالة التحسس!"
    ],
    "red_flags": [
      "تسلّخ جلدي وتقرحات فموية وحمى بعد بدء دواء (SJS/TEN — أوقف الدواء فوراً!).",
      "حمى + طفح + ارتفاع اليوزينيات + ارتفاع LFTs بعد 2–6 أسابيع من Allopurinol أو مضاد صرع (متلازمة DRESS!)."
    ],
    "quick_check": {
      "question": "أي تفاعل دوائي مما يلي يُعد مانعاً مطلقاً لإعادة إعطاء الدواء مدى الحياة (حتى مع محاولة إزالة التحسس)؟",
      "options": [
        "متلازمة Stevens-Johnson (SJS/TEN) أو DRESS",
        "غثيان خفيف بعد القرص",
        "صداع عابر",
        "جفاف فم خفيف"
      ],
      "correct_index": 0,
      "explanation": "التفاعلات الجلدية الشديدة المتواسطة بالخلايا التائية (SCAR: SJS/TEN/DRESS) قاتلة ويُمنع إعادة التعرض فيها قطعياً."
    }
  },
  {
    "id": "di13",
    "title": "الوحدة 13: المراجعة الصيدلانية والتدخلات السريرية (Clinical Pharmacy Review)",
    "duration": "55 دقيقة",
    "reference": "ASHP Guidelines on Documenting Pharmaceutical Care & SOAP Framework",
    "summary": "منهجية المراجعة الصيدلانية الشاملة، تصنيف المشكلات الدوائية (DRPs)، توثيق التدخلات السريرية بصيغة SOAP/SBAR، وضع خطة المراقبة المخبرية، وتثقيف المريض (Counseling).",
    "lessons": [
      {
        "heading": "13.1 اكتشاف المشكلات الدوائية (DRPs) والتواصل بصيغة SBAR",
        "body": "• المشكلات الدوائية (DRPs): دواء بلا استطباب، استطباب بلا دواء، دواء غير فعّال، جرعة منخفضة جداً، جرعة عالية جداً، تفاعل دوائي/أثر جانبي، وعدم الالتزام.\n• التواصل مع الطبيب بصيغة SBAR (Situation, Background, Assessment, Recommendation): عرض موجز ومبني على الدليل العلمي يرفع نسبة قبول التدخل الصيدلاني إلى > 90%!"
      },
      {
        "heading": "13.2 خطة المراقبة وتثقيف المريض (Teach-Back Method)",
        "body": "• خطة المراقبة تحدد: ماذا نراقب (فعالية + سمية)، متى (مثلاً Cr وK+ بعد 1–2 أسبوع من بدء ACEi)، وما القيمة الحرجة.\n• أسلوب Teach-Back: اطلب من المريض أن يشرح لك بطريقته كيف ومتى سيأخذ دواءه — أقوى وسيلة لتأكيد الفهم ومنع أخطاء الاستخدام المنزلي!"
      }
    ],
    "comparison_table": {
      "headers": [
        "خطوة المراجعة الصيدلانية",
        "الهدف العملي",
        "مثال تطبيقي"
      ],
      "rows": [
        [
          "Medication Reconciliation",
          "منع الإغفال والتكرار",
          "مقارنة أدوية المنزل بأدوية التنويم"
        ],
        [
          "SBAR Communication",
          "تدخل مهني مقنع للطبيب",
          "اقتراح Pantoprazole بدلاً من Omeprazole مع Clopidogrel"
        ],
        [
          "Teach-Back Counseling",
          "ضمان فهم المريض",
          "شرح علامات النزيف لمريض Warfarin وسؤاله إعادة شرحها"
        ]
      ]
    },
    "clinical_pearls": [
      "أسلوب Teach-Back يخفض إعادة التنويم الناتجة عن أخطاء الدواء في المنزل بنسبة كبيرة.",
      "وثّق دائماً التدخل الصيدلاني والمخبرية والمرجع بوضوح في ملف المريض.",
      "راقب Cr وK+ خلال 1–2 أسبوع بعد بدء أو رفع جرعة ACEi/ARB أو Spironolactone."
    ],
    "red_flags": [
      "إخراج مريض بـ Warfarin أو Insulin دون تثقيف عملي (Teach-Back) وموعد متابعة مخبرية!"
    ],
    "quick_check": {
      "question": "ما هو أسلوب التثقيف الصيدلاني الأكثر فعالية للتأكد من فهم المريض لطريقة استخدام دوائه في المنزل؟",
      "options": [
        "أسلوب Teach-Back (أن يشرح المريض بطريقته كيف سيستخدم الدواء)",
        "إعطاؤه النشرة الورقية فقط",
        "سؤاله: هل فهمت؟ (نعم/لا)",
        "عدم شرح شيء"
      ],
      "correct_index": 0,
      "explanation": "سؤال 'هل فهمت؟' يجاب عليه بـ 'نعم' مجاملةً؛ أما Teach-Back فيكشف أي التباس فوراً ويصححه."
    }
  },
  {
    "id": "di14",
    "title": "الوحدة 14: الأخطاء الدوائية وسلامة المريض (Medication Errors & Patient Safety)",
    "duration": "55 دقيقة",
    "reference": "WHO Medication Without Harm, ISMP & Joint Commission NPSG (2024)",
    "summary": "أنواع الأخطاء الدوائية (الوصف، الصرف، الإعطاء، المراقبة)، الأدوية المتشابهة شكلاً ونطقاً (LASA & Tall Man Lettering)، الإبلاغ غير العقابي، وتحليل السبب الجذري (Root Cause Analysis — RCA).",
    "lessons": [
      {
        "heading": "14.1 الأدوية المتشابهة (LASA) وTall Man Lettering",
        "body": "• LASA (Look-Alike Sound-Alike): أدوية تتشابه أسماؤها أو عبواتها (مثل hydroXYZine vs hydrALAZINE، DOBUTamine vs DOPamine، vinBLAStine vs vinCRIStine).\n• الحل المعتمد من FDA/ISMP: استخدام حروف Tall Man Lettering، فصلها في التخزين على رفوف متباعدة، واستخدام مسح الباركود (BCMA) قبل الإعطاء!"
      },
      {
        "heading": "14.2 ثقافة السلامة العادلة (Just Culture) وتحليل السبب الجذري (RCA)",
        "body": "• ثقافة السلامة الحديثة لا تلوم الفرد بل تبحث عن ثغرات النظام (Swiss Cheese Model) عبر تحليل السبب الجذري (RCA) والإبلاغ الطوعي عن الأخطاء والأخطاء الوشيكة (Near Misses) لمنع تكرارها مستقبلاً."
      }
    ],
    "comparison_table": {
      "headers": [
        "نوع الخطأ/المفهوم",
        "مثال عملي",
        "إجراء الوقاية النظامي"
      ],
      "rows": [
        [
          "LASA Drugs",
          "hydrALAZINE vs hydroXYZine",
          "Tall Man Lettering + فصل التخزين + BCMA"
        ],
        [
          "Near Miss",
          "اكتشاف خطأ جرعة 10× قبل وصوله للمريض",
          "الإبلاغ عنه لتحسين النظام ومنع وقوعه مستقبلاً"
        ],
        [
          "Root Cause Analysis (RCA)",
          "حادث جسيم (Sentinel Event)",
          "تحليل ثغرات النظام وتصميم حواجز أمان دائمة"
        ]
      ]
    },
    "clinical_pearls": [
      "استخدام الباركود (BCMA) والمضخات الذكية (Smart Pumps) يخفض أخطاء الإعطاء بأكثر من 50%.",
      "الإبلاغ عن الأخطاء الوشيكة (Near Misses) هو أثمن كنز لمنع الكوارث قبل وقوعها!",
      "ثقافة السلامة (Just Culture) تصلح النظام ولا تكتفي بمعاقبة الموظف."
    ],
    "red_flags": [
      "تخزين دوائين من LASA بجانب بعضهما في نفس الدرج!",
      "تجاوز تنبيهات النظام الإلكتروني (Alert Fatigue) دون قراءتها!"
    ],
    "quick_check": {
      "question": "ما الهدف الأساسي من استخدام تقنية 'Tall Man Lettering' (مثل hydrALAZINE وhydroXYZine)؟",
      "options": [
        "إبراز الفروق بين أسماء الأدوية المتشابهة (LASA) لتقليل أخطاء الاختيار والصرف",
        "تجميل شكل الملصق فقط",
        "زيادة سعر الدواء",
        "تغيير المادة الفعالة"
      ],
      "correct_index": 0,
      "explanation": "تساعد الأحرف الكبيرة في وسط الاسم على لفت الانتباه للفرق بين الأدوية المتشابهة ومنع الخلط القاتل."
    }
  }
];
