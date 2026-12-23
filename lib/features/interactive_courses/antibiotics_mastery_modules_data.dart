// Ultra-Deep 19-Axis Curriculum for Course 3: Clinical Antibiotics Mastery (8 Units x 2 = 16 Deep Lessons)
const List<Map<String, dynamic>> kAntibioticsMasteryDeepUnits = [
  {
    'id': 'abx1',
    'title': 'الوحدة 1: مبادئ علم المضادات الحيوية والحركية/الديناميكية الدوائية (PK/PD & Bacterial Classification)',
    'reference': 'Sanford Guide 2024 • IDSA Stewardship Guidelines • Goodman & Gilman',
    'lessons': [
      {
        'heading': 'الدرس 1.1: تصنيف البكتيريا السريري (Gram+, Gram-, Anaerobes, Atypicals) وآليات عمل المضادات (Bactericidal vs Bacteriostatic)',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من: (1) تقسيم الجراثيم سريرياً إلى 4 مجموعات رئيسية تحكم اختيار المضاد الحيوي في الطوارئ، (2) التفريق بين المضادات القاتلة للبكتيريا (Bactericidal) والمثبطة لنموها (Bacteriostatic) ومتى يكون القاتل إلزامياً، و(3) فهم آليات المقاومة الجرثومية الأربع (Beta-lactamases, PBP2a, Efflux Pumps, Porin Loss).

【2) التقسيم السريري الرباعي للبكتيريا】
1. **إيجابيات الغرام (Gram-Positive)**: تشمل المكورات العنقودية (MSSA, MRSA)، العقديات (Streptococcus pneumoniae, GAS)، والمكورات المعوية (Enterococcus). *قاعدة سريرية*: أغلب التهابات الجلد والأنسجة الرخوة والتهاب الشغاف سببها Gram+.
2. **سلبيات الغرام (Gram-Negative)**: تشمل المعويات (E. coli, Klebsiella, Proteus — وقد تنتج ESBL أو Carbapenemase) وغير المخمّرات (Pseudomonas aeruginosa, Acinetobacter). *قاعدة سريرية*: أغلب التهابات المسالك البولية (UTI) والبطن (IAI) والالتهاب الرئوي المكتسب بالمستشفى (HAP/VAP) تشمل Gram-.
3. **اللاهوائيات (Anaerobes)**: فوق الحجاب الحاجز (الفم/الرئة — Peptostreptococcus, Fusobacterium ← تغطيها Ampicillin-Sulbactam, Amoxicillin-Clavulanate, Clindamycin)؛ وتحت الحجاب الحاجز (البطن/الحوض — Bacteroides fragilis ← يغطيها **Metronidazole**, Piperacillin-Tazobactam, Carbapenems).
4. **اللانمطيات (Atypicals)**: Mycoplasma, Chlamydophila, Legionella — **ليس لها جدار خلوي** لذا لا تستجيب أبداً لـ Beta-lactams! تغطيها **Macrolides (Azithromycin)** أو **Doxycycline** أو **Respiratory Fluoroquinolones (Levofloxacin)**.

【3) Bactericidal مقابل Bacteriostatic — متى يكون القاتل (Bactericidal) إلزامياً؟】
• القاتلة (تقتل البكتيريا): Beta-lactams, Vancomycin, Aminoglycosides, Fluoroquinolones, Daptomycin, Metronidazole.
• المثبطة (توقف التكاثر): Macrolides, Tetracyclines (Doxycycline), Clindamycin, Linezolid, TMP-SMX.
• **حالات إلزامية للـ Bactericidal**: التهاب السحايا الجرثومي (Meningitis)، التهاب شغاف القلب (Endocarditis)، التهاب العظم والنقي (Osteomyelitis)، ومرضى نقص المناعة/قلة العدلات (Febrile Neutropenia).

【4) المراجع العلمية】
Sanford Guide to Antimicrobial Therapy 2024; IDSA Guidelines.''',
        'review_question': {
          'question': 'مريض شاب أُصيب بالتهاب رئوي لانمطي (Atypical Pneumonia) بسبب Mycoplasma pneumoniae. لماذا يفشل Amoxicillin-Clavulanate (Augmentin) تماماً في علاجه؟',
          'options': [
            'لأن Mycoplasma بكتيريا لاهوائية تحت الحجاب الحاجز',
          'لأن Mycoplasma تفتقر إلى جدار خلوي (Cell Wall)، والبيتا-لاكتام تعمل فقط على تثبيط بناء الجدار الخلوي',
          'لأن Augmentin لا يصل إلى أنسجة الرئة',
          'لأن Mycoplasma تفرز إنزيم Carbapenemase',
          ],
          'correct_index': 1,
          'explanation': 'البكتيريا اللانمطية (Mycoplasma, Chlamydophila, Legionella) لا تمتلك جداراً خلوياً (أو تعيش داخل الخلايا)، لذا لا تتأثر بالبيتا-لاكتام وتحتاج Azithromycin أو Doxycycline أو Levofloxacin.',
        },
      },
      {
        'heading': 'الدرس 1.2: الحركية والديناميكية الدوائية للمضادات (PK/PD: T>MIC, Cmax/MIC, AUC/MIC) — سر الجرعة الفعّالة',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من: (1) تطبيق مؤشرات PK/PD الثلاثة لضبط طريقة إعطاء المضاد (تسريب ممتد مقابل جرعة واحدة كبيرة يومياً)، (2) فهم معنى MIC و Breakpoint في تقرير المزرعة، و(3) استغلال ظاهرة التأثير ما بعد المضاد (Post-Antibiotic Effect - PAE).

【2) مؤشرات PK/PD الثلاثة الحاكمة للجرعات】
1. **المعتمدة على الزمن (`%fT > MIC`)**: مثل **جميع البيتا-لاكتام** (Penicillins, Cephalosporins, Carbapenems). الفاعلية تعتمد على مدة بقاء تركيز الدواء الحر فوق MIC!
   • *التطبيق السريري الذهبي*: في الإنتان الشديد و ICU، إعطاء **Piperacillin-Tazobactam أو Meropenem بتسريب ممتد (Extended Infusion على 3–4 ساعات)** يرفع نسبة بقاء الدواء فوق MIC ويُخفض الوفيات بشكل ملحوظ!
2. **المعتمدة على القمة (`Cmax / MIC`)**: مثل **Aminoglycosides (Gentamicin, Amikacin)** و **Daptomycin**.
   • *التطبيق السريري الذهبي*: إعطاء Gentamicin بجرعة واحدة كبيرة يومياً (**Extended-Interval / Once-Daily Dosing**: 5–7 mg/kg) يحقق قمة عالية قاتلة للبكتيريا + فترة راحة كلوية تخفض السمية الكلوية (Nephrotoxicity) بفضل الـ PAE الطويل!
3. **المعتمدة على المساحة تحت المنحنى (`AUC / MIC`)**: مثل **Vancomycin** (الهدف الجديد وفق IDSA/ASHP 2020: **`AUC/MIC = 400–600`** بدلاً من الاعتماد على Trough وحده!) و **Fluoroquinolones** و **Linezolid**.

【3) قراءة تقرير المزرعة (MIC & Susceptibility)】
لا تنظر إلى رقم MIC مجرداً بين مضادين مختلفين (مثلاً MIC = 1 لدواء قد يكون حساساً S، بينما MIC = 1 لدواء آخر قد يكون مقاوماً R!) — قارن دائماً بالـ **Breakpoint** (S / I / R) واختَر الأضيق طيفاً والأعلى وصولاً لموقع العدوى!

【4) المراجع العلمية】
ASHP/IDSA/PIDS/SIDP 2020 Vancomycin Therapeutic Monitoring Guidelines; Surviving Sepsis Campaign 2021.''',
        'review_question': {
          'question': 'في مريض عناية مركزة مصاب بصدمة إنتانية بسبب Pseudomonas، ما هي الاستراتيجية الأمثل لإعطاء Meropenem أو Piperacillin-Tazobactam لتحقيق أعلى فاعلية وفق مبادئ PK/PD؟',
          'options': [
            'إعطاؤه مرة واحدة يومياً بجرعة ضخمة (Once-daily)',
          'إعطاؤه بتسريب وريدي ممتد (Extended Infusion خلال 3–4 ساعات) لإطالة زمن بقاء التركيز فوق MIC (%fT > MIC)',
          'إعطاؤه فموياً لتقليل السمية',
          'تأجيله حتى تظهر نتيجة المزرعة بعد 72 ساعة',
          ],
          'correct_index': 1,
          'explanation': 'البيتا-لاكتام أدوية معتمدة على الزمن (Time-dependent: %fT > MIC)؛ لذا فإن التسريب الممتد (3–4 ساعات) بعد جرعة التحميل يعظّم الفاعلية السريرية في المرضى الحرجين.',
        },
      },
    ],
  },
  {
    'id': 'abx2',
    'title': 'الوحدة 2: البيتا-لاكتام (Penicillins, Cephalosporins 1–5, Carbapenems) وحساسية البنسلين الحقيقية',
    'reference': 'Sanford Guide 2024 • AAAAI/ACAAI Drug Allergy 2022 • BNF',
    'lessons': [
      {
        'heading': 'الدرس 2.1: خريطة الأجيال الخمسة للسيفالوسبورينات (Cephalosporins 1st–5th) والبنسلينات والكاربابينيمات',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يحفظ المتعلم الطيف السريري الدقيق للأجيال الخمسة للسيفالوسبورينات، والفرق الحاسم بين Ertapenem و Meropenem، وقاعدة «الـ LAME» للمكورات التي لا تغطيها السيفالوسبورينات.

【2) الأجيال الخمسة للسيفالوسبورينات (خلاصة سريرية ذهبية)】
• **الجيل 1 (Cefazolin IV, Cephalexin PO)**: ملك إيجابيات الغرام (MSSA & Streptococci) — الخيار الأول للوقاية الجراحية (Surgical Prophylaxis) والتهاب النسيج الخلوي غير القيحي.
• **الجيل 2 (Cefuroxime, Cefoxitin)**: يضيف H. influenzae؛ و **Cefoxitin** يغطي اللاهوائيات (البطن).
• **الجيل 3**:
  - **Ceftriaxone / Cefotaxime**: تغطية ممتازة لـ Gram- و Strep. pneumoniae و Meningitis و CAP و UTI و Gonorrhea — لكنها **لا تغطي Pseudomonas!** (تحذير: Ceftriaxone ممنوع في حديثي الولادة < 28 يوماً مع الكالسيوم الوريدي أو اليرقان!).
  - **Ceftazidime**: يغطي **Pseudomonas** بقوة (لكنه ضعيف ضد Gram+).
• **الجيل 4 (Cefepime)**: يجمع قوة **Gram+ (MSSA/Strep) + Pseudomonas + AmpC producers** — الخيار الذهبي في Febrile Neutropenia و HAP/VAP! (تنبيه: قد يسبب اعتلالاً دماغياً/تشنجات Cefepime Neurotoxicity في القصور الكلوي غير المعدّل الجرعة!).
• **الجيل 5 (Ceftaroline)**: السيفالوسبورين الوحيد الذي يغطي **MRSA**! (لكنه لا يغطي Pseudomonas).
• **قاعدة LAME (جراثيم لا تغطيها السيفالوسبورينات أبداً!)**: **L**isteria (تحتاج Ampicillin!)، **A**typicals، **M**RSA (عدا Ceftaroline)، **E**nterococcus!

【3) الكاربابينيمات (Carbapenems — خط الدفاع الأخير لـ ESBL)】
• **Meropenem / Imipenem**: أوسع طيف (Gram+, Gram-, ESBL, Pseudomonas, Anaerobes — لكن لا تغطي MRSA!). *ملاحظة*: Meropenem مفضل على Imipenem في التهاب السحايا ومرضى الصرع لأن Imipenem يخفض عتبة التشنجات.
• **Ertapenem**: مرة واحدة يومياً ويغطي ESBL واللاهوائيات، لكنه **لا يغطي Pseudomonas ولا Acinetobacter ولا Enterococcus**!

【4) المراجع العلمية】
Sanford Guide 2024; IDSA Guidance on AMR Gram-Negative Infections 2024.''',
        'review_question': {
          'question': 'أي مضاد حيوي من مجموعة الكاربابينيمات يُعطى مرة واحدة يومياً ويغطي ESBL واللاهوائيات، لكنه لا يغطي Pseudomonas aeruginosa؟',
          'options': [
            'Meropenem',
          'Imipenem-Cilastatin',
          'Ertapenem',
          'Cefepime',
          ],
          'correct_index': 2,
          'explanation': 'Ertapenem يتميز بنصف عمر طويل (مرة يومياً) وتغطية ممتازة لـ ESBL واللاهوائيات، لكنه لا يغطي Pseudomonas أو Acinetobacter.',
        },
      },
      {
        'heading': 'الدرس 2.2: حساسية البنسلين الحقيقية مقابل المزعومة (Penicillin Allergy & Cross-Reactivity — قاعدة السلسلة الجانبية R1)',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من: (1) تصنيف شدة حساسية البنسلين باستخدام مقياس **PEN-FAST**، (2) فهم أن التصالبية بين البنسلين والسيفالوسبورينات تعتمد على **تشابه السلسلة الجانبية R1** وليس حلقة البيتا-لاكتام (< 2% وليس 10% كما كان يُشاع قديماً!)، و(3) اختيار البديل الآمن في حالات التأق (Anaphylaxis) أو التفاعلات الجلدية الشديدة (SJS/TEN).

【2) الحقيقة العلمية الحديثة (AAAAI/ACAAI 2022)】
أكثر من **90% من المرضى** المسجلين كـ «حساسية بنسلين» ليس لديهم حساسية حقيقية! وحرمانهم من البيتا-لاكتام وإعطاؤهم Vancomycin أو Aztreonam أو Fluoroquinolones يرفع الوفيات ومقاومة MRSA وعدوى C. difficile!
• **التفاعلات الشديدة غير المعتمدة على IgE (SJS/TEN, DRESS, AGEP)**: يُمنع تماماً أي بيتا-لاكتام مشابه!
• **حساسية IgE (شرى/تأق) لـ Amoxicillin/Ampicillin**: يمكن إعطاء **Cefazolin** (سلسلته الجانبية R1 فريدة تماماً ولا تتشابه مع أي بنسلين!) أو **Ceftriaxone / Cefepime / Meropenem** بأمان عالٍ جداً (خطر التصالبية < 1%!)، بينما يُتجنب Cephalexin/Cefadroxil لتشابه R1 مع Amoxicillin!
• **Aztreonam (Monobactam)**: آمن تماماً في حساسية البنسلين (صفر تصالبية مع البنسلينات، باستثناء Ceftazidime الذي يشاركه نفس السلسلة الجانبية R1!).

【3) المراجع العلمية】
AAAAI/ACAAI 2022 Drug Allergy Practice Parameter Update; Shenoy ES et al. JAMA 2019.''',
        'review_question': {
          'question': 'مريض لديه تاريخ حساسية من نوع IgE (طفح شروي) تجاه Amoxicillin قبل 3 سنوات، ويحتاج وقاية جراحية قبل عملية استبدال مفصل. أي خيار مما يلي يُعد الأكثر أماناً وفاعلية وفق إرشادات 2022 الحديثة؟',
          'options': [
            'إعطاء Cephalexin لأن سلسلته الجانبية مختلفة',
          'إعطاء Cefazolin IV لأن سلسلته الجانبية R1 فريدة تماماً ولا تتشابه مع Amoxicillin (تصالبية تقارب الصفر)',
          'منع جميع السيفالوسبورينات وإعطاء Azithromycin فقط',
          'إعطاء Amoxicillin-Clavulanate بجرعة مخفضة',
          ],
          'correct_index': 1,
          'explanation': 'Cefazolin يمتلك سلسلة جانبية R1 فريدة لا تتشابه مع أي بنسلين، لذا يُعد آمناً تماماً حتى في حساسية Amoxicillin من نوع IgE ويُفضل على Vancomycin للوقاية الجراحية.',
        },
      },
    ],
  },
  {
    'id': 'abx3',
    'title': 'الوحدة 3: تغطية الجراثيم المقاومة (MRSA, ESBL, CRE & Pseudomonas) — بروتوكولات IDSA 2024',
    'reference': 'IDSA 2024 AMR Guidance • ASHP/IDSA Vancomycin 2020',
    'lessons': [
      {
        'heading': 'الدرس 3.1: إتقان علاج MRSA (Vancomycin AUC/MIC vs Linezolid vs Daptomycin) — متى تختار كل دواء؟',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من: (1) اختيار المضاد الأمثل لعدوى MRSA حسب موقع العدوى (الرئة مقابل الدم مقابل الجلد)، (2) تجنب الفخ القاتل لإعطاء Daptomycin في الالتهاب الرئوي، و(3) رصد السميات الحرجة (Vancomycin Nephrotoxicity, Linezolid Serotonin Syndrome & Thrombocytopenia, Daptomycin CPK/Rhabdomyolysis).

【2) المقارنة السريرية الذهبية لمضادات MRSA الوريدية】
1. **Vancomycin**:
   • *جرعة التحميل في المرضى الحرجين*: 25–30 mg/kg IV (بحد أقصى 3 g) ثم 15–20 mg/kg كل 8–12 ساعة مع مراقبة **AUC/MIC (400–600)**.
   • *السمية*: سمية كلوية (تتضاعف بشدة عند دمجه مع **Piperacillin-Tazobactam**! استبدل Pip-Tazo بـ **Cefepime** أو **Meropenem** عند الدمج مع Vancomycin!) + تفاعل **Vancomycin Infusion Reaction** (احمرار/حكة بسبب التسريب السريع — الحل: إبطاء التسريب لـ ≥ 2 ساعة + مضاد هيستامين، وليس حساسية حقيقية!).
2. **Linezolid (600 mg IV/PO كل 12 ساعة — توافر فموي 100%!)**:
   • ممتاز في **MRSA Pneumonia** (وصول رئوي أعلى من Vancomycin ويثبط إفراز سموم PVL!) ولا يحتاج تعديل جرعة كلوياً.
   • *التحذيرات*: نقص صفائح الدم (Thrombocytopenia عند الاستخدام > 14 يوماً) + **متلازمة السيروتونين (Serotonin Syndrome)** لأنه مثبط MAO ضعيف (احذر دمجه مع SSRIs/SNRIs/Tramadol!).
3. **Daptomycin (6–10 mg/kg IV مرة يومياً)**:
   • قاتل سريع ممتاز لـ **MRSA Bacteremia & Right-sided Endocarditis**.
   • **فخ قاتل (Red Flag)**: **ممنوع في الالتهاب الرئوي (Pneumonia)** لأن الـ **Pulmonary Surfactant يُعطّله تماماً!** ويجب مراقبة **CPK أسبوعياً** وإيقاف Statins مؤقتاً لخطر انحلال العضلات (Rhabdomyolysis)!

【3) المراجع العلمية】
IDSA MRSA Guidelines; ASHP/IDSA 2020 Vancomycin Guidelines.''',
        'review_question': {
          'question': 'مريض في العناية المركزة مصاب بالتهاب رئوي حاد بسبب MRSA (MRSA Pneumonia) مع قصور كلوي حاد (AKI). أي مضاد حيوي يُمنع استخدامه تماماً في الالتهاب الرئوي لأن السيرفاكتانت الرئوي يُعطّله؟',
          'options': [
            'Linezolid',
          'Vancomycin',
          'Daptomycin',
          'Ceftaroline',
          ],
          'correct_index': 2,
          'explanation': 'Daptomycin يُعطَّل تماماً بواسطة الـ Pulmonary Surfactant في الحويصلات الهوائية، لذا يُمنع استخدامه في الالتهاب الرئوي، ويُختار Linezolid (ممتاز رئوياً ولا يحتاج تعديل كلوي) أو Vancomycin.',
        },
      },
      {
        'heading': 'الدرس 3.2: علاج الجراثيم سالبة الغرام المقاومة (ESBL, AmpC, CRE & Difficult-to-Treat Pseudomonas — IDSA 2024)',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من تطبيق إرشادات **IDSA 2024** لعلاج ESBL و AmpC و CRE، وفهم لماذا يُفضّل **Meropenem** على Piperacillin-Tazobactam في تجرثم الدم بـ ESBL (دراسة MERINO).

【2) بروتوكول IDSA 2024 المحدث】
• **ESBL-producing Enterobacterales (E. coli, Klebsiella)**:
  - في التهاب المثانة البسيط (Uncomplicated Cystitis): Nitrofurantoin أو TMP-SMX (أو Fosfomycin).
  - في **تجرثم الدم (Bacteremia) أو الإنتان أو العدوى الشديدة**: **Carbapenem (Meropenem أو Ertapenem)** هو الخيار الأول بلا منازع! (أثبتت دراسة MERINO أن Piperacillin-Tazobactam يرتبط بوفيات أعلى بكثير في ESBL Bacteremia حتى لو أظهرت المزرعة أنه حساس!).
• **AmpC Producers (اختصار HECK-Yes: Enterobacter cloacae, Klebsiella aerogenes, Citrobacter freundii)**:
  - تجنّب Ceftriaxone (يحفز إنزيم AmpC ويفشل العلاج!) واستخدم **Cefepime** أو **Carbapenem**.
• **CRE (Carbapenem-Resistant Enterobacterales)**:
  - لـ KPC / OXA-48: **Ceftazidime-Avibactam** (أو Meropenem-Vaborbactam).
  - لـ Metallo-beta-lactamases (NDM): **Ceftazidime-Avibactam + Aztreonam** أو **Cefiderocol**.

【3) المراجع العلمية】
IDSA 2024 Guidance on the Treatment of Antimicrobial Resistant Gram-Negative Infections; Harris PNA et al. JAMA 2018 (MERINO Trial).''',
        'review_question': {
          'question': 'مريض لديه تجرثم دم (Bacteremia) وإنتان بسبب E. coli منتجة لإنزيم ESBL. ما هو خط العلاج الوريدي الأول وفق إرشادات IDSA 2024 ودراسة MERINO؟',
          'options': [
            'Ceftriaxone 2 g IV يومياً',
          'Carbapenem (مثل Meropenem أو Ertapenem)',
          'Piperacillin-Tazobactam كخيار أول مفضل',
          'Azithromycin IV',
          ],
          'correct_index': 1,
          'explanation': 'في تجرثم الدم والعدوى الشديدة بـ ESBL، يُعد Carbapenem (Meropenem/Ertapenem) الخيار الأول بلا منازع؛ بينما فشل Piperacillin-Tazobactam في دراسة MERINO بارتفاع الوفيات.',
        },
      },
    ],
  },
  {
    'id': 'abx4',
    'title': 'الوحدة 4: الفلوروكينولونات، الماكروليدات، التتراسيكلينات، الأمينوغليكوزيدات، ومضادات اللاهوائيات',
    'reference': 'FDA Boxed Warnings • Sanford Guide 2024 • BNF',
    'lessons': [
      {
        'heading': 'الدرس 4.1: الفلوروكينولونات والماكروليدات — التحذيرات الصندوقية (FDA Boxed Warnings)، إطالة QT، والتداخلات القاتلة',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يحفظ المتعلم التحذيرات الصندوقية للفلوروكينولونات، والفرق بين Ciprofloxacin و Levofloxacin، والفرق بين Clarithromycin و Azithromycin في تداخلات CYP3A4.

【2) الفلوروكينولونات (Fluoroquinolones — توافر فموي ممتاز لكن سميات خطيرة!)】
• **Ciprofloxacin**: أقوى تغطية فموية لـ **Pseudomonas** و Gram- (UTI/IAI)، لكنه **ضعيف ضد Strep. pneumoniae** (لا يُستخدم لـ CAP!).
• **Levofloxacin / Moxifloxacin (Respiratory FQs)**: تغطي Strep. pneumoniae + Atypicals + Gram- (ملاحظة: Moxifloxacin يغطي اللاهوائيات لكنه **لا يصل للبول** لذا لا يُستخدم في UTI!).
• **التحذيرات الصندوقية (FDA Boxed Warnings)**: تمزق وتر أخيل (Tendon Rupture — خاصةً مع الكورتيزون وكبار السن)، اعتلال الأعصاب المحيطية، تمدد/تسلخ الأبهر (Aortic Aneurysm)، إطالة **QTc (Torsades)**، هبوط/ارتفاع السكر، وهذيان كبار السن. *ملاحظة*: يرتبط بالمعادن (Ca²⁺, Fe²⁺, Mg²⁺, Al³⁺) ← افصل بينهما بساعتين على الأقل!

【3) الماكروليدات (Macrolides: Azithromycin, Clarithromycin, Erythromycin)】
• تغطي Atypicals (Mycoplasma, Legionella) و H. pylori و Pertussis.
• **تداخل CYP3A4 القاتل**: **Clarithromycin** و Erythromycin مثبطان قويان لـ CYP3A4 (يرفعان Simvastatin ← انحلال عضلات، ويرفعان Colchicine و Warfarin و Tacrolimus!)، بينما **Azithromycin** لا يثبط CYP3A4 (لكنه يظل يُطيل **QTc**!).

【4) المراجع العلمية】
FDA Fluoroquinolone Safety Communication; Stockley\'s Drug Interactions.''',
        'review_question': {
          'question': 'أي من الفلوروكينولونات التالية لا يحقق تراكيز كافية في البول ولذلك لا يُستخدم أبداً لعلاج التهابات المسالك البولية (UTI)؟',
          'options': [
            'Ciprofloxacin',
          'Levofloxacin',
          'Moxifloxacin',
          'Ofloxacin',
          ],
          'correct_index': 2,
          'explanation': 'Moxifloxacin يُطرح بشكل رئيسي عبر الكبد/الصفراء ولا يحقق تراكيز بولية علاجية، لذا لا يُستخدم أبداً في التهابات المسالك البولية.',
        },
      },
      {
        'heading': 'الدرس 4.2: الدوكسيسيكلين، الأمينوغليكوزيدات، والميترونيدازول/الكليندامايسين — اللآلئ السريرية والأمان',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من: (1) استغلال Doxycycline في CAP و CA-MRSA و Brucella و Rickettsia مع حماية المريء، (2) ضبط سمية Aminoglycosides (الكلوية والسمعية)، و(3) التمييز الدقيق بين Metronidazole و Clindamycin في تغطية اللاهوائيات.

【2) اللآلئ السريرية العملية】
• **Doxycycline**: ممتاز للانمطيات، CA-MRSA (الجلد)، الحمى المالطية (Brucellosis)، الكوليرا، والزهري البديل. *تعليمات المريض الإلزامية*: يُؤخذ مع كوب ماء كبير والبقاء منتصباً 30 دقيقة لمنع **قرحة المريء (Pill Esophagitis)** + استخدام واقي شمس (Photosensitivity) + تجنبه في الحمل (PLLR).
• **Aminoglycosides (Gentamicin, Amikacin)**: قاتلة سريعة لـ Gram- وتُستخدم للتآزر (Synergy) في التهاب الشغاف. *السمية*: كلوية (قابلة للعكس غالباً) وسمعية/دهليزية (دائمة!) — راقب Trough ومستوى الكرياتينين!
• **Metronidazole**: ملك اللاهوائيات **تحت الحجاب الحاجز** (Bacteroides fragilis) والطفيليات (Ameba, Giardia, Trichomonas). تحذير: يسبب طعماً معدنياً واعتلالاً عصبياً عند الاستخدام الطويل، وتجنّب الكحول.
• **Clindamycin**: يغطي اللاهوائيات فوق الحجاب الحاجز + يثبط إنتاج سموم البكتيريا (Antitoxin في **Necrotizing Fasciitis** و Toxic Shock Syndrome!) — لكنه **أعلى مضاد يسبب عدوى C. difficile**!

【3) المراجع العلمية】
Sanford Guide 2024; BNF 87.''',
        'review_question': {
          'question': 'ما هي النصيحة الصيدلانية الإلزامية التي يجب تقديمها لكل مريض يتناول كبسولات Doxycycline لمنع مضاعفة شائعة ومؤلمة؟',
          'options': [
            'تناوله قبل النوم مباشرة مع الاستلقاء فوراً',
          'تناوله مع كوب كبير من الماء والبقاء منتصباً لمدة 30 دقيقة على الأقل لمنع قرحة المريء (Pill Esophagitis)',
          'تناوله مع كوبين من الحليب ومضادات الحموضة',
          'تجنب شرب الماء بعده لمدة ساعتين',
          ],
          'correct_index': 1,
          'explanation': 'Doxycycline قد يسبب التهاباً وتقرحاً شديداً في المريء إذا التصق بجداره، لذا يُؤخذ مع كوب ماء كبير ويبقى المريض منتصباً 30 دقيقة، ويُفصل عن الكالسيوم/الحديد.',
        },
      },
    ],
  },
  {
    'id': 'abx5',
    'title': 'الوحدة 5: بروتوكولات الالتهابات التنفسية (CAP, HAP/VAP & Aspiration Pneumonia — IDSA/ATS)',
    'reference': 'IDSA/ATS 2019 CAP Guidelines • IDSA/ATS HAP/VAP Guidelines',
    'lessons': [
      {
        'heading': 'الدرس 5.1: الالتهاب الرئوي المكتسب من المجتمع (CAP) — مقياس CURB-65 والاختيار التجريبي الدقيق',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من تطبيق مقياس **CURB-65** لتحديد مكان العلاج (منزلي مقابل تنويم مقابل ICU) واختيار المضاد الحيوي التجريبي المطابق لإرشادات **IDSA/ATS**.

【2) مقياس CURB-65】
• **C**onfusion (تشوش ذهني) = 1 | **U**rea > 7 mmol/L (BUN > 19 mg/dL) = 1 | **R**espiratory rate ≥ 30 = 1 | **B**P < 90/60 = 1 | Age ≥ **65** = 1.
• 0–1 ← علاج منزلي | 2 ← تنويم بالقسم | ≥ 3 ← تقييم للعناية المركزة (ICU).

【3) بروتوكول العلاج التجريبي لـ CAP (IDSA/ATS)】
1. **مريض خارجي سليم بلا أمراض مزمنة**: **Amoxicillin 1 g كل 8 ساعات** أو **Doxycycline 100 mg مرتين يومياً** (أو Azithromycin فقط إذا كانت مقاومة المكورات الرئوية محلياً < 25%).
2. **مريض خارجي بأمراض مزمنة (سكري، قلب، كلى، COPD، أو مضادات آخر 3 أشهر)**: **Amoxicillin-Clavulanate + Azithromycin/Doxycycline**، أو **Levofloxacin 750 mg يومياً** وحده.
3. **مريض منوّم (Non-ICU)**: **Ceftriaxone 1–2 g IV يومياً + Azithromycin 500 mg يومياً** (أو Doxycycline)، أو Levofloxacin 750 mg IV/PO.
4. **مريض ICU (Severe CAP)**: **Ceftriaxone (أو Ampicillin-Sulbactam) + Azithromycin (أو Levofloxacin)**؛ وأضف تغطية MRSA/Pseudomonas **فقط** عند وجود عوامل خطر موثقة (عزل سابق أو تنويم + مضادات وريدية آخر 90 يوماً).
• *مدة العلاج*: **5 أيام** كافية لمعظم حالات CAP بمجرد استقرار المريض سريرياً!

【4) المراجع العلمية】
Metlay JP et al. Am J Respir Crit Care Med 2019 (IDSA/ATS CAP Guidelines).''',
        'review_question': {
          'question': 'مريض عمره 68 عاماً مصاب بالسكري وضغط الدم، أُدخل القسم (Non-ICU) بسبب التهاب رئوي مكتسب من المجتمع (CAP — CURB-65 = 2) دون عوامل خطر لـ MRSA أو Pseudomonas. ما هو النظام العلاجي التجريبي الأول وفق IDSA/ATS؟',
          'options': [
            'Vancomycin + Meropenem',
          'Ceftriaxone IV + Azithromycin (أو Doxycycline)',
          'Metronidazole وحده',
          'Ciprofloxacin فموياً وحده',
          ],
          'correct_index': 1,
          'explanation': 'في مريض CAP المنوّم خارج العناية المركزة دون عوامل خطر لـ MRSA/Pseudomonas، الخيار الأول وفق IDSA/ATS هو بيتا-لاكتام (Ceftriaxone) + ماكروليد (Azithromycin) أو Doxycycline.',
        },
      },
      {
        'heading': 'الدرس 5.2: الالتهاب الرئوي المكتسب بالمستشفى (HAP/VAP) والالتهاب الرئوي الاستنشاقي (Aspiration Pneumonia)',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من: (1) اختيار التغطية التجريبية لـ HAP/VAP (MRSA + Pseudomonas)، (2) تصحيح الخرافة الشائعة حول إضافة Metronidazole الروتينية في Aspiration Pneumonia، و(3) تقصير مدة العلاج إلى 7 أيام وفق الإرشادات.

【2) بروتوكول HAP / VAP (بعد ≥ 48 ساعة من التنويم أو التنبيب)】
• **تغطية Pseudomonas (أساسية دائماً)**: **Cefepime 2 g IV q8h** أو **Piperacillin-Tazobactam 4.5 g IV q6h (تسريب ممتد)** أو **Meropenem 1 g IV q8h**.
• **إضافة تغطية MRSA** (Vancomycin أو Linezolid): إذا كان هناك خطر لـ MRSA (مضادات وريدية آخر 90 يوماً، صدمة إنتانية، أو انتشار MRSA بالوحدة > 20%).
• **إضافة مضاد ثانٍ لـ Pseudomonas (Double Coverage)** (مثل Amikacin أو Ciprofloxacin): فقط في الصدمة الإنتانية أو مرضى تليف الرئة/المقاومة العالية، ثم يُوقف فور ظهور المزرعة!
• *المدة*: **7 أيام** لمعظم حالات HAP/VAP!

【3) لؤلؤة سريرية حديثة في الالتهاب الرئوي الاستنشاقي (Aspiration Pneumonia — IDSA 2019)】
لا تُضف تغطية لاهوائيات إضافية (مثل Metronidazole أو Clindamycin) بشكل روتيني في Aspiration Pneumonia العادية ما لم يوجد **خراج رئوي (Lung Abscess)** أو **تقيح جنب (Empyema)** أو رائحة عفنة شديدة — لأن Ceftriaxone أو Ampicillin-Sulbactam كافٍ وإضافة Metronidazole تزيد السمية و C. difficile بلا فائدة!

【4) المراجع العلمية】
IDSA/ATS HAP/VAP Guidelines; IDSA/ATS CAP 2019 (Aspiration Section).''',
        'review_question': {
          'question': 'مريض في العناية المركزة على جهاز التنفس الصناعي منذ 5 أيام تطورت لديه حمى وارتشاح رئوي جديد (VAP) مع صدمة إنتانية. ما هو النظام التجريبي الأصح (مع تجنب سمية الكلى المضاعفة لـ Vancomycin + Pip-Tazo)؟',
          'options': [
            'Amoxicillin-Clavulanate فموياً',
          'Cefepime (أو Meropenem) + Vancomycin (أو Linezolid) ± Amikacin',
          'Ceftriaxone + Metronidazole',
          'Nitrofurantoin + Azithromycin',
          ],
          'correct_index': 1,
          'explanation': 'في VAP مع صدمة إنتانية يجب تغطية Pseudomonas (Cefepime أو Meropenem بتسريب ممتد) + MRSA (Vancomycin أو Linezolid) مع تجنب دمج Vancomycin + Piperacillin-Tazobactam لارتفاع السمية الكلوية.',
        },
      },
    ],
  },
  {
    'id': 'abx6',
    'title': 'الوحدة 6: التهابات المسالك البولية (UTI)، التهابات البطن (IAI)، والجلد والأنسجة الرخوة (SSTI)',
    'reference': 'IDSA UTI, IAI & SSTI Guidelines • Sanford Guide 2024',
    'lessons': [
      {
        'heading': 'الدرس 6.1: إتقان علاج التهابات المسالك البولية (Cystitis vs Pyelonephritis) والبيلة الجرثومية اللاعرضية',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من: (1) التمييز بين التهاب المثانة البسيط (Cystitis) والتهاب الحويضة والكلية (Pyelonephritis)، (2) عدم استخدام Nitrofurantoin في Pyelonephritis أبداً، و(3) تطبيق قاعدة «لا تعالج البيلة الجرثومية اللاعرضية (Asymptomatic Bacteriuria)» إلا في حالتين فقط!

【2) البروتوكول السريري الدقيق لـ UTI】
• **التهاب المثانة البسيط (Uncomplicated Cystitis)**:
  - **Nitrofurantoin 100 mg مرتين يومياً لـ 5 أيام** (ممتاز؛ تجنّبه إذا كان CrCl < 30 ml/min).
  - **Fosfomycin 3 g جرعة واحدة**.
  - **TMP-SMX DS مرتين يومياً لـ 3 أيام** (إذا كانت المقاومة المحلية < 20%).
  - *تجنّب الفلوروكينولونات (Cipro/Levo) كخط أول في Cystitis البسيط!*
• **التهاب الحويضة والكلية (Acute Pyelonephritis — حمى + ألم خاصرة)**:
  - خارجي: **Ciprofloxacin 500 mg مرتين يومياً لـ 7 أيام** أو **Levofloxacin 750 mg يومياً لـ 5 أيام** (أو جرعة أولى Ceftriaxone 1 g IV ثم فموي).
  - منوّم: **Ceftriaxone 1–2 g IV يومياً** (أو Cefepime/Meropenem إذا كان هناك خطر ESBL/Pseudomonas).
  - **فخ قاتل**: Nitrofurantoin و Fosfomycin **لا يصلان لأنسجة الكلى** لذا يُمنع استخدامهما في Pyelonephritis!
• **البيلة الجرثومية اللاعرضية (Asymptomatic Bacteriuria)**: **لا تُعالج بالمضادات** (حتى في كبار السن ومرضى السكري والقسطرة البولية!) إلا في حالتين فقط: **(1) الحمل**، و**(2) قبل إجراءات المسالك البولية الباضعة النازفة (Urologic Procedures)**!

【3) المراجع العلمية】
IDSA Asymptomatic Bacteriuria 2019; IDSA/ESCMID UTI Guidelines.''',
        'review_question': {
          'question': 'مريضة عمرها 34 عاماً حضرت بحمى (39°C) وألم شديد في الخاصرة اليمنى وقيء، وأظهر تحليل البول صديداً وبكتيريا (Acute Pyelonephritis). لماذا يُعد وصف Nitrofurantoin خطأً سريرياً جسيماً هنا؟',
          'options': [
            'لأنه يسبب تمزق وتر أخيل',
          'لأن Nitrofurantoin يحقق تراكيز علاجية في المثانة فقط ولا يصل لأنسجة الكلى (Renal Parenchyma) ولا للدم',
          'لأنه لا يغطي E. coli نهائياً',
          'لأنه يُعطى وريدياً فقط',
          ],
          'correct_index': 1,
          'explanation': 'Nitrofurantoin مخصص حصراً لالتهاب المثانة السفلي (Cystitis) ولا يحقق تراكيز نسيجية في الكلى أو الدم، لذا يفشل في Pyelonephritis وقد يؤدي إلى إنتان بولي (Urosepsis).',
        },
      },
      {
        'heading': 'الدرس 6.2: التهابات الجلد والأنسجة الرخوة (Non-Purulent Cellulitis vs Purulent Abscess vs Necrotizing Fasciitis)',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من: (1) التفريق الحاسم بين التهاب النسيج الخلوي غير القيحي (Strep ← Beta-lactam) والخراج القيحي (CA-MRSA ← I&D + Doxy/TMP-SMX)، و(2) التدخل الفوري في التهاب اللفافة الناخر (Necrotizing Fasciitis).

【2) القاعدة الذهبية لالتهابات الجلد (IDSA SSTI)】
1. **غير قيحي (Non-Purulent Cellulitis — احمرار وتورم بلا قيح/خراج)**: المسبب الرئيسي **Streptococcus pyogenes** ← العلاج: **Cefazolin IV** أو **Cephalexin PO** (لا تحتاج تغطية MRSA روتينياً!).
2. **قيحي (Purulent — خراج/دمل)**: المسبب الرئيسي **CA-MRSA** ← الإجراء الأهم: **الشق والتصريف (Incision & Drainage — I&D)** + عند الحاجة لمضاد فموي: **Doxycycline** أو **TMP-SMX** أو **Clindamycin** (وفي الشديد المنوّم: **Vancomycin IV**).
3. **التهاب اللفافة الناخر (Necrotizing Fasciitis — ألم شديد لا يتناسب مع المظهر الجلدي + فرقعة غازية + صدمة)**:
   • **جراحة تنضير عاجلة فوراً (Emergency Surgical Debridement)** + الثلاثي الوريدي: **Vancomycin (أو Linezolid) + Piperacillin-Tazobactam (أو Meropenem) + Clindamycin** (لأن Clindamycin يوقف إفراز السموم البكتيرية حتى لو كانت البكتيريا بطيئة النمو!).

【3) المراجع العلمية】
IDSA Practice Guidelines for the Diagnosis and Management of Skin and Soft Tissue Infections.''',
        'review_question': {
          'question': 'مريض سكري حضر بألم مبرّح في الساق لا يتناسب مع الاحمرار الجلدي المحدود مع حمى وهبوط ضغط (اشتباه Necrotizing Fasciitis). لماذا يُضاف Clindamycin إلى نظام Vancomycin + Meropenem؟',
          'options': [
            'لتغطية Pseudomonas aeruginosa',
          'لتثبيط تصنيع وإفراز السموم البكتيرية (Antitoxin Effect) وتخفيف الصدمة السمّية',
          'لخفض سكر الدم',
          'كبديل عن التدخل الجراحي',
          ],
          'correct_index': 1,
          'explanation': 'يُضاف Clindamycin (أو يُستخدم Linezolid) في Necrotizing Fasciitis لخاصيته القوية في تثبيط إنتاج السموم البكتيرية (Exotoxins)، بالتوازي مع التنضير الجراحي الإسعافي الفوري.',
        },
      },
    ],
  },
  {
    'id': 'abx7',
    'title': 'الوحدة 7: الإنتان والصدمة الإنتانية (Sepsis Hour-1 Bundle) والتهاب السحايا الجرثومي الحاد (Meningitis)',
    'reference': 'Surviving Sepsis Campaign 2021 • IDSA Bacterial Meningitis Guidelines',
    'lessons': [
      {
        'heading': 'الدرس 7.1: الصدمة الإنتانية وحزمة الساعة الأولى (Surviving Sepsis Campaign 2021 — Hour-1 Bundle)',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من تطبيق **حزمة الساعة الأولى** في الإنتان والصدمة الإنتانية، وفهم لماذا يرفع كل تأخير بساعة واحدة في المضاد الحيوي الوفيات بنسبة ~7–8%!

【2) حزمة الساعة الأولى (SSC 2021 Hour-1 Bundle)】
1. **قياس اللاكتات (Serum Lactate)** وإعادته إذا كان > 2 mmol/L.
2. **سحب مزرعتي دم (2 Sets Blood Cultures)** قبل المضاد — **بشرط ألا يؤخر ذلك المضاد أكثر من 45 دقيقة!**
3. **إعطاء مضاد حيوي واسع الطيف وريدياً خلال ≤ 1 ساعة** في الصدمة الإنتانية (مثلاً: **Cefepime أو Meropenem + Vancomycin** مع إضافة Metronidazole إذا كان المصدر بطنياً ولم يُستخدم Meropenem/Pip-Tazo).
4. **سوائل بلورية متوازنة (30 ml/kg Balanced Crystalloids مثل Ringer\'s Lactate)** لهبوط الضغط أو Lactate ≥ 4.
5. **رافعات الضغط (Vasopressors)**: **Norepinephrine** هو الخيار الأول لتحقيق هدف **MAP ≥ 65 mmHg**.

【3) المراجع العلمية】
Evans L et al. Intensive Care Med 2021 (Surviving Sepsis Campaign Guidelines).''',
        'review_question': {
          'question': 'في مريض صدمة إنتانية (Septic Shock — ضغط 76/44 و Lactate = 4.8)، ما هو الحد الزمني الأقصى لبدء المضاد الحيوي الوريدي واسع الطيف وفق إرشادات Surviving Sepsis 2021؟',
          'options': [
            'خلال 6 ساعات بعد ظهور نتائج المزارع الأولية',
          'خلال ساعة واحدة (≤ 1 hour) من التعرف على الصدمة الإنتانية، بعد سحب مزارع الدم دون تأخير',
          'خلال 24 ساعة بعد استقرار الضغط',
          'لا يُعطى مضاد قبل عمل أشعة مقطعية كاملة',
          ],
          'correct_index': 1,
          'explanation': 'في الصدمة الإنتانية يجب إعطاء المضاد الحيوي الوريدي واسع الطيف خلال ≤ 1 ساعة من التشخيص، لأن كل ساعة تأخير ترفع معدل الوفيات بشكل مباشر.',
        },
      },
      {
        'heading': 'الدرس 7.2: التهاب السحايا الجرثومي الحاد (Acute Bacterial Meningitis) — البروتوكول التجريبي وقاعدة Dexamethasone و Listeria',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من اختيار المضادات التجريبية لالتهاب السحايا حسب العمر، وإعطاء **Dexamethasone** في التوقيت الصحيح، وعدم نسيان تغطية **Listeria** في الفئات المعرضة!

【2) البروتوكول التجريبي لالتهاب السحايا (IDSA)】
• **البالغون (2–50 سنة)**: **Ceftriaxone 2 g IV q12h** (جرعة سحائية مضاعفة!) + **Vancomycin 15–20 mg/kg IV q8–12h**.
• **العمر > 50 سنة أو الحوامل أو ناقصو المناعة أو الكحوليون**: أضف **Ampicillin 2 g IV q4h** لتغطية **Listeria monocytogenes** (تذكر قاعدة LAME: السيفالوسبورينات لا تغطي Listeria!).
• **حديثو الولادة (< 1 شهر)**: **Ampicillin + Cefotaxime** (أو Gentamicin) — وتجنّب Ceftriaxone في حديثي الولادة!
• **قاعدة Dexamethasone الذهبية**: يُعطى **Dexamethasone 0.15 mg/kg (أو 10 mg للبالغين) IV** **قبل الجرعة الأولى من المضاد بـ 10–20 دقيقة أو معها مباشرة** (وليس بعدها!) لتقليل الوفيات وفقدان السمع في التهاب السحايا بالمكورات الرئوية!

【3) المراجع العلمية】
IDSA Practice Guidelines for the Management of Bacterial Meningitis; ESCMID 2016.''',
        'review_question': {
          'question': 'مريض عمره 64 عاماً حضر بحمى وتيبّس رقبة وتشوش ذهني (التهاب سحايا جرثومي حاد). بالإضافة إلى Ceftriaxone (2 g q12h) + Vancomycin + Dexamethasone، ما هو المضاد الإلزامي إضافته لعمره (> 50 سنة)؟',
          'options': [
            'Azithromycin IV',
          'Ampicillin 2 g IV كل 4 ساعات لتغطية Listeria monocytogenes',
          'Nitrofurantoin',
          'Daptomycin',
          ],
          'correct_index': 1,
          'explanation': 'في المرضى فوق 50 سنة (أو الحوامل أو ناقصي المناعة)، يجب إضافة Ampicillin 2 g IV q4h لتغطية Listeria monocytogenes لأن Ceftriaxone و Vancomycin لا يغطيانها.',
        },
      },
    ],
  },
  {
    'id': 'abx8',
    'title': 'الوحدة 8: ترشيد المضادات (Stewardship)، القصور الكلوي (KDIGO)، الحمل (PLLR)، وعدوى C. difficile',
    'reference': 'IDSA Stewardship & C. difficile 2021 • KDIGO • FDA PLLR',
    'lessons': [
      {
        'heading': 'الدرس 8.1: ترشيد المضادات (De-escalation & IV-to-PO Switch) وضبط الجرعات الكلوية والحمل (FDA PLLR)',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من: (1) تطبيق قاعدة «الـ 48–72 ساعة» لتضييق الطيف (De-escalation) والتحويل للفموي (IV-to-PO)، (2) تمييز المضادات التي لا تحتاج تعديل جرعة كلوياً، و(3) اختيار المضادات الآمنة في الحمل والرضاعة وفق نظام **FDA PLLR** الحديث.

【2) لآلئ الترشيد والجرعات الكلوية】
• **التحويل من الوريدي للفموي (IV-to-PO Switch)**: الأدوية ذات التوافر الفموي العالي جداً (> 90%) مثل **Linezolid, Fluoroquinolones, Metronidazole, Doxycycline, Clindamycin, TMP-SMX** يمكن تحويلها للفموي فور استقرار المريض وقدرته على البلع والامتصاص!
• **مضادات لا تحتاج تعديل جرعة في القصور الكلوي (آمنة كلوياً)**: **Ceftriaxone, Azithromycin, Doxycycline, Linezolid, Clindamycin, Metronidazole, Moxifloxacin**! (أما Vancomycin, Aminoglycosides, Cefepime, Meropenem, Pip-Tazo, Levofloxacin فتحتاج تعديلاً فورياً حسب **CrCl**!).
• **الحمل (FDA PLLR — بدلاً من التصنيف القديم A/B/C/D/X)**:
  - *آمنة ومفضلة*: Penicillins (Amoxicillin), Cephalosporins (Cephalexin, Ceftriaxone), Azithromycin, Nitrofurantoin (تجنبه قرب الولادة 38–42 أسبوعاً لخطر انحلال الدم الوليدي).
  - *تُتجنب في الحمل*: **Tetracyclines/Doxycycline** (تصبغ الأسنان والعظام)، **Fluoroquinolones** (غضاريف الجنين)، **Aminoglycosides** (سمية سمعية جنينية)، و **TMP-SMX** في الثلث الأول (مضاد حمض الفوليك) وقرب الولادة (اليرقان النووي).

【3) المراجع العلمية】
IDSA/SHEA Antimicrobial Stewardship Guidelines; FDA PLLR; KDIGO.''',
        'review_question': {
          'question': 'مريض يعاني من قصور كلوي شديد (CrCl = 20 ml/min). أي مجموعة من المضادات الحيوية التالية لا تحتاج تعديل جرعة في القصور الكلوي؟',
          'options': [
            'Vancomycin و Gentamicin و Cefepime',
          'Ceftriaxone و Azithromycin و Doxycycline و Linezolid',
          'Meropenem و Levofloxacin و Piperacillin-Tazobactam',
          'Amikacin و Ciprofloxacin',
          ],
          'correct_index': 1,
          'explanation': 'Ceftriaxone و Azithromycin و Doxycycline و Linezolid تُطرح بطرق غير كلوية/مزدوجة ولا تحتاج تعديل جرعة في القصور الكلوي.',
        },
      },
      {
        'heading': 'الدرس 8.2: تشخيص وعلاج إسهال المطثية العسيرة (Clostridioides difficile — IDSA/SHEA 2021)',
        'body': '''【1) الأهداف التعليمية السريرية】
بنهاية هذا الدرس يتمكن المتعلم من تطبيق التحديث الجذري لإرشادات **IDSA/SHEA 2021** الذي استبعد Metronidazole كخط أول في C. difficile لصالح **Fidaxomicin** و **Oral Vancomycin**.

【2) بروتوكول IDSA/SHEA 2021 لعلاج C. difficile】
• *أعلى المضادات المسببة*: Clindamycin، الفلوروكينولونات، السيفالوسبورينات (الجيل 3)، والكاربابينيمات.
• **النوبة الأولى (غير خاطفة — Non-Fulminant)**:
  - المفضل: **Fidaxomicin 200 mg فموياً مرتين يومياً لـ 10 أيام** (أقل انتكاساً).
  - البديل المعتمد والواسع الاستخدام: **Oral Vancomycin 125 mg فموياً 4 مرات يومياً لـ 10 أيام**.
  - *تحذير قاتل*: **Vancomycin الوريدي (IV) لا يعالج C. difficile أبداً** لأنه لا يُفرز في تجويف الأمعاء! يجب إعطاؤه **فموياً (PO)**!
• **الحالة الخاطفة (Fulminant — هبوط ضغط، صدمة، علوص Ileus، أو تضخم قولون سمّي Megacolon)**:
  - **Oral Vancomycin 500 mg فموياً 4 مرات يومياً + Metronidazole 500 mg IV كل 8 ساعات** (± حقنة شرجية Vancomycin عند وجود Ileus) + استشارة جراحية عاجلة!
• **ممنوعات**: تجنّب مضادات الإسهال المثبطة لحركة الأمعاء (مثل Loperamide) في الحالات الشديدة لأنها تحبس السموم وتسبب Toxic Megacolon!

【3) المراجع العلمية】
Johnson S et al. Clin Infect Dis 2021 (IDSA/SHEA Focused Update on C. difficile).''',
        'review_question': {
          'question': 'مريض أُصيب بإسهال مائي شديد وحمى بعد استخدام Clindamycin وتأكدت إصابته بـ Clostridioides difficile (غير خاطف). أي علاج يُعد صحيحاً وفق إرشادات IDSA/SHEA 2021؟',
          'options': [
            'Vancomycin 1 g وريدياً (IV) كل 12 ساعة',
          'Oral Vancomycin 125 mg فموياً 4 مرات يومياً لـ 10 أيام (أو Fidaxomicin فموياً)',
          'Loperamide فقط لإيقاف الإسهال',
          'Ceftriaxone 2 g IV يومياً',
          ],
          'correct_index': 1,
          'explanation': 'وفق IDSA/SHEA 2021، خط العلاج الأول هو Fidaxomicin فموياً أو Oral Vancomycin 125 mg فموياً؛ أما Vancomycin الوريدي فلا يصل لتجويف الأمعاء ولا يفيد أبداً في C. difficile.',
        },
      },
    ],
  },
];
