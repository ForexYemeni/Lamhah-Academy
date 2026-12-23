// Course 10 Part 2: Clinical Toxicology Simulator Scenarios, Cases, Flashcards & 40-Question Final Exam
const List<Map<String, dynamic>> kToxSimScenarios = [
  {
    "id": "ts1",
    "title": "تسمم الباراسيتامول الحاد (4 ساعات)",
    "toxin": "Paracetamol 12g",
    "vitals": "HR 92 | BP 118/74 | RR 16 | SpO2 99%",
    "labs": "4h Paracetamol = 195 mcg/mL (فوق خط Rumack-Matthew)",
    "prompt": "مريضة 22 سنة ابتلعت 24 قرص باراسيتامول قبل 4 ساعات. ما الترياق النوعي المنقذ للكبد؟",
    "options": [
      "N-Acetylcysteine (NAC) IV فوراً",
      "Naloxone IV",
      "Atropine IV",
      "Flumazenil IV"
    ],
    "correct_index": 0,
    "explanation": "مستوى 4 ساعات فوق خط 150 mcg/mL يستوجب بدء N-Acetylcysteine (NAC) فوراً لتجديد الغلوتاثيون ومعادلة NAPQI."
  },
  {
    "id": "ts2",
    "title": "تسمم المبيد الفسفوري (Organophosphate)",
    "toxin": "Organophosphate",
    "vitals": "HR 44 | BP 92/58 | RR 26 | SpO2 88% (خراخر غزيرة)",
    "labs": "حدقتان دبوستان + لعاب وإفرازات قصبية غزيرة (Bronchorrhea)",
    "prompt": "مزارع تعرض لرش مبيد حشري وأصيب بغرق رئوي بالإفرازات وبطء قلب. ما الترياق الأول وهدف الجرعة؟",
    "options": [
      "Atropine IV بجرعات متصاعدة حتى جفاف الرئتين + Pralidoxime",
      "Naloxone IV",
      "Sodium Bicarbonate IV",
      "Deferoxamine IV"
    ],
    "correct_index": 0,
    "explanation": "Atropine يوقف الإفرازات القصبية القاتلة (Bronchorrhea) وPralidoxime ينشط إنزيم Acetylcholinesterase."
  },
  {
    "id": "ts3",
    "title": "تسمم الأفيونات وتثبيط التنفس",
    "toxin": "Heroin / Fentanyl",
    "vitals": "HR 64 | BP 102/64 | RR 5 | SpO2 82%",
    "labs": "GCS = 6 + حدقتان دبوستان",
    "prompt": "شاب أُحضر بتثبيط تنفس شديد (RR = 5) وحدقتين دبوسيتين. ما التدخل والترياق الفوري؟",
    "options": [
      "تهوية بـ BVM + Naloxone IV/IN تدريجياً حتى عودة التنفس",
      "Flumazenil IV",
      "Atropine IV",
      "Activated Charcoal فموياً"
    ],
    "correct_index": 0,
    "explanation": "Naloxone يعكس تثبيط التنفس الأفيوني خلال دقائق؛ الفحم ممنوع مع انخفاض الوعي دون تنبيب."
  },
  {
    "id": "ts4",
    "title": "تسمم مضاد الاكتئاب ثلاثي الحلقات (TCA)",
    "toxin": "Amitriptyline",
    "vitals": "HR 136 | BP 84/50 | RR 20 | Temp 38.4",
    "labs": "ECG: QRS = 142 ms + موجة R في aVR = 5 mm",
    "prompt": "مريضة ابتلعت جرعة كبيرة من Amitriptyline وأظهر ECG توسع QRS = 142 ms. ما الترياق المنقذ الأول؟",
    "options": [
      "Sodium Bicarbonate (NaHCO3) 1–2 mEq/kg IV Push",
      "Physostigmine IV",
      "Amiodarone IV",
      "Atropine IV"
    ],
    "correct_index": 0,
    "explanation": "NaHCO3 يفتح قنوات الصوديوم القلبية ويضيّق QRS فوراً؛ Physostigmine ممنوع لخطر توقف القلب."
  },
  {
    "id": "ts5",
    "title": "تسمم Verapamil (حاصر قنوات الكالسيوم)",
    "toxin": "Verapamil ER",
    "vitals": "HR 38 | BP 66/38 | RR 18 | SpO2 95%",
    "labs": "Glucose = 325 mg/dL (ارتفاع سكر شديد!)",
    "prompt": "مريض ابتلع 30 قرص Verapamil وحضر بصدمة قلبية وبطء قلب وارتفاع سكر 325. ما بروتوكول الإنقاذ؟",
    "options": [
      "Calcium IV + Norepinephrine + High-Dose Insulin (HIE)",
      "Naloxone IV",
      "Methylene Blue IV",
      "Vitamin K IV"
    ],
    "correct_index": 0,
    "explanation": "تسمم CCBs يسبب ارتفاع سكر وصدمة معندة تُعالج بـ Calcium IV وبروتوكول الإنسولين عالي الجرعة (HIE)."
  },
  {
    "id": "ts6",
    "title": "تسمم الميثانول (الكحول المغشوش)",
    "toxin": "Methanol",
    "vitals": "HR 112 | BP 110/70 | RR 30 (تنفس كوسماول)",
    "labs": "pH 7.12 | AG 29 | Osmolar Gap 28 | تغيم رؤية",
    "prompt": "مريض شرب كحولاً مغشوشاً وحضر بـ«عاصفة ثلجية» في الرؤية وحماض شديد. ما الترياق الأول؟",
    "options": [
      "Fomepizole IV + Folic Acid + غسيل كلى طارئ",
      "Activated Charcoal",
      "Atropine IV",
      "Protamine Sulfate"
    ],
    "correct_index": 0,
    "explanation": "Fomepizole يثبط إنزيم ADH ويمنع تكون حمض الفورميك المدمر للعصب البصري."
  },
  {
    "id": "ts7",
    "title": "تسمم أول أكسيد الكربون (CO)",
    "toxin": "Carbon Monoxide",
    "vitals": "HR 118 | BP 124/76 | RR 22 | SpO2 99% (كاذبة!)",
    "labs": "Co-oximetry: COHb = 31% | فقدان وعي عابر",
    "prompt": "أسرة تعرضت لمدفأة فحم في غرفة مغلقة؛ SpO2 = 99% لكن COHb = 31%. ما العلاج الأساسي؟",
    "options": [
      "100% High-Flow O2 فوراً + تقييم Hyperbaric O2",
      "إعطاء هواء الغرفة لأن SpO2 = 99%",
      "Methylene Blue",
      "Naloxone"
    ],
    "correct_index": 0,
    "explanation": "SpO2 العادي يعطي قراءة طبيعية كاذبة في تسمم CO؛ العلاج 100% O2 فوراً والأكسجين عالي الضغط."
  },
  {
    "id": "ts8",
    "title": "تسمم السيانيد في حريق مبنى",
    "toxin": "Cyanide",
    "vitals": "HR 130 | BP 78/46 | RR 28 | GCS 7",
    "labs": "Lactate = 13.5 mmol/L | حماض شديد",
    "prompt": "ضحية استنشاق دخان حريق حضر بغيبوبة وصدمة ولاكتات 13.5. ما الترياق الآمن المفضل؟",
    "options": [
      "Hydroxocobalamin (Vitamin B12a — 5g IV)",
      "Deferoxamine",
      "Octreotide",
      "Atropine"
    ],
    "correct_index": 0,
    "explanation": "Hydroxocobalamin يحوّل السيانيد مباشرة إلى فيتامين B12 غير سام ويُعد الترياق الأول الآمن في ضحايا الحرائق."
  },
  {
    "id": "ts9",
    "title": "تسمم الحديد الحاد في طفل",
    "toxin": "Ferrous Sulfate",
    "vitals": "HR 142 | BP 88/54 | قيء دموي",
    "labs": "أشعة بطن: 18 قرصاً ظليلاً | Serum Iron = 580 mcg/dL",
    "prompt": "طفل ابتلع أقراص حديد بتركيز 580 mcg/dL مع قيء دموي. ما الترياق الصحيح؟",
    "options": [
      "Deferoxamine IV + Whole Bowel Irrigation (ومنع الفحم النشط!)",
      "Activated Charcoal فموياً",
      "Flumazenil",
      "Glucagon"
    ],
    "correct_index": 0,
    "explanation": "الفحم النشط لا يمتزّ الحديد؛ الترياق هو Deferoxamine IV الذي يطرح الحديد ببول وردي خمري (Vin Rosé)."
  },
  {
    "id": "ts10",
    "title": "الميثيموغلوبينيميا بعد Benzocaine",
    "toxin": "Benzocaine",
    "vitals": "HR 110 | BP 118/72 | SpO2 85% ثابت رغم O2",
    "labs": "دم شرياني بلون الشوكولاتة | MetHb = 34%",
    "prompt": "مريض بعد بخاخ Benzocaine أصيب بزرقة وSpO2 عالق عند 85% ودم بلون الشوكولاتة. ما الترياق؟",
    "options": [
      "Methylene Blue 1–2 mg/kg IV (بعد استبعاد نقص G6PD)",
      "Atropine IV",
      "Naloxone IV",
      "Sodium Bicarbonate"
    ],
    "correct_index": 0,
    "explanation": "Methylene Blue يعيد الميثيموغلوبين إلى هيموغلوبين طبيعي خلال دقائق (ويُمنع في نقص G6PD حيث نستخدم Vitamin C)."
  }
];

const List<Map<String, dynamic>> kClinicalToxicologyCases = [
  {
    "id": "tc1",
    "title": "تسمم الباراسيتامول الحاد (4 ساعات)",
    "scenario": "مريضة 22 سنة ابتلعت 24 قرص باراسيتامول قبل 4 ساعات. ما الترياق النوعي المنقذ للكبد؟\nالعلامات: HR 92 | BP 118/74 | RR 16 | SpO2 99%\nالمخبر: 4h Paracetamol = 195 mcg/mL (فوق خط Rumack-Matthew)",
    "options": [
      "N-Acetylcysteine (NAC) IV فوراً",
      "Naloxone IV",
      "Atropine IV",
      "Flumazenil IV"
    ],
    "correct_index": 0,
    "explanation": "مستوى 4 ساعات فوق خط 150 mcg/mL يستوجب بدء N-Acetylcysteine (NAC) فوراً لتجديد الغلوتاثيون ومعادلة NAPQI."
  },
  {
    "id": "tc2",
    "title": "تسمم المبيد الفسفوري (Organophosphate)",
    "scenario": "مزارع تعرض لرش مبيد حشري وأصيب بغرق رئوي بالإفرازات وبطء قلب. ما الترياق الأول وهدف الجرعة؟\nالعلامات: HR 44 | BP 92/58 | RR 26 | SpO2 88% (خراخر غزيرة)\nالمخبر: حدقتان دبوستان + لعاب وإفرازات قصبية غزيرة (Bronchorrhea)",
    "options": [
      "Atropine IV بجرعات متصاعدة حتى جفاف الرئتين + Pralidoxime",
      "Naloxone IV",
      "Sodium Bicarbonate IV",
      "Deferoxamine IV"
    ],
    "correct_index": 0,
    "explanation": "Atropine يوقف الإفرازات القصبية القاتلة (Bronchorrhea) وPralidoxime ينشط إنزيم Acetylcholinesterase."
  },
  {
    "id": "tc3",
    "title": "تسمم الأفيونات وتثبيط التنفس",
    "scenario": "شاب أُحضر بتثبيط تنفس شديد (RR = 5) وحدقتين دبوسيتين. ما التدخل والترياق الفوري؟\nالعلامات: HR 64 | BP 102/64 | RR 5 | SpO2 82%\nالمخبر: GCS = 6 + حدقتان دبوستان",
    "options": [
      "تهوية بـ BVM + Naloxone IV/IN تدريجياً حتى عودة التنفس",
      "Flumazenil IV",
      "Atropine IV",
      "Activated Charcoal فموياً"
    ],
    "correct_index": 0,
    "explanation": "Naloxone يعكس تثبيط التنفس الأفيوني خلال دقائق؛ الفحم ممنوع مع انخفاض الوعي دون تنبيب."
  },
  {
    "id": "tc4",
    "title": "تسمم مضاد الاكتئاب ثلاثي الحلقات (TCA)",
    "scenario": "مريضة ابتلعت جرعة كبيرة من Amitriptyline وأظهر ECG توسع QRS = 142 ms. ما الترياق المنقذ الأول؟\nالعلامات: HR 136 | BP 84/50 | RR 20 | Temp 38.4\nالمخبر: ECG: QRS = 142 ms + موجة R في aVR = 5 mm",
    "options": [
      "Sodium Bicarbonate (NaHCO3) 1–2 mEq/kg IV Push",
      "Physostigmine IV",
      "Amiodarone IV",
      "Atropine IV"
    ],
    "correct_index": 0,
    "explanation": "NaHCO3 يفتح قنوات الصوديوم القلبية ويضيّق QRS فوراً؛ Physostigmine ممنوع لخطر توقف القلب."
  },
  {
    "id": "tc5",
    "title": "تسمم Verapamil (حاصر قنوات الكالسيوم)",
    "scenario": "مريض ابتلع 30 قرص Verapamil وحضر بصدمة قلبية وبطء قلب وارتفاع سكر 325. ما بروتوكول الإنقاذ؟\nالعلامات: HR 38 | BP 66/38 | RR 18 | SpO2 95%\nالمخبر: Glucose = 325 mg/dL (ارتفاع سكر شديد!)",
    "options": [
      "Calcium IV + Norepinephrine + High-Dose Insulin (HIE)",
      "Naloxone IV",
      "Methylene Blue IV",
      "Vitamin K IV"
    ],
    "correct_index": 0,
    "explanation": "تسمم CCBs يسبب ارتفاع سكر وصدمة معندة تُعالج بـ Calcium IV وبروتوكول الإنسولين عالي الجرعة (HIE)."
  },
  {
    "id": "tc6",
    "title": "تسمم الميثانول (الكحول المغشوش)",
    "scenario": "مريض شرب كحولاً مغشوشاً وحضر بـ«عاصفة ثلجية» في الرؤية وحماض شديد. ما الترياق الأول؟\nالعلامات: HR 112 | BP 110/70 | RR 30 (تنفس كوسماول)\nالمخبر: pH 7.12 | AG 29 | Osmolar Gap 28 | تغيم رؤية",
    "options": [
      "Fomepizole IV + Folic Acid + غسيل كلى طارئ",
      "Activated Charcoal",
      "Atropine IV",
      "Protamine Sulfate"
    ],
    "correct_index": 0,
    "explanation": "Fomepizole يثبط إنزيم ADH ويمنع تكون حمض الفورميك المدمر للعصب البصري."
  },
  {
    "id": "tc7",
    "title": "تسمم أول أكسيد الكربون (CO)",
    "scenario": "أسرة تعرضت لمدفأة فحم في غرفة مغلقة؛ SpO2 = 99% لكن COHb = 31%. ما العلاج الأساسي؟\nالعلامات: HR 118 | BP 124/76 | RR 22 | SpO2 99% (كاذبة!)\nالمخبر: Co-oximetry: COHb = 31% | فقدان وعي عابر",
    "options": [
      "100% High-Flow O2 فوراً + تقييم Hyperbaric O2",
      "إعطاء هواء الغرفة لأن SpO2 = 99%",
      "Methylene Blue",
      "Naloxone"
    ],
    "correct_index": 0,
    "explanation": "SpO2 العادي يعطي قراءة طبيعية كاذبة في تسمم CO؛ العلاج 100% O2 فوراً والأكسجين عالي الضغط."
  },
  {
    "id": "tc8",
    "title": "تسمم السيانيد في حريق مبنى",
    "scenario": "ضحية استنشاق دخان حريق حضر بغيبوبة وصدمة ولاكتات 13.5. ما الترياق الآمن المفضل؟\nالعلامات: HR 130 | BP 78/46 | RR 28 | GCS 7\nالمخبر: Lactate = 13.5 mmol/L | حماض شديد",
    "options": [
      "Hydroxocobalamin (Vitamin B12a — 5g IV)",
      "Deferoxamine",
      "Octreotide",
      "Atropine"
    ],
    "correct_index": 0,
    "explanation": "Hydroxocobalamin يحوّل السيانيد مباشرة إلى فيتامين B12 غير سام ويُعد الترياق الأول الآمن في ضحايا الحرائق."
  },
  {
    "id": "tc9",
    "title": "تسمم الحديد الحاد في طفل",
    "scenario": "طفل ابتلع أقراص حديد بتركيز 580 mcg/dL مع قيء دموي. ما الترياق الصحيح؟\nالعلامات: HR 142 | BP 88/54 | قيء دموي\nالمخبر: أشعة بطن: 18 قرصاً ظليلاً | Serum Iron = 580 mcg/dL",
    "options": [
      "Deferoxamine IV + Whole Bowel Irrigation (ومنع الفحم النشط!)",
      "Activated Charcoal فموياً",
      "Flumazenil",
      "Glucagon"
    ],
    "correct_index": 0,
    "explanation": "الفحم النشط لا يمتزّ الحديد؛ الترياق هو Deferoxamine IV الذي يطرح الحديد ببول وردي خمري (Vin Rosé)."
  },
  {
    "id": "tc10",
    "title": "الميثيموغلوبينيميا بعد Benzocaine",
    "scenario": "مريض بعد بخاخ Benzocaine أصيب بزرقة وSpO2 عالق عند 85% ودم بلون الشوكولاتة. ما الترياق؟\nالعلامات: HR 110 | BP 118/72 | SpO2 85% ثابت رغم O2\nالمخبر: دم شرياني بلون الشوكولاتة | MetHb = 34%",
    "options": [
      "Methylene Blue 1–2 mg/kg IV (بعد استبعاد نقص G6PD)",
      "Atropine IV",
      "Naloxone IV",
      "Sodium Bicarbonate"
    ],
    "correct_index": 0,
    "explanation": "Methylene Blue يعيد الميثيموغلوبين إلى هيموغلوبين طبيعي خلال دقائق (ويُمنع في نقص G6PD حيث نستخدم Vitamin C)."
  },
  {
    "id": "tc11",
    "title": "هبوط سكر متكرر بـ Glibenclamide",
    "scenario": "طفل ابتلع حبوب سكر (Glibenclamide) وهبط سكره 3 مرات رغم إعطاء Dextrose IV. ما الترياق الذي يوقف إفراز الإنسولين؟",
    "options": [
      "Octreotide SC/IV",
      "Atropine IV",
      "Naloxone IV",
      "Deferoxamine IV"
    ],
    "correct_index": 0,
    "explanation": "Octreotide يثبط إفراز الإنسولين الارتدادي من البنكرياس في تسمم Sulfonylureas."
  },
  {
    "id": "tc12",
    "title": "تسمم الأسبرين والحماض المختلط",
    "scenario": "مريض ابتلع 40 قرص أسبرين وحضر بطنين أذن وتسرع تنفس 34 وقلوية تنفسية + HAGMA. ما العلاج الأول؟",
    "options": [
      "قلونة البول بـ Sodium Bicarbonate IV + تصحيح K+",
      "تثبيط التنفس بالمورفين",
      "إعطاء Flumazenil",
      "إعطاء Vitamin K"
    ],
    "correct_index": 0,
    "explanation": "قلونة البول (pH 7.5–8.0) تحبس الأسبرين المتأين في البول وتضاعف إطراحه (Ion Trapping)."
  },
  {
    "id": "tc13",
    "title": "تسمم Digoxin الحاد وفرط البوتاسيوم",
    "scenario": "مريض حضر بـ Bidirectional VT وK+ = 6.2 بعد جرعة زائدة من Digoxin. ما الترياق المنقذ؟",
    "options": [
      "Digoxin Immune Fab (DigiFab)",
      "Calcium Chloride IV أولاً",
      "Physostigmine",
      "Atropine وحده"
    ],
    "correct_index": 0,
    "explanation": "Digoxin Immune Fab هو الترياق النوعي الفوري لتسمم Digoxin الحاد مع فرط البوتاسيوم أو اضطراب النظم."
  },
  {
    "id": "tc14",
    "title": "سمية المخدر الموضعي (LAST)",
    "scenario": "مريض أصيب بطنين وتشنجات ثم توقف قلب بعد حقن Bupivacaine للتخدير الموضعي. ما الترياق؟",
    "options": [
      "20% Lipid Emulsion (Intralipid IV)",
      "Naloxone IV",
      "Fomepizole IV",
      "Octreotide"
    ],
    "correct_index": 0,
    "explanation": "Intralipid 20% يعمل كإسفنجة دهنية تسحب المخدر الموضعي من القلب والدماغ."
  },
  {
    "id": "tc15",
    "title": "لدغة أفعى سامة وتورم متصاعد",
    "scenario": "شاب لدغته أفعى في ساقه وتصاعد التورم للركبة مع INR = 2.9. ما الإجراء الصحيح؟",
    "options": [
      "تثبيت الطرف وإعطاء Antivenom IV (ومنع Tourniquet والجرح)",
      "ربط الطرف بعاصبة مشدودة وجرح المكان",
      "مص السم بالفم",
      "وضع ثلج مباشر"
    ],
    "correct_index": 0,
    "explanation": "إرشادات WHO تمنع الربط المشدود والجرح والمص وتوصي بالمصل المضاد (Antivenom IV) عند التورم المتصاعد أو اعتلال التخثر."
  }
];

const List<Map<String, dynamic>> kClinicalToxicologyFlashcards = [
  {
    "front": "ترياق Paracetamol",
    "back": "N-Acetylcysteine (NAC) — خط Rumack-Matthew عند 4 ساعات (150 mcg/mL)."
  },
  {
    "front": "ترياق Opioids",
    "back": "Naloxone (0.04–0.4 mg IV تدريجياً لاستعادة التنفس)."
  },
  {
    "front": "ترياق TCAs (QRS > 100 ms)",
    "back": "Sodium Bicarbonate (NaHCO3) 1–2 mEq/kg IV Push."
  },
  {
    "front": "ترياق Organophosphates",
    "back": "Atropine IV حتى جفاف الرئتين + Pralidoxime (2-PAM)."
  },
  {
    "front": "ترياق Methanol & Ethylene Glycol",
    "back": "Fomepizole IV (مثبط ADH) + غسيل كلى عند الحماض الشديد."
  },
  {
    "front": "ترياق Iron (الحديد)",
    "back": "Deferoxamine IV (يحول البول للوردي الخمري Vin Rosé) — ممنوع الفحم النشط!"
  },
  {
    "front": "ترياق Cyanide",
    "back": "Hydroxocobalamin (Vitamin B12a — 5g IV)."
  },
  {
    "front": "ترياق Carbon Monoxide (CO)",
    "back": "100% High-Flow O2 + Hyperbaric O2 (SpO2 العادي كاذب!)."
  },
  {
    "front": "ترياق Digoxin الحاد",
    "back": "Digoxin Immune Fab (DigiFab) عند اضطراب النظم أو K+ > 5.5."
  },
  {
    "front": "ترياق Beta-Blockers",
    "back": "Glucagon IV + High-Dose Insulin (HIE)."
  },
  {
    "front": "ترياق CCBs (Verapamil/Amlodipine)",
    "back": "Calcium IV + High-Dose Insulin (HIE) + Norepinephrine (تتميز بارتفاع السكر!)."
  },
  {
    "front": "ترياق Sulfonylureas (هبوط سكر متكرر)",
    "back": "Octreotide (50–100 mcg SC/IV) يوقف إفراز الإنسولين الارتدادي."
  },
  {
    "front": "ترياق Methemoglobinemia",
    "back": "Methylene Blue 1–2 mg/kg IV (ممنوع في نقص G6PD ← Vitamin C)."
  },
  {
    "front": "ترياق LAST (Bupivacaine)",
    "back": "20% Lipid Emulsion (Intralipid IV)."
  },
  {
    "front": "ترياق Heparin (UFH)",
    "back": "Protamine Sulfate (1 mg لكل 100 وحدة)."
  },
  {
    "front": "ترياق Warfarin (نزيف مهدد للحياة)",
    "back": "4-Factor PCC + Vitamin K1 IV."
  },
  {
    "front": "ترياق Methotrexate",
    "back": "Leucovorin (Folinic Acid) IV."
  },
  {
    "front": "علاج تسمم الأسبرين (Salicylates)",
    "back": "قلونة البول بـ Sodium Bicarbonate IV (pH 7.5–8.0) + تصحيح K+ + غسيل كلى."
  },
  {
    "front": "قاعدة PHAILS (لا يمتزّها الفحم النشط)",
    "back": "Pesticides/Petroleum, Heavy metals (Iron), Acids/Alkalis, Alcohols, Lithium, Solvents."
  },
  {
    "front": "الفرق بين الودية والمضادة للكولين",
    "back": "الودية = تعرق غزير؛ المضادة للكولين = إبطان وجلد جاف تماماً!"
  },
  {
    "front": "موانع Flumazenil",
    "back": "مستخدمو البنزوديازيبينات المزمنون أو التسمم المختلط بـ TCAs (تشنجات قاتلة!)."
  },
  {
    "front": "موانع الفحم النشط",
    "back": "انخفاض الوعي دون تنبيب (استنشاق قاتل) وابتلاع الكاويات والحديد والليثيوم."
  },
  {
    "front": "معيار كفاية Atropine في المبيدات",
    "back": "جفاف الإفرازات الرئوية (Clear Lungs) وليس توسع الحدقتين!"
  },
  {
    "front": "ممنوعات لدغة الأفعى",
    "back": "ممنوع Tourniquet، ممنوع الجرح، ممنوع المص بالفم، ممنوع الثلج!"
  },
  {
    "front": "تسمم الإيثيلين غليكول (بلورات البول)",
    "back": "بلورات Calcium Oxalate + فشل كلوي حاد + نقص كالسيوم."
  },
  {
    "front": "تسمم الميثانول (العرض المميز)",
    "back": "تغيم رؤية («عاصفة ثلجية») وعمى بسبب حمض الفورميك."
  },
  {
    "front": "سمية Lithium (الخطوة الأولى)",
    "back": "إماهة بـ Normal Saline + غسيل كلى طارئ إذا > 4.0 أو > 2.5 مع أعراض شديدة."
  },
  {
    "front": "لون الدم في Methemoglobinemia",
    "back": "دم بلون الشوكولاتة البنية مع SpO2 عالق عند 85% لا يتحسن بالأكسجين."
  },
  {
    "front": "تسمم Serotonin Syndrome",
    "back": "Clonus (رمع) + حمى + هياج ← إيقاف الدواء + Benzos + Cyproheptadine."
  },
  {
    "front": "أول 3 فحوصات لكل تسمم متعمد",
    "back": "سكر الدم الشعري + ECG + مستوى Paracetamol!"
  }
];

const List<Map<String, dynamic>> kClinicalToxicologyFinalExam = [
  {
    "question": "مريضة 22 سنة ابتلعت 24 قرص باراسيتامول قبل 4 ساعات. ما الترياق النوعي المنقذ للكبد؟",
    "options": [
      "N-Acetylcysteine (NAC) IV فوراً",
      "Naloxone IV",
      "Atropine IV",
      "Flumazenil IV"
    ],
    "correct_index": 0
  },
  {
    "question": "مزارع تعرض لرش مبيد حشري وأصيب بغرق رئوي بالإفرازات وبطء قلب. ما الترياق الأول وهدف الجرعة؟",
    "options": [
      "Atropine IV بجرعات متصاعدة حتى جفاف الرئتين + Pralidoxime",
      "Naloxone IV",
      "Sodium Bicarbonate IV",
      "Deferoxamine IV"
    ],
    "correct_index": 0
  },
  {
    "question": "شاب أُحضر بتثبيط تنفس شديد (RR = 5) وحدقتين دبوسيتين. ما التدخل والترياق الفوري؟",
    "options": [
      "تهوية بـ BVM + Naloxone IV/IN تدريجياً حتى عودة التنفس",
      "Flumazenil IV",
      "Atropine IV",
      "Activated Charcoal فموياً"
    ],
    "correct_index": 0
  },
  {
    "question": "مريضة ابتلعت جرعة كبيرة من Amitriptyline وأظهر ECG توسع QRS = 142 ms. ما الترياق المنقذ الأول؟",
    "options": [
      "Sodium Bicarbonate (NaHCO3) 1–2 mEq/kg IV Push",
      "Physostigmine IV",
      "Amiodarone IV",
      "Atropine IV"
    ],
    "correct_index": 0
  },
  {
    "question": "مريض ابتلع 30 قرص Verapamil وحضر بصدمة قلبية وبطء قلب وارتفاع سكر 325. ما بروتوكول الإنقاذ؟",
    "options": [
      "Calcium IV + Norepinephrine + High-Dose Insulin (HIE)",
      "Naloxone IV",
      "Methylene Blue IV",
      "Vitamin K IV"
    ],
    "correct_index": 0
  },
  {
    "question": "مريض شرب كحولاً مغشوشاً وحضر بـ«عاصفة ثلجية» في الرؤية وحماض شديد. ما الترياق الأول؟",
    "options": [
      "Fomepizole IV + Folic Acid + غسيل كلى طارئ",
      "Activated Charcoal",
      "Atropine IV",
      "Protamine Sulfate"
    ],
    "correct_index": 0
  },
  {
    "question": "أسرة تعرضت لمدفأة فحم في غرفة مغلقة؛ SpO2 = 99% لكن COHb = 31%. ما العلاج الأساسي؟",
    "options": [
      "100% High-Flow O2 فوراً + تقييم Hyperbaric O2",
      "إعطاء هواء الغرفة لأن SpO2 = 99%",
      "Methylene Blue",
      "Naloxone"
    ],
    "correct_index": 0
  },
  {
    "question": "ضحية استنشاق دخان حريق حضر بغيبوبة وصدمة ولاكتات 13.5. ما الترياق الآمن المفضل؟",
    "options": [
      "Hydroxocobalamin (Vitamin B12a — 5g IV)",
      "Deferoxamine",
      "Octreotide",
      "Atropine"
    ],
    "correct_index": 0
  },
  {
    "question": "طفل ابتلع أقراص حديد بتركيز 580 mcg/dL مع قيء دموي. ما الترياق الصحيح؟",
    "options": [
      "Deferoxamine IV + Whole Bowel Irrigation (ومنع الفحم النشط!)",
      "Activated Charcoal فموياً",
      "Flumazenil",
      "Glucagon"
    ],
    "correct_index": 0
  },
  {
    "question": "مريض بعد بخاخ Benzocaine أصيب بزرقة وSpO2 عالق عند 85% ودم بلون الشوكولاتة. ما الترياق؟",
    "options": [
      "Methylene Blue 1–2 mg/kg IV (بعد استبعاد نقص G6PD)",
      "Atropine IV",
      "Naloxone IV",
      "Sodium Bicarbonate"
    ],
    "correct_index": 0
  },
  {
    "question": "طفل ابتلع حبوب سكر (Glibenclamide) وهبط سكره 3 مرات رغم إعطاء Dextrose IV. ما الترياق الذي يوقف إفراز الإنسولين؟",
    "options": [
      "Octreotide SC/IV",
      "Atropine IV",
      "Naloxone IV",
      "Deferoxamine IV"
    ],
    "correct_index": 0
  },
  {
    "question": "مريض ابتلع 40 قرص أسبرين وحضر بطنين أذن وتسرع تنفس 34 وقلوية تنفسية + HAGMA. ما العلاج الأول؟",
    "options": [
      "قلونة البول بـ Sodium Bicarbonate IV + تصحيح K+",
      "تثبيط التنفس بالمورفين",
      "إعطاء Flumazenil",
      "إعطاء Vitamin K"
    ],
    "correct_index": 0
  },
  {
    "question": "مريض حضر بـ Bidirectional VT وK+ = 6.2 بعد جرعة زائدة من Digoxin. ما الترياق المنقذ؟",
    "options": [
      "Digoxin Immune Fab (DigiFab)",
      "Calcium Chloride IV أولاً",
      "Physostigmine",
      "Atropine وحده"
    ],
    "correct_index": 0
  },
  {
    "question": "مريض أصيب بطنين وتشنجات ثم توقف قلب بعد حقن Bupivacaine للتخدير الموضعي. ما الترياق؟",
    "options": [
      "20% Lipid Emulsion (Intralipid IV)",
      "Naloxone IV",
      "Fomepizole IV",
      "Octreotide"
    ],
    "correct_index": 0
  },
  {
    "question": "شاب لدغته أفعى في ساقه وتصاعد التورم للركبة مع INR = 2.9. ما الإجراء الصحيح؟",
    "options": [
      "تثبيت الطرف وإعطاء Antivenom IV (ومنع Tourniquet والجرح)",
      "ربط الطرف بعاصبة مشدودة وجرح المكان",
      "مص السم بالفم",
      "وضع ثلج مباشر"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Paracetamol؟",
    "options": [
      "N-Acetylcysteine (NAC) — خط Rumack-Matthew عند 4 ساعات (150 mcg/mL).",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Opioids؟",
    "options": [
      "Naloxone (0.04–0.4 mg IV تدريجياً لاستعادة التنفس).",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق TCAs (QRS > 100 ms)؟",
    "options": [
      "Sodium Bicarbonate (NaHCO3) 1–2 mEq/kg IV Push.",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Organophosphates؟",
    "options": [
      "Atropine IV حتى جفاف الرئتين + Pralidoxime (2-PAM).",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Methanol & Ethylene Glycol؟",
    "options": [
      "Fomepizole IV (مثبط ADH) + غسيل كلى عند الحماض الشديد.",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Iron (الحديد)؟",
    "options": [
      "Deferoxamine IV (يحول البول للوردي الخمري Vin Rosé) — ممنوع الفحم النشط!",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Cyanide؟",
    "options": [
      "Hydroxocobalamin (Vitamin B12a — 5g IV).",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Carbon Monoxide (CO)؟",
    "options": [
      "100% High-Flow O2 + Hyperbaric O2 (SpO2 العادي كاذب!).",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Digoxin الحاد؟",
    "options": [
      "Digoxin Immune Fab (DigiFab) عند اضطراب النظم أو K+ > 5.5.",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Beta-Blockers؟",
    "options": [
      "Glucagon IV + High-Dose Insulin (HIE).",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق CCBs (Verapamil/Amlodipine)؟",
    "options": [
      "Calcium IV + High-Dose Insulin (HIE) + Norepinephrine (تتميز بارتفاع السكر!).",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Sulfonylureas (هبوط سكر متكرر)؟",
    "options": [
      "Octreotide (50–100 mcg SC/IV) يوقف إفراز الإنسولين الارتدادي.",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Methemoglobinemia؟",
    "options": [
      "Methylene Blue 1–2 mg/kg IV (ممنوع في نقص G6PD ← Vitamin C).",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق LAST (Bupivacaine)؟",
    "options": [
      "20% Lipid Emulsion (Intralipid IV).",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Heparin (UFH)؟",
    "options": [
      "Protamine Sulfate (1 mg لكل 100 وحدة).",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Warfarin (نزيف مهدد للحياة)؟",
    "options": [
      "4-Factor PCC + Vitamin K1 IV.",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ترياق Methotrexate؟",
    "options": [
      "Leucovorin (Folinic Acid) IV.",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: علاج تسمم الأسبرين (Salicylates)؟",
    "options": [
      "قلونة البول بـ Sodium Bicarbonate IV (pH 7.5–8.0) + تصحيح K+ + غسيل كلى.",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: قاعدة PHAILS (لا يمتزّها الفحم النشط)؟",
    "options": [
      "Pesticides/Petroleum, Heavy metals (Iron), Acids/Alkalis, Alcohols, Lithium, Solvents.",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: الفرق بين الودية والمضادة للكولين؟",
    "options": [
      "الودية = تعرق غزير؛ المضادة للكولين = إبطان وجلد جاف تماماً!",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: موانع Flumazenil؟",
    "options": [
      "مستخدمو البنزوديازيبينات المزمنون أو التسمم المختلط بـ TCAs (تشنجات قاتلة!).",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: موانع الفحم النشط؟",
    "options": [
      "انخفاض الوعي دون تنبيب (استنشاق قاتل) وابتلاع الكاويات والحديد والليثيوم.",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: معيار كفاية Atropine في المبيدات؟",
    "options": [
      "جفاف الإفرازات الرئوية (Clear Lungs) وليس توسع الحدقتين!",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: ممنوعات لدغة الأفعى؟",
    "options": [
      "ممنوع Tourniquet، ممنوع الجرح، ممنوع المص بالفم، ممنوع الثلج!",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  },
  {
    "question": "ما الترياق أو القاعدة الصحيحة لـ: تسمم الإيثيلين غليكول (بلورات البول)؟",
    "options": [
      "بلورات Calcium Oxalate + فشل كلوي حاد + نقص كالسيوم.",
      "إعطاء ماء وملح فقط",
      "تحريض القيء بشراب عرق الذهب",
      "لا يوجد علاج"
    ],
    "correct_index": 0
  }
];
