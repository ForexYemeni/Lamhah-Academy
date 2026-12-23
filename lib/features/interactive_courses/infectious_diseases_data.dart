// Course 8 Part 1 (Expanded): 10 Deep Clinical Infectious Diseases & Antimicrobial Mastery Modules
const List<Map<String, dynamic>> kInfectiousModules = [
  {
    "id": "id1",
    "title": "الوحدة 01: أساسيات الأمراض المعدية والاستجابة المناعية (Basic Principles & Host Defense)",
    "duration": "65 دقيقة",
    "reference": "Mandell's Principles & Practice of Infectious Diseases (9th Ed) & Sepsis-3 Consensus (2024)",
    "summary": "تغطي هذه الوحدة البنية العميقة للمناعة الفطرية والمكتسبة، تصنيف الممرضات (Gram+/Gram-/Atypical/Fungi/Viruses/Parasites)، التمييز الحاسم بين Colonization وInfection، أنماط الحمى التشخيصية، تفسير مؤشرات الالتهاب (WBC, CRP, ESR, Procalcitonin, Lactate)، ومعايير Sepsis-3 وSOFA/qSOFA.",
    "lessons": [
      {
        "heading": "1. المناعة الفطرية (Innate) مقابل المكتسبة (Adaptive) وأهمية العوز المناعي",
        "body": "• المناعة الفطرية (Innate Immunity): خط الدفاع الأول الفوري (0–12 ساعة)، غير نوعية وبلا ذاكرة؛ تشمل الحواجز التشريحية (الجلد، المخاط، حموضة المعدة)، العدلات (Neutrophils — خط الدفاع الأول ضد البكتيريا والفطريات)، البالعات (Macrophages)، الخلايا القاتلة الطبيعية (NK cells)، ونظام المتممة (Complement C3b للطهي Opsonization وC5b-9 لمركب الهجوم الغشائي MAC — نقصه يسبب عدوى متكررة بـ Neisseria!).\n• المناعة المكتسبة (Adaptive Immunity): تستغرق أياماً لكنها نوعية وذات ذاكرة طويلة:\n  - المناعة الخلوية (T-cells: CD4+ Helper وCD8+ Cytotoxic): تحارب الفيروسات، الفطريات، والمتفطرات داخل الخلوية (TB, PCP, CMV, Toxoplasma).\n  - المناعة الخلطية (B-cells & Antibodies: IgM للعدوى الحادة، IgG للذاكرة والمناعة، IgA للأغشية المخاطية): تحارب البكتيريا المحفظة (Encapsulated: S. pneumoniae, H. influenzae, N. meningitidis — خطورة شديدة بعد استئصال الطحال Asplenia!)."
      },
      {
        "heading": "2. تصنيف الممرضات والفرق الحاسم بين Colonization وInfection",
        "body": "• البكتيريا: موجبة الغرام (Staph, Strep, Enterococcus, Listeria)، سالبة الغرام (E. coli, Klebsiella, Pseudomonas, Acinetobacter, Neisseria)، ولا نموذجية (Mycoplasma, Chlamydia, Legionella — لا تملك جدار خلية أو داخل خلوية، لذا لا تستجيب للبيتالاكتام!).\n• الاستعمار (Colonization) مقابل العدوى (Infection): الاستعمار هو وجود ميكروب وتكاثره على سطح الجسم أو في البول/البلغم دون أذية نسيجية أو استجابة التهابية (مثل البيلة الجرثومية اللاعرضية لدى غير الحامل أو MRSA بالأنف) — علاجه بالمضادات خطأ طبي جسيم يولّد مقاومة MDR! أما العدوى فهي غزو نسيجي مع التهاب وأعراض سريرية.\n• فرضيات Koch الكلاسيكية والجزيئية: ربط الميكروب بالمرض وعزله أو إثبات مادته الوراثية (PCR/NGS) في الأنسجة المصابة."
      },
      {
        "heading": "3. أنماط الحمى السريرية (Fever Patterns) كأداة تشخيصية",
        "body": "• الحمى السلمية الصاعدة (Step-ladder Fever) مع تباطؤ النبض النسبي (Faget Sign — نبض < 90 رغم حرارة 39.5°C): كلاسيكية في الحمى التيفية (Typhoid Fever) وLegionella وBrucella.\n• الحمى الدورية المنتظمة (Periodic/Intermittent): كل 48 ساعة (Tertian — P. vivax & P. ovale)، كل 72 ساعة (Quartan — P. malariae)، أو غير منتظمة/يومية في الملاريا الخبيثة (P. falciparum).\n• الحمى المتموجة (Undulant Fever): ترتفع مساءً مع تعرق ليلي غزير برائحة مميزة وآلام مفاصل ← البروسيلا (Brucellosis).\n• الحمى المستمرة (Continuous): تذبذب < 1°C يومياً ← الالتهاب الرئوي الفصي أو التيفوس.\n• حمى Pel-Ebstein: أيام من الحمى تليها أيام طبيعية ← لمفوما هودجكن (سبب غير إنتاني مهم في FUO!)."
      },
      {
        "heading": "4. مؤشرات الالتهاب (Biomarkers) ومعايير Sepsis-3 وSOFA/qSOFA",
        "body": "• كريات الدم البيضاء (WBC): الطبيعي 4–11×10^9/L؛ الارتفاع > 12 مع انزياح لليسار (Bands > 10%) يرجّح عدوى بكتيرية، بينما الانخفاض < 4 (Leukopenia) في مريض إنتاني علامة إنذار سيئة جداً.\n• CRP مقابل ESR: يرتفع CRP خلال 6 ساعات وينخفض سريعاً مع الاستجابة، بينما ESR بطيء الارتفاع والانخفاض (مفيد في التهاب العظم والتهاب الشريان الصدغي).\n• Procalcitonin (PCT): < 0.1 ng/mL طبيعي | 0.1–0.25 استبعاد بكتيري | > 0.5 عدوى بكتيرية مرجحة | > 2.0 إنتان بكتيري شديد. انخفاضه ≥ 80% من الذروة يوجه إيقاف المضاد الحيوي بأمان.\n• Lactate: < 2.0 طبيعي | > 2.0 نقص تروية نسيجي | ≥ 4.0 صدمة شديدة وحاجة فورية لـ 30 mL/kg سوائل.\n• Sepsis-3: خلل أعضاء مهدد للحياة (ارتفاع SOFA ≥ 2 نقطة)؛ وqSOFA (RR ≥ 22، SBP ≤ 100، تغير وعي GCS < 15) للفحص السريع."
      }
    ],
    "comparison_table": {
      "headers": [
        "المؤشر السريري/المخبري",
        "القيمة المرجعية",
        "دلالة الارتفاع/التغير",
        "الاستخدام السريري"
      ],
      "rows": [
        [
          "Procalcitonin (PCT)",
          "< 0.1 ng/mL",
          "> 0.5 بكتيري | > 2.0 إنتان شديد",
          "تمييز بكتيري/فيروسي وإيقاف المضاد"
        ],
        [
          "Serum Lactate",
          "< 2.0 mmol/L",
          "> 2.0 نقص تروية | ≥ 4.0 صدمة",
          "تقييم شدة الصدمة ومتابعة الإنعاش"
        ],
        [
          "CRP",
          "< 5 mg/L",
          "> 100 عدوى بكتيرية حادة",
          "متابعة الاستجابة السريعة للعلاج"
        ],
        [
          "qSOFA Score",
          "0–3 نقاط",
          "≥ 2 ينذر بارتفاع الوفيات 3–14×",
          "فرز سريع عند السرير لتصعيد الرعاية"
        ]
      ]
    },
    "clinical_pearls": [
      "لا تعالج الاستعمار البكتيري (Colonization) مثل البيلة الجرثومية اللاعرضية لدى غير الحامل — يولّد مقاومة MDR دون فائدة!",
      "انخفاض Procalcitonin بنسبة ≥ 80% من ذروته أو هبوطه < 0.5 ng/mL يدعم إيقاف المضاد الحيوي بأمان (تجربتا SAPS وPRORATA).",
      "تباطؤ النبض النسبي مع الحمى العالية (Faget Sign) علامة كلاسيكية في الحمى التيفية (Typhoid) وLegionella.",
      "المرضى مستأصلو الطحال (Asplenia) معرضون لصدمة إنتانية خاطفة بالبكتيريا المحفظة (S. pneumoniae, N. meningitidis, H. influenzae) ويحتاجون لقاحات دورية.",
      "غياب الحمى أو انخفاض الحرارة (< 36.0°C) لدى كبار السن والمناعيين لا ينفي الإنتان بل يرتبط بوفيات أعلى!"
    ],
    "red_flags": [
      "ارتفاع SOFA ≥ 2 أو qSOFA ≥ 2 (RR ≥ 22، SBP ≤ 100، تغير وعي GCS < 15).",
      "انخفاض كريات الدم البيضاء WBC < 4,000/µL أو حرارة < 36.0°C (Cold Sepsis عالي الوفيات!).",
      "ارتفاع اللاكتات > 2.0 mmol/L رغم ضغط دم طبيعي ظاهرياً (Cryptic / Occult Shock).",
      "انخفاض الصفيحات الدموية الحاد (< 100,000) مع ارتفاع INR (بداية تخثر منتشر DIC بسبب الإنتان)."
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
      "explanation": "Procalcitonin يرتفع نوعياً في العدوى البكتيرية (> 0.5 ng/mL) وينخفض سريعاً عند السيطرة على العدوى، مما يقلل الاستخدام المفرط للمضادات."
    }
  },
  {
    "id": "id2",
    "title": "الوحدة 02: المضادات الحيوية ومقاومة المضادات (Antibiotics & AMR)",
    "duration": "70 دقيقة",
    "reference": "Sanford Guide to Antimicrobial Therapy (2024) & IDSA AMR Guidance (2024)",
    "summary": "مرجع شامل لتصنيف المضادات الحيوية حسب آلية العمل، أجيال السيفالوسبورينات (1–5)، مبادئ PK/PD (T>MIC, Cmax/MIC, AUC/MIC)، استراتيجيات علاج البكتيريا المقاومة MDR (MRSA, VRE, ESBL, CRE, MDR-Pseudomonas)، وبرامج Antimicrobial Stewardship.",
    "lessons": [
      {
        "heading": "1. مثبطات جدار الخلية (Cell Wall Inhibitors — Bactericidal)",
        "body": "• البنسلينات (Penicillins): Penicillin G (للزهري والمكورات العقدية)، Amoxicillin-Clavulanate (يغطي البيتالاكتاماز واللاهوائيات)، وPiperacillin-Tazobactam (4.5g IV q6h — واسع الطيف يغطي Pseudomonas واللاهوائيات، لكن احذر سميته الكلوية عند جمعه مع Vancomycin!).\n• السيفالوسبورينات (Cephalosporins — الأجيال 1 إلى 5):\n  - الجيل 1 (Cefazolin/Cephalexin): ممتاز لـ MSSA وStreptococci والوقاية الجراحية.\n  - الجيل 2 (Cefuroxime/Cefoxitin): Gram+ وGram- معتدل (Cefoxitin يغطي لاهوائيات البطن).\n  - الجيل 3 (Ceftriaxone 1–2g IV، Ceftazidime لـ Pseudomonas): اختراق ممتاز للـ CSF؛ لا يغطي MRSA أو Listeria أو Enterococcus.\n  - الجيل 4 (Cefepime 2g IV q8h): واسع الطيف + Pseudomonas + AmpC؛ خطر سمية عصبية (Encephalopathy) في الفشل الكلوي!\n  - الجيل 5 (Ceftaroline): السيفالوسبورين الوحيد الذي يغطي MRSA!\n• الكاربابينيمات (Meropenem 1g q8h, Imipenem, Ertapenem): الخط الأول لـ ESBL؛ Ertapenem لا يغطي Pseudomonas أو Acinetobacter!"
      },
      {
        "heading": "2. مثبطات تصنيع البروتين والأحماض النووية (Protein & DNA/RNA Inhibitors)",
        "body": "• Aminoglycosides (Gentamicin, Amikacin — 30S، قاتلة): تعتمد على التركيز (جرعة يومية واحدة Extended-interval لتقليل السمية الكلوية والسمعية)، فعالة ضد Gram- الهوائية فقط (تحتاج أكسجين لدخول الخلية لذا لا تغطي اللاهوائيات!).\n• Macrolides (Azithromycin, Clarithromycin — 50S) وTetracyclines (Doxycycline — 30S): تغطي اللا نموذجيات (Atypicals: Mycoplasma, Chlamydia, Legionella)؛ Doxycycline ممتاز أيضاً لـ MRSA الجلدي والبروسيلا.\n• Clindamycin (50S): ممتاز لللاهوائيات فوق الحجاب الحاجز وتثبيط سموم S. pyogenes/S. aureus، لكنه أعلى سبب لـ C. difficile!\n• Linezolid (50S): فعال ضد MRSA وVRE (اختراق ممتاز للرئة!)؛ احذر قلة الصفيحات (> أسبوعين) ومتلازمة السيروتونين مع SSRIs.\n• Fluoroquinolones (Ciprofloxacin لـ Gram-/Pseudomonas، Levofloxacin/Moxifloxacin للتنفسية): تحذيرات FDA الصارمة: تمزق وتر أخيل، إطالة QTc، اعتلال أعصاب، وتسلخ الأبهر.\n• Metronidazole: خط أول لللاهوائيات تحت الحجاب الحاجز (Bacteroides fragilis) والطفيليات (Giardia, Entamoeba)."
      },
      {
        "heading": "3. حركية وديناميكية الدواء (PK/PD) وضبط Vancomycin بـ AUC/MIC",
        "body": "• Time-Dependent (T > MIC): البيتالاكتام (Penicillins, Cephalosporins, Carbapenems) — تعتمد فعاليتها على مدة بقاء التركيز فوق MIC؛ لذا يُفضل التسريب الممتد (Extended Infusion خلال 3–4 ساعات) لـ Pip-Tazo وCefepime وMeropenem في مرضى ICU!\n• Concentration-Dependent (Cmax / MIC): الأمينوغليكوزيدات — جرعة عالية مرة يومياً لتحقيق ذروة قاتلة وتأثير Post-Antibiotic Effect.\n• AUC / MIC Dependent: فانكومايسين (Vancomycin) — إرشادات IDSA الحديثة (2020/2024) تعتمد هدف AUC/MIC بين 400–600 بدلاً من Trough (15–20) وحده، مما خفّض الفشل الكلوي الحاد بنسبة 40%!"
      },
      {
        "heading": "4. بكتيريا MDR (MRSA, ESBL, CRE, VRE) وركائز Antimicrobial Stewardship",
        "body": "• MRSA: Vancomycin IV (AUC/MIC 400–600) أو Linezolid (ممتاز للرئة) أو Daptomycin (ممتاز لتجرثم الدم والشغاف، ممنوع للرئة!).\n• ESBL (E. coli/Klebsiella): الخط الأول Carbapenems (Meropenem/Ertapenem) — تجربة MERINO أثبتت تفوق Meropenem على Pip-Tazo في تجرثم الدم بـ ESBL!\n• CRE (Carbapenem-Resistant Enterobacterales): Ceftazidime-Avibactam أو Meropenem-Vaborbactam أو Cefiderocol.\n• VRE: Linezolid أو High-dose Daptomycin (8–12 mg/kg).\n• ركائز Stewardship الـ 5: 1) سحب المزارع قبل المضاد، 2) اختيار تجريبي مبني على Antibiogram المحلي، 3) De-escalation خلال 48–72 ساعة، 4) التحويل المبكر من IV إلى PO، 5) أقصر مدة علاجية مثبتة بالدليل."
      }
    ],
    "comparison_table": {
      "headers": [
        "الكائن المقاوم (MDR)",
        "الخط العلاجي الأول (IDSA 2024)",
        "البديل المعتمد",
        "ملاحظة سريرية حرجة"
      ],
      "rows": [
        [
          "MRSA",
          "Vancomycin (AUC/MIC 400–600)",
          "Linezolid / Daptomycin",
          "Daptomycin يتعطل بالـ Surfactant (ممنوع للرئة!)"
        ],
        [
          "ESBL (E. coli/Klebsiella)",
          "Meropenem 1g IV q8h",
          "Ertapenem (للعدوى المستقرة)",
          "تجربة MERINO: تجنب Pip-Tazo في تجرثم الدم"
        ],
        [
          "CRE",
          "Ceftazidime-Avibactam",
          "Meropenem-Vaborbactam / Cefiderocol",
          "استشارة أمراض معدية (ID Consult) إلزامية"
        ],
        [
          "VRE",
          "Linezolid 600mg q12h",
          "Daptomycin 8–12 mg/kg",
          "راقب الصفيحات مع Linezolid وCPK مع Daptomycin"
        ]
      ]
    },
    "clinical_pearls": [
      "هدف جرعة Vancomycin الحديث (IDSA 2024) هو AUC/MIC بين 400–600 لتقليل سمية الكلى مقارنة بـ Trough وحده.",
      "Daptomycin يُعطّل بواسطة Surfactant الرئة — ممنوع استخدامه في الالتهاب الرئوي (Pneumonia)!",
      "الجيل الخامس من السيفالوسبورينات (Ceftaroline) هو السيفالوسبورين الوحيد الفعّال ضد MRSA.",
      "التسريب الممتد (Extended Infusion 3–4h) لـ Cefepime وMeropenem وPip-Tazo يرفع البقيا في مرضى الصدمة الإنتانية.",
      "Ertapenem لا يغطي Pseudomonas ولا Acinetobacter — لا تستخدمه في HAP/VAP أو الحمى العدلية!"
    ],
    "red_flags": [
      "ارتفاع الكرياتينين ≥ 0.3 mg/dL خلال 48 ساعة أثناء الجمع بين Vancomycin + Piperacillin-Tazobactam (استبدل Pip-Tazo بـ Cefepime!).",
      "إسهال مائي متكرر > 3 مرات/يوم بعد مضاد حيوي واسع الطيف (اشتباه فوري بـ C. difficile!).",
      "إطالة فترة QTc > 500 ms عند الجمع بين Fluoroquinolones أو Macrolides (خطر Torsades de Pointes).",
      "تشوش ذهني أو رمع عضلي (Myoclonus) لدى مريض فشل كلوي يتلقى Cefepime (Cefepime Neurotoxicity)."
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
    "duration": "65 دقيقة",
    "reference": "IDSA/ATS CAP & HAP/VAP Guidelines & WHO Consolidated TB Guidelines (2024)",
    "summary": "تشخيص وعلاج الالتهاب الرئوي المكتسب من المجتمع (CAP) ومقياس CURB-65، الالتهاب الرئوي المكتسب من المستشفى والتهوية (HAP/VAP)، الالتهاب الرئوي الاستنشاقي والخراج الرئوي، والسل الحساس (RIPE) والمقاوم للأدوية المتعددة (MDR-TB — نظام BPaLM).",
    "lessons": [
      {
        "heading": "1. الالتهاب الرئوي المجتمعي (CAP) ومقياس CURB-65",
        "body": "• الممرضات الأهم: S. pneumoniae (الأشيع)، H. influenzae، واللا نموذجيات (Mycoplasma, Chlamydia, Legionella — تسبب نقص صوديوم وإسهالاً وارتفاع LFTs!).\n• مقياس CURB-65 (نقطة لكل بند): Confusion (تشوش)، Urea > 7 mmol/L (BUN > 19)، RR ≥ 30، BP (< 90/60)، العمر ≥ 65:\n  - 0–1 (منزلي): Amoxicillin 1g TID أو Doxycycline 100mg BID (أو Amox-Clav + Macrolide إذا أمراض مزمنة).\n  - 2 (تنويم بالقسم): Ceftriaxone 1–2g IV + Azithromycin 500mg (أو Levofloxacin 750mg).\n  - ≥ 3 (عناية مركزة ICU): Beta-lactam + Macrolide (أو Fluoroquinolone) + تقييم Hydrocortisone في CAP الشديد (تجربة CAPE COD خفّضت الوفيات!).\n• المدة: 5 أيام على الأقل بشرط استقرار العلامات الحيوية لمدة 48 ساعة."
      },
      {
        "heading": "2. التهاب الرئة المكتسب من المستشفى والتهوية (HAP / VAP)",
        "body": "• التعريف: HAP بعد ≥ 48 ساعة من التنويم | VAP بعد ≥ 48 ساعة من التنبيب الرغامي.\n• التغطية التجريبية (IDSA/ATS): يجب تغطية Pseudomonas (Cefepime 2g q8h أو Pip-Tazo 4.5g q6h أو Meropenem 1g q8h) + تغطية MRSA (Vancomycin أو Linezolid) عند وجود عوامل خطورة (مضادات وريدية خلال 90 يوماً أو انتشار MRSA > 20%).\n• المدة القياسية: 7 أيام فقط! إطالتها إلى 14 يوماً لا تحسّن البقيا وتزيد المقاومة وC. difficile.\n• حزمة الوقاية من VAP: رفع رأس السرير 30–45°، فطام يومي عن التهدئة (SAT/SBT)، ونظافة الفم."
      },
      {
        "heading": "3. الالتهاب الرئوي الاستنشاقي (Aspiration) والخراج الرئوي (Lung Abscess)",
        "body": "• عوامل الخطورة: السكتة الدماغية، عسر البلع، الغيبوبة، وسوء نظافة الأسنان. يصيب عادة الفص السفلي الأيمن (في الجلوس) أو الفص العلوي الخلفي (في الاستلقاء).\n• العلاج: في Aspiration Pneumonia غير المختلط تكفي تغطية CAP المعتادة (Ceftriaxone أو Ampicillin-Sulbactam)، أما في Lung Abscess أو Empyema فيلزم تغطية اللاهوائيات بـ Ampicillin-Sulbactam 3g IV q6h أو Clindamycin لمدة 3–6 أسابيع مع تصريف الانصباب القيحي (Chest Tube لـ Empyema)."
      },
      {
        "heading": "4. السل الرئوي الحساس (TB) والمقاوم للأدوية المتعددة (MDR-TB)",
        "body": "• التشخيص: 3 عينات بلغم لـ AFB + اختبار GeneXpert MTB/RIF (يكشف السل ومقاومة Rifampicin خلال ساعتين!) + مزرعة وحساسية + CXR (تكهفات بالفصوص العلوية).\n• السل الحساس (RIPE — 6 أشهر): شهران (Rifampicin + Isoniazid + Pyrazinamide + Ethambutol) ثم 4 أشهر (R+I) + فيتامين B6 (Pyridoxine 25–50 mg/day) لمنع اعتلال الأعصاب.\n• الأعراض الجانبية الحرجة: Isoniazid (سمية كبدية واعتلال أعصاب)، Rifampicin (تلون البول برتقالي ومحفز قوي لإنزيمات CYP450)، Pyrazinamide (ارتفاع حمض اليوريك ونقرس)، Ethambutol (التهاب عصب بصري وعمى ألوان أحمر/أخضر!).\n• MDR-TB (مقاومة INH + RIF): نظام WHO 2024 الفموي BPaLM لمدة 6 أشهر (Bedaquiline + Pretomanid + Linezolid + Moxifloxacin) مع مراقبة QTc وCBC!"
      }
    ],
    "comparison_table": {
      "headers": [
        "الحالة التنفسية",
        "الممرض الأهم",
        "العلاج التجريبي الأول",
        "مدة العلاج"
      ],
      "rows": [
        [
          "CAP (داخلي)",
          "S. pneumoniae / Atypicals",
          "Ceftriaxone 1–2g IV + Azithromycin",
          "5–7 أيام"
        ],
        [
          "HAP / VAP",
          "Pseudomonas / MRSA",
          "Cefepime/Pip-Tazo + Vancomycin/Linezolid",
          "7 أيام"
        ],
        [
          "السل الحساس (TB)",
          "M. tuberculosis",
          "RIPE (2 شهر) ← RI (4 أشهر) + Vit B6",
          "6 أشهر"
        ],
        [
          "MDR-TB",
          "INH/RIF-Resistant TB",
          "BPaLM الفموي (WHO 2024)",
          "6 أشهر"
        ]
      ]
    },
    "clinical_pearls": [
      "درجة CURB-65 ≥ 3 تعني معدل وفاة 22–40% وتستدعي تقييم العناية المركزة ICU فوراً.",
      "إعطاء Pyridoxine (Vit B6 25–50 mg/day) مع Isoniazid يمنع اعتلال الأعصاب المحيطية خصوصاً في الحوامل ومرضى السكري.",
      "المدة القياسية لعلاج VAP غير المختلط هي 7 أيام فقط وفق IDSA/ATS.",
      "انخفاض الصوديوم (< 130) مع إسهال والتهاب رئوي يرجّح بقوة Legionella pneumophila (يُشخّص بمستضد البول).",
      "تجربة CAPE COD (2023) أثبتت أن Hydrocortisone 200mg/day يخفض الوفيات في Severe CAP داخل العناية المركزة."
    ],
    "red_flags": [
      "هبوط SpO2 < 90% أو RR ≥ 30 أو صدمة إنتانية في مريض CAP (قبول ICU فوري).",
      "ارتفاع أنزيمات الكبد AST/ALT ≥ 3× مع أعراض (أو ≥ 5× بدون أعراض) أثناء علاج السل RIPE — أوقف الأدوية الكبدية فوراً!",
      "اضطراب تمييز الألوان (أحمر/أخضر) أو تشوش الرؤية أثناء Ethambutol (أوقفه فوراً لمنع العمى).",
      "إطالة QTc > 500 ms أثناء استخدام Bedaquiline + Moxifloxacin في نظام MDR-TB."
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
    "duration": "60 دقيقة",
    "reference": "IDSA UTI Guidelines & CDC STI Treatment Guidelines (2021/2024)",
    "summary": "الإدارة الدقيقة لالتهاب المثانة غير المختلط، التهاب الحويضة والكلية الحاد والانسدادي، CAUTI، البيلة الجرثومية في الحمل، والأمراض المنقولة جنسياً (السيلان، الكلاميديا، الزهري وتفسير RPR/TPHA، وPID) وفق إرشادات CDC.",
    "lessons": [
      {
        "heading": "1. التهاب المثانة غير المختلط (Uncomplicated Cystitis) والبيلة الجرثومية في الحمل",
        "body": "• التهاب المثانة غير المختلط (E. coli في 80%): الخط الأول Nitrofurantoin 100mg PO BID (5 أيام) أو Fosfomycin 3g PO جرعة واحدة أو TMP-SMX (3 أيام إذا كانت المقاومة المحلية < 20%).\n• ممنوع استخدام Nitrofurantoin أو Fosfomycin في التهاب الحويضة والكلية (لا يحققان تركيزاً في أنسجة الكلى!) أو عند CrCl < 30 mL/min.\n• البيلة الجرثومية اللاعرضية (Asymptomatic Bacteriuria): لا تُعالج أبداً إلا في حالتين فقط: 1) الحمل (لتجنب التهاب الكلية والولادة المبكرة — تُعالج بـ Amoxicillin-Clavulanate أو Cephalexin أو Nitrofurantoin)، 2) قبل إجراء بولي جراحي نازف (مثل TURP)."
      },
      {
        "heading": "2. التهاب الحويضة والكلية (Pyelonephritis) وCAUTI والتهاب البروستات",
        "body": "• Pyelonephritis الحاد (حمى، ألم خاصرة، غثيان): في الخارجي Ciprofloxacin 500mg BID (7 أيام) أو Ceftriaxone 1g جرعة أولى ثم فموي؛ وفي المنوّم Ceftriaxone 1–2g IV يومياً (أو Cefepime/Meropenem إذا خطر ESBL).\n• Obstructive Pyelonephritis (حصوة سادّة + حمى): طوارئ بولية قصوى تستدعي تصريفاً فورياً (Double-J Stent أو Nephrostomy) لأن المضاد وحده لا يعبر الانسداد!\n• CAUTI: إزالة أو تبديل القسطرة البولية قبل سحب المزرعة هو حجر الأساس.\n• التهاب البروستات البكتيري الحاد: Ceftriaxone IV ثم Ciprofloxacin أو TMP-SMX لمدة 2–4 أسابيع (يُمنع تدليك البروستات لخطر تجرثم الدم!)."
      },
      {
        "heading": "3. السيلان (Gonorrhea) والكلاميديا (Chlamydia) وPID",
        "body": "• السيلان غير المختلط (CDC 2021/2024): Ceftriaxone 500 mg IM جرعة واحدة (1g إذا الوزن ≥ 150 كجم).\n• الكلاميديا (Chlamydia): Doxycycline 100 mg PO BID لمدة 7 أيام (الخط الأول الجديد لتفوقه على Azithromycin في عدوى المستقيم!)؛ وفي الحمل يُستخدم Azithromycin 1g PO جرعة واحدة.\n• مرض التهاب الحوض (PID): ألم أسفل البطن + إيلام حركة عنق الرحم (CMT) ← Ceftriaxone 500mg IM + Doxycycline 100mg BID + Metronidazole 500mg BID لمدة 14 يوماً. في Tubo-ovarian Abscess (TOA): تنويم ومضادات وريدية وتقييم تصريف."
      },
      {
        "heading": "4. الزهري (Syphilis) وتفسير الفحوصات المصلية (RPR vs TPHA)",
        "body": "• المراحل: 1) أولي (قرحة Chancre صلبة غير مؤلمة)، 2) ثانوي (طفح يشمل راحتي اليدين وأخمصي القدمين + Condyloma lata)، 3) كامن (مبكر < سنة / متأخر > سنة)، 4) ثالثي (عصبي/قلبي/صمغي).\n• تفسير السيرولوجي: RPR/VDRL (غير نوعي — يعكس نشاط المرض وينخفض عياره 4 أضعاف بعد الشفاء)، TPHA/FTA-ABS (نوعي — يبقى إيجابياً مدى الحياة حتى بعد الشفاء!).\n• العلاج: Benzathine Penicillin G 2.4 MU IM جرعة واحدة (للأولي/الثانوي/الكامن المبكر)، و3 جرعات أسبوعية (للمتأخر). في الزهري العصبي: Aqueous Penicillin G IV لمدة 10–14 يوماً. راقب تفاعل Jarisch-Herxheimer خلال 24 ساعة!"
      }
    ],
    "comparison_table": {
      "headers": [
        "العدوى",
        "العلاج الأول (CDC / IDSA)",
        "مدة العلاج",
        "ملاحظة حاسمة"
      ],
      "rows": [
        [
          "Cystitis بسيط",
          "Nitrofurantoin 100mg BID",
          "5 أيام",
          "ممنوع في Pyelonephritis وCrCl < 30"
        ],
        [
          "Pyelonephritis منوّم",
          "Ceftriaxone 1–2g IV q24h",
          "7–10 أيام",
          "استبعد انسداداً بحصوة بالسونار فوراً"
        ],
        [
          "Gonorrhea",
          "Ceftriaxone 500 mg IM",
          "جرعة واحدة",
          "1g إذا الوزن ≥ 150 كجم + علاج الشريك"
        ],
        [
          "Syphilis أولي/ثانوي",
          "Benzathine Penicillin G 2.4 MU IM",
          "جرعة واحدة",
          "انخفاض RPR بمقدار 4 أضعاف يؤكد الشفاء"
        ]
      ]
    },
    "clinical_pearls": [
      "Nitrofurantoin لا يحقق تركيزاً علاجياً في أنسجة الكلى — ممنوع استخدامه في Pyelonephritis أو CrCl < 30!",
      "في الزهري، ينخفض عيار RPR بمقدار 4 أضعاف خلال 6–12 شهراً بعد العلاج الناجح، بينما يبقى TPHA إيجابياً مدى الحياة.",
      "إزالة القسطرة البولية غير الضرورية هي أقوى وسيلة للوقاية وعلاج CAUTI.",
      "في الحمل، البيلة الجرثومية اللاعرضية يجب علاجها دائماً لمنع التهاب الحويضة والكلية والولادة المبكرة.",
      "إضافة Metronidazole لنظام PID أصبحت إلزامية وفق إرشادات CDC لتغطية اللاهوائيات والتهاب المهبل الجرثومي."
    ],
    "red_flags": [
      "التهاب حويضة وكلية مع انسداد حوضي/حصوة (Obstructive Pyelonephritis) — طوارئ تصريف بولي فوري (Stent/Nephrostomy)!",
      "حامل مصابة بزهري وحساسية للبنسلين — يُجرى إزالة تحسس (Desensitization) لأن البنسلين هو العلاج الوحيد الفعّال للجنين!",
      "ألم حوضي شديد مع حمى وكتلة ملحقات (Tubo-ovarian Abscess في PID) أو اختبار حمل إيجابي (استبعاد Ectopic!).",
      "تدليك البروستات في مريض التهاب بروستات حاد (يسبب صدمة إنتانية قاتلة!)."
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
      "explanation": "رفعت CDC جرعة Ceftriaxone إلى 500 mg IM جرعة واحدة لتجاوز المقاومة المتزايدة للسيلان."
    }
  },
  {
    "id": "id5",
    "title": "الوحدة 05: الإنتان والصدمة الإنتانية (Sepsis & Septic Shock)",
    "duration": "70 دقيقة",
    "reference": "Surviving Sepsis Campaign (SSC) International Guidelines (2021/2024)",
    "summary": "إتقان حزمة الساعة الأولى (Hour-1 Bundle) عنصراً بعنصر، إنعاش السوائل الديناميكي 30 mL/kg، اختيار ومعايرة Vasopressors (Norepinephrine ← Vasopressin ← Epinephrine)، دور Hydrocortisone، السيطرة العاجلة على المصدر Source Control، وDe-escalation.",
    "lessons": [
      {
        "heading": "1. تعريف الصدمة الإنتانية (Sepsis-3) وحزمة الساعة الأولى (Hour-1 Bundle)",
        "body": "• الصدمة الإنتانية (Septic Shock): إنتان مع هبوط ضغط معند يتطلب Vasopressors لإبقاء MAP ≥ 65 mmHg + ارتفاع Lactate > 2 mmol/L رغم إماهة وريدية كافية (معدل الوفيات > 40%).\n• عناصر Hour-1 Bundle الخمسة (الوقت = حياة!):\n  1) قياس Lactate الأولي (وإعادته خلال 2–4 ساعات إذا > 2).\n  2) سحب مجموعتين من مزارع الدم (هوائية + لاهوائية من موقعين مختلفين) قبل المضاد دون تأخير المضاد > 45 دقيقة!\n  3) بدء مضاد حيوي واسع الطيف وريدياً خلال ≤ 60 دقيقة (كل ساعة تأخير في الصدمة الإنتانية ترفع الوفيات ~7.6%!).\n  4) إعطاء 30 mL/kg من السوائل البلورية المتوازنة (Ringer's Lactate / Plasma-Lyte) لهبوط الضغط أو Lactate ≥ 4.\n  5) بدء Norepinephrine لإبقاء MAP ≥ 65 mmHg إذا استمر هبوط الضغط أثناء أو بعد السوائل."
      },
      {
        "heading": "2. إنعاش السوائل الديناميكي وتجنب الحمل الزائد (Fluid Overload)",
        "body": "• تفضّل المحاليل البلورية المتوازنة (Balanced Crystalloids) على Normal Saline الكبير لتجنب الحماض الأيضي بفرط الكلور وإصابة الكلى الحادة (تجربتا SMART وSALT-ED).\n• بعد الـ 30 mL/kg الأولى، لا تعطِ سوائل عمياء! استخدم مؤشرات الاستجابة الديناميكية للسوائل: رفع الساقين السلبي (Passive Leg Raise — PLR)، تباين ضغط النبض (PPV > 12%)، أو سونار الوريد الأجوف السفلي (IVC) والرئة.\n• الألبومين (Albumin) يُضاف فقط عند الحاجة لكميات كبيرة جداً من البلوريات."
      },
      {
        "heading": "3. رافعات الضغط (Vasopressors) والستيرويدات (Hydrocortisone)",
        "body": "• الخط الأول: Norepinephrine (يمكن بدؤه مؤقتاً عبر قسطرة طرفية جيدة حتى تركيب القسطرة المركزية لمنع تأخر رفع الضغط!).\n• الخط الثاني: Vasopressin (جرعة ثابتة 0.03 units/min) يُضاف عندما تصل جرعة Norepinephrine إلى 0.25–0.5 mcg/kg/min.\n• الخط الثالث: Epinephrine (خصوصاً عند ضعف انقباض القلب Septic Cardiomyopathy) أو Dobutamine لضعف النتاج القلبي المستمر.\n• الستيرويدات: Hydrocortisone 200 mg/day IV (50mg q6h أو تسريب مستمر) يُوصى به في الصدمة الإنتانية المعندة على رافعات الضغط (تجربتا ADRENAL وAPROCCHSS)."
      },
      {
        "heading": "4. السيطرة على المصدر (Source Control) وتضييق الطيف (De-escalation)",
        "body": "• السيطرة على المصدر خلال ≤ 6–12 ساعة هي مفتاح البقيا: تصريف خراج، إزالة قسطرة مركزية ملوثة، تنضير جراحي فوري (Necrotizing Fasciitis)، تصريف صفراوي (ERCP في Cholangitis)، أو Stent بولي في Obstructive Urosepsis.\n• إعادة التقييم اليومي للمضادات الحيوية: بمجرد ظهور المزارع (48–72 ساعة)، يجب عمل De-escalation إلى أضيق طيف فعّال لتقليل المقاومة وسمية الكلى وC. difficile."
      }
    ],
    "comparison_table": {
      "headers": [
        "الخطوة في Hour-1 Bundle",
        "الهدف الرقمي",
        "الدواء/الإجراء المفضل",
        "أثر التأخير"
      ],
      "rows": [
        [
          "مزارع الدم + مضاد واسع",
          "خلال ≤ 60 دقيقة",
          "2× Blood Culture + Broad IV Abx",
          "زيادة الوفيات ~7.6% لكل ساعة تأخير"
        ],
        [
          "إنعاش السوائل",
          "30 mL/kg",
          "Ringer's Lactate / Plasma-Lyte",
          "نقص تروية وفشل كلوي حاد"
        ],
        [
          "Vasopressor أول",
          "MAP ≥ 65 mmHg",
          "Norepinephrine (ثم Vasopressin)",
          "نقص تروية دماغي وقلبي وكلوي"
        ],
        [
          "Source Control",
          "خلال ≤ 6–12 ساعة",
          "تصريف/إزالة قسطرة/تنضير جراحي",
          "فشل الاستجابة للمضادات والوفاة"
        ]
      ]
    },
    "clinical_pearls": [
      "استخدام المحاليل البلورية المتوازنة (Ringer's Lactate / Plasma-Lyte) يقلل الحماض وإصابة الكلى مقارنة بـ Normal Saline الكبير.",
      "زمن الامتلاء الشعيري (CRT) كل 30 دقيقة وانخفاض اللاكتات (Lactate Clearance) هما أفضل دليلي استجابة للإنعاش (تجربة ANDROMEDA-SHOCK).",
      "يمكن بدء Norepinephrine مؤقتاً عبر وريد طرفي آمن (فوق المرفق) لإنقاذ MAP ≥ 65 ريثما تُركّب القسطرة المركزية!",
      "لا تؤخر المضاد الحيوي بانتظار أشعة مقطعية CT أبداً في الصدمة الإنتانية.",
      "إضافة Hydrocortisone 200 mg/day في الصدمة المعندة تسرّع الفطام عن رافعات الضغط."
    ],
    "red_flags": [
      "MAP < 65 mmHg مستمر مع لاكتات ≥ 4.0 mmol/L (صدمة إنتانية مهددة للحياة).",
      "شح البول < 0.5 mL/kg/hr لأكثر من ساعتين مع تبقع جلدي (Mottling) حول الركبتين.",
      "تأخر إعطاء أول جرعة مضاد حيوي أكثر من 60 دقيقة في الصدمة الإنتانية.",
      "صدمة إنتانية غير مستجيبة رغم المضاد والسوائل — ابحث فوراً عن مصدر غير مسيطر عليه (Undrained Source)!"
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
    "duration": "70 دقيقة",
    "reference": "AHA Infective Endocarditis, IDSA Meningitis & WHO Malaria/Dengue Guidelines (2024)",
    "summary": "تشخيص وإدارة التهاب الشغاف العدوائي (Duke Criteria)، التهاب السحايا البكتيري وتحليل CSF، التهاب الدماغ بـ HSV، الحمى مجهولة السبب (FUO)، والأمراض المدارية والحيوانية المنشأ (الملاريا الشديدة، حمى الضنك، التيفوئيد، والبروسيلا).",
    "lessons": [
      {
        "heading": "1. التهاب الشغاف العدوائي (Infective Endocarditis — Modified Duke Criteria)",
        "body": "• المعايير الكبرى: 1) مزارع دم إيجابية لممرض نموذجي (S. aureus, Viridans strep, Enterococcus, HACEK) في مجموعتين منفصلتين، 2) دليل إيكو (Vegetation أو خراج أو انفكاك صمام صناعي).\n• التشخيص: سحب 3 مجموعات مزارع دم من مواقع مختلفة قبل المضاد + TTE ثم TEE (الأدق خصوصاً للصمامات الصناعية والخراجات).\n• العلاج التجريبي: للصمام الطبيعي Vancomycin + Ceftriaxone (أو Cefepime)؛ وللصمام الصناعي يُضاف Gentamicin + Rifampicin (بعد استقرار المريض). استطبابات الجراحة العاجلة: فشل قلب، خراج صمامي، عدوى فطرية/معندة، أو تنبت > 10 ملم مع صمات متكررة."
      },
      {
        "heading": "2. التهاب السحايا البكتيري (Meningitis) والتهاب الدماغ الفيروسي (HSV Encephalitis)",
        "body": "• تحليل CSF البكتيري: ضغط مرتفع، PMNs > 1000، سكر < 40 (أو < 40% من سكر الدم)، بروتين > 100.\n• العلاج التجريبي الفوري (لا تؤخره لأشعة CT!): Ceftriaxone 2g IV q12h + Vancomycin + Dexamethasone 0.15 mg/kg IV q6h (قبل أو مع أول جرعة مضاد لخفض الوفيات والصمم في S. pneumoniae!).\n• أضف Ampicillin 2g IV q4h لتغطية Listeria إذا كان العمر > 50 سنة، أو مريضاً مناعياً، أو حاملاً، أو رضيعاً!\n• التهاب الدماغ بـ HSV-1: حمى + تغير سلوك/هلوسة + تشنجات + إصابة الفص الصدغي على MRI ← Acyclovir 10 mg/kg IV q8h فوراً لمدة 14–21 يوماً مع إماهة وريدية لحماية الكلى."
      },
      {
        "heading": "3. الملاريا الشديدة (Severe Malaria) وحمى الضنك (Dengue Fever)",
        "body": "• الملاريا الشديدة (P. falciparum — غيبوبة، فقر دم شديد، هبوط سكر، يرقان، Parasitemia > 5%): الخط الأول عالمياً (WHO) هو IV Artesunate 2.4 mg/kg عند الساعات 0, 12, 24 ثم يومياً، يليه كورس فموي كامل (Artemether-Lumefantrine). راقب هبوط السكر والانحلال المتأخر بعد 1–2 أسبوع!\n• حمى الضنك (Dengue): حمى شديدة + ألم خلف العين + طفح + قلة كريات بيض وصفائح. علامات الإنذار (Warning Signs): ألم بطني شديد، قيء مستمر، نزيف، خمول، وارتفاع الهيماتوكريت ≥ 20% مع هبوط سريع بالصفائح ← إماهة بلورية مقننة ومراقبة Hct كل 4 ساعات، ويُمنع تماماً الأسبرين وNSAIDs!"
      },
      {
        "heading": "4. الحمى التيفية (Typhoid) والبروسيلا (Brucellosis) والحمى مجهولة السبب (FUO)",
        "body": "• التيفوئيد (S. Typhi): حمى سلمية + Faget Sign + بقع وردية (Rose Spots) ← مزرعة دم (الأدق الأسبوع 1) + Ceftriaxone 2g IV أو Azithromycin (وMeropenem للـ XDR). راقب مضاعفات الأسبوع 3 (ثقب الأمعاء ونزيف هضمي).\n• البروسيلا (Brucella): حليب غير مبستر + حمى متموجة + التهاب مفصل حرقفي ← Doxycycline + Rifampicin لمدة 6 أسابيع (أو Gentamicin أول 7 أيام) لمنع النكس.\n• FUO (حرارة > 38.3°C لأكثر من 3 أسابيع بلا تشخيص): الأسباب الكبرى 3: عدوى (TB, IE, خراج خفي)، أورام (لمفوما)، وأمراض مناعية ذاتية."
      }
    ],
    "comparison_table": {
      "headers": [
        "تحليل CSF",
        "سحايا بكتيري",
        "سحايا فيروسي",
        "سحايا سلّي (TB)",
        "سحايا فطري (Crypto)"
      ],
      "rows": [
        [
          "الخلايا السائدة",
          "عدلات (PMNs > 1000)",
          "لمفاويات (< 500)",
          "لمفاويات (100–500)",
          "لمفاويات (< 200)"
        ],
        [
          "السكر (Glucose)",
          "منخفض جداً (< 40)",
          "طبيعي",
          "منخفض (< 40)",
          "منخفض"
        ],
        [
          "البروتين (Protein)",
          "مرتفع (> 100)",
          "طبيعي/خفيف",
          "مرتفع جداً (> 150)",
          "مرتفع"
        ],
        [
          "العلاج الموجه",
          "Ceftriaxone+Vanc+Dexa",
          "داعم (Acyclovir لـ HSV)",
          "RIPE + Steroids",
          "Ampho B + Flucytosine"
        ]
      ]
    },
    "clinical_pearls": [
      "إعطاء Dexamethasone مع أو قبل أول جرعة مضاد حيوي في السحايا البكتيري يخفض الوفيات والصمم في S. pneumoniae.",
      "في التهاب الشغاف، اسحب 3 مجموعات مزارع دم من مواقع مختلفة قبل بدء المضادات ما لم يكن المريض في صدمة.",
      "IV Artesunate في الملاريا الشديدة يخفض الوفيات بنسبة 35% مقارنة بالـ Quinine.",
      "في حمى الضنك، ارتفاع الهيماتوكريت ≥ 20% مع هبوط الصفائح علامة تسرب بلازما خطير ينذر بصدمة الضنك (DSS).",
      "العلاج الثنائي في البروسيلا لمدة 6 أسابيع إلزامي؛ العلاج الأحادي يسبب نكساً (Relapse) بنسبة > 30%."
    ],
    "red_flags": [
      "حمى + تيبس رقبة + طفح فرفري نزفي غير زائل بالضغط (Neisseria meningitidis — عزل قطيرات ومضاد خلال 30 دقيقة!).",
      "علامات إنذار حمى الضنك: ألم بطني شديد، قيء مستمر، نزيف، ضغط نبض ضيق (≤ 20 mmHg)، وارتفاع Hct ≥ 20%.",
      "سكتة دماغية أو انسداد شرياني مفاجئ لدى مريض حمى مع نفخة قلبية جديدة (صمات التهاب الشغاف!).",
      "مريض ملاريا شديدة بغيبوبة — افحص سكر الدم فوراً (هبوط السكر قاتل ومقلّد للملاريا الدماغية!)."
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
    "duration": "60 دقيقة",
    "reference": "IDSA Skin & Soft Tissue (SSTI) & IWGDF/IDSA Diabetic Foot Guidelines (2023/2024)",
    "summary": "التمييز الدقيق بين Cellulitis وAbscess والتهاب اللفافة الناخر (Necrotizing Fasciitis — طوارئ جراحية قصوى)، التهاب المفصل الإنتاني (Septic Arthritis)، التهاب العظم (Osteomyelitis)، وإدارة القدم السكرية.",
    "lessons": [
      {
        "heading": "1. التهاب النسيج الخلوي (Cellulitis) مقابل الخراج القيحي (Purulent Abscess)",
        "body": "• Non-purulent Cellulitis (احمرار وحرارة بدون قيح — غالباً Beta-hemolytic Streptococci): Cephalexin 500mg QID فموياً أو Cefazolin IV (5 أيام كافية عند التحسن!).\n• Purulent Abscess (تجمع قيحي — غالباً MRSA): الشق والتصريف (Incision & Drainage — I&D) هو العلاج الأساسي! يُضاف مضاد فموي ضد MRSA (TMP-SMX أو Doxycycline أو Clindamycin) إذا كان الخراج > 2 سم أو مع حمى أو نقص مناعة."
      },
      {
        "heading": "2. التهاب اللفافة الناخر (Necrotizing Fasciitis — طوارئ جراحية قصوى!)",
        "body": "• العلامات الكلاسيكية: ألم مبرّح لا يتناسب مع المظهر الجلدي (Pain out of proportion)، انتشار سريع خلال ساعات، فقاعات نزفية (Hemorrhagic Bullae)، خدر جلدي، فرقعة غازية (Crepitus)، وصدمة إنتانية.\n• التصنيف: النوع 1 (متعدد الجراثيم مع لاهوائيات — مرضى السكري وFournier Gangrene)، النوع 2 (وحيد الجرثوم — S. pyogenes GAS).\n• العلاج المنقذ للحياة: 1) تنضير جراحي طارئ فوري (STAT Surgical Debridement — لا تؤخر الجراحة للـ MRI!)، 2) Vancomycin + Piperacillin-Tazobactam (أو Meropenem) + Clindamycin 900mg IV q8h (لتثبيط تصنيع السموم البكتيرية!)."
      },
      {
        "heading": "3. التهاب المفصل الإنتاني (Septic Arthritis) والتهاب العظم (Osteomyelitis)",
        "body": "• Septic Arthritis (مفصل واحد متورم ساخن مؤلم جداً): بزل مفصل عاجل (Arthrocentesis) قبل المضاد ← WBC > 50,000 خلية/ميكرولتر مع PMNs > 90% يؤكد التشخيص! العلاج: تصريف/غسل جراحي عاجل + Vancomycin + Ceftriaxone.\n• Osteomyelitis: الأدق للتشخيص المبكر هو MRI؛ وتؤخذ خزعة عظم للمزرعة قبل المضادات إن أمكن (وليس مسحة سطحية!). المدة القياسية للعلاج 6 أسابيع (تجربة OVIVA أثبتت إمكانية التحويل لمضادات فموية عالية التوافر الحيوي بعد الاستقرار!)."
      },
      {
        "heading": "4. عدوى القدم السكرية (Diabetic Foot Infection — IDSA/IWGDF 2023)",
        "body": "• التقييم الإلزامي: فحص التروية الشريانية (ABI/Doppler)، اختبار Probe-to-Bone (إذا لامس المسبار العظم ← يرجّح Osteomyelitis بدقة عالية!)، وتصنيف الشدة (خفيف/متوسط/شديد).\n• العلاج: في الحالات الشديدة أو المهددة للطرف: Vancomycin + Piperacillin-Tazobactam (أو Meropenem) لتغطية MRSA وPseudomonas واللاهوائيات + تنضير جراحي + ضبط السكر + إعادة التروية الوعائية."
      }
    ],
    "comparison_table": {
      "headers": [
        "الحالة",
        "العلامة الفارقة",
        "الفحص التشخيصي الأهم",
        "التدخل الأساسي"
      ],
      "rows": [
        [
          "Cellulitis غير قيحي",
          "احمرار وحرارة بلا صدمة",
          "سريري (تحديد الحدود بقلم)",
          "Cefazolin IV / Cephalexin PO (5 أيام)"
        ],
        [
          "Necrotizing Fasciitis",
          "ألم مبرّح + فقاعات/Crepitus + صدمة",
          "تقييم جراحي فوري (لا تنتظر MRI!)",
          "تنضير جراحي STAT + Vanc + Pip-Tazo + Clindamycin"
        ],
        [
          "Septic Arthritis",
          "مفصل وحيد متورم ساخن",
          "بزل مفصل (WBC > 50,000)",
          "غسل وتصريف المفصل + Vancomycin + Ceftriaxone"
        ],
        [
          "Osteomyelitis / DFI",
          "قرحة عميقة + Probe-to-Bone+",
          "MRI + خزعة عظم عميقة",
          "تغطية موجهة 6 أسابيع + تنضير وتروية"
        ]
      ]
    },
    "clinical_pearls": [
      "إضافة Clindamycin في Necrotizing Fasciitis يوقف إنتاج السموم البكتيرية (Anti-toxin effect) ويخفض الوفيات.",
      "اختبار Probe-to-Bone الإيجابي في قرحة القدم السكرية يؤكد التهاب العظم (Osteomyelitis) بدقة عالية.",
      "لا تؤخر الجراحة في Necrotizing Fasciitis لإجراء MRI أبداً — الفحص السريري والاستكشاف الجراحي هما المعيار!",
      "في القدم السكرية، المسحة السطحية من القرحة مضللة (تظهر الاستعمار فقط) — خذ مزرعة أنسجة عميقة بعد التنضير.",
      "تجربة OVIVA أثبتت أن التحويل لمضادات فموية فعّالة بعد أسبوع وريدي في Osteomyelitis يعادل 6 أسابيع وريدية."
    ],
    "red_flags": [
      "ألم شديد غير متناسب مع الفحص السطحي للجلد مع انتشار سريع وفرقعة غازية (Necrotizing Fasciitis).",
      "WBC في سائل المفصل > 50,000 خلية/ميكرولتر (تدمير الغضروف المفصلي خلال 24–48 ساعة!).",
      "قدم سكرية مع غرغرينا رطبة أو حمى ≥ 38.5°C أو غاز في الأشعة (خطر بتر عاجل).",
      "تورم واحمرار سريع بمنطقة العجان مع ألم شديد وحمى في مريض سكري (Fournier Gangrene — طوارئ جراحية!)."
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
    "duration": "65 دقيقة",
    "reference": "IDSA Febrile Neutropenia & NIH HIV Opportunistic Infections Guidelines (2024)",
    "summary": "بروتوكول طوارئ الحمى العدلية (Neutropenic Fever — 60 دقيقة!)، خريطة العدوى الانتهازية في HIV حسب مستوى CD4 (< 200 PCP، < 100 Toxo/Crypto، < 50 MAC/CMV)، توقيت بدء ART ومتلازمة IRIS، وعدوى مرضى زراعة الأعضاء.",
    "lessons": [
      {
        "heading": "1. الحمى العدلية (Febrile Neutropenia — طوارئ 60 دقيقة!)",
        "body": "• التعريف: قراءة حرارة واحدة ≥ 38.3°C (أو ≥ 38.0°C لمدة ساعة) + عدد العدلات المطلق ANC < 500 خلية/ميكرولتر.\n• الفحوصات الفورية: 2× مزارع دم (طرفي + من القسطرة المركزية)، CXR، مزرعة بول. يُمنع منعاً باتاً الفحص الشرجي (Rectal Exam) أو التحاميل لتجنب إدخال بكتيريا الأمعاء للدم!\n• العلاج التجريبي خلال ≤ 60 دقيقة: مضاد مضاد لـ Pseudomonas وحيد (Cefepime 2g IV q8h أو Piperacillin-Tazobactam 4.5g IV q6h أو Meropenem 1g IV q8h).\n• متى نضيف Vancomycin؟ فقط عند وجود: عدم استقرار هيموديناميكي، اشتباه عدوى قسطرة، التهاب رئة، التهاب جلد/مخاطية شديد، أو استعمار معروف بـ MRSA.\n• إذا استمرت الحمى 4–7 أيام رغم المضاد ← أضف تغطية فطرية تجريبية (Caspofungin أو Voriconazole) واعمل CT صدر."
      },
      {
        "heading": "2. خريطة العدوى الانتهازية في HIV حسب مستوى CD4",
        "body": "• CD4 < 200: التهاب الرئة بالمتكيسة الجؤجؤية (PCP — سعال جاف، نقص أكسجة، LDH مرتفع، Ground-glass على CT) ← العلاج: TMP-SMX IV لمدة 21 يوماً + Prednisone (إذا PaO2 < 70 mmHg أو A-a > 35!). الوقاية: TMP-SMX.\n• CD4 < 100: 1) Toxoplasmosis الدماغي (آفات حلقية متعددة معززة بالصبغة ← Pyrimethamine + Sulfadiazine)، 2) Cryptococcal Meningitis (ضغط CSF مرتفع جداً ← Liposomal Amphotericin B + Flucytosine + بزل علاجي متكرر لخفض الضغط!).\n• CD4 < 50: 1) MAC (حمى، فقدان وزن، ارتفاع ALP ← Azithromycin + Ethambutol)، 2) CMV Retinitis (فقدان بصر ← Valganciclovir/Ganciclovir)."
      },
      {
        "heading": "3. توقيت بدء مضادات الفيروسات (ART) ومتلازمة IRIS",
        "body": "• القاعدة العامة: ابدأ ART خلال أسبوعين من علاج معظم العدوى الانتهازية (مثل PCP والسل بـ CD4 < 50).\n• الاستثناء القاتل: في التهاب السحايا بالمستخفيات (Cryptococcal Meningitis) وسحايا السل (TB Meningitis)، يجب تأجيل بدء ART لمدة 4–6 أسابيع لتجنب متلازمة إعادة التكوين المناعي الالتهابية (CNS IRIS) القاتلة بالدماغ!"
      },
      {
        "heading": "4. الجدول الزمني للعدوى في مرضى زراعة الأعضاء (Transplant Timeline)",
        "body": "• الشهر الأول (< 1 شهر): عدوى المستشفيات والجراحة (MRSA, Pseudomonas, Candida, C. diff).\n• الأشهر 1–6 (ذروة التثبيط المناعي): العدوى الانتهازية (CMV — يُعطى Valganciclovir للوقاية، PCP، Aspergillus، BK Virus في الكلى، Nocardia).\n• بعد 6 أشهر: عدوى مجتمعية معتادة (أو انتهازية متأخرة عند علاج رفض الطعم بجرعات عالية)."
      }
    ],
    "comparison_table": {
      "headers": [
        "مستوى CD4",
        "العدوى الانتهازية الأهم",
        "العلاج القياسي (NIH 2024)",
        "الوقاية الأولية"
      ],
      "rows": [
        [
          "< 200",
          "PCP (Pneumocystis jirovecii)",
          "TMP-SMX (21d) + Steroids (PaO2 < 70)",
          "TMP-SMX DS يومياً"
        ],
        [
          "< 100",
          "Toxoplasma Encephalitis",
          "Pyrimethamine + Sulfadiazine",
          "TMP-SMX (عند IgG+)"
        ],
        [
          "< 100",
          "Cryptococcal Meningitis",
          "Liposomal Ampho B + Flucytosine",
          "فحص CrAg عند CD4 < 100"
        ],
        [
          "< 50",
          "MAC / CMV Retinitis",
          "Azithro+Ethambutol / Valganciclovir",
          "بدء ART فوراً"
        ]
      ]
    },
    "clinical_pearls": [
      "في الحمى العدلية، يُمنع الفحص الشرجي (Rectal Exam) أو التحاميل لتجنب إدخال بكتيريا الأمعاء للدم!",
      "في PCP لدى مريض HIV، إضافة الستيرويدات عندما يكون PaO2 < 70 mmHg (أو A-a gradient > 35) يخفض الوفيات للنصف.",
      "في Cryptococcal Meningitis، يجب تأجيل بدء ART لمدة 4–6 أسابيع لمنع CNS IRIS القاتل.",
      "بزل السائل الشوكي العلاجي المتكرر لخفض ضغط الفتح (< 20 cmH2O) في Cryptococcus ينقذ البصر والحياة.",
      "في مرضى زراعة الأعضاء، CMV هو أهم فيروس انتهازي في الأشهر 1–6 ويُوقى منه بـ Valganciclovir."
    ],
    "red_flags": [
      "مريض علاج كيماوي بحرارة ≥ 38.3°C وANC < 500 — تأخير Cefepime/Pip-Tazo > 60 دقيقة قاتل!",
      "مريض HIV بـ CD4 < 200 مع نقص أكسجة وارتفاع LDH وارتشاحات ثنائية (PCP).",
      "صداع شديد وتغير وعي مع CD4 < 100 (استبعاد Cryptococcus وToxoplasma فوراً).",
      "فقدان بصر تدريجي غير مؤلم مع CD4 < 50 (CMV Retinitis — استشارة عيون عاجلة!)."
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
    "duration": "65 دقيقة",
    "reference": "IDSA Candidiasis/Aspergillosis & AASLD/WHO Hepatitis & HIV Guidelines (2024)",
    "summary": "تفسير سيرولوجي التهاب الكبد الفيروسي (A–E)، الشفاء من Hepatitis C بـ DAAs، بروتوكول HIV PEP، الفيروسات التنفسية (Influenza/COVID-19)، والفطريات الغازية القاتلة (Candidemia, Invasive Aspergillosis, Mucormycosis).",
    "lessons": [
      {
        "heading": "1. التهاب الكبد الفيروسي (A–E) وتفسير السيرولوجي بدقة",
        "body": "• Hepatitis A & E: انتقال برازي-فموي، حاد فقط (لا يزمن)، خطورة Hepatitis E شديدة في الحمل (وفيات > 20%!).\n• تفسير سيرولوجي Hepatitis B:\n  - HBsAg (+): عدوى نشطة (حادة أو مزمنة > 6 أشهر).\n  - Anti-HBs (+) فقط: مناعة من اللقاح!\n  - Anti-HBs (+) + Anti-HBc IgG (+): شفاء ومناعة من عدوى سابقة.\n  - Anti-HBc IgM (+): عدوى حادة (مهم في فترة النافذة Window Period!).\n  - العلاج المزمن: Tenofovir (TDF/TAF) أو Entecavir.\n• Hepatitis C: الفحص بـ Anti-HCV ثم التأكيد بـ HCV RNA PCR. العلاج: أدوية DAAs الفموية (مثل Sofosbuvir/Velpatasvir) لمدة 8–12 أسبوعاً ← شفاء تام (SVR) بنسبة > 95%!"
      },
      {
        "heading": "2. HIV PEP والفيروسات التنفسية (Influenza & Severe COVID-19)",
        "body": "• HIV PEP بعد التعرض المهني أو الجنسي: يجب بدؤه خلال ≤ 72 ساعة (والأفضل < ساعتين!) لمدة 28 يوماً بنظام ثلاثي (TDF/FTC + Dolutegravir).\n• الإنفلونزا (Influenza): Oseltamivir 75mg BID لمدة 5 أيام (الأفضل خلال 48 ساعة، ويُعطى للمنوّمين ومرضى ICU حتى بعد 48 ساعة!).\n• Severe COVID-19 (نقص أكسجة SpO2 < 94%): Dexamethasone 6mg يومياً (10 أيام) + Remdesivir (5 أيام) + وقاية تخثر LMWH (+ Baricitinib أو Tocilizumab في التدهور السريع) — وتجنب المضادات البكتيرية عند انخفاض Procalcitonin!"
      },
      {
        "heading": "3. فطريات الدم (Candidemia) وداء الرشاشيات الغازي (Invasive Aspergillosis)",
        "body": "• Candidemia: مزرعة دم إيجابية لـ Candida ليست تلوثاً أبداً! الخط الأول: Echinocandin (Micafungin 100mg أو Caspofungin 70→50mg IV يومياً) + إزالة القسطرة المركزية فوراً + فحص قاع العين (استبعاد Endophthalmitis!) + استمرار العلاج 14 يوماً بعد أول مزرعة دم سلبية.\n• Invasive Aspergillosis (في مرضى الحمى العدلية والزراعة): CT صدر يُظهر علامة الهالة (Halo Sign) + ارتفاع Serum/BAL Galactomannan ← الخط الأول: Voriconazole (6mg/kg q12h ثم 4mg/kg q12h مع مراقبة TDM) أو Isavuconazole."
      },
      {
        "heading": "4. الفطار العفني القاتل (Mucormycosis) في مرضى DKA والمناعيين",
        "body": "• العرض الكلاسيكي: مريض حماض كيتوني سكري (DKA) أو مناعي مع صداع، ألم وجهي، تورم عين/شلل أعصاب قحفية، ونخر أسود (Black Eschar) في سقف الفم أو الأنف.\n• الفحص النسيجي: خيطان فطرية عريضة غير مقسمة تتفرع بزاوية 90° (تغزو الأوعية وتسبب احتشاءً ونخراً).\n• العلاج المنقذ للحياة: 1) Liposomal Amphotericin B بجرعة عالية (5–10 mg/kg/day) فوراً، 2) تنضير جراحي عاجل (STAT Debridement)، 3) تصحيح DKA فوراً. تحذير حاسم: Voriconazole وEchinocandins لا يعملان إطلاقاً ضد Mucor!"
      }
    ],
    "comparison_table": {
      "headers": [
        "العدوى الفطرية/الفيروسية",
        "الاختبار التشخيصي المميز",
        "الخط العلاجي الأول (IDSA/WHO)",
        "ملاحظة حاسمة"
      ],
      "rows": [
        [
          "Candidemia",
          "مزرعة دم + فحص قاع العين",
          "Echinocandin (Caspofungin/Micafungin)",
          "إزالة القسطرة المركزية إلزامية!"
        ],
        [
          "Invasive Aspergillosis",
          "CT Halo Sign + Galactomannan",
          "Voriconazole أو Isavuconazole",
          "راقب سمية الكبد واضطرابات الرؤية"
        ],
        [
          "Mucormycosis",
          "خزعة (خيطان 90° غير مقسمة)",
          "Liposomal Amphotericin B + جراحة",
          "Voriconazole غير فعّال ضده أبداً!"
        ],
        [
          "Hepatitis C",
          "Anti-HCV ← HCV RNA PCR",
          "DAAs الفموية (8–12 أسبوعاً)",
          "نسبة شفاء تام (SVR) > 95%"
        ]
      ]
    },
    "clinical_pearls": [
      "Voriconazole فعّال جداً ضد Aspergillus لكنه غير فعّال إطلاقاً ضد Mucormycosis!",
      "بدء HIV PEP خلال ساعتين من الوخز الملوث (وحتى 72 ساعة كحد أقصى) يمنع العدوى بنسبة > 80%.",
      "في التهاب الكبد C، أدوية DAAs تحقق شفاءً تاماً (SVR) بنسبة > 95% خلال 8–12 أسبوعاً.",
      "إيجابية Anti-HBs وحدها تعني مناعة من اللقاح، بينما إيجابية Anti-HBs + Anti-HBc IgG تعني شفاءً من عدوى سابقة.",
      "في Candidemia، يجب الاستمرار بالمضاد الفطري 14 يوماً كاملة بعد أول مزرعة دم سلبية مؤكدة."
    ],
    "red_flags": [
      "مريض DKA مع نخر أسود في سقف الفم أو الأنف وتورم عين (Mucormycosis — طوارئ جراحية ودوائية!).",
      "مزرعة دم إيجابية لـ Candida — ليست تلوثاً أبداً وتعالج فوراً بـ Echinocandin وإزالة القسطرة!",
      "ارتفاع INR > 1.5 مع اعتلال دماغي في التهاب كبد حاد (فشل كبدي صاعق Acute Liver Failure).",
      "إعطاء مضادات بكتيرية واسعة لمريض COVID-19 بـ Procalcitonin < 0.25 دون دليل عدوى بكتيرية."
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
    "duration": "60 دقيقة",
    "reference": "WHO 5 Moments for Hand Hygiene & CDC Infection Control / ACIP Guidelines (2024)",
    "summary": "لحظات غسل اليدين الخمس (WHO)، احتياطات العزل (Contact, Droplet, Airborne)، التسلسل الصحيح لارتداء وخلع PPE، إدارة إصابات الوخز بالإبر، وجداول التطعيمات والوقاية بعد التعرض (Rabies & Tetanus PEP).",
    "lessons": [
      {
        "heading": "1. لحظات غسل اليدين الخمس (WHO) واستثناء C. difficile",
        "body": "• لحظات WHO الخمس: 1) قبل لمس المريض، 2) قبل أي إجراء معقم/تداخلي، 3) بعد خطر التعرض لسوائل الجسم، 4) بعد لمس المريض، 5) بعد لمس محيط المريض.\n• القاعدة الذهبية: المعقم الكحولي (ABHR) هو الأسرع والأكثر فعالية في معظم الحالات (20–30 ثانية)، لكن الغسل بالماء والصابون (40–60 ثانية) إلزامي عند اتساخ اليدين مرئياً أو بعد ملامسة مريض مصاب بـ Clostridioides difficile أو Norovirus (لأن الكحول لا يقتل الأبواغ!)."
      },
      {
        "heading": "2. احتياطات العزل (Transmission-Based Precautions) وتسلسل PPE",
        "body": "• العزل التلامسي (Contact): لـ MRSA, VRE, CRE, C. diff, Scabies ← قفازات + مريول (Gown) + أدوات مخصصة.\n• عزل القطيرات (Droplet): للإنفلونزا، Neisseria meningitidis، السعال الديكي (Pertussis) ← كمامة جراحية + مسافة > 1–2 متر.\n• العزل الهوائي (Airborne): للسل الرئوي النشط (TB)، الحصبة (Measles)، الجديري المائي (Varicella) ← غرفة ضغط سالب (AIIR — ≥ 12 تبديل هواء/ساعة) + كمامة N95 محكمة الإغلاق (Fit-tested).\n• تسلسل ارتداء PPE (Donning): غسل اليدين ← المريول ← الكمامة/N95 ← النظارات/الواقي ← القفازات.\n• تسلسل خلع PPE (Doffing — الأهم لمنع التلوث الذاتي!): القفازات أولاً ← النظارات ← المريول ← الكمامة (خارج الغرفة لـ N95) ← غسل اليدين فوراً!"
      },
      {
        "heading": "3. بروتوكول إصابات الوخز بالإبر (Needlestick Injury Protocol)",
        "body": "• الخطوة 1 (فوراً): غسل مكان الوخز بالماء الجاري والصابون دون عصر أو فرك عنيف للجرح!\n• الخطوة 2: الإبلاغ الفوري لوحدة مكافحة العدوى وصحة الموظفين.\n• الخطوة 3: فحص المصدر (HIV 4th-gen, HBsAg, HCV Ab) وفحص خط الأساس للممارس (HIV, Anti-HBs, HCV).\n• الخطوة 4: بدء HIV PEP خلال < 2 ساعة (بحد أقصى 72 ساعة) لمدة 28 يوماً إذا كان المصدر موجباً أو عالي الخطورة؛ وإعطاء HBIG + لقاح HBV إذا لم يكن الممارس محصناً (Anti-HBs < 10)."
      },
      {
        "heading": "4. التطعيمات (Vaccines) والوقاية من داء الكلب والكزاز (Rabies & Tetanus PEP)",
        "body": "• اللقاحات الحية المضعفة (MMR, Varicella, BCG, Yellow Fever, Live Zoster): ممنوعة تماماً في الحمل ونقص المناعة الشديد (HIV بـ CD4 < 200)!\n• اللقاحات الموصى بها في الحمل: Tdap (في كل حمل بين الأسبوع 27–36 لحماية الوليد من السعال الديكي)، والإنفلونزا المعطلة، وRSV.\n• داء الكلب (Rabies PEP — عضة فئة III عميقة/نازفة): 1) غسل الجرح 15 دقيقة بالماء والصابون ومطهر، 2) حقن الغلوبولين المناعي RIG موضعياً داخل وحول الجرح (لا تخِط الجرح قبل RIG!)، 3) لقاح Rabies في الأيام 0, 3, 7, 14 (عضلة الدالية).\n• الكزاز (Tetanus): للجرح الملوث ← Tdap إذا مرّ > 5 سنوات (أو غير معروف + TIG إذا تلقى < 3 جرعات في حياته)."
      }
    ],
    "comparison_table": {
      "headers": [
        "نوع العزل",
        "الأمراض النموذجية",
        "معدات الوقاية (PPE)",
        "متطلب الغرفة"
      ],
      "rows": [
        [
          "Contact",
          "MRSA, VRE, CRE, C. difficile",
          "قفازات + مريول (ماء وصابون لـ C. diff)",
          "غرفة فردية أو تجميع متماثل"
        ],
        [
          "Droplet",
          "Influenza, Meningitis, Pertussis",
          "كمامة جراحية + واقي عين",
          "غرفة فردية أو مسافة > 1–2 متر"
        ],
        [
          "Airborne",
          "Active TB, Measles, Varicella",
          "كمامة N95 محكمة الإغلاق",
          "غرفة ضغط سالب (AIIR) وباب مغلق"
        ]
      ]
    },
    "clinical_pearls": [
      "المعقم الكحولي لا يقتل أبواغ C. difficile — غسل اليدين بالماء والصابون إلزامي بعد ملامسة المريض!",
      "في عضات الكلاب (Rabies الفئة III)، يجب حقن الغلوبولين المناعي RIG موضعياً داخل وحول الجرح نفسه قبل أي خياطة.",
      "الترتيب الصحيح لخلع PPE يبدأ بالقفازات (الأكثر تلوثاً) وينتهي بالكمامة وغسل اليدين.",
      "لقاح Tdap يُعطى في كل حمل (الأسبوع 27–36) لنقل الأجسام المضادة عبر المشيمة وحماية الوليد.",
      "عند الوخز بإبرة ملوثة، لا تعصر الجرح أبداً؛ اغسله بالماء والصابون وابدأ التقييم والوقاية خلال ساعتين."
    ],
    "red_flags": [
      "دخول غرفة مريض سل رئوي نشط (TB) بدون كمامة N95 محكمة الإغلاق.",
      "إعطاء لقاح حي (MMR أو Varicella) لامرأة حامل أو مريض HIV بـ CD4 < 200.",
      "إغلاق وخياطة جرح عضة كلب عميق قبل حقن Rabies Immunoglobulin (RIG).",
      "إعادة تغطية الإبر المستعملة (Recapping Needles) — السبب الأول عالمياً لإصابات الوخز بالإبر!"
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
