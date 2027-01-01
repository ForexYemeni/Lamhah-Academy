// Course 6 Extra: 20 Additional Authentic ICU Clinical Simulators (Total = 30 ICU Simulators)
const List<Map<String, dynamic>> kIcuExtraSimulatorScenarios = [
  {
    "id": "sim11",
    "title": "سيناريو 11: صدمة قلبية حادة (Cardiogenic Shock) بعد MI",
    "category": "Cardiogenic Shock",
    "diagnosis": "صدمة قلبية حادة (Cardiogenic Shock — STEMI أمامي)",
    "workup": "12-Lead ECG، Troponin I، Echocardiography عاجل، ABG + Lactate، CXR (وذمة رئوية)",
    "medications": "Dobutamine 2–20 mcg/kg/min IV + Norepinephrine لرفع MAP ≥ 65 + Furosemide IV عند استقرار الضغط + تحضير لقسطرة PCI عاجلة",
    "summary": "مريض 66 سنة بعد احتشاء أمامي، BP 78/50 (MAP 59)، HR 122، SpO2 87%، CVP 18، أطراف باردة ومبقّعة مع كراكلز ثنائية بالرئتين.",
    "ecg_type": "sinus_tachy",
    "vent_wave": "high_pip",
    "monitor": {
      "hr": 122,
      "bp": "78/50",
      "map": 59,
      "spo2": 87,
      "rr": 28,
      "temp": 36.4,
      "etco2": 30,
      "cvp": 18
    },
    "ventilator": {
      "mode": "AC-VC",
      "fio2": 70,
      "peep": 10,
      "vt": 440,
      "rr_set": 18,
      "pip": 36,
      "pplat": 30,
      "mv": 10.2,
      "alarm": "HIGH PIP / PULMONARY EDEMA"
    },
    "abg": {
      "ph": "7.27",
      "paco2": "34",
      "hco3": "15",
      "pao2": "60",
      "interp": "حماض لاكتيكي ونقص أكسجة بسبب فشل الضخ القلبي"
    },
    "question": "ما التدخل الدوائي والتنسيقي الأنسب لحالة الصدمة القلبية مع احتقان رئوي (CVP 18)؟",
    "options": [
      "تجنب إغراق المريض بالسوائل، إبلاغ الطبيب لبدء Norepinephrine + Dobutamine عبر خط مركزي مخصص، ومراقبة MAP وإدرار البول وتحضير PCI",
      "إعطاء 3 لتر محلول ملحي سريعاً",
      "إعطاء حاصرات بيتا وريدية فوراً",
      "خفض PEEP إلى صفر"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 98,
      "bp": "108/66",
      "map": 80,
      "spo2": 95,
      "rr": 18,
      "temp": 36.6,
      "etco2": 36,
      "cvp": 12
    },
    "after_ventilator": {
      "mode": "AC-VC",
      "fio2": 50,
      "peep": 10,
      "vt": 440,
      "rr_set": 18,
      "pip": 26,
      "pplat": 22,
      "mv": 7.9,
      "alarm": "NORMAL"
    },
    "rationale": "في الصدمة القلبية مع CVP مرتفع ووذمة رئوية، السوائل الزائدة قاتلة؛ الحل هو دعم الانقباض (Dobutamine) والضغط (Norepinephrine) وإعادة التروية التاجية."
  },
  {
    "id": "sim12",
    "title": "سيناريو 12: حماض كيتوني سكري شديد (Severe DKA) في ICU",
    "category": "Endocrine ICU",
    "diagnosis": "حماض كيتوني سكري شديد (Severe DKA — pH 7.12)",
    "workup": "ABG، سكر الدم كل ساعة، K+/Na+/Cl-/Anion Gap كل 2–4 ساعات، كيتونات الدم/البول، CBC للبحث عن عدوى",
    "medications": "Normal Saline 0.9% IV (15–20 mL/kg الساعة الأولى) + Regular Insulin IV Infusion (0.1 U/kg/hr) بعد التأكد من K+ ≥ 3.3 + تعويض البوتاسيوم KCl",
    "summary": "شاب 24 سنة في ICU بوعي مشوش، تنفس Kussmaul سريع 32/دقيقة، سكر 540 mg/dL، pH 7.12، HCO3 7، والبوتاسيوم 3.1 mEq/L!",
    "ecg_type": "sinus_tachy",
    "vent_wave": "normal",
    "monitor": {
      "hr": 128,
      "bp": "94/58",
      "map": 70,
      "spo2": 98,
      "rr": 32,
      "temp": 37.3,
      "etco2": 20,
      "cvp": 2
    },
    "ventilator": {
      "mode": "Spontaneous (O2 Nasal)",
      "fio2": 30,
      "peep": 0,
      "vt": 600,
      "rr_set": 0,
      "pip": 0,
      "pplat": 0,
      "mv": 19.2,
      "alarm": "KUSSMAUL HYPERVENTILATION"
    },
    "abg": {
      "ph": "7.12",
      "paco2": "19",
      "hco3": "7",
      "pao2": "104",
      "interp": "حماض استقلابي شديد عالي الفجوة الأنيونية (DKA)"
    },
    "question": "لاحظ أن البوتاسيوم K+ = 3.1 mEq/L — ما الإجراء الحرج قبل بدء تسريب الإنسولين؟",
    "options": [
      "إبلاغ الطبيب لتأجيل الإنسولين مؤقتاً والبدء بتعويض البوتاسيوم (KCl IV) مع السوائل حتى يرتفع K+ ≥ 3.3 mEq/L لمنع توقف القلب",
      "بدء جرعة إنسولين عالية فوراً دون بوتاسيوم",
      "إعطاء بيكربونات الصوديوم فقط",
      "إيقاف السوائل الوريدية"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 96,
      "bp": "116/72",
      "map": 87,
      "spo2": 99,
      "rr": 20,
      "temp": 37.1,
      "etco2": 32,
      "cvp": 6
    },
    "after_ventilator": {
      "mode": "Spontaneous (O2 Nasal)",
      "fio2": 28,
      "peep": 0,
      "vt": 480,
      "rr_set": 0,
      "pip": 0,
      "pplat": 0,
      "mv": 9.6,
      "alarm": "NORMAL"
    },
    "rationale": "الإنسولين يدخل البوتاسيوم داخل الخلايا؛ بدؤه وK+ < 3.3 يسبب هبوط بوتاسيوم قاتل واضطراب نظم بطيني!"
  },
  {
    "id": "sim13",
    "title": "سيناريو 13: انصمام رئوي كتلي (Massive Pulmonary Embolism)",
    "category": "Obstructive Shock",
    "diagnosis": "انصمام رئوي كتلي مع صدمة انسدادية (Massive PE)",
    "workup": "CT Pulmonary Angiography (CTPA) أو Bedside Echo (تمدد البطين الأيمن RV Strain)، D-Dimer، Troponin، ABG، Doppler ساقين",
    "medications": "Systemic Thrombolysis (Alteplase tPA 100 mg IV خلال ساعتين حسب الأمر) + Unfractionated Heparin IV + Norepinephrine لدعم MAP ≥ 65",
    "summary": "مريضة 54 سنة بعد جراحة ركبة، هبطت SpO2 فجأة إلى 80%، BP 74/46 (MAP 55)، HR 138، CVP 19، وEtCO2 هبط إلى 22 mmHg!",
    "ecg_type": "sinus_tachy",
    "vent_wave": "normal",
    "monitor": {
      "hr": 138,
      "bp": "74/46",
      "map": 55,
      "spo2": 80,
      "rr": 32,
      "temp": 37.2,
      "etco2": 22,
      "cvp": 19
    },
    "ventilator": {
      "mode": "AC-VC",
      "fio2": 100,
      "peep": 5,
      "vt": 440,
      "rr_set": 18,
      "pip": 26,
      "pplat": 20,
      "mv": 10.6,
      "alarm": "CRITICAL HYPOXEMIA / LOW ETCO2"
    },
    "abg": {
      "ph": "7.30",
      "paco2": "30",
      "hco3": "16",
      "pao2": "49",
      "interp": "نقص أكسجة شديد مع فجوة كبيرة بين PaCO2 وEtCO2 (Dead Space)"
    },
    "question": "ما التفسير السريري والإجراء العاجل بالتنسيق مع الطبيب؟",
    "options": [
      "انصمام رئوي كتلي (صدمة انسدادية)؛ أكسجين 100%، تحضير Echo عاجل وNorepinephrine وحالّ الخثرات (Alteplase tPA) حسب الأمر",
      "إعطاء 4 لتر سوائل سريعة",
      "خفض FiO2 إلى 30%",
      "الانتظار للصباح"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 102,
      "bp": "112/68",
      "map": 83,
      "spo2": 95,
      "rr": 18,
      "temp": 37.1,
      "etco2": 34,
      "cvp": 10
    },
    "after_ventilator": {
      "mode": "AC-VC",
      "fio2": 50,
      "peep": 5,
      "vt": 440,
      "rr_set": 18,
      "pip": 22,
      "pplat": 18,
      "mv": 7.9,
      "alarm": "NORMAL"
    },
    "rationale": "هبوط SpO2 وBP وEtCO2 المفاجئ مع ارتفاع CVP يوجّه بقوة لـ Massive PE؛ حل الخثرة السريع ودعم MAP ينقذان الحياة."
  },
  {
    "id": "sim14",
    "title": "سيناريو 14: ارتفاع الضغط داخل القحف (Increased ICP — Cushing Triad)",
    "category": "Neuro-ICU",
    "diagnosis": "ارتفاع حاد في الضغط داخل القحف مع انفتاق وشيك (Raised ICP)",
    "workup": "CT Brain عاجل، مراقبة ICP (الهدف < 20–22 mmHg) وCPP (60–70 mmHg)، فحص الحدقتين كل 15 دقيقة، Na+ المصل، ABG",
    "medications": "Hypertonic Saline 3% أو Mannitol 0.5–1 g/kg IV + Propofol/Fentanyl للتهدئة + رفع رأس السرير 30° مع إبقاء الرقبة مستقيمة",
    "summary": "مريض 39 سنة بعد نزيف دماغي، ظهر ثالوث كوشينغ: BP 188/102، HR 46 (تباطؤ!)، تنفس غير منتظم، وتوسع حدقة يمنى 6 ملم لا تستجيب للضوء!",
    "ecg_type": "brady",
    "vent_wave": "normal",
    "monitor": {
      "hr": 46,
      "bp": "188/102",
      "map": 131,
      "spo2": 94,
      "rr": 10,
      "temp": 38.4,
      "etco2": 46,
      "cvp": 8
    },
    "ventilator": {
      "mode": "AC-VC",
      "fio2": 45,
      "peep": 5,
      "vt": 460,
      "rr_set": 14,
      "pip": 22,
      "pplat": 18,
      "mv": 6.4,
      "alarm": "CUSHING TRIAD ALERT"
    },
    "abg": {
      "ph": "7.34",
      "paco2": "47",
      "hco3": "24",
      "pao2": "88",
      "interp": "ارتفاع خفيف بـ PaCO2 يوسّع الأوعية الدماغية ويفاقم ICP"
    },
    "question": "ما التدخل التمريضي والعلاجي العاجل لمنع انفتاق الدماغ؟",
    "options": [
      "رفع رأس السرير 30° ورقبة مستقيمة، إبلاغ الطبيب فوراً لإعطاء Mannitol أو Hypertonic Saline 3% وضبط PaCO2 عند 35–38 mmHg وعلاج الحمى",
      "خفض رأس السرير لوضع مسطح 0°",
      "إعطاء محلول سكري D5W بكميات كبيرة",
      "تجاهل توسع الحدقة"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 72,
      "bp": "146/84",
      "map": 105,
      "spo2": 98,
      "rr": 16,
      "temp": 37.2,
      "etco2": 36,
      "cvp": 7
    },
    "after_ventilator": {
      "mode": "AC-VC",
      "fio2": 40,
      "peep": 5,
      "vt": 460,
      "rr_set": 16,
      "pip": 21,
      "pplat": 17,
      "mv": 7.4,
      "alarm": "NORMAL"
    },
    "rationale": "ثالوث كوشينغ + توسع حدقة أحادي = انفتاق دماغي وشيك؛ العلاج الأسموزي ورفع الرأس 30° وتجنب ارتفاع CO2 والحمى تنقذ الدماغ."
  },
  {
    "id": "sim15",
    "title": "سيناريو 15: فرط بوتاسيوم الدم المهدد للحياة (Severe Hyperkalemia K+ 7.4)",
    "category": "Electrolyte ICU",
    "diagnosis": "فرط بوتاسيوم دم حاد (K+ 7.4 mEq/L) مع تغيرات ECG خطيرة",
    "workup": "12-Lead ECG فوري (Peaked T waves + Widened QRS)، K+/Cr/BUN، ABG، تقييم إدرار البول",
    "medications": "1) Calcium Gluconate 1–2g IV (حماية القلب فوراً!) | 2) Regular Insulin 10U IV + D50W 50 mL | 3) Albuterol Nebulizer | 4) Furosemide/غسيل كلوي عاجل",
    "summary": "مريض فشل كلوي حاد في ICU، البوتاسيوم 7.4 mEq/L، وظهر على شاشة ECG موجات T حادة ومرتفعة وتوسع في مركب QRS!",
    "ecg_type": "vtach",
    "vent_wave": "normal",
    "monitor": {
      "hr": 112,
      "bp": "104/62",
      "map": 76,
      "spo2": 96,
      "rr": 22,
      "temp": 36.8,
      "etco2": 34,
      "cvp": 11
    },
    "ventilator": {
      "mode": "Spontaneous (O2)",
      "fio2": 35,
      "peep": 0,
      "vt": 450,
      "rr_set": 0,
      "pip": 0,
      "pplat": 0,
      "mv": 9.9,
      "alarm": "WIDE QRS / HYPERKALEMIA"
    },
    "abg": {
      "ph": "7.26",
      "paco2": "34",
      "hco3": "15",
      "pao2": "92",
      "interp": "حماض استقلابي يفاقم خروج البوتاسيوم للدم"
    },
    "question": "ما هو الدواء الأول الأسرع لحماية غشاء عضلة القلب من التوقف المفاجئ؟",
    "options": [
      "Calcium Gluconate 10% (1–2g IV خلال 2–5 دقائق) مع مراقبة ECG ثم Insulin + Dextrose",
      "إعطاء بوتاسيوم إضافي",
      "الانتظار 4 ساعات لنتيجة جديدة",
      "إعطاء حاصرات بيتا"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 82,
      "bp": "122/74",
      "map": 90,
      "spo2": 98,
      "rr": 16,
      "temp": 36.8,
      "etco2": 37,
      "cvp": 9
    },
    "after_ventilator": {
      "mode": "Spontaneous (O2)",
      "fio2": 30,
      "peep": 0,
      "vt": 460,
      "rr_set": 0,
      "pip": 0,
      "pplat": 0,
      "mv": 7.4,
      "alarm": "NORMAL"
    },
    "rationale": "Calcium Gluconate يثبّت غشاء عضلة القلب خلال 1–3 دقائق ويمنع التحول لرجفان بطيني (VF)، يليه الإنسولين+الديكستروز لخفض K+."
  },
  {
    "id": "sim16",
    "title": "سيناريو 16: صدمة تأقية شديدة (Anaphylactic Shock) في ICU",
    "category": "Anaphylaxis",
    "diagnosis": "صدمة تأقية حادة بعد مضاد حيوي وريدي (Anaphylaxis)",
    "workup": "تقييم سريري فوري (ABCDE)، سماع الصدر (Wheezing/Stridor)، SpO2، BP، Serum Tryptase لاحقاً",
    "medications": "Epinephrine 0.3–0.5 mg IM (أو تسريب IV في الصدمة المعندة) + سوائل Crystalloid سريعة + Diphenhydramine IV + Methylprednisolone IV + Albuterol",
    "summary": "بعد دقائق من بدء مضاد حيوي، هبط ضغط المريض إلى 68/40 (MAP 49)، HR 142، SpO2 84%، وظهر صفير شديد وشرى جلدي وتورم شفتين!",
    "ecg_type": "sinus_tachy",
    "vent_wave": "high_pip",
    "monitor": {
      "hr": 142,
      "bp": "68/40",
      "map": 49,
      "spo2": 84,
      "rr": 30,
      "temp": 36.9,
      "etco2": 46,
      "cvp": 2
    },
    "ventilator": {
      "mode": "AC-VC",
      "fio2": 100,
      "peep": 5,
      "vt": 420,
      "rr_set": 16,
      "pip": 42,
      "pplat": 22,
      "mv": 9.4,
      "alarm": "BRONCHOSPASM / HIGH PIP"
    },
    "abg": {
      "ph": "7.30",
      "paco2": "49",
      "hco3": "23",
      "pao2": "56",
      "interp": "تشنج قصبي حاد وهبوط تروية"
    },
    "question": "ما الإجراء الأول والوحيد المنقذ للحياة فوراً؟",
    "options": [
      "إيقاف المضاد الحيوي فوراً وإعطاء Epinephrine IM/IV حسب البروتوكول + سوائل وريدية سريعة وأكسجين 100%",
      "إعطاء مضاد هيستامين فموي والانتظار 30 دقيقة",
      "استكمال المضاد الحيوي ببطء",
      "إعطاء مدّر بول"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 96,
      "bp": "116/72",
      "map": 87,
      "spo2": 97,
      "rr": 16,
      "temp": 36.9,
      "etco2": 38,
      "cvp": 7
    },
    "after_ventilator": {
      "mode": "AC-VC",
      "fio2": 45,
      "peep": 5,
      "vt": 450,
      "rr_set": 16,
      "pip": 23,
      "pplat": 18,
      "mv": 7.2,
      "alarm": "NORMAL"
    },
    "rationale": "Epinephrine هو الدواء الأول والمنقذ الوحيد في الصدمة التأقية (يرفع الضغط ويوسع القصبات ويوقف تحرر الهيستامين)."
  },
  {
    "id": "sim17",
    "title": "سيناريو 17: نزيف هضمي علوي صاعق (Massive Upper GI Bleed)",
    "category": "Hemorrhagic Shock",
    "diagnosis": "صدمة نزفية بسبب نزيف دوالي مريء/قرحة (Massive UGIB)",
    "workup": "CBC (Hb/Plt)، Type & Crossmatch، PT/INR/Fibrinogen، Lactate، تحضير لمنظار علوي عاجل (EGD)",
    "medications": "Massive Transfusion Protocol (PRBC:FFP:Plt 1:1:1) + Pantoprazole 80 mg IV Bolus ثم 8 mg/hr + Octreotide IV (إذا اشتُبه بدوالي) + Ceftriaxone IV",
    "summary": "مريض 59 سنة تقيأ دماً غزيراً، BP 72/42 (MAP 52)، HR 138، Hb هبط إلى 6.2 g/dL، ووعيه يتدهور.",
    "ecg_type": "sinus_tachy",
    "vent_wave": "normal",
    "monitor": {
      "hr": 138,
      "bp": "72/42",
      "map": 52,
      "spo2": 92,
      "rr": 26,
      "temp": 36.2,
      "etco2": 29,
      "cvp": 1
    },
    "ventilator": {
      "mode": "AC-VC (Airway Protected)",
      "fio2": 60,
      "peep": 5,
      "vt": 450,
      "rr_set": 16,
      "pip": 20,
      "pplat": 16,
      "mv": 7.2,
      "alarm": "HEMORRHAGIC SHOCK"
    },
    "abg": {
      "ph": "7.26",
      "paco2": "30",
      "hco3": "14",
      "pao2": "82",
      "interp": "حماض لاكتيكي بسبب نقص الحجم وفقر الدم الحاد"
    },
    "question": "ما حزمة التدخل الأولية الصحيحة؟",
    "options": [
      "خطان وريديان واسعان (16G–18G)، تفعيل نقل الدم (MTP)، إعطاء Pantoprazole IV (+ Octreotide إن وُجد تشمع كبد)، وتحضير المنظار العاجل",
      "إعطاء أسبرين وهيبارين",
      "إعطاء ماء للشرب",
      "الانتظار حتى الغد"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 94,
      "bp": "114/70",
      "map": 85,
      "spo2": 98,
      "rr": 16,
      "temp": 36.7,
      "etco2": 36,
      "cvp": 7
    },
    "after_ventilator": {
      "mode": "AC-VC",
      "fio2": 40,
      "peep": 5,
      "vt": 460,
      "rr_set": 16,
      "pip": 20,
      "pplat": 16,
      "mv": 7.4,
      "alarm": "NORMAL"
    },
    "rationale": "الصدمة النزفية تعالَج بتعويض الدم ومكوناته وحماية مجرى الهواء وPPI/Octreotide والمنظار العاجل."
  },
  {
    "id": "sim18",
    "title": "سيناريو 18: تسمم أفيوني حاد وتوقف تنفس (Opioid Overdose)",
    "category": "Toxicology ICU",
    "diagnosis": "تثبيط تنفسي حاد بسبب جرعة زائدة من الأفيونات",
    "workup": "ABG (حماض تنفسي حاد)، سكر الدم الفوري، فحص الحدقتين (Pinpoint Pupils)، Toxicology Screen",
    "medications": "Naloxone (Narcan) 0.4–2 mg IV/IN تدريجياً حتى عودة التنفس الفعّال + تهوية بـ Ambu Bag وأكسجين 100%",
    "summary": "مريض بعد جراحة تلقى جرعة إضافية من Morphine، هبط تنفسه إلى 5/دقيقة، SpO2 78%، حدقتان نقطيتان (Pinpoint)، وPaCO2 74!",
    "ecg_type": "brady",
    "vent_wave": "normal",
    "monitor": {
      "hr": 58,
      "bp": "102/64",
      "map": 77,
      "spo2": 78,
      "rr": 5,
      "temp": 36.6,
      "etco2": 68,
      "cvp": 7
    },
    "ventilator": {
      "mode": "Bag-Valve-Mask (Ambu)",
      "fio2": 100,
      "peep": 5,
      "vt": 500,
      "rr_set": 12,
      "pip": 18,
      "pplat": 14,
      "mv": 6.0,
      "alarm": "APNEA / HYPOVENTILATION"
    },
    "abg": {
      "ph": "7.18",
      "paco2": "74",
      "hco3": "25",
      "pao2": "52",
      "interp": "حماض تنفسي حاد جداً مع نقص أكسجة"
    },
    "question": "ما الترياق النوعي والإجراء الفوري؟",
    "options": [
      "دعم التهوية بـ Ambu Bag + أكسجين 100% وإعطاء Naloxone IV بجرعات متدرجة مع مراقبة عودة التثبيط (عمر نصف Naloxone قصير)",
      "إعطاء Flumazenil",
      "إعطاء جرعة Morphine أخرى",
      "الانتظار حتى يستيقظ"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 82,
      "bp": "120/76",
      "map": 91,
      "spo2": 97,
      "rr": 16,
      "temp": 36.6,
      "etco2": 40,
      "cvp": 7
    },
    "after_ventilator": {
      "mode": "Spontaneous (O2)",
      "fio2": 30,
      "peep": 0,
      "vt": 470,
      "rr_set": 0,
      "pip": 0,
      "pplat": 0,
      "mv": 7.5,
      "alarm": "NORMAL"
    },
    "rationale": "Naloxone يعكس التثبيط التنفسي الأفيوني خلال دقائق؛ يجب مراقبة المريض لساعات لاحتمال عودة التثبيط (Renarcotization)."
  },
  {
    "id": "sim19",
    "title": "سيناريو 19: رجفان أذيني سريع غير مستقر (Unstable RVR A-Fib)",
    "category": "Arrhythmia ICU",
    "diagnosis": "رجفان أذيني باستجابة بطينية سريعة (A-Fib RVR 168 bpm) غير مستقر",
    "workup": "12-Lead ECG، شوارد الدم (K+, Mg2+)، TSH، Troponin، Echo",
    "medications": "Synchronized Cardioversion فوري (120–200J Biphasic) مع تهدئة خفيفة + تصحيح Mg2+/K+ + Amiodarone/Anticoagulation حسب الأمر",
    "summary": "مريض 71 سنة في ICU، نبضه غير منتظم 168/دقيقة، BP هبط إلى 76/48 (MAP 57)، وألم صدري مع تشوش وعي.",
    "ecg_type": "sinus_tachy",
    "vent_wave": "normal",
    "monitor": {
      "hr": 168,
      "bp": "76/48",
      "map": 57,
      "spo2": 90,
      "rr": 26,
      "temp": 36.9,
      "etco2": 30,
      "cvp": 13
    },
    "ventilator": {
      "mode": "Spontaneous (O2)",
      "fio2": 50,
      "peep": 0,
      "vt": 420,
      "rr_set": 0,
      "pip": 0,
      "pplat": 0,
      "mv": 10.9,
      "alarm": "UNSTABLE A-FIB RVR"
    },
    "abg": {
      "ph": "7.33",
      "paco2": "34",
      "hco3": "18",
      "pao2": "72",
      "interp": "نقص تروية بسبب تسرع غير منتظم شديد"
    },
    "question": "المريض غير مستقر دورانياً — ما التدخل الأول وفق ACLS؟",
    "options": [
      "استدعاء الطبيب فوراً والتحضير للصدمة الكهربائية المتزامنة (Synchronized Cardioversion) مع أكسجين وتجهيز خط وريدي",
      "إعطاء Digoxin فموي والانتظار 6 ساعات",
      "إيقاف مراقبة ECG",
      "إعطاء Atropine"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 84,
      "bp": "124/76",
      "map": 92,
      "spo2": 97,
      "rr": 16,
      "temp": 36.9,
      "etco2": 37,
      "cvp": 8
    },
    "after_ventilator": {
      "mode": "Spontaneous (O2)",
      "fio2": 35,
      "peep": 0,
      "vt": 460,
      "rr_set": 0,
      "pip": 0,
      "pplat": 0,
      "mv": 7.4,
      "alarm": "NORMAL"
    },
    "rationale": "أي تسرع نظم غير مستقر (هبوط BP، ألم صدري، تغير وعي) يُعالج فوراً بالصدمة المتزامنة (Synchronized Cardioversion)."
  },
  {
    "id": "sim20",
    "title": "سيناريو 20: هذيان العناية المركزة الحاد (Hyperactive ICU Delirium)",
    "category": "PADIS / ABCDEF",
    "diagnosis": "هذيان حاد مفرط النشاط في ICU (CAM-ICU Positive, RASS +3)",
    "workup": "أداة CAM-ICU، فحص مسببات الهذيان (نقص أكسجة، هبوط سكر، عدوى، احتباس بول، ألم، انسحاب أدوية)، شوارد الدم",
    "medications": "تجنب Benzodiazepines! Dexmedetomidine Infusion (0.2–0.7 mcg/kg/hr) أو Haloperidol بجرعة منخفضة عند الهياج الشديد + معالجة السبب الكامن",
    "summary": "مريض 67 سنة في اليوم الخامس بـ ICU، هائج بشدة (RASS +3)، يحاول سحب القسطرة المركزية وETT، SpO2 92%، سكر 110.",
    "ecg_type": "sinus_tachy",
    "vent_wave": "high_pip",
    "monitor": {
      "hr": 124,
      "bp": "162/96",
      "map": 118,
      "spo2": 92,
      "rr": 28,
      "temp": 37.4,
      "etco2": 36,
      "cvp": 9
    },
    "ventilator": {
      "mode": "PSV",
      "fio2": 40,
      "peep": 5,
      "vt": 480,
      "rr_set": 0,
      "pip": 34,
      "pplat": 20,
      "mv": 13.4,
      "alarm": "AGITATION / ASYNCHRONY"
    },
    "abg": {
      "ph": "7.46",
      "paco2": "33",
      "hco3": "24",
      "pao2": "78",
      "interp": "قلاء تنفسي بسبب الهياج وسرعة التنفس"
    },
    "question": "ما النهج الصحيح وفق إرشادات SCCM PADIS؟",
    "options": [
      "استبعاد الأسباب العضوية (أكسجة، ألم، بول)، التهدئة غير الدوائية، وإبلاغ الطبيب للنظر في Dexmedetomidine بدلاً من Benzodiazepines",
      "إعطاء جرعة عالية من Midazolam دائماً",
      "ترك المريض يسحب القسطرة",
      "إطفاء الإضاءة النهارية تماماً"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 84,
      "bp": "126/78",
      "map": 94,
      "spo2": 97,
      "rr": 16,
      "temp": 37.2,
      "etco2": 38,
      "cvp": 8
    },
    "after_ventilator": {
      "mode": "PSV",
      "fio2": 35,
      "peep": 5,
      "vt": 460,
      "rr_set": 0,
      "pip": 18,
      "pplat": 15,
      "mv": 7.4,
      "alarm": "NORMAL"
    },
    "rationale": "Benzodiazepines تزيد الهذيان وتطيل مدة التنفس الصناعي؛ Dexmedetomidine يحقق تهدئة هادئة قابلة للاستجابة (RASS 0 إلى -1)."
  },
  {
    "id": "sim21",
    "title": "سيناريو 21: اندحاس قلبي حاد (Cardiac Tamponade — Beck's Triad)",
    "category": "Obstructive Shock",
    "diagnosis": "اندحاس قلبي حاد (Cardiac Tamponade)",
    "workup": "Bedside Echocardiography عاجل (انخماص الأذين/البطين الأيمن)، ECG (Low Voltage / Electrical Alternans)، CVP",
    "medications": "سوائل وريدية Bolus مؤقتة للحفاظ على الحمل القبلي + تحضير فوري لبزل التامور (Pericardiocentesis) تحت الإيكو",
    "summary": "مريض بعد جراحة قلبية، BP 74/52 (ضغط نبضي ضيق)، HR 136، CVP ارتفع إلى 22 mmHg، أوردة رقبة محتقنة وأصوات قلب مكتومة!",
    "ecg_type": "sinus_tachy",
    "vent_wave": "normal",
    "monitor": {
      "hr": 136,
      "bp": "74/52",
      "map": 59,
      "spo2": 91,
      "rr": 26,
      "temp": 36.7,
      "etco2": 27,
      "cvp": 22
    },
    "ventilator": {
      "mode": "AC-VC",
      "fio2": 60,
      "peep": 5,
      "vt": 440,
      "rr_set": 16,
      "pip": 22,
      "pplat": 18,
      "mv": 7.0,
      "alarm": "BECK TRIAD / HIGH CVP"
    },
    "abg": {
      "ph": "7.28",
      "paco2": "32",
      "hco3": "15",
      "pao2": "76",
      "interp": "حماض لاكتيكي بسبب صدمة انسدادية"
    },
    "question": "ثالوث بيك (هبوط BP + ارتفاع CVP 22 + أصوات قلب مكتومة) — ما الإجراء الحاسم؟",
    "options": [
      "استدعاء الطبيب فوراً لإجراء إيكو سريري وبزل تامور عاجل (Pericardiocentesis) مع دعم مؤقت بالسوائل وتجنب رفع PEEP",
      "إعطاء مدّر بول Furosemide فوراً",
      "رفع PEEP إلى 16 cmH2O",
      "الانتظار ساعتين"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 92,
      "bp": "118/74",
      "map": 89,
      "spo2": 98,
      "rr": 16,
      "temp": 36.8,
      "etco2": 37,
      "cvp": 9
    },
    "after_ventilator": {
      "mode": "AC-VC",
      "fio2": 40,
      "peep": 5,
      "vt": 450,
      "rr_set": 16,
      "pip": 20,
      "pplat": 16,
      "mv": 7.2,
      "alarm": "NORMAL"
    },
    "rationale": "الاندحاس القلبي يُعالج فورياً بتفريغ التامور (Pericardiocentesis)؛ المدرات وPEEP العالي يخفضان العود الوريدي ويسببان توقف القلب!"
  },
  {
    "id": "sim22",
    "title": "سيناريو 22: وذمة رئوية حادة وارتفاع ضغط (Hypertensive Pulmonary Edema)",
    "category": "Respiratory ICU",
    "diagnosis": "وذمة رئوية قلبية حادة (SCAPE — Flash Pulmonary Edema)",
    "workup": "CXR، ECG، Troponin، BNP، Echo، ABG، وظائف الكلى",
    "medications": "BiPAP/CPAP غير غازي فوراً + Nitroglycerin IV Infusion (موسع وعائي سريع) + Furosemide 40–80 mg IV",
    "summary": "مريضة 65 سنة في ICU، BP 214/124 (MAP 154)، SpO2 82%، RR 34، قشع رغوي وردي وكراكلز تغطي الصدرين، واعية لكنها مختنقة!",
    "ecg_type": "sinus_tachy",
    "vent_wave": "normal",
    "monitor": {
      "hr": 130,
      "bp": "214/124",
      "map": 154,
      "spo2": 82,
      "rr": 34,
      "temp": 36.8,
      "etco2": 32,
      "cvp": 17
    },
    "ventilator": {
      "mode": "BiPAP (NIV)",
      "fio2": 80,
      "peep": 8,
      "vt": 380,
      "rr_set": 14,
      "pip": 18,
      "pplat": 15,
      "mv": 12.9,
      "alarm": "FLASH PULMONARY EDEMA"
    },
    "abg": {
      "ph": "7.31",
      "paco2": "46",
      "hco3": "22",
      "pao2": "54",
      "interp": "نقص أكسجة شديد مع بداية إجهاد تنفسي"
    },
    "question": "ما حزمة التدخل الأسرع لتجنب التنبيب وإنقاذ المريضة؟",
    "options": [
      "إجلاسها بوضعية مستقيمة، بدء BiPAP/CPAP فوراً، وإبلاغ الطبيب لبدء Nitroglycerin IV + Furosemide IV مع مراقبة BP وSpO2",
      "إعطاؤها 2 لتر محلول ملحي",
      "تسطيح السرير 0°",
      "إعطاء Norepinephrine"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 94,
      "bp": "146/86",
      "map": 106,
      "spo2": 96,
      "rr": 20,
      "temp": 36.8,
      "etco2": 38,
      "cvp": 10
    },
    "after_ventilator": {
      "mode": "BiPAP (NIV)",
      "fio2": 45,
      "peep": 6,
      "vt": 440,
      "rr_set": 12,
      "pip": 14,
      "pplat": 12,
      "mv": 8.8,
      "alarm": "NORMAL"
    },
    "rationale": "BiPAP يدفع السوائل خارج الحويصلات، وNitroglycerin IV يخفض الحمل القبلي والبعدي خلال دقائق."
  },
  {
    "id": "sim23",
    "title": "سيناريو 23: التهاب رئوي مرتبط بالتهوية (VAP) وإنتان جديد",
    "category": "Infection Control ICU",
    "diagnosis": "التهاب رئوي مرتبط بالتهوية الميكانيكية (VAP)",
    "workup": "CXR (ارتشاح جديد)، مزرعة إفرازات رغامي (Endotracheal Aspirate/BAL)، مزارع دم × 2، CBC، Procalcitonin، ABG",
    "medications": "مضادات حيوية تجريبية واسعة الطيف خلال ساعة (مثل Piperacillin-Tazobactam أو Meropenem + Vancomycin حسب سياسة ICU) + تطبيق حزمة VAP",
    "summary": "مريض منبّب منذ 6 أيام، ارتفعت حرارته إلى 39.3°C، إفرازات صفراء كثيفة، WBC 19,500، وهبطت SpO2 إلى 89% مع ارتفاع FiO2 المطلوب.",
    "ecg_type": "sinus_tachy",
    "vent_wave": "high_pip",
    "monitor": {
      "hr": 120,
      "bp": "102/60",
      "map": 74,
      "spo2": 89,
      "rr": 24,
      "temp": 39.3,
      "etco2": 42,
      "cvp": 8
    },
    "ventilator": {
      "mode": "AC-VC",
      "fio2": 65,
      "peep": 10,
      "vt": 440,
      "rr_set": 18,
      "pip": 34,
      "pplat": 26,
      "mv": 10.5,
      "alarm": "INCREASED O2 REQUIREMENT"
    },
    "abg": {
      "ph": "7.36",
      "paco2": "43",
      "hco3": "24",
      "pao2": "64",
      "interp": "تدهور الأكسجة (نسبة P/F = 98)"
    },
    "question": "ما الخطوة التشخيصية والعلاجية الصحيحة بالتنسيق مع الطبيب؟",
    "options": [
      "سحب مزارع الدم والإفرازات الرغامية فوراً قبل أول جرعة مضاد حيوي واسع الطيف، وشفط مغلق، والتأكد من رفع رأس السرير 30°–45° والعناية بالفم",
      "الانتظار 3 أيام حتى تظهر المزرعة قبل إعطاء مضاد حيوي",
      "خفض رأس السرير إلى 0°",
      "إيقاف التهوية الميكانيكية"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 94,
      "bp": "118/72",
      "map": 87,
      "spo2": 95,
      "rr": 18,
      "temp": 37.8,
      "etco2": 39,
      "cvp": 8
    },
    "after_ventilator": {
      "mode": "AC-VC",
      "fio2": 45,
      "peep": 8,
      "vt": 450,
      "rr_set": 16,
      "pip": 25,
      "pplat": 20,
      "mv": 7.6,
      "alarm": "NORMAL"
    },
    "rationale": "أخذ المزارع ثم بدء المضادات التجريبية خلال ساعة يخفض وفيات VAP بشكل كبير."
  },
  {
    "id": "sim24",
    "title": "سيناريو 24: انزلاق أنبوب ETT إلى القصبة اليمنى (Right Mainstem Intubation)",
    "category": "Airway ICU",
    "diagnosis": "انزلاق أنبوب التنفس للقصبة الرئيسية اليمنى (Right Mainstem)",
    "workup": "فحص عمق الأنبوب عند الأسنان (27 سم!)، سماع الصدرين (غياب أصوات اليسار)، CXR عاجل",
    "medications": "أكسجين 100% + تهدئة كافية أثناء سحب الأنبوب 3–4 سم بواسطة الطبيب/المختص وإعادة تثبيته عند 22 سم",
    "summary": "مباشرة بعد التنبيب، ارتفع PIP إلى 40، هبطت SpO2 إلى 86%، الأصوات مسموعة يميناً وغائبة يساراً، وعمق الأنبوب عند الأسنان 27 سم!",
    "ecg_type": "sinus_tachy",
    "vent_wave": "high_pip",
    "monitor": {
      "hr": 122,
      "bp": "132/82",
      "map": 99,
      "spo2": 86,
      "rr": 22,
      "temp": 36.9,
      "etco2": 44,
      "cvp": 9
    },
    "ventilator": {
      "mode": "AC-VC",
      "fio2": 70,
      "peep": 5,
      "vt": 460,
      "rr_set": 16,
      "pip": 40,
      "pplat": 33,
      "mv": 7.4,
      "alarm": "HIGH PIP / UNILATERAL VENTILATION"
    },
    "abg": {
      "ph": "7.33",
      "paco2": "47",
      "hco3": "24",
      "pao2": "60",
      "interp": "نقص أكسجة بسبب تهوية رئة واحدة فقط"
    },
    "question": "ما سبب ارتفاع PIP وغياب الأصوات في الصدر الأيسر مع عمق أنبوب 27 سم؟",
    "options": [
      "انزلاق أنبوب ETT للقصبة اليمنى؛ إبلاغ الطبيب فوراً لتفريغ الكفة وسحب الأنبوب للعمق المناسب (21–23 سم) وتأكيد سماع الرئتين وCXR",
      "إدخال الأنبوب أعمق إلى 30 سم",
      "رفع Tidal Volume إلى 700 مل",
      "ترك الأنبوب كما هو"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 88,
      "bp": "122/76",
      "map": 91,
      "spo2": 98,
      "rr": 16,
      "temp": 36.9,
      "etco2": 38,
      "cvp": 8
    },
    "after_ventilator": {
      "mode": "AC-VC",
      "fio2": 40,
      "peep": 5,
      "vt": 460,
      "rr_set": 16,
      "pip": 22,
      "pplat": 18,
      "mv": 7.4,
      "alarm": "NORMAL"
    },
    "rationale": "القصبة اليمنى أكثر استقامة ووسعاً، فينزلق الأنبوب إليها عند التعمق > 24 سم؛ سحبه للعمق الصحيح يعيد تهوية الرئتين فوراً."
  },
  {
    "id": "sim25",
    "title": "سيناريو 25: هبوط سكر حاد وغيبوبة (Severe Hypoglycemia 34 mg/dL)",
    "category": "Metabolic ICU",
    "diagnosis": "هبوط سكر دم حاد مهدد للدماغ (Severe Hypoglycemia)",
    "workup": "قياس سكر الدم الشعري والوريدي فوراً (34 mg/dL)، مراجعة مضخة الإنسولين، فحص GCS",
    "medications": "Dextrose 50% (D50W) 25–50 mL IV Push فوراً (أو D10W 150–250 mL IV) + إيقاف مضخة الإنسولين + إعادة فحص السكر بعد 15 دقيقة",
    "summary": "مريض في ICU على تسريب إنسولين، هبط وعيه فجأة (GCS 7)، تعرق غزير، HR 128، وسكر الدم الفوري 34 mg/dL!",
    "ecg_type": "sinus_tachy",
    "vent_wave": "normal",
    "monitor": {
      "hr": 128,
      "bp": "148/88",
      "map": 108,
      "spo2": 96,
      "rr": 22,
      "temp": 36.3,
      "etco2": 35,
      "cvp": 7
    },
    "ventilator": {
      "mode": "PSV",
      "fio2": 35,
      "peep": 5,
      "vt": 440,
      "rr_set": 0,
      "pip": 16,
      "pplat": 14,
      "mv": 9.7,
      "alarm": "CRITICAL HYPOGLYCEMIA"
    },
    "abg": {
      "ph": "7.41",
      "paco2": "37",
      "hco3": "23",
      "pao2": "94",
      "interp": "غازات طبيعية — سبب الغيبوبة هبوط السكر الحاد"
    },
    "question": "ما الإجراء الطارئ الفوري خلال ثوانٍ؟",
    "options": [
      "إيقاف مضخة الإنسولين فوراً وإعطاء D50W (25–50 mL IV) حسب بروتوكول هبوط السكر وإعادة قياس السكر بعد 15 دقيقة",
      "زيادة جرعة الإنسولين",
      "طلب CT Brain قبل تصحيح السكر",
      "الانتظار ساعة"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 84,
      "bp": "124/76",
      "map": 92,
      "spo2": 98,
      "rr": 16,
      "temp": 36.7,
      "etco2": 38,
      "cvp": 7
    },
    "after_ventilator": {
      "mode": "PSV",
      "fio2": 30,
      "peep": 5,
      "vt": 460,
      "rr_set": 0,
      "pip": 15,
      "pplat": 13,
      "mv": 7.4,
      "alarm": "NORMAL"
    },
    "rationale": "هبوط السكر الحاد يسبب أذية دماغية دائمة خلال دقائق؛ تصحيحه بـ D50W IV وإيقاف الإنسولين أولوية مطلقة."
  },
  {
    "id": "sim26",
    "title": "سيناريو 26: حالة صرعية مستمرة (Status Epilepticus) في ICU",
    "category": "Neuro-ICU",
    "diagnosis": "حالة صرعية مستمرة (Status Epilepticus > 5 دقائق)",
    "workup": "سكر دم فوري، شوارد (Na+, Ca2+, Mg2+)، مستويات أدوية الصرع، CT Brain، EEG مستمر",
    "medications": "الخط 1: Lorazepam 4 mg IV (أو Midazolam 10 mg IM) | الخط 2: Levetiracetam 60 mg/kg IV أو Fosphenytoin | الخط 3: Propofol/Midazolam Infusion مع تنبيب",
    "summary": "مريض 45 سنة في ICU يعاني من تشنجات توترية رمعية مستمرة منذ 6 دقائق، SpO2 هبطت لـ 86%، HR 138، وحماض لاكتيكي.",
    "ecg_type": "sinus_tachy",
    "vent_wave": "normal",
    "monitor": {
      "hr": 138,
      "bp": "166/98",
      "map": 121,
      "spo2": 86,
      "rr": 28,
      "temp": 38.2,
      "etco2": 48,
      "cvp": 9
    },
    "ventilator": {
      "mode": "O2 Non-Rebreather",
      "fio2": 100,
      "peep": 0,
      "vt": 400,
      "rr_set": 0,
      "pip": 0,
      "pplat": 0,
      "mv": 11.2,
      "alarm": "STATUS EPILEPTICUS"
    },
    "abg": {
      "ph": "7.24",
      "paco2": "50",
      "hco3": "20",
      "pao2": "62",
      "interp": "حماض مختلط بسبب النشاط العضلي ونقص التهوية"
    },
    "question": "ما الدواء المصنّف خطاً أولاً لإيقاف الحالة الصرعية فوراً؟",
    "options": [
      "حماية المريض ومجرى الهواء + أكسجين + فحص السكر + إعطاء Benzodiazepine (Lorazepam 4 mg IV) حسب الأمر ثم مضاد صرع خط ثانٍ",
      "وضع ملعقة معدنية في فم المريض",
      "الانتظار 30 دقيقة",
      "إعطاء مضاد حيوي فقط"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 92,
      "bp": "126/78",
      "map": 94,
      "spo2": 97,
      "rr": 16,
      "temp": 37.3,
      "etco2": 38,
      "cvp": 8
    },
    "after_ventilator": {
      "mode": "AC-VC",
      "fio2": 40,
      "peep": 5,
      "vt": 460,
      "rr_set": 16,
      "pip": 21,
      "pplat": 17,
      "mv": 7.4,
      "alarm": "NORMAL"
    },
    "rationale": "إيقاف التشنج خلال أول 5–10 دقائق بـ Lorazepam IV يمنع الأذية العصبية الدائمة."
  },
  {
    "id": "sim27",
    "title": "سيناريو 27: إصابة كلوية حادة مع فرط حجم (AKI Stage 3 / Fluid Overload)",
    "category": "Renal ICU",
    "diagnosis": "فشل كلوي حاد (AKI Stage 3 — انقطاع بول Anuria) مع فرط حجم",
    "workup": "Creatinine/BUN، K+/HCO3، تحليل بول، سونار كلى ومثانة (استبعاد انسداد قسطرة فولي!)، ABG",
    "medications": "التحقق من سالكية قسطرة فولي أولاً! Furosemide IV Challenge حسب الأمر ← التحضير لغسيل كلوي مستمر (CRRT) عند انقطاع البول والحماض وفرط البوتاسيوم",
    "summary": "مريض إنتان منذ 4 أيام، إدرار البول 5 مل/ساعة، Cr 5.2، CVP 19، وذمة معممة وبدء هبوط SpO2 إلى 90%.",
    "ecg_type": "sinus_tachy",
    "vent_wave": "high_pip",
    "monitor": {
      "hr": 114,
      "bp": "148/90",
      "map": 109,
      "spo2": 90,
      "rr": 26,
      "temp": 37.2,
      "etco2": 34,
      "cvp": 19
    },
    "ventilator": {
      "mode": "AC-VC",
      "fio2": 55,
      "peep": 10,
      "vt": 440,
      "rr_set": 18,
      "pip": 33,
      "pplat": 28,
      "mv": 9.8,
      "alarm": "FLUID OVERLOAD / AKI"
    },
    "abg": {
      "ph": "7.27",
      "paco2": "34",
      "hco3": "15",
      "pao2": "68",
      "interp": "حماض استقلابي كلوي مع احتقان رئوي"
    },
    "question": "ما التقييم التمريضي الأول وخطة الإدارة؟",
    "options": [
      "فحص عدم التواء/انسداد قسطرة فولي (Bladder Scan)، تقييد السوائل الزائدة، إبلاغ الطبيب لتقييم Furosemide أو بدء CRRT (AEIOU)",
      "إعطاء 3 لتر سوائل وريدية إضافية",
      "تجاهل انقطاع البول",
      "إعطاء مضادات التهاب NSAIDs"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 88,
      "bp": "126/78",
      "map": 94,
      "spo2": 97,
      "rr": 16,
      "temp": 37.0,
      "etco2": 37,
      "cvp": 10
    },
    "after_ventilator": {
      "mode": "AC-VC",
      "fio2": 40,
      "peep": 8,
      "vt": 450,
      "rr_set": 16,
      "pip": 23,
      "pplat": 19,
      "mv": 7.2,
      "alarm": "NORMAL"
    },
    "rationale": "دواعي الغسيل الكلوي العاجل (AEIOU): Acidosis، Electrolytes (K+)، Intoxication، Overload، Uremia."
  },
  {
    "id": "sim28",
    "title": "سيناريو 28: متلازمة تسريب البروبوفول (PRIS)",
    "category": "Pharmacology ICU",
    "diagnosis": "متلازمة تسريب البروبوفول (Propofol-Related Infusion Syndrome — PRIS)",
    "workup": "ABG + Lactate، Creatine Kinase (CK — انحلال عضلات)، Triglycerides، K+، وظائف الكبد والكلى، ECG",
    "medications": "إيقاف Propofol فوراً والتحويل لمهدئ بديل (Dexmedetomidine/Midazolam) + دعم دوراني وتصحيح الحماض والـ CRRT عند الحاجة",
    "summary": "مريض شاب على Propofol بجرعة عالية (> 4 mg/kg/hr) منذ 72 ساعة، ظهر حماض لاكتيكي غير مفسّر (pH 7.22)، تباطؤ نبض، بول داكن (CK 24,000) وارتفاع دهون ثلاثية!",
    "ecg_type": "brady",
    "vent_wave": "normal",
    "monitor": {
      "hr": 52,
      "bp": "82/48",
      "map": 59,
      "spo2": 94,
      "rr": 20,
      "temp": 37.5,
      "etco2": 32,
      "cvp": 11
    },
    "ventilator": {
      "mode": "AC-VC",
      "fio2": 45,
      "peep": 8,
      "vt": 450,
      "rr_set": 18,
      "pip": 24,
      "pplat": 19,
      "mv": 8.1,
      "alarm": "PRIS SUSPECTED"
    },
    "abg": {
      "ph": "7.22",
      "paco2": "32",
      "hco3": "13",
      "pao2": "88",
      "interp": "حماض لاكتيكي شديد غير مفسّر بإنتان"
    },
    "question": "ما الإجراء الحاسم الأول عند الاشتباه بمتلازمة PRIS؟",
    "options": [
      "إبلاغ الطبيب فوراً لإيقاف تسريب Propofol نهائياً وتبديله بمهدئ بديل وسحب CK وTriglycerides وLactate ودعم MAP",
      "رفع جرعة Propofol أكثر",
      "الانتظار 24 ساعة",
      "إعطاء دهون وريدية TPN إضافية"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 78,
      "bp": "116/72",
      "map": 87,
      "spo2": 97,
      "rr": 16,
      "temp": 37.0,
      "etco2": 36,
      "cvp": 8
    },
    "after_ventilator": {
      "mode": "AC-VC",
      "fio2": 40,
      "peep": 5,
      "vt": 450,
      "rr_set": 16,
      "pip": 21,
      "pplat": 17,
      "mv": 7.2,
      "alarm": "NORMAL"
    },
    "rationale": "PRIS مضاعفة نادرة لكنها قاتلة عند تسريب Propofol بجرعات عالية > 48 ساعة؛ الإيقاف الفوري ينقذ المريض."
  },
  {
    "id": "sim29",
    "title": "سيناريو 29: أزمة فرط درقية صاعقة (Thyroid Storm) في ICU",
    "category": "Endocrine ICU",
    "diagnosis": "عاصفة درقية حادة (Thyroid Storm)",
    "workup": "TSH (منخفض جداً)، Free T4/T3 (مرتفع جداً)، ECG (A-Fib/Tachycardia)، CBC، وظائف الكبد، مزارع للبحث عن المحفّز",
    "medications": "1) Propranolol IV/PO (تثبيط بيتا) | 2) PTU (Propylthiouracil) قبل اليود بساعة! | 3) Lugol's Iodine | 4) Hydrocortisone 100 mg IV كل 8 ساعات | 5) تبريد وباراسيتامول (تجنب الأسبرين!)",
    "summary": "مريضة 38 سنة بحمى 40.4°C، HR 164/دقيقة، هياج شديد وتعرق غزير، BP 162/76، وتاريخ فرط نشاط درق غير منتظم.",
    "ecg_type": "sinus_tachy",
    "vent_wave": "normal",
    "monitor": {
      "hr": 164,
      "bp": "162/76",
      "map": 105,
      "spo2": 94,
      "rr": 30,
      "temp": 40.4,
      "etco2": 31,
      "cvp": 6
    },
    "ventilator": {
      "mode": "Spontaneous (O2)",
      "fio2": 45,
      "peep": 0,
      "vt": 480,
      "rr_set": 0,
      "pip": 0,
      "pplat": 0,
      "mv": 14.4,
      "alarm": "THYROID STORM / HYPERPYREXIA"
    },
    "abg": {
      "ph": "7.47",
      "paco2": "30",
      "hco3": "22",
      "pao2": "84",
      "interp": "قلاء تنفسي بسبب الحمى وفرط الاستقلاب"
    },
    "question": "ما الترتيب الدوائي الصحيح والهام جداً في العاصفة الدرقية؟",
    "options": [
      "إعطاء PTU قبل اليود بساعة على الأقل + Propranolol + Hydrocortisone + تبريد خارجي وAcetaminophen (تجنب الأسبرين!)",
      "إعطاء اليود قبل PTU",
      "إعطاء أسبرين بجرعة عالية",
      "إعطاء Levothyroxine"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 98,
      "bp": "126/74",
      "map": 91,
      "spo2": 98,
      "rr": 18,
      "temp": 37.8,
      "etco2": 36,
      "cvp": 7
    },
    "after_ventilator": {
      "mode": "Spontaneous (O2)",
      "fio2": 30,
      "peep": 0,
      "vt": 460,
      "rr_set": 0,
      "pip": 0,
      "pplat": 0,
      "mv": 8.3,
      "alarm": "NORMAL"
    },
    "rationale": "إعطاء PTU أولاً يمنع استخدام اليود لتصنيع مزيد من هرمون الدرق، وتجنب الأسبرين يمنع إزاحة T4 الحر من البروتينات."
  },
  {
    "id": "sim30",
    "title": "سيناريو 30: سكتة قلبية (VF/pVT Arrest) داخل وحدة ICU",
    "category": "ACLS Code Blue",
    "diagnosis": "رجفان بطيني (Ventricular Fibrillation — Shockable Arrest)",
    "workup": "تأكيد غياب النبض خلال ≤ 10 ثوانٍ، تحليل نظم ECG، مراقبة EtCO2 أثناء CPR (الهدف ≥ 10–20 mmHg)، والبحث عن H's & T's",
    "medications": "Defibrillation فوري (200J Biphasic) + CPR عالي الجودة (100–120/د) + Epinephrine 1 mg IV كل 3–5 دقائق + Amiodarone 300 mg IV عند استمرار VF",
    "summary": "تحولت شاشة ICU فجأة إلى رجفان بطيني فوضوي (VF)، غاب النبض السباتي، وهبط خط IBP وEtCO2 إلى الصفر!",
    "ecg_type": "vtach",
    "vent_wave": "disconnect",
    "monitor": {
      "hr": 0,
      "bp": "0/0",
      "map": 0,
      "spo2": 0,
      "rr": 0,
      "temp": 36.8,
      "etco2": 0,
      "cvp": 14
    },
    "ventilator": {
      "mode": "AC-VC (CPR Mode)",
      "fio2": 100,
      "peep": 0,
      "vt": 450,
      "rr_set": 10,
      "pip": 32,
      "pplat": 20,
      "mv": 4.5,
      "alarm": "CODE BLUE — VF ARREST"
    },
    "abg": {
      "ph": "7.15",
      "paco2": "62",
      "hco3": "18",
      "pao2": "40",
      "interp": "توقف دورة دموية — بدء CPR والصدمة فوراً!"
    },
    "question": "ما التسلسل المنقذ للحياة وفق AHA ACLS 2024؟",
    "options": [
      "إعلان Code Blue، بدء CPR عالي الجودة فوراً، صدمة كهربائية غير متزامنة (Defibrillation 200J) بأسرع ما يمكن، ثم Epinephrine 1mg IV وAmiodarone 300mg حسب البروتوكول",
      "الانتظار 5 دقائق لعمل Echo أولاً",
      "إعطاء Atropine فقط بدون صدمة",
      "إيقاف ضغطات الصدر لتركيب خط مركزي"
    ],
    "correct_index": 0,
    "after_monitor": {
      "hr": 88,
      "bp": "112/70",
      "map": 84,
      "spo2": 96,
      "rr": 14,
      "temp": 36.8,
      "etco2": 36,
      "cvp": 9
    },
    "after_ventilator": {
      "mode": "AC-VC (ROSC)",
      "fio2": 60,
      "peep": 5,
      "vt": 450,
      "rr_set": 14,
      "pip": 23,
      "pplat": 18,
      "mv": 6.3,
      "alarm": "ROSC ACHIEVED ✓"
    },
    "rationale": "في VF/pVT، الصدمة الكهربائية الفورية مع CPR عالي الجودة هي العامل الحاسم الأول لعودة النبض (ROSC)."
  }
];
