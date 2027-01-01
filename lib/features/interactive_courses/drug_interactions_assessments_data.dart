// Course 9 Part 2: 10 Interactive Simulator Scenarios, 20 Clinical Cases, 40 Flashcards, 50 Final Exam Questions
const List<Map<String, dynamic>> kPharmacySimScenarios = [
  {
    "id": "sc1",
    "name": "01. Warfarin + Amiodarone (AFib)",
    "age": 71,
    "sex": "male",
    "weight": 78,
    "height": 172,
    "cr": 1.1,
    "alt": 28,
    "inr": 3.8,
    "k": 4.2,
    "mg": 2.0,
    "qtc": 465,
    "pregnant": false,
    "diseases": "Atrial Fibrillation, HTN",
    "drugs": [
      "Warfarin 5mg Daily",
      "Amiodarone 200mg Daily"
    ],
    "teaching_note": "Amiodarone يثبط CYP2C9 ويرفع INR بنسبة 30–50%؛ خيار المراجعة: خفض Warfarin ومراقبة INR أسبوعياً (Stockley's / BNF 2024)."
  },
  {
    "id": "sc2",
    "name": "02. Polypharmacy + Triple Whammy (Elderly)",
    "age": 76,
    "sex": "female",
    "weight": 68,
    "height": 160,
    "cr": 1.9,
    "alt": 24,
    "inr": 1.0,
    "k": 5.6,
    "mg": 2.1,
    "qtc": 440,
    "pregnant": false,
    "diseases": "CKD Stage 3b, HTN, OA",
    "drugs": [
      "Lisinopril 20mg Daily",
      "Furosemide 40mg Daily",
      "Ibuprofen 600mg TID",
      "Spironolactone 25mg Daily"
    ],
    "teaching_note": "Triple Whammy (ACEi + Diuretic + NSAID) + فرط بوتاسيوم خطير (K+ 5.6)؛ خيار المراجعة: إيقاف NSAID ومراقبة Cr وK+ فوراً (KDIGO 2024)."
  },
  {
    "id": "sc3",
    "name": "03. Vancomycin + Pip-Tazo in CKD",
    "age": 64,
    "sex": "male",
    "weight": 82,
    "height": 175,
    "cr": 2.3,
    "alt": 32,
    "inr": 1.1,
    "k": 4.7,
    "mg": 2.0,
    "qtc": 430,
    "pregnant": false,
    "diseases": "CKD, Hospital Pneumonia",
    "drugs": [
      "Vancomycin 1g q12h",
      "Piperacillin-Tazobactam 4.5g q6h"
    ],
    "teaching_note": "قصور كلوي (Cr 2.3) مع جمع Vancomycin + Pip-Tazo يضاعف خطر AKI؛ خيار المراجعة: استبدال Pip-Tazo بـ Cefepime ومراقبة AUC/MIC 400–600 (IDSA 2024)."
  },
  {
    "id": "sc4",
    "name": "04. Pediatric Weight-Based Dosing (Child 18 kg)",
    "age": 5,
    "sex": "male",
    "weight": 18,
    "height": 110,
    "cr": 0.4,
    "alt": 20,
    "inr": 1.0,
    "k": 4.1,
    "mg": 2.0,
    "qtc": 400,
    "pregnant": false,
    "diseases": "Acute Otitis Media",
    "drugs": [
      "Amoxicillin 500mg TID (83 mg/kg/d)",
      "Paracetamol 500mg QID (111 mg/kg/d!)"
    ],
    "teaching_note": "جرعة Paracetamol تتجاوز الحد الأقصى للأطفال (75 mg/kg/day) ← خطر سمية كبدية! يجب تعديلها إلى 10–15 mg/kg/dose (180–270 mg) (BNF for Children 2024)."
  },
  {
    "id": "sc5",
    "name": "05. SSRI + Tramadol (Serotonin Risk)",
    "age": 48,
    "sex": "female",
    "weight": 70,
    "height": 165,
    "cr": 0.8,
    "alt": 22,
    "inr": 1.0,
    "k": 4.0,
    "mg": 2.0,
    "qtc": 435,
    "pregnant": false,
    "diseases": "Depression, Chronic Back Pain",
    "drugs": [
      "Fluoxetine 40mg Daily",
      "Tramadol 50mg QID"
    ],
    "teaching_note": "خطر متلازمة السيروتونين وخفض عتبة التشنجات + Fluoxetine يثبط CYP2D6 فيضعف تسكين Tramadol! (FDA / Lexicomp 2024)."
  },
  {
    "id": "sc6",
    "name": "06. Simvastatin + Clarithromycin (CYP3A4)",
    "age": 62,
    "sex": "male",
    "weight": 85,
    "height": 176,
    "cr": 1.0,
    "alt": 68,
    "inr": 1.0,
    "k": 4.3,
    "mg": 2.0,
    "qtc": 460,
    "pregnant": false,
    "diseases": "Hyperlipidemia, CAP",
    "drugs": [
      "Simvastatin 40mg Daily",
      "Clarithromycin 500mg BID"
    ],
    "teaching_note": "تداخل ممنوع (Contraindicated): تثبيط قوي لـ CYP3A4 ← خطر Rhabdomyolysis! خيار المراجعة: إيقاف Simvastatin مؤقتاً أو استخدام Azithromycin (FDA / BNF 2024)."
  },
  {
    "id": "sc7",
    "name": "07. ACE Inhibitor in Pregnancy (PLLR)",
    "age": 29,
    "sex": "female",
    "weight": 66,
    "height": 162,
    "cr": 0.7,
    "alt": 18,
    "inr": 1.0,
    "k": 4.1,
    "mg": 2.0,
    "qtc": 410,
    "pregnant": true,
    "diseases": "Pregnancy (20w), Chronic HTN",
    "drugs": [
      "Enalapril 10mg BID"
    ],
    "teaching_note": "ممنوع قطعياً في الحمل (FDA PLLR Boxed Warning): يسبب فشلاً كلوياً جنينياً وOligohydramnios! خيارات المراجعة: Labetalol أو Nifedipine XR أو Methyldopa."
  },
  {
    "id": "sc8",
    "name": "08. Atrial Fibrillation Anticoagulation Review",
    "age": 79,
    "sex": "female",
    "weight": 54,
    "height": 158,
    "cr": 1.6,
    "alt": 22,
    "inr": 1.0,
    "k": 4.4,
    "mg": 2.0,
    "qtc": 445,
    "pregnant": false,
    "diseases": "Atrial Fibrillation, CKD, Low Weight",
    "drugs": [
      "Apixaban 5mg BID",
      "Aspirin 100mg Daily"
    ],
    "teaching_note": "المريضة تحقق معيارين لخفض Apixaban (العمر ≥ 80 قريب/الوزن ≤ 60 كجم + Cr ≥ 1.5) مع جمع Aspirin دون دعامة حديثة ← يرفع خطر النزيف! (ACC/AHA 2023)."
  },
  {
    "id": "sc9",
    "name": "09. QT Prolongation + Low K+ & Mg2+",
    "age": 67,
    "sex": "male",
    "weight": 74,
    "height": 170,
    "cr": 1.1,
    "alt": 30,
    "inr": 1.0,
    "k": 3.0,
    "mg": 1.3,
    "qtc": 518,
    "pregnant": false,
    "diseases": "Arrhythmia, Pneumonia",
    "drugs": [
      "Amiodarone 200mg Daily",
      "Levofloxacin 750mg Daily",
      "Ondansetron 4mg q8h"
    ],
    "teaching_note": "QTc = 518 ms (> 500!) مع نقص K+ (3.0) وMg2+ (1.3) و3 أدوية مطيلة لـ QT ← خطر وشيك لـ Torsades de Pointes! صحّح K+/Mg2+ وراجع إيقاف المطيلات (CredibleMeds)."
  },
  {
    "id": "sc10",
    "name": "10. Clopidogrel + Omeprazole (Post-PCI)",
    "age": 60,
    "sex": "male",
    "weight": 80,
    "height": 174,
    "cr": 1.0,
    "alt": 25,
    "inr": 1.0,
    "k": 4.2,
    "mg": 2.0,
    "qtc": 420,
    "pregnant": false,
    "diseases": "Post-PCI Stent, GERD",
    "drugs": [
      "Clopidogrel 75mg Daily",
      "Omeprazole 40mg Daily",
      "Aspirin 81mg Daily"
    ],
    "teaching_note": "Omeprazole يثبط CYP2C19 ويُضعف تنشيط Clopidogrel ← خطر تجلط الدعامة! خيار المراجعة: استبدال Omeprazole بـ Pantoprazole (FDA / ACC-AHA)."
  }
];

const List<Map<String, dynamic>> kDrugInteractionsCases = [
  {
    "title": "حالة 01: Warfarin + Metronidazole",
    "patient": "رجل 68 سنة على Warfarin 5mg (INR مستقر 2.4)، أُضيف Metronidazole 500mg TID.",
    "problem": "تثبيط CYP2C9 وارتفاع حاد في INR",
    "question": "ما الإجراء الصيدلاني الأنسب للمراجعة؟",
    "options": [
      "خفض Warfarin 25–35% وفحص INR خلال 3–5 أيام",
      "مضاعفة Warfarin",
      "إيقاف فحص INR شهراً",
      "إضافة Aspirin"
    ],
    "correct_index": 0,
    "explanation": "Metronidazole يثبط استقلاب Warfarin S-isomer بشدة ويرفع خطر النزيف.",
    "monitoring": "INR خلال 3–5 أيام + علامات النزيف",
    "reference": "Stockley's / BNF 2024"
  },
  {
    "title": "حالة 02: Simvastatin + Clarithromycin",
    "patient": "رجل 62 سنة على Simvastatin 40mg، صُرف له Clarithromycin لالتهاب رئوي.",
    "problem": "تثبيط CYP3A4 وخطر Rhabdomyolysis",
    "question": "ما التوصية الأفضل للمراجعة مع الطبيب؟",
    "options": [
      "إيقاف Simvastatin مؤقتاً أو استبدال Clarithromycin بـ Azithromycin",
      "رفع Simvastatin لـ 80mg",
      "شرب عصير جريب فروت",
      "لا يوجد تداخل"
    ],
    "correct_index": 0,
    "explanation": "الجمع ممنوع لارتفاع Simvastatin > 10 أضعاف.",
    "monitoring": "ألم عضلي + CK + وظائف كلى",
    "reference": "FDA / Lexicomp 2024"
  },
  {
    "title": "حالة 03: Clopidogrel + Omeprazole",
    "patient": "مريض بعد دعامة تاجية على Clopidogrel 75mg + Omeprazole 40mg.",
    "problem": "تثبيط CYP2C19 وفشل تنشيط Clopidogrel",
    "question": "ما البديل الأنسب لـ Omeprazole؟",
    "options": [
      "Pantoprazole 40mg يومياً",
      "Esomeprazole 40mg",
      "مضاعفة Omeprazole",
      "إيقاف Clopidogrel"
    ],
    "correct_index": 0,
    "explanation": "Pantoprazole لا يثبط CYP2C19 بشكل مؤثر سريرياً.",
    "monitoring": "ألم صدري + نزيف هضمي",
    "reference": "ACC/AHA & FDA"
  },
  {
    "title": "حالة 04: Triple Whammy (AKI)",
    "patient": "مسن 75 سنة على Lisinopril + Furosemide، بدأ Ibuprofen 600mg TID لألم ركبة؛ ارتفع Cr إلى 2.4.",
    "problem": "فشل كلوي حاد (Triple Whammy)",
    "question": "ما التدخل الأول العاجل؟",
    "options": [
      "إيقاف Ibuprofen فوراً واستخدام بديل آمن ومراقبة Cr وK+",
      "رفع جرعة Lisinopril",
      "إضافة Diclofenac",
      "عدم تغيير شيء"
    ],
    "correct_index": 0,
    "explanation": "NSAIDs تقبض الشريان الوارد وتُحدث هبوطاً حاداً في GFR مع ACEi والمدرات.",
    "monitoring": "Cr, eGFR, K+, كمية البول",
    "reference": "KDIGO 2024"
  },
  {
    "title": "حالة 05: ACEi في الحمل (PLLR)",
    "patient": "سيدة حامل بالأسبوع 18 تتناول Enalapril 10mg BID للضغط.",
    "problem": "سمية كلوية جنينية (FDA PLLR)",
    "question": "ما الإجراء الفوري؟",
    "options": [
      "إيقاف Enalapril فوراً والتحويل لـ Labetalol أو Nifedipine XR",
      "الاستمرار به حتى الولادة",
      "التحويل إلى Losartan (ARB)",
      "إيقاف جميع أدوية الضغط بلا بديل"
    ],
    "correct_index": 0,
    "explanation": "ACEi وARBs ممنوعان قطعياً في الحمل لتسببهما بفشل كلوي جنيني وOligohydramnios.",
    "monitoring": "ضغط الدم + سونار السائل الأمنيوسي",
    "reference": "FDA PLLR / ACOG"
  },
  {
    "title": "حالة 06: SSRI + Linezolid",
    "patient": "مريض على Sertraline 100mg بدأ Linezolid 600mg q12h؛ ظهرت حمى وهياج وClonus.",
    "problem": "متلازمة السيروتونين (تثبيط MAO)",
    "question": "ما التصرف السريري الصحيح؟",
    "options": [
      "إيقاف Linezolid فوراً وتقديم الرعاية الداعمة ومراجعة بديل لـ MRSA",
      "زيادة Sertraline",
      "إضافة Tramadol",
      "إعطاء الأسبرين"
    ],
    "correct_index": 0,
    "explanation": "Linezolid مثبط لـ MAO ويسبب متلازمة السيروتونين القاتلة مع SSRIs.",
    "monitoring": "الحرارة، النبض، Clonus، الوعي",
    "reference": "FDA / Maudsley"
  },
  {
    "title": "حالة 07: Amiodarone + Digoxin",
    "patient": "مريض قصور قلب على Digoxin 0.25mg، أُضيف Amiodarone؛ ظهر غثيان وبطء نبض 44.",
    "problem": "تثبيط P-gp وسمية Digoxin",
    "question": "ما التعديل القياسي عند بدء Amiodarone مع Digoxin؟",
    "options": [
      "خفض جرعة Digoxin بنسبة 50% ومراقبة مستواه وECG",
      "مضاعفة Digoxin",
      "إعطاء Verapamil معه",
      "لا تعديل"
    ],
    "correct_index": 0,
    "explanation": "Amiodarone يرفع Digoxin بنسبة 70–100% عبر تثبيط P-gp.",
    "monitoring": "Digoxin level, K+, Mg2+, ECG",
    "reference": "ACC/AHA & BNF 2024"
  },
  {
    "title": "حالة 08: Valproate + Lamotrigine",
    "patient": "مريضة صرع على Lamotrigine 200mg أُضيف لها Valproate دون تعديل الجرعة.",
    "problem": "خطر متلازمة Stevens-Johnson (SJS)",
    "question": "كيف يجب تعديل Lamotrigine مع Valproate؟",
    "options": [
      "خفض جرعة Lamotrigine بنسبة 50% ورفعها ببطء شديد",
      "مضاعفة Lamotrigine",
      "لا يوجد تداخل",
      "إيقاف السوائل"
    ],
    "correct_index": 0,
    "explanation": "Valproate يثبط استقلاب Lamotrigine ويرفع خطر الطفح القاتل SJS/TEN.",
    "monitoring": "فحص الجلد والمخاطية يومياً",
    "reference": "BNF / NICE 2024"
  },
  {
    "title": "حالة 09: Ciprofloxacin + Iron",
    "patient": "مريض التهاب بولي يتناول Ciprofloxacin 500mg مع قرص حديد وكالسيوم في نفس اللحظة.",
    "problem": "تمخلب (Chelation) وفشل الامتصاص",
    "question": "كيف يُعالج هذا التداخل؟",
    "options": [
      "فصل Ciprofloxacin ساعتين قبل أو 4–6 ساعات بعد الحديد والكالسيوم",
      "إعطاؤهما مع حليب",
      "مضاعفة الحديد",
      "إيقاف المضاد"
    ],
    "correct_index": 0,
    "explanation": "الحديد والكالسيوم يعطلان امتصاص Ciprofloxacin بنسبة > 50–80%.",
    "monitoring": "الاستجابة السريرية للعدوى",
    "reference": "Sanford / Lexicomp"
  },
  {
    "title": "حالة 10: QT Prolongation + Low K+",
    "patient": "مريض QTc = 515 ms، K+ = 3.0، Mg = 1.3، يتلقى Haloperidol + Ondansetron + Levofloxacin.",
    "problem": "خطر وشيك لـ Torsades de Pointes",
    "question": "ما الخطوة الأولى المنقذة للحياة؟",
    "options": [
      "تصحيح K+ (> 4.0) وMg2+ (> 2.0) فوراً وإيقاف الأدوية المطيلة لـ QT غير الضرورية",
      "زيادة Haloperidol",
      "إعطاء Amiodarone",
      "تجاهل ECG"
    ],
    "correct_index": 0,
    "explanation": "QTc > 500 ms مع نقص K+/Mg2+ يضاعف خطر السكتة القلبية بـ TdP.",
    "monitoring": "ECG متسلسل + K+ وMg2+",
    "reference": "CredibleMeds / AHA"
  },
  {
    "title": "حالة 11: Methotrexate اليومي بالخطأ",
    "patient": "مريضة روماتويد صُرف لها Methotrexate 10mg 'Daily' بدلاً من 'Weekly'؛ ظهرت تقرحات فموية وWBC 1.2.",
    "problem": "سمية Methotrexate القاتلة (High-Alert)",
    "question": "ما الترياق المنقذ للحياة بجانب إيقاف الدواء؟",
    "options": [
      "Leucovorin (Folinic Acid) Rescue فوراً + دعم نخاع العظم",
      "زيادة Methotrexate",
      "إعطاء Aspirin",
      "إعطاء Vitamin K"
    ],
    "correct_index": 0,
    "explanation": "Methotrexate في الروماتويد أسبوعي فقط؛ الجرعة اليومية قاتلة وتُعالج بـ Leucovorin.",
    "monitoring": "CBC, LFTs, Cr, مستوى MTX",
    "reference": "ISMP / BNF 2024"
  },
  {
    "title": "حالة 12: Spironolactone + ACEi + TMP-SMX",
    "patient": "مريض 72 سنة على Ramipril + Spironolactone، صُرف له TMP-SMX؛ ارتفع K+ إلى 6.4 مع موجات T مؤنفة.",
    "problem": "فرط بوتاسيوم قاتل (Hyperkalemia)",
    "question": "ما التدخل الطارئ لحماية القلب أولاً؟",
    "options": [
      "IV Calcium Gluconate لحماية عضلة القلب + Insulin/Dextrose وإيقاف TMP-SMX",
      "إعطاء مكمل بوتاسيوم",
      "رفع Spironolactone",
      "الانتظار للغد"
    ],
    "correct_index": 0,
    "explanation": "TMP-SMX يثبط إطراح البوتاسيوم مثل Amiloride ويسبب فرط بوتاسيوم قاتلاً مع ACEi/Spironolactone.",
    "monitoring": "ECG مستمر + K+ متسلسل",
    "reference": "KDIGO / BNF 2024"
  },
  {
    "title": "حالة 13: Lithium + Ibuprofen",
    "patient": "مريض اضطراب وجداني مستقر على Lithium، بدأ Ibuprofen؛ ظهرت رعشة شديدة ورنح (Lithium 2.3).",
    "problem": "سمية Lithium بسبب NSAIDs",
    "question": "ما السبب والبديل الآمن للألم؟",
    "options": [
      "NSAIDs تقلل إطراح Lithium الكلوي ← أوقف Ibuprofen واستخدم Paracetamol",
      "رفع Lithium",
      "إضافة Thiazide",
      "لا علاقة"
    ],
    "correct_index": 0,
    "explanation": "NSAIDs تقلل التروية الكلوية وترفع Lithium لمستوى سام.",
    "monitoring": "Lithium level, Cr, Na+",
    "reference": "Maudsley / Lexicomp"
  },
  {
    "title": "حالة 14: Levothyroxine + Calcium",
    "patient": "مريضة قصور درقية لا ينخفض TSH لديها رغم جرعة Levothyroxine عالية؛ تتناوله مع الكالسيوم والحديد.",
    "problem": "فشل امتصاص Levothyroxine",
    "question": "ما الحل الصيدلاني البسيط؟",
    "options": [
      "تناول Levothyroxine على معدة فارغة وفصله 4 ساعات عن الكالسيوم والحديد",
      "مضاعفة الجرعة فوراً",
      "إيقاف Levothyroxine",
      "تناوله مع القهوة"
    ],
    "correct_index": 0,
    "explanation": "الكالسيوم والحديد يرتبطان بـ Levothyroxine ويمنعان امتصاصه.",
    "monitoring": "TSH بعد 6–8 أسابيع",
    "reference": "ATA / BNF 2024"
  },
  {
    "title": "حالة 15: Beta-Blocker + Verapamil IV",
    "patient": "مريض على Bisoprolol 10mg أُعطي Verapamil IV لتسرع أذيني؛ هبط النبض إلى 32 مع إحصار كامل.",
    "problem": "تثبيط شديد للعقدة AV وتوقف قلب",
    "question": "لماذا يُمنع هذا الجمع؟",
    "options": [
      "التآزر السلبي على العقدة SA وAV يسبب إحصاراً كاملاً وهبوط ضغط شديداً",
      "لأنه يرفع السكر",
      "لأنه يسبب طفحاً فقط",
      "لا تداخل"
    ],
    "correct_index": 0,
    "explanation": "تجنب الجمع بين حاصرات بيتا وVerapamil/Diltiazem خصوصاً الوريدي.",
    "monitoring": "ECG مستمر + BP",
    "reference": "ACC/AHA / BNF"
  },
  {
    "title": "حالة 16: St. John's Wort + Tacrolimus",
    "patient": "مريض زراعة كلى مستقر على Tacrolimus بدأ عشبة St. John's Wort للاكتئاب؛ هبط Tacrolimus للنصف.",
    "problem": "تحفيز CYP3A4/P-gp وخطر رفض الكلية!",
    "question": "ما الإجراء الفوري؟",
    "options": [
      "إيقاف St. John's Wort فوراً ومراقبة Tacrolimus ووظائف الكلى",
      "مضاعفة العشبة",
      "إيقاف Tacrolimus",
      "لا تأثير للأعشاب"
    ],
    "correct_index": 0,
    "explanation": "St. John's Wort محفّز قوي لـ CYP3A4 وP-gp ويسبب رفضاً حاداً للعضو المزروع.",
    "monitoring": "Tacrolimus trough + Cr",
    "reference": "Stockley's Herbal"
  },
  {
    "title": "حالة 17: Metformin في القصور الكلوي",
    "patient": "مريض سكري ارتفع Cr لديه فجأة وهبط eGFR إلى 24 mL/min وهو يتناول Metformin 1g BID.",
    "problem": "خطر الحماض اللبني (Lactic Acidosis)",
    "question": "ما الإجراء الموصى به وفق KDIGO/FDA؟",
    "options": [
      "إيقاف Metformin فوراً عند eGFR < 30 ومراجعة بديل آمن",
      "رفع Metformin إلى 3g",
      "إضافة NSAID",
      "لا تغيير"
    ],
    "correct_index": 0,
    "explanation": "Metformin ممنوع عند eGFR < 30 لخطر الحماض اللبني القاتل.",
    "monitoring": "eGFR, Lactate, سكر الدم",
    "reference": "KDIGO / ADA 2024"
  },
  {
    "title": "حالة 18: جرعة Paracetamol في تشمع الكبد",
    "patient": "مريض تشمع كبد (Child-Pugh B) يتناول Paracetamol 4g يومياً + دواء زكام يحتوي Paracetamol.",
    "problem": "تكرار دوائي وتجاوز الحد الأقصى الكبدي",
    "question": "ما الحد الأقصى اليومي الآمن للباراسيتامول في أمراض الكبد المزمنة؟",
    "options": [
      "≤ 2 غرام/يوم وإيقاف الدواء المركب المخفي",
      "8 غرام/يوم",
      "6 غرام/يوم",
      "لا حد أقصى"
    ],
    "correct_index": 0,
    "explanation": "الحد الأقصى في أمراض الكبد هو 2g/day؛ والأدوية المركبة تسبب سمية كبدية غير مقصودة.",
    "monitoring": "ALT/AST, INR, Bilirubin",
    "reference": "AASLD / FDA"
  },
  {
    "title": "حالة 19: Vancomycin + Pip-Tazo AKI",
    "patient": "مريض ICU على Vancomycin + Pip-Tazo ارتفع Cr من 0.9 إلى 1.8 خلال 48 ساعة.",
    "problem": "سمية كلوية تآزرية (AKI)",
    "question": "ما التعديل الصيدلاني المقترح للمراجعة؟",
    "options": [
      "استبدال Pip-Tazo بـ Cefepime ومراقبة Vancomycin AUC/MIC",
      "مضاعفة Pip-Tazo",
      "إضافة Gentamicin",
      "عدم تغيير شيء"
    ],
    "correct_index": 0,
    "explanation": "الجمع بين Vancomycin وPip-Tazo يرفع خطر AKI بـ 2–3 أضعاف مقارنة بـ Cefepime.",
    "monitoring": "Cr يومياً + AUC/MIC",
    "reference": "IDSA / ASHP 2024"
  },
  {
    "title": "حالة 20: Opioids + Benzodiazepines",
    "patient": "مريض 65 سنة يتناول Oxycodone 10mg q6h + Alprazolam 1mg TID؛ حضر بنعاس شديد وتنفس 7/دقيقة.",
    "problem": "تثبيط تنفسي قاتل (FDA Boxed Warning)",
    "question": "ما الترياق الطارئ وخطة الوقاية؟",
    "options": [
      "إعطاء Naloxone فوراً وتجنب الجمع بين الأفيونيات والبنزوديازيبينات",
      "زيادة Alprazolam",
      "إعطاء Paracetamol",
      "لا خطورة"
    ],
    "correct_index": 0,
    "explanation": "التآزر المثبط لمركز التنفس هو السبب الأول لوفيات الجرعة الزائدة الدوائية.",
    "monitoring": "RR, SpO2, مستوى الوعي",
    "reference": "FDA Boxed Warning / CDC"
  }
];

const List<Map<String, dynamic>> kDrugInteractionsFlashcards = [
  {
    "drug": "Warfarin",
    "category": "Anticoagulant",
    "front": "Warfarin (Anticoagulant) — ما أهم التداخلات والمراقبة؟",
    "back": "تثبيط CYP2C9 (Amiodarone, Metro, TMP-SMX, Azoles) يرفع INR | تحفيز (Rifampicin) يهبطه | مراقبة: INR + ثبات Vitamin K."
  },
  {
    "drug": "Apixaban / Rivaroxaban",
    "category": "DOACs",
    "front": "Apixaban / Rivaroxaban (DOACs) — ما أهم التداخلات والمراقبة؟",
    "back": "تجنب مثبطات CYP3A4+P-gp القوية (Ketoconazole, Ritonavir) والمحفزات (Rifampicin) | راقب CrCl والنزيف."
  },
  {
    "drug": "Clopidogrel",
    "category": "Antiplatelet",
    "front": "Clopidogrel (Antiplatelet) — ما أهم التداخلات والمراقبة؟",
    "back": "دواء أولي يحتاج CYP2C19 — تجنب Omeprazole/Esomeprazole (استخدم Pantoprazole!)."
  },
  {
    "drug": "Simvastatin",
    "category": "Statin",
    "front": "Simvastatin (Statin) — ما أهم التداخلات والمراقبة؟",
    "back": "CYP3A4 Substrate — ممنوع مع Clarithromycin/Azoles (خطر Rhabdomyolysis) وجريب فروت | الحد 20mg مع Amiodarone."
  },
  {
    "drug": "Amiodarone",
    "category": "Antiarrhythmic",
    "front": "Amiodarone (Antiarrhythmic) — ما أهم التداخلات والمراقبة؟",
    "back": "يثبط CYP2C9 وP-gp: خفّض Warfarin 30–50% وDigoxin 50% | يطيل QT | راقب الغدة والكبد والرئة."
  },
  {
    "drug": "Digoxin",
    "category": "Cardiac Glycoside",
    "front": "Digoxin (Cardiac Glycoside) — ما أهم التداخلات والمراقبة؟",
    "back": "NTI (0.5–0.9 في HF) | يرتفع مع Amiodarone/Verapamil/Clarithromycin ونقص K+ | راقب ECG وK+ وCr."
  },
  {
    "drug": "ACE Inhibitors (Lisinopril)",
    "category": "Antihypertensive",
    "front": "ACE Inhibitors (Lisinopril) (Antihypertensive) — ما أهم التداخلات والمراقبة؟",
    "back": "ممنوع في الحمل (PLLR!) | يرفع K+ وCr | Triple Whammy مع Diuretic + NSAID."
  },
  {
    "drug": "Spironolactone",
    "category": "K-Sparing Diuretic",
    "front": "Spironolactone (K-Sparing Diuretic) — ما أهم التداخلات والمراقبة؟",
    "back": "خطر Hyperkalemia قاتل مع ACEi/ARB وTMP-SMX ومكملات K+ | راقب K+ وCr."
  },
  {
    "drug": "Beta-Blockers (Propranolol)",
    "category": "Cardiovascular",
    "front": "Beta-Blockers (Propranolol) (Cardiovascular) — ما أهم التداخلات والمراقبة؟",
    "back": "ممنوع في الربو (غير الانتقائي) | تجنب جمعه مع Verapamil/Diltiazem IV | يخفي أعراض هبوط السكر عدا التعرق!"
  },
  {
    "drug": "Vancomycin",
    "category": "Glycopeptide",
    "front": "Vancomycin (Glycopeptide) — ما أهم التداخلات والمراقبة؟",
    "back": "هدف AUC/MIC 400–600 | خطر AKI يتضاعف مع Pip-Tazo (استبدله بـ Cefepime) | سرعة التسريب 1–2 ساعة."
  },
  {
    "drug": "Ciprofloxacin",
    "category": "Fluoroquinolone",
    "front": "Ciprofloxacin (Fluoroquinolone) — ما أهم التداخلات والمراقبة؟",
    "back": "Chelation مع الحديد/الكالسيوم/المغنيسيوم (افصل 2–6س) | يطيل QT | تحذيرات FDA للوتر والأبهر."
  },
  {
    "drug": "Clarithromycin",
    "category": "Macrolide",
    "front": "Clarithromycin (Macrolide) — ما أهم التداخلات والمراقبة؟",
    "back": "مثبط قوي لـ CYP3A4 وP-gp (عكس Azithromycin!) + يطيل QT | ممنوع مع Simvastatin/Colchicine."
  },
  {
    "drug": "Linezolid",
    "category": "Oxazolidinone",
    "front": "Linezolid (Oxazolidinone) — ما أهم التداخلات والمراقبة؟",
    "back": "مثبط MAO ← خطر Serotonin Syndrome مع SSRIs | راقب الصفيحات إذا > 14 يوماً."
  },
  {
    "drug": "Metronidazole",
    "category": "Nitroimidazole",
    "front": "Metronidazole (Nitroimidazole) — ما أهم التداخلات والمراقبة؟",
    "back": "يرفع INR مع Warfarin + تفاعل Disulfiram مع الكحول."
  },
  {
    "drug": "Rifampicin",
    "category": "Anti-TB",
    "front": "Rifampicin (Anti-TB) — ما أهم التداخلات والمراقبة؟",
    "back": "أقوى محفّز لـ CYP450 — يُبطل مفعول Warfarin وTacrolimus وحبوب منع الحمل وDOACs!"
  },
  {
    "drug": "Voriconazole / Fluconazole",
    "category": "Azole Antifungals",
    "front": "Voriconazole / Fluconazole (Azole Antifungals) — ما أهم التداخلات والمراقبة؟",
    "back": "مثبطات قوية لـ CYP3A4/2C9: ترفع Warfarin وTacrolimus وStatins وتطيل QT."
  },
  {
    "drug": "TMP-SMX",
    "category": "Sulfonamide",
    "front": "TMP-SMX (Sulfonamide) — ما أهم التداخلات والمراقبة؟",
    "back": "يرفع INR مع Warfarin + يرفع K+ مع ACEi/Spironolactone + يرفع Cr كاذباً."
  },
  {
    "drug": "Fluoxetine / Sertraline",
    "category": "SSRIs",
    "front": "Fluoxetine / Sertraline (SSRIs) — ما أهم التداخلات والمراقبة؟",
    "back": "خطر Serotonin Syndrome مع Tramadol/Linezolid/MAOIs + خطر نزيف مع NSAIDs/Warfarin."
  },
  {
    "drug": "Tramadol",
    "category": "Opioid Analgesic",
    "front": "Tramadol (Opioid Analgesic) — ما أهم التداخلات والمراقبة؟",
    "back": "يرفع السيروتونين (خطر مع SSRIs) + يخفض عتبة التشنج + يحتاج CYP2D6 للتنشيط."
  },
  {
    "drug": "Valproate",
    "category": "Antiepileptic",
    "front": "Valproate (Antiepileptic) — ما أهم التداخلات والمراقبة؟",
    "back": "يثبط استقلاب Lamotrigine (خفّض Lamotrigine 50% لمنع SJS!) + ممنوع في الحمل (PLLR)."
  },
  {
    "drug": "Carbamazepine",
    "category": "Antiepileptic",
    "front": "Carbamazepine (Antiepileptic) — ما أهم التداخلات والمراقبة؟",
    "back": "محفّز قوي لـ CYP450 + يسبب نقص صوديوم (SIADH) + افحص HLA-B*1502 في شرق آسيا (SJS)."
  },
  {
    "drug": "Phenytoin",
    "category": "Antiepileptic",
    "front": "Phenytoin (Antiepileptic) — ما أهم التداخلات والمراقبة؟",
    "back": "NTI (10–20 مصحح للألبومين) + محفّز CYP450 + حركية غير خطية (Zero-order)."
  },
  {
    "drug": "Lithium",
    "category": "Mood Stabilizer",
    "front": "Lithium (Mood Stabilizer) — ما أهم التداخلات والمراقبة؟",
    "back": "NTI (0.6–1.2) | يرتفع للسمية مع NSAIDs وThiazides وACEi والجفاف!"
  },
  {
    "drug": "Amitriptyline",
    "category": "TCA",
    "front": "Amitriptyline (TCA) — ما أهم التداخلات والمراقبة؟",
    "back": "عبء مضادات كولين عالٍ (ممنوع للمسنين — Beers) + يطيل QT + سمية قلبية بالجرعة الزائدة."
  },
  {
    "drug": "Haloperidol",
    "category": "Antipsychotic",
    "front": "Haloperidol (Antipsychotic) — ما أهم التداخلات والمراقبة؟",
    "back": "يطيل QT بشدة (خاصة IV) + خطر NMS + تجنب جمعه مع مطيلات QT الأخرى."
  },
  {
    "drug": "Benzodiazepines + Opioids",
    "category": "CNS Depressants",
    "front": "Benzodiazepines + Opioids (CNS Depressants) — ما أهم التداخلات والمراقبة؟",
    "back": "تحذير FDA المربع الأسود: تثبيط تنفس ووفاة — تجنب الجمع ووفّر Naloxone!"
  },
  {
    "drug": "Insulin",
    "category": "High-Alert",
    "front": "Insulin (High-Alert) — ما أهم التداخلات والمراقبة؟",
    "back": "اكتب 'Units' كاملة (ممنوع 'U'!) | Independent Double Check | راقب سكر الدم والبوتاسيوم."
  },
  {
    "drug": "Metformin",
    "category": "Antidiabetic",
    "front": "Metformin (Antidiabetic) — ما أهم التداخلات والمراقبة؟",
    "back": "ممنوع عند eGFR < 30 (خطر Lactic Acidosis) | يوقف مؤقتاً مع الصبغة الوريدية في القصور الكلوي."
  },
  {
    "drug": "Levothyroxine",
    "category": "Thyroid",
    "front": "Levothyroxine (Thyroid) — ما أهم التداخلات والمراقبة؟",
    "back": "على معدة فارغة + افصله 4 ساعات عن الحديد والكالسيوم وPPIs | راقب TSH بعد 6–8 أسابيع."
  },
  {
    "drug": "Paracetamol (Acetaminophen)",
    "category": "Analgesic",
    "front": "Paracetamol (Acetaminophen) (Analgesic) — ما أهم التداخلات والمراقبة؟",
    "back": "الحد الأقصى 4g/day للبالغ السليم و2g/day في أمراض الكبد و75mg/kg/d للأطفال | احذر الأدوية المركبة!"
  },
  {
    "drug": "NSAIDs (Ibuprofen/Diclofenac)",
    "category": "Anti-inflammatory",
    "front": "NSAIDs (Ibuprofen/Diclofenac) (Anti-inflammatory) — ما أهم التداخلات والمراقبة؟",
    "back": "Triple Whammy مع ACEi+مدّر | نزيف معدة مع Warfarin/SSRIs | يرفع Lithium | ممنوع بالثلث الثالث للحمل."
  },
  {
    "drug": "Oral Methotrexate",
    "category": "High-Alert",
    "front": "Oral Methotrexate (High-Alert) — ما أهم التداخلات والمراقبة؟",
    "back": "مرة واحدة أسبوعياً (Once WEEKLY!) للروماتويد — الجرعة اليومية قاتلة (الترياق: Leucovorin)!"
  },
  {
    "drug": "Concentrated KCl",
    "category": "High-Alert",
    "front": "Concentrated KCl (High-Alert) — ما أهم التداخلات والمراقبة؟",
    "back": "ممنوع IV Push أبداً (توقف قلب فوري!) — يُعطى مخففاً ببطء عبر مضخة فقط."
  },
  {
    "drug": "Heparin",
    "category": "High-Alert",
    "front": "Heparin (High-Alert) — ما أهم التداخلات والمراقبة؟",
    "back": "Independent Double Check | راقب aPTT/Anti-Xa والصفيحات (خطر HIT!)."
  },
  {
    "drug": "Grapefruit Juice",
    "category": "Food Interaction",
    "front": "Grapefruit Juice (Food Interaction) — ما أهم التداخلات والمراقبة؟",
    "back": "يثبط CYP3A4 المعوي 24–72 ساعة — يرفع Simvastatin وFelodipine وTacrolimus."
  },
  {
    "drug": "Vitamin K Foods",
    "category": "Food Interaction",
    "front": "Vitamin K Foods (Food Interaction) — ما أهم التداخلات والمراقبة؟",
    "back": "لا تمنعها مع Warfarin — انصح بالثبات اليومي في الكمية لاستقرار INR!"
  },
  {
    "drug": "St. John's Wort",
    "category": "Herbal",
    "front": "St. John's Wort (Herbal) — ما أهم التداخلات والمراقبة؟",
    "back": "محفّز قوي لـ CYP3A4/P-gp (يُبطل Warfarin وTacrolimus وOCPs) + يرفع السيروتونين مع SSRIs!"
  },
  {
    "drug": "Ginkgo Biloba / Garlic",
    "category": "Herbal",
    "front": "Ginkgo Biloba / Garlic (Herbal) — ما أهم التداخلات والمراقبة؟",
    "back": "ترفع خطر النزيف مع Warfarin وDOACs وAspirin."
  },
  {
    "drug": "Cockcroft-Gault CrCl",
    "category": "Renal Dosing",
    "front": "Cockcroft-Gault CrCl (Renal Dosing) — ما أهم التداخلات والمراقبة؟",
    "back": "المعادلة المعتمدة في نشرات معظم الأدوية لتعديل الجرعة الكلوية (وليس eGFR وحده!)."
  },
  {
    "drug": "LASA & Tall Man Lettering",
    "category": "Patient Safety",
    "front": "LASA & Tall Man Lettering (Patient Safety) — ما أهم التداخلات والمراقبة؟",
    "back": "فصل الأدوية المتشابهة (hydrALAZINE vs hydroXYZine) واستخدام حروف كبيرة وBCMA لمنع الخلط."
  }
];

const List<Map<String, dynamic>> kDrugInteractionsFinalExam = [
  {
    "question": "1. كم عمر نصف (Half-Lives) يحتاج الدواء للوصول إلى حالة الثبات (Steady State)؟",
    "options": [
      "4–5 أعمار نصف",
      "نصف عمر نصف",
      "20 عمر نصف",
      "يصل فوراً"
    ],
    "correct_index": 0
  },
  {
    "question": "2. لماذا نستخدم Loading Dose لأدوية مثل Vancomycin أو Amiodarone في الحالات الحرجة؟",
    "options": [
      "للوصول السريع للتركيز العلاجي دون انتظار 4–5 أعمار نصف",
      "لتقليل سعر الدواء",
      "لإلغاء الحاجة لمراقبة الكلى",
      "لأنها لا تُمتص"
    ],
    "correct_index": 0
  },
  {
    "question": "3. أي اختصار تمنعه منظمة ISMP في وصفة الإنسولين لاحتمال قراءته 0 أو 4؟",
    "options": [
      "U (يجب كتابة Units كاملة)",
      "mg",
      "mL",
      "PO"
    ],
    "correct_index": 0
  },
  {
    "question": "4. ما الخطأ المحتمل عند كتابة '.5 mg' بدون الصفر السابق؟",
    "options": [
      "قراءتها 5 mg (جرعة 10 أضعاف!)",
      "قراءتها 0.05 mg",
      "لا يوجد خطر",
      "تغيير الدواء"
    ],
    "correct_index": 0
  },
  {
    "question": "5. ما الحد الأقصى اليومي للباراسيتامول في مريض أمراض الكبد المزمنة؟",
    "options": [
      "≤ 2 غرام/يوم",
      "8 غرام/يوم",
      "6 غرام/يوم",
      "10 غرام/يوم"
    ],
    "correct_index": 0
  },
  {
    "question": "6. التثبيط الإنزيمي (CYP Inhibition) يحدث خلال:",
    "options": [
      "24–48 ساعة ويرفع خطر السمية",
      "6 أشهر",
      "3 سنوات",
      "يخفض مستوى الدواء دائماً"
    ],
    "correct_index": 0
  },
  {
    "question": "7. التحفيز الإنزيمي (CYP Induction) مثل Rifampicin يحدث خلال:",
    "options": [
      "1–2 أسبوع ويسبب فشل العلاج",
      "5 دقائق",
      "يرفع مستوى الدواء دائماً",
      "لا يؤثر على Warfarin"
    ],
    "correct_index": 0
  },
  {
    "question": "8. أي دواء مما يلي هو أقوى محفّز لإنزيمات CYP450؟",
    "options": [
      "Rifampicin",
      "Azithromycin",
      "Paracetamol",
      "Pantoprazole"
    ],
    "correct_index": 0
  },
  {
    "question": "9. أي دواء يثبط P-gp ويرفع مستوى Digoxin بنسبة 70–100%؟",
    "options": [
      "Amiodarone",
      "Paracetamol",
      "Vitamin C",
      "Amoxicillin"
    ],
    "correct_index": 0
  },
  {
    "question": "10. عند إضافة Amiodarone لمريض على Digoxin، كيف نعدّل جرعة Digoxin؟",
    "options": [
      "خفضها بنسبة 50% ومراقبة المستوى وECG",
      "مضاعفتها",
      "لا تعديل",
      "إضافة Verapamil"
    ],
    "correct_index": 0
  },
  {
    "question": "11. عند إضافة Amiodarone لمريض على Warfarin، ما الإجراء المتوقع؟",
    "options": [
      "خفض Warfarin 30–50% ومراقبة INR أسبوعياً",
      "مضاعفة Warfarin",
      "إيقاف فحص INR",
      "إضافة Aspirin"
    ],
    "correct_index": 0
  },
  {
    "question": "12. ما هي الأدوية الثلاثة المكونة لـ Triple Whammy المسبب للفشل الكلوي الحاد؟",
    "options": [
      "ACEi/ARB + Diuretic + NSAID",
      "Statin + PPI + Iron",
      "Insulin + Metformin + B12",
      "Amox + Azithro + Zinc"
    ],
    "correct_index": 0
  },
  {
    "question": "13. ما هو الـ PPI الأكثر أماناً مع Clopidogrel لعدم تثبيطه لـ CYP2C19؟",
    "options": [
      "Pantoprazole",
      "Omeprazole",
      "Esomeprazole",
      "جميعها ممنوعة"
    ],
    "correct_index": 0
  },
  {
    "question": "14. لماذا يُمنع الجمع بين Simvastatin وClarithromycin؟",
    "options": [
      "تثبيط CYP3A4 وخطر Rhabdomyolysis القاتل",
      "فشل علاج السكري",
      "هبوط ضغط فقط",
      "لا يوجد تداخل"
    ],
    "correct_index": 0
  },
  {
    "question": "15. أي ستاتين لا يعتمد على CYP3A4 ويُعد أكثر أماناً مع مثبطات CYP3A4؟",
    "options": [
      "Rosuvastatin / Pravastatin",
      "Simvastatin",
      "Lovastatin",
      "لا فرق"
    ],
    "correct_index": 0
  },
  {
    "question": "16. ما خطر الجمع بين Beta-blocker وVerapamil IV؟",
    "options": [
      "إحصار أذيني بطيني كامل (AV Block) وتوقف قلب",
      "ارتفاع السكر",
      "صداع خفيف",
      "لا تداخل"
    ],
    "correct_index": 0
  },
  {
    "question": "17. كيف نمنع تداخل التمخلب (Chelation) بين Ciprofloxacin والحديد/الكالسيوم؟",
    "options": [
      "فصل 2 ساعة قبل أو 4–6 ساعات بعد",
      "إعطاؤهما مع حليب",
      "مضاعفة الحديد",
      "إيقاف المضاد"
    ],
    "correct_index": 0
  },
  {
    "question": "18. أي ماكرولايد هو الأقل تداخلاً مع إنزيم CYP3A4؟",
    "options": [
      "Azithromycin",
      "Clarithromycin",
      "Erythromycin",
      "جميعها متساوية"
    ],
    "correct_index": 0
  },
  {
    "question": "19. الجمع بين Vancomycin وPiperacillin-Tazobactam يرفع خطر:",
    "options": [
      "الإصابة الكلوية الحادة (AKI) بمقدار 2–3×",
      "هبوط السكر",
      "زيادة الوزن",
      "تحسن الكلى"
    ],
    "correct_index": 0
  },
  {
    "question": "20. ما البديل المفضل لـ Pip-Tazo عند الحاجة للجمع مع Vancomycin لتقليل سمية الكلى؟",
    "options": [
      "Cefepime",
      "Gentamicin",
      "Ibuprofen",
      "Colistin"
    ],
    "correct_index": 0
  },
  {
    "question": "21. ما الخطر الرئيسي للجمع بين Linezolid وSSRIs؟",
    "options": [
      "متلازمة السيروتونين (تثبيط MAO)",
      "نقص الحديد",
      "تخثر الدم",
      "لا تداخل"
    ],
    "correct_index": 0
  },
  {
    "question": "22. أي عرض يميز متلازمة السيروتونين عن NMS؟",
    "options": [
      "الرمع العضلي (Clonus) وفرط المنعكسات",
      "بطء التنفس فقط",
      "انخفاض الحرارة",
      "نقص الكالسيوم"
    ],
    "correct_index": 0
  },
  {
    "question": "23. عند إضافة Valproate لمريض على Lamotrigine، يجب:",
    "options": [
      "خفض Lamotrigine 50% لمنع متلازمة Stevens-Johnson",
      "مضاعفة Lamotrigine",
      "لا تعديل",
      "إضافة Aspirin"
    ],
    "correct_index": 0
  },
  {
    "question": "24. أي أدوية ترفع مستوى Lithium للسمية العصبية والكلوية؟",
    "options": [
      "NSAIDs وThiazides وACEi",
      "Paracetamol فقط",
      "Vitamin D",
      "Insulin"
    ],
    "correct_index": 0
  },
  {
    "question": "25. ما تحذير FDA المربع الأسود عند جمع Opioids مع Benzodiazepines؟",
    "options": [
      "تثبيط تنفسي شديد ووفاة",
      "ارتفاع الكوليسترول",
      "طفح جلدي خفيف",
      "لا تحذير"
    ],
    "correct_index": 0
  },
  {
    "question": "26. ما هو الترياق الطارئ لجرعة الأفيونيات الزائدة (Opioid Overdose)؟",
    "options": [
      "Naloxone",
      "Vitamin K",
      "Protamine",
      "Flumazenil"
    ],
    "correct_index": 0
  },
  {
    "question": "27. ما قيمة QTc التي تنذر بخطر وشيك لـ Torsades de Pointes؟",
    "options": [
      "> 500 ms (أو زيادة > 60 ms)",
      "380 ms",
      "400 ms",
      "350 ms"
    ],
    "correct_index": 0
  },
  {
    "question": "28. أي شوارد يجب تصحيحها فوراً لتقليل خطر Torsades de Pointes؟",
    "options": [
      "البوتاسيوم (> 4.0) والمغنيسيوم (> 2.0)",
      "الصوديوم فقط",
      "الحديد",
      "الفوسفات"
    ],
    "correct_index": 0
  },
  {
    "question": "29. ما تأثير عصير الجريب فروت (Grapefruit) على الأدوية؟",
    "options": [
      "يثبط CYP3A4 المعوي لمدة 24–72 ساعة ويرفع سمية Simvastatin/Tacrolimus",
      "يحفز الكلى",
      "يُبطل مفعول الباراسيتامول",
      "لا تأثير"
    ],
    "correct_index": 0
  },
  {
    "question": "30. ما النصيحة الصحيحة لمرضى Warfarin حول الخضار الورقية (Vitamin K)؟",
    "options": [
      "الحفاظ على كمية ثابتة يومياً (Consistency)",
      "منعها مدى الحياة",
      "مضاعفتها يومياً",
      "لا علاقة"
    ],
    "correct_index": 0
  },
  {
    "question": "31. ما تأثير عشبة St. John's Wort على Tacrolimus وWarfarin وحبوب منع الحمل؟",
    "options": [
      "تحفز CYP3A4/P-gp وتسبب فشل العلاج أو رفض العضو المزروع",
      "تزيد فعاليتها",
      "لا تأثير للأعشاب",
      "تحمي الكلى"
    ],
    "correct_index": 0
  },
  {
    "question": "32. ما النظام الحديث المعتمد من FDA لتقييم الأدوية في الحمل بدلاً من A/B/C/D/X؟",
    "options": [
      "PLLR (Pregnancy and Lactation Labeling Rule)",
      "CURB-65",
      "Child-Pugh",
      "qSOFA"
    ],
    "correct_index": 0
  },
  {
    "question": "33. أي فئة من أدوية الضغط ممنوعة قطعياً في الحمل لتسببها بفشل كلوي جنيني؟",
    "options": [
      "ACE Inhibitors وARBs",
      "Labetalol",
      "Methyldopa",
      "Nifedipine"
    ],
    "correct_index": 0
  },
  {
    "question": "34. أي معادلة تُعد المعيار المعتمد في نشرات معظم الأدوية لتعديل الجرعة الكلوية؟",
    "options": [
      "Cockcroft-Gault (CrCl)",
      "معادلة السعرات",
      "مؤشر كتلة الجسم فقط",
      "مقياس الألم"
    ],
    "correct_index": 0
  },
  {
    "question": "35. متى يُمنع استخدام Metformin في القصور الكلوي لخطر الحماض اللبني؟",
    "options": [
      "عند eGFR < 30 mL/min",
      "عند eGFR = 80",
      "لا يُمنع أبداً",
      "عند eGFR = 60"
    ],
    "correct_index": 0
  },
  {
    "question": "36. أي أداة تُستخدم لتصنيف شدة القصور الكبدي (A/B/C)؟",
    "options": [
      "Child-Pugh Classification",
      "CURB-65",
      "APGAR",
      "Beers"
    ],
    "correct_index": 0
  },
  {
    "question": "37. كم ساعة يُفصل Levothyroxine عن الحديد والكالسيوم؟",
    "options": [
      "4 ساعات على الأقل",
      "5 دقائق",
      "يؤخذان معاً",
      "24 ساعة"
    ],
    "correct_index": 0
  },
  {
    "question": "38. أي علامة لهبوط السكر لا تُخفيها حاصرات بيتا (Beta-blockers)؟",
    "options": [
      "التعرق (Diaphoresis)",
      "تسرع القلب",
      "الرعشة",
      "جميعها تختفي"
    ],
    "correct_index": 0
  },
  {
    "question": "39. ما هو التكرار الصحيح لـ Methotrexate الفموي في التهاب المفاصل الروماتويدي؟",
    "options": [
      "مرة واحدة أسبوعياً (Once Weekly)",
      "يومياً",
      "مرتين يومياً",
      "كل 8 ساعات"
    ],
    "correct_index": 0
  },
  {
    "question": "40. كيف يجب إعطاء Potassium Chloride (KCl) الوريدي دائماً؟",
    "options": [
      "مخففاً وببطء عبر مضخة — ممنوع IV Push أبداً!",
      "حقن وريدي مباشر سريع",
      "عضلياً",
      "تحت الجلد"
    ],
    "correct_index": 0
  },
  {
    "question": "41. أي تفاعل دوائي يمنع إعادة إعطاء الدواء مدى الحياة حتى مع إزالة التحسس؟",
    "options": [
      "SJS / TEN / DRESS",
      "غثيان خفيف",
      "صداع",
      "جفاف فم"
    ],
    "correct_index": 0
  },
  {
    "question": "42. نسبة التصالب الحقيقية بين البنسلين وCeftriaxone/Meropenem هي:",
    "options": [
      "أقل من 1–2% (بسبب اختلاف السلسلة الجانبية R1)",
      "50%",
      "90%",
      "100%"
    ],
    "correct_index": 0
  },
  {
    "question": "43. ما معنى 'Prescribing Cascade' في مرضى Polypharmacy؟",
    "options": [
      "وصف دواء جديد لعلاج أثر جانبي لدواء قديم دون إدراك السبب",
      "إيقاف جميع الأدوية",
      "تخفيض سعر الوصفة",
      "أخذ الدواء مع الماء"
    ],
    "correct_index": 0
  },
  {
    "question": "44. ما أقوى أسلوب لتثقيف المريض والتأكد من فهمه لطريقة أخذ الدواء؟",
    "options": [
      "Teach-Back Method",
      "إعطاؤه النشرة فقط",
      "سؤاله هل فهمت؟",
      "الصمت"
    ],
    "correct_index": 0
  },
  {
    "question": "45. ما فائدة 'Tall Man Lettering' (مثل hydrALAZINE / hydroXYZine)؟",
    "options": [
      "التمييز البصري بين الأدوية المتشابهة (LASA) ومنع أخطاء الصرف",
      "تجميل الخط",
      "تغيير الجرعة",
      "لا فائدة"
    ],
    "correct_index": 0
  },
  {
    "question": "46. صح أم خطأ: يمكن الاعتماد على معادلة Cockcroft-Gault وحدها لاتخاذ قرار علاجي دون مراجعة المرجع وحالة المريض.",
    "options": [
      "خطأ — يجب دائماً ربطها بالاستطباب ومرجع الجرعات وحالة المريض",
      "صح دائماً",
      "تُستخدم للأطفال فقط",
      "لا تُستخدم للبالغين"
    ],
    "correct_index": 0
  },
  {
    "question": "47. صح أم خطأ: مزرعة أو تداخل نظري واحد يعني دائماً وجود تأثير سريري حتمي.",
    "options": [
      "خطأ — يجب التمييز بين التداخل النظري والتأثير السريري المثبت",
      "صح دائماً",
      "لا توجد تداخلات نظرية",
      "كل الأدوية تتداخل قاتلاً"
    ],
    "correct_index": 0
  },
  {
    "question": "48. ما الترياق المستخدم في سمية Methotrexate الحادة؟",
    "options": [
      "Leucovorin (Folinic Acid)",
      "Naloxone",
      "Atropine",
      "Protamine"
    ],
    "correct_index": 0
  },
  {
    "question": "49. ما الغرض من تحليل السبب الجذري (Root Cause Analysis — RCA) بعد خطأ دوائي؟",
    "options": [
      "كشف ثغرات النظام وتصميم حواجز أمان لمنع تكرار الخطأ",
      "معاقبة الفرد فقط",
      "إخفاء الخطأ",
      "زيادة العمل الورقي"
    ],
    "correct_index": 0
  },
  {
    "question": "50. ما هو الهدف الأساسي من محاكي الصيدلة السريرية في هذه الدورة؟",
    "options": [
      "التعليم والتدريب السريري (وليس بديلاً عن القرار الطبي للمريض الحقيقي)",
      "تشخيص المرضى تلقائياً بدون طبيب",
      "صرف الأدوية بدون وصفة",
      "توحيد الجرعات للجميع"
    ],
    "correct_index": 0
  }
];
