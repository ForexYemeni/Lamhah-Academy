// 100 Real Evidence-Based Anesthesia & OR Pharmacology Scenarios (Miller's Anesthesia / ASA / ASRA / MHAUS)
const List<Map<String, dynamic>> kAnesthesia100Scenarios = [
  {
    "id": 1,
    "category": "تحريض وريدي",
    "title": "تحريض مريض سليم لجراحة اختيارية بالمنظار",
    "desc": "شاب 30 سنة ASA I، صائم، مقبل على استئصال مرارة بالمنظار، الضغط 122/76 والنبض 74.",
    "hr": 74,
    "sbp": 122,
    "dbp": 76,
    "spo2": 99,
    "rr": 14,
    "etco2": 36,
    "temp": 36.7,
    "bestDrugs": [
      "Propofol"
    ],
    "avoidDrugs": [
      "Succinylcholine",
      "Bupivacaine"
    ],
    "correctReason": "Propofol (1.5–2.5 mg/kg IV) هو الخيار الذهبي لتحريض المرضى المستقرين دورياً: يعزز مستقبلات GABA-A ببدء سريع (30 ثانية)، إفاقة نقية سريعة، وتأثير مضاد للغثيان والقيء (Antiemetic) وتثبيط ممتاز لمنعكسات الحنجرة."
  },
  {
    "id": 2,
    "category": "تحريض وريدي",
    "title": "تحريض مريض صدمة نزفية غير مستقر دورياً (Trauma)",
    "desc": "مصاب حادث سير 42 سنة، ضغطه 82/48، نبضه 124، يحتاج تحريضاً سريعاً للتنبيب.",
    "hr": 124,
    "sbp": 82,
    "dbp": 48,
    "spo2": 95,
    "rr": 22,
    "etco2": 30,
    "temp": 36.2,
    "bestDrugs": [
      "Ketamine",
      "Etomidate"
    ],
    "avoidDrugs": [
      "Propofol",
      "Sevoflurane"
    ],
    "correctReason": "Ketamine (1–2 mg/kg IV — مضاد NMDA يحفّز الودي ويرفع الضغط والنتاج القلبي) أو Etomidate (0.2–0.3 mg/kg IV — مستقر هيموديناميكياً تماماً دون تثبيط قلبي) هما الخياران الذهبيان في الصدمة، بينما Propofol يسبب هبوط ضغط قاتلاً!"
  },
  {
    "id": 3,
    "category": "تحريض وريدي",
    "title": "تحريض مريض قصور قلب شديد (EF 20%) لجراحة طارئة",
    "desc": "رجل 70 سنة بقصور قلب انقباضي شديد EF 20% وتضيق أبهري شديد، ضغطه 96/60.",
    "hr": 88,
    "sbp": 96,
    "dbp": 60,
    "spo2": 96,
    "rr": 16,
    "etco2": 35,
    "temp": 36.6,
    "bestDrugs": [
      "Etomidate"
    ],
    "avoidDrugs": [
      "Propofol",
      "Sevoflurane"
    ],
    "correctReason": "Etomidate (0.2–0.3 mg/kg IV) يحافظ على المقاومة الوعائية الجهازية (SVR) وانقباض عضلة القلب والضغط الشرياني بثبات شبه كامل، مما يحمي التروية التاجية في مرضى EF المنخفض والتضيق الأبهري."
  },
  {
    "id": 4,
    "category": "تحريض وريدي",
    "title": "تحريض مريض ربو شديد نشط مع صفير صدري",
    "desc": "مريض 35 سنة بنوبة ربو متوسطة وصفير زفيري يحتاج تنبيباً لجراحة طارئة.",
    "hr": 108,
    "sbp": 128,
    "dbp": 78,
    "spo2": 92,
    "rr": 22,
    "etco2": 44,
    "temp": 36.8,
    "bestDrugs": [
      "Ketamine",
      "Propofol"
    ],
    "avoidDrugs": [
      "Succinylcholine"
    ],
    "correctReason": "Ketamine (1–2 mg/kg IV) هو أقوى محرّض وريدي موسّع للقصبات (عبر تحفيز بيتا-2 وإطلاق الكاتيكولامينات وتثبيط العصب المبهم)، كما أن Propofol يثبط منعكسات القصبات جيداً عند التنبيب."
  },
  {
    "id": 5,
    "category": "تحريض وريدي",
    "title": "تحريض مريض دكاك قلبي (Cardiac Tamponade)",
    "desc": "مريض 55 سنة بانصباب تأموري ضاغط، ضغطه 86/58 ونبضه 122، يحتاج تفريغاً جراحياً.",
    "hr": 122,
    "sbp": 86,
    "dbp": 58,
    "spo2": 95,
    "rr": 22,
    "etco2": 31,
    "temp": 36.6,
    "bestDrugs": [
      "Ketamine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Sevoflurane"
    ],
    "correctReason": "في الدكاك القلبي يجب الحفاظ على «الامتلاء والنبض والانقباض» (Full, Fast, Tight): Ketamine يحافظ على التنفس التلقائي والتوتر الودي والعود الوريدي، بينما Propofol يسبب انهياراً دورياً فورياً!"
  },
  {
    "id": 6,
    "category": "تحريض وريدي",
    "title": "تحريض مريض سليم لإدخال قناع حنجري (LMA)",
    "desc": "سيدة 38 سنة لجراحة نهارية قصيرة باستخدام قناع حنجري LMA.",
    "hr": 76,
    "sbp": 118,
    "dbp": 72,
    "spo2": 99,
    "rr": 14,
    "etco2": 36,
    "temp": 36.7,
    "bestDrugs": [
      "Propofol"
    ],
    "avoidDrugs": [
      "Ketamine",
      "Etomidate"
    ],
    "correctReason": "Propofol هو الخيار الأول لإدخال LMA لأنه يثبط منعكسات البلعوم والحنجرة بفعالية فائقة دون الحاجة لمرخي عضلات، مما يمنع تشنج الحنجرة والسعال."
  },
  {
    "id": 7,
    "category": "تحريض وريدي",
    "title": "تسكين وريدي سريع قبل التنبيب لتثبيط استجابة الضغط",
    "desc": "مريض ضغط مزمن 165/95 قبل لحظات من تنظير الحنجرة المباشر.",
    "hr": 94,
    "sbp": 165,
    "dbp": 95,
    "spo2": 98,
    "rr": 15,
    "etco2": 36,
    "temp": 36.7,
    "bestDrugs": [
      "Fentanyl"
    ],
    "avoidDrugs": [
      "Ketamine",
      "Ephedrine"
    ],
    "correctReason": "Fentanyl (2–3 mcg/kg IV قبل التنظير بـ 3–5 دقائق) ناهض Mu قوي يثبط الاستجابة الودية العنيفة لتنظير الحنجرة، مانعاً قفزة الضغط والنزيف الدماغي أو نقص التروية القلبية."
  },
  {
    "id": 8,
    "category": "تحريض وريدي",
    "title": "تحريض مريض صدمة إنتانية مع استنزاف كاتيكولامينات",
    "desc": "مريض 64 سنة بصدمة إنتانية على سوائل، ضغطه 84/48، يحتاج تنبيباً سريعاً.",
    "hr": 118,
    "sbp": 84,
    "dbp": 48,
    "spo2": 94,
    "rr": 24,
    "etco2": 32,
    "temp": 38.8,
    "bestDrugs": [
      "Etomidate",
      "Ketamine"
    ],
    "avoidDrugs": [
      "Propofol"
    ],
    "correctReason": "Etomidate أو Ketamine بجرعة مخفّضة يحافظان على الاستقرار الدوري أثناء التحريض، مع جاهزية Norepinephrine لدعم MAP ≥ 65 mmHg."
  },
  {
    "id": 9,
    "category": "تحريض وريدي",
    "title": "تحريض مريض حرق شديد في اليوم الأول مع ألم مبرح",
    "desc": "شاب 28 سنة بحرق 25%، ألم شديد، يحتاج تغييراً وتنظيفاً جراحياً.",
    "hr": 116,
    "sbp": 110,
    "dbp": 68,
    "spo2": 97,
    "rr": 20,
    "etco2": 35,
    "temp": 36.9,
    "bestDrugs": [
      "Ketamine"
    ],
    "avoidDrugs": [
      "Propofol"
    ],
    "correctReason": "Ketamine يجمع بين التخدير الفصامي (Dissociative Anesthesia) والتسكين العميق الفائق لآلام الحروق مع الحفاظ على التنفس والاستقرار الدوري."
  },
  {
    "id": 10,
    "category": "تحريض وريدي",
    "title": "تحريض طفل 4 سنوات بدون خط وريدي (Inhalational Induction)",
    "desc": "طفل 4 سنوات متوتر يرفض الكانيولا، مقبل على جراحة أذن قصيرة.",
    "hr": 110,
    "sbp": 96,
    "dbp": 58,
    "spo2": 99,
    "rr": 20,
    "etco2": 36,
    "temp": 36.8,
    "bestDrugs": [
      "Sevoflurane"
    ],
    "avoidDrugs": [
      "Propofol",
      "Bupivacaine"
    ],
    "correctReason": "Sevoflurane هو الخيار الذهبي للتحريض الاستنشاقي لدى الأطفال: رائحة غير مخرّشة لمجرى الهواء، معامل ذوبان دم/غاز منخفض (0.65) يعطي نوماً وإفاقة سريعين دون تشنج حنجري."
  },
  {
    "id": 11,
    "category": "ضغط ونبض",
    "title": "هبوط ضغط مع تسرع قلب بعد التحريض بـ Propofol",
    "desc": "مريض 58 سنة بعد تحريض Propofol، هبط ضغطه إلى 74/42 مع تسرع قلب 114.",
    "hr": 114,
    "sbp": 74,
    "dbp": 42,
    "spo2": 98,
    "rr": 14,
    "etco2": 35,
    "temp": 36.6,
    "bestDrugs": [
      "Phenylephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Ephedrine",
      "Atropine"
    ],
    "correctReason": "Phenylephrine (50–100 mcg IV) ناهض Alpha-1 نقي يقبّض الشرايين مباشرة فيرفع الضغط والـ SVR، وبفعل منعكس مستقبلات الضغط (Baroreceptor Reflex) يخفض النبض المتسرع أيضاً!"
  },
  {
    "id": 12,
    "category": "ضغط ونبض",
    "title": "هبوط ضغط مع بطء قلب بعد التخدير النصفي (Spinal)",
    "desc": "مريض 60 سنة بعد 10 دقائق من Spinal، الضغط 76/44 والنبض 48 bpm.",
    "hr": 48,
    "sbp": 76,
    "dbp": 44,
    "spo2": 98,
    "rr": 14,
    "etco2": 35,
    "temp": 36.6,
    "bestDrugs": [
      "Ephedrine",
      "Atropine"
    ],
    "avoidDrugs": [
      "Phenylephrine",
      "Propofol"
    ],
    "correctReason": "Ephedrine (5–10 mg IV) ناهض Alpha + Beta يرفع ضغط الدم والنبض والنتاج القلبي معاً؛ بينما Phenylephrine هنا خطير لأنه سيفاقم بطء القلب انعكاسياً!"
  },
  {
    "id": 13,
    "category": "ضغط ونبض",
    "title": "بطء قلب عرضي شديد (Symptomatic Bradycardia) أثناء سحب الصفاق",
    "desc": "أثناء جراحة بطن بالمنظار هبط النبض فجأة إلى 36 bpm مع هبوط ضغط 78/46.",
    "hr": 36,
    "sbp": 78,
    "dbp": 46,
    "spo2": 98,
    "rr": 14,
    "etco2": 34,
    "temp": 36.6,
    "bestDrugs": [
      "Atropine"
    ],
    "avoidDrugs": [
      "Phenylephrine",
      "Fentanyl",
      "Propofol"
    ],
    "correctReason": "Atropine (0.5–1 mg IV) مضاد مسكاريني يثبط العصب المبهم (Vagus Nerve) فيرفع معدل العقدة الجيبية فوراً ويعكس المنعكس المبهمي الجراحي."
  },
  {
    "id": 14,
    "category": "ضغط ونبض",
    "title": "صدمة إنتانية مقاومة للسوائل داخل غرفة العمليات",
    "desc": "مريض انثقاب أمعاء في OR، تلقّى 2 لتر RL ولا يزال ضغطه 72/40 (MAP 50).",
    "hr": 118,
    "sbp": 72,
    "dbp": 40,
    "spo2": 96,
    "rr": 16,
    "etco2": 33,
    "temp": 38.9,
    "bestDrugs": [
      "Norepinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Atropine"
    ],
    "correctReason": "Norepinephrine (ناهض Alpha-1 قوي + Beta-1 خفيف) هو رافع الضغط الأول المعتمد (SSC 2021) في الصدمة الإنتانية لرفع MAP ≥ 65 mmHg مع الحفاظ على النتاج القلبي."
  },
  {
    "id": 15,
    "category": "ضغط ونبض",
    "title": "هبوط ضغط في مريض تضيق صمام أبهري شديد (Severe AS)",
    "desc": "مريض 72 سنة بتضيق أبهري شديد، هبط ضغطه إلى 82/48 والنبض 98.",
    "hr": 98,
    "sbp": 82,
    "dbp": 48,
    "spo2": 97,
    "rr": 14,
    "etco2": 35,
    "temp": 36.6,
    "bestDrugs": [
      "Phenylephrine"
    ],
    "avoidDrugs": [
      "Ephedrine",
      "Propofol"
    ],
    "correctReason": "في التضيق الأبهري الشديد تسرع القلب قاتل (يقلل زمن امتلاء التاجيات): Phenylephrine يرفع الضغط الانبساطي والتروية التاجية دون رفع النبض!"
  },
  {
    "id": 16,
    "category": "ضغط ونبض",
    "title": "منعكس عيني قلبي (Oculocardiac Reflex) أثناء جراحة حول",
    "desc": "طفل أثناء شد عضلة العين في جراحة حول، هبط النبض فجأة إلى 42 bpm.",
    "hr": 42,
    "sbp": 84,
    "dbp": 50,
    "spo2": 99,
    "rr": 16,
    "etco2": 36,
    "temp": 36.7,
    "bestDrugs": [
      "Atropine"
    ],
    "avoidDrugs": [
      "Phenylephrine",
      "Fentanyl"
    ],
    "correctReason": "بعد طلب إيقاف الشد من الجراح، يُعطى Atropine IV (0.02 mg/kg) لقطع الطرف الصادر المبهمي للمنعكس العيني القلبي وإعادة النبض للطبيعي فوراً."
  },
  {
    "id": 17,
    "category": "ضغط ونبض",
    "title": "توقف قلب (Asystole / PEA) مفاجئ في غرفة العمليات",
    "desc": "مريض 65 سنة فقد النبض فجأة على المونيتور مع خط مستقيم وEtCO2 = 12.",
    "hr": 30,
    "sbp": 45,
    "dbp": 25,
    "spo2": 78,
    "rr": 12,
    "etco2": 12,
    "temp": 36.4,
    "bestDrugs": [
      "Epinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Sevoflurane",
      "Bupivacaine"
    ],
    "correctReason": "Epinephrine (1 mg IV كل 3–5 دقائق) مع CPR عالي الجودة هو الدواء المحوري في ACLS: يقبّض الشرايين (Alpha-1) لرفع ضغط التروية التاجية (CPP) وإعادة النبض (ROSC)."
  },
  {
    "id": 18,
    "category": "ضغط ونبض",
    "title": "هبوط ضغط خفيف مع نبض طبيعي 62 تحت تخدير عام",
    "desc": "سيدة 45 سنة تحت Sevoflurane، الضغط 84/50 والنبض 62 bpm.",
    "hr": 62,
    "sbp": 84,
    "dbp": 50,
    "spo2": 99,
    "rr": 14,
    "etco2": 35,
    "temp": 36.6,
    "bestDrugs": [
      "Ephedrine",
      "Phenylephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "correctReason": "Ephedrine (5 mg IV) مناسب جداً هنا لأنه يرفع الضغط بلطف مع رفع بسيط ومريح للنبض دون التسبب ببطء قلب انعكاسي."
  },
  {
    "id": 19,
    "category": "ضغط ونبض",
    "title": "هبوط ضغط حاد بعد تحرير عاصبة الطرف (Tourniquet Release)",
    "desc": "بعد 90 دقيقة من جراحة ركبة وفك العاصبة، هبط الضغط إلى 76/44 والنبض 106.",
    "hr": 106,
    "sbp": 76,
    "dbp": 44,
    "spo2": 97,
    "rr": 14,
    "etco2": 42,
    "temp": 36.3,
    "bestDrugs": [
      "Phenylephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "correctReason": "انطلاق المستقلبات الحامضية وتوسع أوعية الطرف يسبب هبوط SVR وتسرع قلب ← Phenylephrine IV يقبّض الأوعية سريعاً ويعيد الضغط مع تعويض السوائل."
  },
  {
    "id": 20,
    "category": "ضغط ونبض",
    "title": "تسرع قلب وارتفاع ضغط شديد أثناء الشق الجراحي (تسكين ناقص)",
    "desc": "مريض 40 سنة تحت Sevoflurane، ارتفع ضغطه إلى 178/104 والنبض 118 عند الشق الجراحي.",
    "hr": 118,
    "sbp": 178,
    "dbp": 104,
    "spo2": 99,
    "rr": 14,
    "etco2": 37,
    "temp": 36.7,
    "bestDrugs": [
      "Fentanyl"
    ],
    "avoidDrugs": [
      "Ephedrine",
      "Phenylephrine",
      "Ketamine"
    ],
    "correctReason": "تعميق التسكين بـ Fentanyl (50–100 mcg IV) يثبط الاستجابة الأدرينرجية للألم الجراحي ويعيد الضغط والنبض للمدى الآمن."
  },
  {
    "id": 21,
    "category": "مجرى هواء ورئة",
    "title": "تشنج قصبي شديد (Severe Bronchospasm) بعد التنبيب",
    "desc": "مريض ربو بعد التنبيب مباشرة: ارتفع ضغط المجرى الهوائي بشدة، صفير شديد، SpO2 86% وEtCO2 58.",
    "hr": 118,
    "sbp": 124,
    "dbp": 76,
    "spo2": 86,
    "rr": 16,
    "etco2": 58,
    "temp": 36.7,
    "bestDrugs": [
      "Sevoflurane",
      "Epinephrine",
      "Ketamine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "correctReason": "تعميق التخدير بـ Sevoflurane (موسع قصبي قوي) أو إعطاء Epinephrine IV (10–20 mcg) في الحالات المقاومة يفتح القصبات المتشنجة ويعيد التهوية والأكسجة فوراً."
  },
  {
    "id": 22,
    "category": "مجرى هواء ورئة",
    "title": "تشنج حنجرة كامل (Complete Laryngospasm) بعد نزع الأنبوب",
    "desc": "مريض بعد نزع ETT: انسداد كامل لمجرى الهواء، حركة صدر متأرجحة، وهبوط SpO2 إلى 78% رغم CPAP.",
    "hr": 126,
    "sbp": 140,
    "dbp": 86,
    "spo2": 78,
    "rr": 26,
    "etco2": 52,
    "temp": 36.7,
    "bestDrugs": [
      "Propofol",
      "Succinylcholine"
    ],
    "avoidDrugs": [
      "Atropine",
      "Naloxone"
    ],
    "correctReason": "جرعة صغيرة من Propofol (0.5–1 mg/kg IV) أو Succinylcholine (0.1–0.5 mg/kg IV في التشنج المقاوم مع هبوط SpO2 الحاد) تكسر تشنج الأحبال الصوتية فوراً وتسمح بالتهوية!"
  },
  {
    "id": 23,
    "category": "مجرى هواء ورئة",
    "title": "تحريض وتنبيب سريع (RSI) لمريض معدة ممتلئة وانسداد أمعاء",
    "desc": "رجل 48 سنة بانسداد أمعاء وقيء حديث، يحتاج تنبيباً سريعاً (RSI) بلا تهوية قناع.",
    "hr": 104,
    "sbp": 118,
    "dbp": 72,
    "spo2": 97,
    "rr": 18,
    "etco2": 36,
    "temp": 36.8,
    "bestDrugs": [
      "Rocuronium",
      "Succinylcholine"
    ],
    "avoidDrugs": [
      "Sevoflurane",
      "Bupivacaine"
    ],
    "correctReason": "Rocuronium بجرعة RSI (1.2 mg/kg IV) أو Succinylcholine (1–1.5 mg/kg IV) يوفّران ظروف تنبيب مثالية خلال 45–60 ثانية لمنع الاستنشاق الرئوي."
  },
  {
    "id": 24,
    "category": "مجرى هواء ورئة",
    "title": "تنبيب سريع (RSI) لمريض حرق قديم (اليوم 14) وبوتاسيوم 5.4",
    "desc": "مريض حرق 35% في اليوم 14 (تكاثر مستقبلات ACh خارج المشبك!) يحتاج تنبيباً سريعاً.",
    "hr": 102,
    "sbp": 116,
    "dbp": 70,
    "spo2": 96,
    "rr": 18,
    "etco2": 37,
    "temp": 37.2,
    "bestDrugs": [
      "Rocuronium"
    ],
    "avoidDrugs": [
      "Succinylcholine"
    ],
    "correctReason": "Rocuronium (1.2 mg/kg IV) هو الخيار الآمن والوحيد لـ RSI هنا! يُمنع Succinylcholine منعاً باتاً بعد 24–48 ساعة من الحروق أو الشلل لأنه يطلق بوتاسيوم قاتلاً يسبب توقف قلب فوري!"
  },
  {
    "id": 25,
    "category": "مجرى هواء ورئة",
    "title": "تنبيب سريع (RSI) لمريض شلل نصفي مزمن (منذ 3 أشهر)",
    "desc": "مريض إصابة حبل شوكي منذ 3 أشهر يحتاج عملية طارئة وتنبيباً سريعاً.",
    "hr": 86,
    "sbp": 114,
    "dbp": 68,
    "spo2": 98,
    "rr": 16,
    "etco2": 36,
    "temp": 36.6,
    "bestDrugs": [
      "Rocuronium"
    ],
    "avoidDrugs": [
      "Succinylcholine"
    ],
    "correctReason": "في إصابات الحبل الشوكي المزمنة تنتشر مستقبلات ACh غير الناضجة على العضلات؛ لذا Rocuronium آمن تماماً، بينما Succinylcholine يسبب فرط بوتاسيوم قاتلاً وتوقف قلب!"
  },
  {
    "id": 26,
    "category": "مجرى هواء ورئة",
    "title": "تنبيب مريض فشل كلوي بـ K+ = 6.2 mEq/L",
    "desc": "مريض غسيل كلوي متأخر بـ K+ = 6.2 يحتاج تنبيباً طارئاً لعملية نزيف.",
    "hr": 94,
    "sbp": 148,
    "dbp": 86,
    "spo2": 97,
    "rr": 18,
    "etco2": 35,
    "temp": 36.6,
    "bestDrugs": [
      "Rocuronium"
    ],
    "avoidDrugs": [
      "Succinylcholine"
    ],
    "correctReason": "Rocuronium لا يرفع البوتاسيوم إطلاقاً وهو آمن 100%؛ أما Succinylcholine فيرفع البوتاسيوم بـ 0.5–1.0 mEq/L وقد يطلق رجفاناً بطينياً فورياً!"
  },
  {
    "id": 27,
    "category": "مجرى هواء ورئة",
    "title": "فشل تنبيب وفشل تهوية (CICO) بعد Rocuronium 1.2 mg/kg",
    "desc": "أُعطي Rocuronium بجرعة عالية للتنبيب وتعذّر التنبيب والتهوية (SpO2 تهبط لـ 82%).",
    "hr": 128,
    "sbp": 136,
    "dbp": 84,
    "spo2": 82,
    "rr": 10,
    "etco2": 56,
    "temp": 36.7,
    "bestDrugs": [
      "Sugammadex"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Atropine",
      "Propofol"
    ],
    "correctReason": "Sugammadex بجرعة الإنقاذ الفورية (16 mg/kg IV) يغلّف جزيئات Rocuronium في البلازما خلال 1–2 دقيقة ويعيد القوة العضلية والتنفس التلقائي أسرع من زوال Succinylcholine!"
  },
  {
    "id": 28,
    "category": "مجرى هواء ورئة",
    "title": "ارتفاع EtCO2 (62 mmHg) ونقص أكسجة بسبب تثبيط أفيوني بعد العملية",
    "desc": "مريض في الإفاقة تلقّى جرعات عالية من Fentanyl: تنفسه 5/دقيقة، SpO2 84%، EtCO2 62.",
    "hr": 64,
    "sbp": 108,
    "dbp": 66,
    "spo2": 84,
    "rr": 5,
    "etco2": 62,
    "temp": 36.5,
    "bestDrugs": [
      "Naloxone"
    ],
    "avoidDrugs": [
      "Fentanyl",
      "Propofol",
      "Sugammadex"
    ],
    "correctReason": "Naloxone (40–100 mcg IV تدريجياً) مضاد تنافسي لمستقبلات Mu يعكس التثبيط التنفسي الأفيوني خلال دقيقة ويعيد معدل التنفس وSpO2 للطبيعي دون إلغاء التسكين بالكامل."
  },
  {
    "id": 29,
    "category": "مجرى هواء ورئة",
    "title": "تعميق التخدير لمريض COPD متشنج القصبات أثناء الجراحة",
    "desc": "مريض COPD تحت التخدير، صفير زفيري وارتفاع PIP إلى 40 cmH2O.",
    "hr": 96,
    "sbp": 126,
    "dbp": 76,
    "spo2": 91,
    "rr": 14,
    "etco2": 52,
    "temp": 36.6,
    "bestDrugs": [
      "Sevoflurane",
      "Ketamine"
    ],
    "avoidDrugs": [
      "Fentanyl"
    ],
    "correctReason": "Sevoflurane يرخي العضلات الملساء للقصبات عبر تقليل الكالسيوم داخل الخلايا وتثبيط المسارات العصبية المضيقة للقصبات."
  },
  {
    "id": 30,
    "category": "مجرى هواء ورئة",
    "title": "سعال عنيف على الأنبوب قبل نهاية الجراحة",
    "desc": "مريض يبدأ بالسعال ومقاومة الأنبوب أثناء إغلاق الجلد (الجراحة لم تنتهِ بعد).",
    "hr": 108,
    "sbp": 152,
    "dbp": 90,
    "spo2": 96,
    "rr": 20,
    "etco2": 44,
    "temp": 36.7,
    "bestDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Atropine"
    ],
    "correctReason": "جرعة خفيفة من Propofol (20–40 mg IV) أو Fentanyl (25–50 mcg IV) تهدئ منعكس الرغامى وتمنع ارتفاع الضغط ونزيف الجرح حتى إتمام الإغلاق."
  },
  {
    "id": 31,
    "category": "مرخيات وعكسها",
    "title": "عكس إرخاء عضلي عميق بعد Rocuronium في نهاية الجراحة",
    "desc": "انتهت الجراحة ومراقبة TOF = 0/4 (إرخاء عميق) بعد جرعة متأخرة من Rocuronium.",
    "hr": 82,
    "sbp": 122,
    "dbp": 74,
    "spo2": 98,
    "rr": 12,
    "etco2": 42,
    "temp": 36.6,
    "bestDrugs": [
      "Sugammadex"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Succinylcholine"
    ],
    "correctReason": "Sugammadex (4 mg/kg IV للإرخاء العميق) يرتبط مباشرة بـ Rocuronium بنسبة 1:1 ويعكس حتى الإرخاء العميق تماماً خلال 2–3 دقائق دون آثار كولينية!"
  },
  {
    "id": 32,
    "category": "مرخيات وعكسها",
    "title": "ضعف عضلي متبقٍ (Residual Neuromuscular Blockade) في PACU بعد Rocuronium",
    "desc": "مريض في الإفاقة بعد Rocuronium: تنفس سطحي، عجز عن رفع الرأس 5 ثوانٍ، SpO2 89%.",
    "hr": 106,
    "sbp": 142,
    "dbp": 86,
    "spo2": 89,
    "rr": 24,
    "etco2": 50,
    "temp": 36.5,
    "bestDrugs": [
      "Sugammadex"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Fentanyl",
      "Propofol"
    ],
    "correctReason": "Sugammadex (2 mg/kg IV) يزيل الإرخاء المتبقي (TOF < 0.9) فوراً ويعيد قوة الحجاب الحاجز وعضلات البلعوم، مانعاً الاختناق وإعادة التنبيب!"
  },
  {
    "id": 33,
    "category": "مرخيات وعكسها",
    "title": "تحضير مريض لجراحة منظار بطن يتطلب إرخاءً عضلياً مستمراً",
    "desc": "بعد تحريض Propofol، يحتاج الجراح إرخاءً عضلياً آمناً لـ 45 دقيقة.",
    "hr": 78,
    "sbp": 114,
    "dbp": 70,
    "spo2": 99,
    "rr": 14,
    "etco2": 36,
    "temp": 36.6,
    "bestDrugs": [
      "Rocuronium"
    ],
    "avoidDrugs": [
      "Sugammadex",
      "Atropine"
    ],
    "correctReason": "Rocuronium (0.6 mg/kg IV) مرخي غير مستقطب متوسط المدة (30–45 دقيقة)، لا يطلق هيستامين، آمن هيموديناميكياً، وقابل للعكس الفوري بـ Sugammadex."
  },
  {
    "id": 34,
    "category": "مرخيات وعكسها",
    "title": "مريض وهن عضلي وبيل (Myasthenia Gravis) يحتاج عكس Rocuronium",
    "desc": "مريضة Myasthenia Gravis أُعطيت جرعة صغيرة من Rocuronium وتحتاج عكساً آمناً تماماً.",
    "hr": 84,
    "sbp": 118,
    "dbp": 72,
    "spo2": 97,
    "rr": 14,
    "etco2": 40,
    "temp": 36.6,
    "bestDrugs": [
      "Sugammadex"
    ],
    "avoidDrugs": [
      "Succinylcholine"
    ],
    "correctReason": "Sugammadex مثالي لمرضى الوهن العضلي الوبيل لأنه يعكس Rocuronium بالتغليف المباشر دون التأثير على الأسيتيل كولين ودون التسبب بأزمة كولينية!"
  },
  {
    "id": 35,
    "category": "مرخيات وعكسها",
    "title": "مريض سمنة مفرطة (BMI 48) يحتاج عكساً فورياً لـ Rocuronium",
    "desc": "مريض BMI 48 بعد عملية تكميم، يحتاج عكساً كاملاً موثوقاً قبل نزع الأنبوب.",
    "hr": 88,
    "sbp": 134,
    "dbp": 80,
    "spo2": 96,
    "rr": 14,
    "etco2": 44,
    "temp": 36.6,
    "bestDrugs": [
      "Sugammadex"
    ],
    "avoidDrugs": [
      "Fentanyl",
      "Propofol"
    ],
    "correctReason": "Sugammadex يضمن استعادة TOF ≥ 0.9 بسرعة وأمان في مرضى السمنة المفرطة، مقلّلاً مضاعفات نقص الأكسجة بعد العملية بنسبة كبيرة."
  },
  {
    "id": 36,
    "category": "مرخيات وعكسها",
    "title": "مريض لديه تاريخ عائلي لفرط الحرارة الخبيث (MH) يحتاج مرخياً عضلياً",
    "desc": "شاب 25 سنة لديه قريب أُصيب بـ MH، يحتاج مرخياً عضلياً لعملية عاجلة.",
    "hr": 78,
    "sbp": 120,
    "dbp": 74,
    "spo2": 99,
    "rr": 14,
    "etco2": 36,
    "temp": 36.7,
    "bestDrugs": [
      "Rocuronium"
    ],
    "avoidDrugs": [
      "Succinylcholine",
      "Sevoflurane"
    ],
    "correctReason": "Rocuronium غير محفّز لفرط الحرارة الخبيث (Safe Non-Triggering Agent)، بينما يُمنع Succinylcholine وSevoflurane منعاً باتاً في مرضى MH!"
  },
  {
    "id": 37,
    "category": "مرخيات وعكسها",
    "title": "تخدير كامل خالٍ من المحفزات (TIVA) لمريض معرض لـ MH",
    "desc": "مريض معروف بقابليته لفرط الحرارة الخبيث (MH-Susceptible) يحتاج تخديراً عاماً.",
    "hr": 76,
    "sbp": 118,
    "dbp": 72,
    "spo2": 99,
    "rr": 14,
    "etco2": 36,
    "temp": 36.7,
    "bestDrugs": [
      "Propofol",
      "Fentanyl",
      "Rocuronium"
    ],
    "avoidDrugs": [
      "Sevoflurane",
      "Succinylcholine"
    ],
    "correctReason": "Propofol + Fentanyl + Rocuronium (TIVA) هي الطريقة الآمنة 100% لمرضى MH؛ لأن جميع الغازات المتطايرة (Sevoflurane) وSuccinylcholine محفزات قاتلة لـ MH!"
  },
  {
    "id": 38,
    "category": "مرخيات وعكسها",
    "title": "تحريض مريض ضمور عضلي دوشين (Duchenne Muscular Dystrophy)",
    "desc": "طفل 10 سنوات بضمور عضلي دوشين يحتاج تنبيباً لجراحة عظمية.",
    "hr": 96,
    "sbp": 104,
    "dbp": 62,
    "spo2": 98,
    "rr": 16,
    "etco2": 37,
    "temp": 36.7,
    "bestDrugs": [
      "Rocuronium",
      "Propofol"
    ],
    "avoidDrugs": [
      "Succinylcholine",
      "Sevoflurane"
    ],
    "correctReason": "يُمنع Succinylcholine (يسبب فرط بوتاسيوم وانحلال عضلات وتوقف قلب فوري في DMD!) كما يُتجنب Sevoflurane؛ وPropofol + Rocuronium (بجرعة مخفّضة) هو الخيار الآمن."
  },
  {
    "id": 39,
    "category": "مرخيات وعكسها",
    "title": "إجراء قصير جداً (5 دقائق) لرد خلع مفصل دون مخاطر بوتاسيوم",
    "desc": "شاب 25 سنة سليم بخلع كتف صعب يحتاج إرخاءً فائق القصر (5–8 دقائق).",
    "hr": 88,
    "sbp": 126,
    "dbp": 76,
    "spo2": 99,
    "rr": 16,
    "etco2": 36,
    "temp": 36.7,
    "bestDrugs": [
      "Succinylcholine",
      "Propofol"
    ],
    "avoidDrugs": [
      "Bupivacaine"
    ],
    "correctReason": "Succinylcholine (1 mg/kg IV) يعطي أسرع بدء (45 ثانية) وأقصر مدة (5–10 دقائق) لمرضى سليمين بلا موانع (لا حروق، لا شلل، لا MH، لا فرط بوتاسيوم)."
  },
  {
    "id": 40,
    "category": "مرخيات وعكسها",
    "title": "عكس إرخاء Rocuronium في مريض قصور كلوي شديد",
    "desc": "مريض فشل كلوي يحتاج عكس Rocuronium بأمان في نهاية العملية.",
    "hr": 80,
    "sbp": 138,
    "dbp": 82,
    "spo2": 98,
    "rr": 14,
    "etco2": 38,
    "temp": 36.6,
    "bestDrugs": [
      "Sugammadex"
    ],
    "avoidDrugs": [
      "Succinylcholine"
    ],
    "correctReason": "Sugammadex يعكس Rocuronium بفعالية عالية، ومع مراقبة TOF يضمن سلامة التنفس عند نزع الأنبوب."
  },
  {
    "id": 41,
    "category": "طوارئ قاتلة",
    "title": "فرط الحرارة الخبيث الحاد (Malignant Hyperthermia) أثناء Sevoflurane",
    "desc": "بعد 25 دقيقة من Sevoflurane + Succinylcholine: قفز EtCO2 إلى 78، النبض 152، الحرارة 40.4°C، وتصلب الفك!",
    "hr": 152,
    "sbp": 130,
    "dbp": 80,
    "spo2": 91,
    "rr": 22,
    "etco2": 78,
    "temp": 40.4,
    "bestDrugs": [
      "Dantrolene"
    ],
    "avoidDrugs": [
      "Succinylcholine",
      "Sevoflurane",
      "Atropine"
    ],
    "correctReason": "Dantrolene (2.5 mg/kg IV فوراً وتُكرر حتى السيطرة) هو الترياق النوعي الوحيد لـ MH (MHAUS): يغلق قنوات الكالسيوم RyR1 في الشبكة الساركوبلازمية فيوقف فرط الاستقلاب والحرارة وارتفاع EtCO2 فوراً (مع إيقاف Sevoflurane وإعطاء 100% O2)!"
  },
  {
    "id": 42,
    "category": "طوارئ قاتلة",
    "title": "السمية الجهازية للمخدر الموضعي (LAST) بعد حقن Bupivacaine",
    "desc": "بعد إحصار ضفيرة عضدية بـ Bupivacaine: تشنجات معمّمة ثم هبوط ضغط 62/36 واضطراب نظم بطيني!",
    "hr": 138,
    "sbp": 62,
    "dbp": 36,
    "spo2": 90,
    "rr": 18,
    "etco2": 30,
    "temp": 36.5,
    "bestDrugs": [
      "Lipid Emulsion 20%"
    ],
    "avoidDrugs": [
      "Bupivacaine",
      "Propofol"
    ],
    "correctReason": "Lipid Emulsion 20% (1.5 mL/kg بلعة ثم 0.25 mL/kg/min وفق ASRA) يعمل كـ «مصيدة دهنية» (Lipid Shuttle) تسحب Bupivacaine المحب للدهون من عضلة القلب والدماغ وتعيد الانقباض القلبي فوراً! (يُمنع Propofol كبديل للدهون لأنه يثبط القلب!)."
  },
  {
    "id": 43,
    "category": "طوارئ قاتلة",
    "title": "صدمة تأقية حادة (Anaphylaxis) بعد المضاد الحيوي في OR",
    "desc": "بعد 4 دقائق من إعطاء مضاد حيوي: هبوط ضغط كارثي 58/32، تسرع قلب 144، تشنج قصبات شديد وSpO2 84%!",
    "hr": 144,
    "sbp": 58,
    "dbp": 32,
    "spo2": 84,
    "rr": 18,
    "etco2": 52,
    "temp": 36.6,
    "bestDrugs": [
      "Epinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Fentanyl",
      "Bupivacaine"
    ],
    "correctReason": "Epinephrine IV (10–100 mcg معايرة تدريجياً، أو 0.5 mg IM) هو العلاج الأول المنقذ للحياة في الصدمة التأقية: يرفع الضغط (Alpha-1)، يوسّع القصبات (Beta-2)، ويوقف تحرر الهيستامين من الخلايا البدينة!"
  },
  {
    "id": 44,
    "category": "طوارئ قاتلة",
    "title": "ارتفاع سريع ومفاجئ في EtCO2 (68 mmHg) وتصلب عضلة المضغ بعد Succinylcholine",
    "desc": "شاب 20 سنة أُعطي Succinylcholine فحدث تشنج شديد بالفك (Masseter Spasm) وقفز EtCO2 لـ 68 والنبض 140.",
    "hr": 140,
    "sbp": 126,
    "dbp": 78,
    "spo2": 93,
    "rr": 20,
    "etco2": 68,
    "temp": 39.2,
    "bestDrugs": [
      "Dantrolene"
    ],
    "avoidDrugs": [
      "Sevoflurane",
      "Succinylcholine"
    ],
    "correctReason": "تشنج عضلة المضغ + ارتفاع EtCO2 الحاد علامة مبكرة لفرط الحرارة الخبيث (MH) ← أوقف المحفزات وأعطِ **Dantrolene 2.5 mg/kg IV** فوراً قبل تفاقم الحماض وتوقف القلب!"
  },
  {
    "id": 45,
    "category": "طوارئ قاتلة",
    "title": "طنين أذن وطعم معدني وتشنجات بعد إحصار فوق الجافية بـ Bupivacaine",
    "desc": "سيدة أثناء حقن Bupivacaine فوق الجافية اشتكت من طعم معدني وطنين ثم تشنجت وهبط ضغطها إلى 74/44.",
    "hr": 122,
    "sbp": 74,
    "dbp": 44,
    "spo2": 92,
    "rr": 16,
    "etco2": 34,
    "temp": 36.6,
    "bestDrugs": [
      "Lipid Emulsion 20%"
    ],
    "avoidDrugs": [
      "Bupivacaine",
      "Propofol"
    ],
    "correctReason": "الأعراض العصبية المبكرة (طعم معدني/طنين/تشنج) بعد Bupivacaine تؤكد LAST ← ابدأ **Lipid Emulsion 20% IV** فوراً مع تأمين الأكسجين 100% ومنع الحماض (يُحذر استخدام Propofol أو Vasopressin!)."
  },
  {
    "id": 46,
    "category": "طوارئ قاتلة",
    "title": "توقف قلب بسبب LAST مع فشل الاستجابة الأولية",
    "desc": "توقف قلب مفاجئ بعد حقن وريدي عرضي لـ Bupivacaine أثناء إحصار عصبي.",
    "hr": 32,
    "sbp": 48,
    "dbp": 28,
    "spo2": 78,
    "rr": 12,
    "etco2": 14,
    "temp": 36.5,
    "bestDrugs": [
      "Lipid Emulsion 20%",
      "Epinephrine"
    ],
    "avoidDrugs": [
      "Bupivacaine",
      "Propofol"
    ],
    "correctReason": "في توقف القلب بـ LAST (ASRA): ابدأ CPR + **Lipid Emulsion 20%** فوراً مع جرعات **مخفّضة** من Epinephrine (< 1 mcg/kg) وتجنب Propofol وBupivacaine!"
  },
  {
    "id": 47,
    "category": "طوارئ قاتلة",
    "title": "صدمة تأقية شديدة من Latex أثناء جراحة",
    "desc": "طفل مصاب بـ Spina Bifida، هبط ضغطه فجأة إلى 60/34 مع طفح واسع وصفير شديد.",
    "hr": 148,
    "sbp": 60,
    "dbp": 34,
    "spo2": 85,
    "rr": 20,
    "etco2": 50,
    "temp": 36.6,
    "bestDrugs": [
      "Epinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Atropine"
    ],
    "correctReason": "Epinephrine (1–10 mcg/kg IV في الأطفال أو 0.01 mg/kg IM) هو الدواء الوحيد المنقذ للحياة في الصدمة التأقية من اللاتكس مع سوائل NS وإزالة القفازات المطاطية."
  },
  {
    "id": 48,
    "category": "طوارئ قاتلة",
    "title": "انصمام دهني/نزيف هائل مع انهيار دوري شامل في OR",
    "desc": "مريض جراحة كبرى بهبوط ضغط 54/30 وبطء قلب متسارع على وشك التوقف.",
    "hr": 44,
    "sbp": 54,
    "dbp": 30,
    "spo2": 86,
    "rr": 14,
    "etco2": 22,
    "temp": 35.8,
    "bestDrugs": [
      "Epinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Sevoflurane"
    ],
    "correctReason": "Epinephrine بجرعات إنعاشية (10–50 mcg IV كـ Push-Dose أو تسريب) يدعم التروية التاجية والانقباض القلبي ريثما يُنقل الدم وتُعالج الصدمة."
  },
  {
    "id": 49,
    "category": "طوارئ قاتلة",
    "title": "تكرار ارتفاع الحرارة وEtCO2 بعد 6 ساعات من السيطرة على MH",
    "desc": "مريض عولج من MH قبل 6 ساعات؛ عاد EtCO2 للارتفاع (60) والحرارة 39.4°C والنبض 134.",
    "hr": 134,
    "sbp": 118,
    "dbp": 72,
    "spo2": 94,
    "rr": 18,
    "etco2": 60,
    "temp": 39.4,
    "bestDrugs": [
      "Dantrolene"
    ],
    "avoidDrugs": [
      "Sevoflurane",
      "Succinylcholine"
    ],
    "correctReason": "يحدث الانتكاس (Recrudescence) في 25% من حالات MH خلال 24 ساعة ← يجب إعادة إعطاء **Dantrolene 1 mg/kg IV كل 4–6 ساعات** لمدة 24–48 ساعة بعد النوبة (MHAUS)!"
  },
  {
    "id": 50,
    "category": "طوارئ قاتلة",
    "title": "تشنج قصبي تأقي مقاوم لـ Sevoflurane مع هبوط ضغط حاد",
    "desc": "مريض بعد Rocuronium (حساسية نادرة) هبط ضغطه لـ 64/36 وSpO2 82% مع صفير عنيف.",
    "hr": 138,
    "sbp": 64,
    "dbp": 36,
    "spo2": 82,
    "rr": 18,
    "etco2": 56,
    "temp": 36.6,
    "bestDrugs": [
      "Epinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "correctReason": "Epinephrine IV يعالج كلاً من التوسع الوعائي التأقي والتشنج القصبي الشديد في آن واحد، مع إيقاف المحفز ودعم السوائل."
  },
  {
    "id": 51,
    "category": "تخدير توليد",
    "title": "هبوط ضغط الأم مع تسرع قلب بعد التخدير النصفي للقيصرية",
    "desc": "حامل في قيصرية بعد Spinal بـ 4 دقائق: الضغط 78/46، النبض 118، غثيان شديد.",
    "hr": 118,
    "sbp": 78,
    "dbp": 46,
    "spo2": 99,
    "rr": 16,
    "etco2": 32,
    "temp": 36.7,
    "bestDrugs": [
      "Phenylephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "correctReason": "Phenylephrine (50–100 mcg IV أو تسريب وقائي) هو رافع الضغط الأول المعتمد في القيصرية (ASA/SOAP): يرفع ضغط الأم وتروية المشيمة ويعيد النبض للطبيعي مع **حماض جنيني أقل** من Ephedrine!"
  },
  {
    "id": 52,
    "category": "تخدير توليد",
    "title": "هبوط ضغط الأم مع بطء قلب (52 bpm) بعد Spinal للقيصرية",
    "desc": "حامل في قيصرية بعد Spinal: الضغط 80/48 والنبض 52 bpm.",
    "hr": 52,
    "sbp": 80,
    "dbp": 48,
    "spo2": 99,
    "rr": 16,
    "etco2": 32,
    "temp": 36.7,
    "bestDrugs": [
      "Ephedrine",
      "Atropine"
    ],
    "avoidDrugs": [
      "Phenylephrine"
    ],
    "correctReason": "عند وجود بطء قلب مرافق لهبوط الضغط في القيصرية، **Ephedrine (5–10 mg IV)** هو الخيار الأفضل لرفع الضغط والنبض معاً (بينما Phenylephrine سيفاقم بطء القلب!)."
  },
  {
    "id": 53,
    "category": "تخدير توليد",
    "title": "تحريض قيصرية طارئة (Category 1 — ضائقة جنينية) تحت تخدير عام",
    "desc": "حامل بضائقة جنينية حادة ونزيف، تحتاج تخديراً عاماً سريعاً (RSI) فوراً.",
    "hr": 110,
    "sbp": 114,
    "dbp": 70,
    "spo2": 98,
    "rr": 18,
    "etco2": 32,
    "temp": 36.7,
    "bestDrugs": [
      "Propofol",
      "Rocuronium",
      "Succinylcholine"
    ],
    "avoidDrugs": [
      "Bupivacaine"
    ],
    "correctReason": "Propofol (أو Ketamine في النزيف الشديد) + Succinylcholine أو Rocuronium (1.2 mg/kg) يوفر أسرع تحريض RSI آمن للأم والجنين مع حماية مجرى الهواء من الاستنشاق."
  },
  {
    "id": 54,
    "category": "تخدير توليد",
    "title": "قيصرية طارئة لمريضة نزيف مشيمة منزاحة (Placenta Previa) بضغط 82/48",
    "desc": "حامل بنزيف مهبلي غزير، ضغط 82/48، نبض 128، تحتاج تحريضاً عاماً عاجلاً.",
    "hr": 128,
    "sbp": 82,
    "dbp": 48,
    "spo2": 96,
    "rr": 20,
    "etco2": 30,
    "temp": 36.5,
    "bestDrugs": [
      "Ketamine",
      "Etomidate"
    ],
    "avoidDrugs": [
      "Propofol",
      "Sevoflurane"
    ],
    "correctReason": "Ketamine (1–1.5 mg/kg IV) يحافظ على ضغط الأم وتروية المشيمة في النزيف التوليدي الحاد دون التسبب بانهيار دوري مثل Propofol!"
  },
  {
    "id": 55,
    "category": "تخدير توليد",
    "title": "تخدير نصفي (Spinal) لقيصرية اختيارية مستقرة",
    "desc": "حامل 39 أسبوعاً مستقرة، مقبلة على قيصرية اختيارية، المطلوب تخدير نصفي قياسي.",
    "hr": 82,
    "sbp": 118,
    "dbp": 72,
    "spo2": 99,
    "rr": 16,
    "etco2": 32,
    "temp": 36.7,
    "bestDrugs": [
      "Bupivacaine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Succinylcholine"
    ],
    "correctReason": "Hyperbaric Bupivacaine 0.5% (10–12 mg داخل القراب مع Fentanyl 15 mcg) هو المعيار الذهبي عالمياً للتخدير النصفي في القيصرية لبدايته السريعة وجودة الإحصار الحسي والحركي."
  },
  {
    "id": 56,
    "category": "تخدير توليد",
    "title": "تسمم بـ Bupivacaine أثناء قسطرة فوق الجافية للولادة (Epidural LAST)",
    "desc": "حامل بعد جرعة فوق الجافية: تنميل شفتين، تشنجات، وهبوط ضغط 70/40!",
    "hr": 132,
    "sbp": 70,
    "dbp": 40,
    "spo2": 91,
    "rr": 18,
    "etco2": 30,
    "temp": 36.6,
    "bestDrugs": [
      "Lipid Emulsion 20%"
    ],
    "avoidDrugs": [
      "Bupivacaine",
      "Propofol"
    ],
    "correctReason": "إمالة الرحم لليسار + **Lipid Emulsion 20% IV** فوراً هو الإجراء المنقذ لحياة الأم والجنين في LAST التوليدي!"
  },
  {
    "id": 57,
    "category": "تخدير توليد",
    "title": "نقص أكسجة وتثبيط تنفس الأم بعد جرعة أفيون زائدة بعد القيصرية",
    "desc": "نفساء في الإفاقة بعد قيصرية: تنفس 6/دقيقة، SpO2 86%، خمول شديد.",
    "hr": 68,
    "sbp": 106,
    "dbp": 64,
    "spo2": 86,
    "rr": 6,
    "etco2": 58,
    "temp": 36.6,
    "bestDrugs": [
      "Naloxone"
    ],
    "avoidDrugs": [
      "Fentanyl",
      "Propofol"
    ],
    "correctReason": "Naloxone (40–100 mcg IV تدريجياً) يعكس التثبيط التنفسي الأفيوني بأمان ويعيد الأكسجة للأم."
  },
  {
    "id": 58,
    "category": "تخدير توليد",
    "title": "تشنج قصبي حاد لحامل مصابة بالربو تحت تخدير عام",
    "desc": "حامل مصابة بالربو أثناء قيصرية تحت تخدير عام: صفير شديد وSpO2 88%.",
    "hr": 116,
    "sbp": 122,
    "dbp": 74,
    "spo2": 88,
    "rr": 16,
    "etco2": 50,
    "temp": 36.7,
    "bestDrugs": [
      "Sevoflurane",
      "Ketamine"
    ],
    "avoidDrugs": [
      "Fentanyl"
    ],
    "correctReason": "Sevoflurane يوسّع القصبات بسرعة (مع مراعاة عدم تجاوز 1 MAC بعد ولادة الجنين لتجنب ارتخاء الرحم والنزيف!)."
  },
  {
    "id": 59,
    "category": "تخدير توليد",
    "title": "عكس Rocuronium بعد قيصرية طارئة تحت تخدير عام",
    "desc": "انتهت القيصرية والمريضة أُعطيت Rocuronium 1.2 mg/kg لـ RSI؛ TOF = 1/4.",
    "hr": 86,
    "sbp": 120,
    "dbp": 74,
    "spo2": 98,
    "rr": 14,
    "etco2": 36,
    "temp": 36.6,
    "bestDrugs": [
      "Sugammadex"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Succinylcholine"
    ],
    "correctReason": "Sugammadex (4 mg/kg IV) يعكس Rocuronium بسرعة وموثوقية عالية لتأمين نزع الأنبوب الآمن في الحوامل (مع التوعية حول موانع الحمل الهرمونية لـ 7 أيام)."
  },
  {
    "id": 60,
    "category": "تخدير توليد",
    "title": "ارتجاف وألم حاد بعد الولادة القيصرية تحت نصفي (قبل إغلاق الجلد)",
    "desc": "حامل بعد استخراج الجنين تشكو من ألم شديد عند شد الرحم.",
    "hr": 104,
    "sbp": 136,
    "dbp": 82,
    "spo2": 99,
    "rr": 18,
    "etco2": 33,
    "temp": 36.6,
    "bestDrugs": [
      "Fentanyl",
      "Ketamine"
    ],
    "avoidDrugs": [
      "Bupivacaine",
      "Succinylcholine"
    ],
    "correctReason": "جرعة لطيفة من Fentanyl (25–50 mcg IV) أو Ketamine (10–20 mg IV) بعد ولادة الجنين تزيل الألم الحشوي فوراً دون التأثير على الوليد."
  },
  {
    "id": 61,
    "category": "تخدير قلب وأعصاب",
    "title": "تحريض مريض ارتفاع ضغط داخل القحف (ICP) وورم دماغي",
    "desc": "مريض 52 سنة بورم دماغي ووذمة دماغية، ضغطه 136/82، يحتاج تحريضاً آمناً.",
    "hr": 78,
    "sbp": 136,
    "dbp": 82,
    "spo2": 98,
    "rr": 14,
    "etco2": 34,
    "temp": 36.7,
    "bestDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "avoidDrugs": [
      "Ketamine",
      "Succinylcholine"
    ],
    "correctReason": "Propofol يخفض معدل الاستقلاب الدماغي (CMRO2) وتدفق الدم الدماغي (CBF) والضغط داخل القحف (ICP)، مع Fentanyl لمنع ارتفاع الضغط أثناء التنبيب!"
  },
  {
    "id": 62,
    "category": "تخدير قلب وأعصاب",
    "title": "مريض نزيف تحت العنكبوتية (SAH) ارتفع ضغطه إلى 184/102 قبل التنظير",
    "desc": "مريض أم دم دماغية منفجرة، الضغط 184/102 والنبض 104 قبل التنبيب.",
    "hr": 104,
    "sbp": 184,
    "dbp": 102,
    "spo2": 98,
    "rr": 15,
    "etco2": 34,
    "temp": 36.7,
    "bestDrugs": [
      "Fentanyl",
      "Propofol"
    ],
    "avoidDrugs": [
      "Ketamine",
      "Ephedrine",
      "Phenylephrine"
    ],
    "correctReason": "تثبيط الاستجابة الودية بـ Fentanyl + Propofol يمنع ارتفاع الضغط الشرياني الذي قد يعيد تمزيق أم الدم الدماغية!"
  },
  {
    "id": 63,
    "category": "تخدير قلب وأعصاب",
    "title": "هبوط ضغط (MAP 54) في مريض إصابة دماغية رضية (TBI)",
    "desc": "مريض TBI شديد في OR، الضغط 78/42 (MAP 54) والنبض 102.",
    "hr": 102,
    "sbp": 78,
    "dbp": 42,
    "spo2": 98,
    "rr": 14,
    "etco2": 34,
    "temp": 36.6,
    "bestDrugs": [
      "Phenylephrine",
      "Norepinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Sevoflurane"
    ],
    "correctReason": "هبوط ضغط واحد (SBP < 90–100) يضاعف وفيات TBI! Phenylephrine أو Norepinephrine يرفعان MAP ≥ 70–80 للحفاظ على ضغط التروية الدماغية (CPP = MAP − ICP ≥ 60)!"
  },
  {
    "id": 64,
    "category": "تخدير قلب وأعصاب",
    "title": "تحريض مريض جراحة قلب مفتوح (CABG) مع نقص تروية تاجية شديدة",
    "desc": "رجل 68 سنة بانسداد جذع تاجي أيسر، ضغطه 112/68، نبضه 66.",
    "hr": 66,
    "sbp": 112,
    "dbp": 68,
    "spo2": 97,
    "rr": 14,
    "etco2": 35,
    "temp": 36.6,
    "bestDrugs": [
      "Etomidate",
      "Fentanyl"
    ],
    "avoidDrugs": [
      "Ketamine",
      "Ephedrine"
    ],
    "correctReason": "Etomidate + Fentanyl يحافظان على ضغط التروية التاجية دون تسرع قلب (على عكس Ketamine الذي يرفع استهلاك الأكسجين القلبي!)."
  },
  {
    "id": 65,
    "category": "تخدير قلب وأعصاب",
    "title": "هبوط ضغط وتسرع قلب (116 bpm) في مريض انسداد تاجي أثناء الجراحة",
    "desc": "مريض مرض تاجي، الضغط 80/46 والنبض 116 مع انخفاض قطعة ST على ECG!",
    "hr": 116,
    "sbp": 80,
    "dbp": 46,
    "spo2": 97,
    "rr": 14,
    "etco2": 35,
    "temp": 36.6,
    "bestDrugs": [
      "Phenylephrine"
    ],
    "avoidDrugs": [
      "Ephedrine",
      "Atropine",
      "Ketamine"
    ],
    "correctReason": "Phenylephrine يرفع الضغط الانبساطي (الذي يروّي الشرايين التاجية!) ويخفض النبض انعكاسياً، فيُصلح التوازن بين إمداد وطلب الأكسجين القلبي فوراً!"
  },
  {
    "id": 66,
    "category": "تخدير قلب وأعصاب",
    "title": "هبوط ضغط بعد فك ملقط الأبهر (Aortic Cross-Clamp Release)",
    "desc": "أثناء جراحة أبهر بطني وفك الملقط، هبط الضغط إلى 70/38 والنبض 112.",
    "hr": 112,
    "sbp": 70,
    "dbp": 38,
    "spo2": 97,
    "rr": 14,
    "etco2": 44,
    "temp": 36.0,
    "bestDrugs": [
      "Phenylephrine",
      "Norepinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Sevoflurane"
    ],
    "correctReason": "توسع الأوعية التفاعلي في الأطراف السفلية يسبب هبوط SVR حاد ← Phenylephrine أو Norepinephrine يعيدان التوتر الوعائي وضغط التروية فوراً."
  },
  {
    "id": 67,
    "category": "تخدير قلب وأعصاب",
    "title": "جراحة استئصال ورم نخامي تحتاج استيقاظاً سريعاً لفحص عصبي",
    "desc": "نهاية جراحة دماغ، المريض تلقّى Rocuronium ويحتاج عكساً فورياً وإفاقة صافية.",
    "hr": 76,
    "sbp": 124,
    "dbp": 74,
    "spo2": 99,
    "rr": 14,
    "etco2": 35,
    "temp": 36.6,
    "bestDrugs": [
      "Sugammadex"
    ],
    "avoidDrugs": [
      "Fentanyl",
      "Propofol"
    ],
    "correctReason": "Sugammadex يضمن استعادة القوة العضلية والتنفس الفوري دون الحاجة لمضادات الكولينستيراز، مما يتيح فحصاً عصبياً فورياً دقيقاً."
  },
  {
    "id": 68,
    "category": "تخدير قلب وأعصاب",
    "title": "مريض فشل بطين أيمن وارتفاع ضغط رئوي هبط ضغطه الجهازي",
    "desc": "مريض ارتفاع ضغط شرياني رئوي شديد، هبط الضغط الجهازي إلى 76/44.",
    "hr": 108,
    "sbp": 76,
    "dbp": 44,
    "spo2": 93,
    "rr": 16,
    "etco2": 32,
    "temp": 36.6,
    "bestDrugs": [
      "Norepinephrine",
      "Phenylephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Ketamine"
    ],
    "correctReason": "Norepinephrine يرفع الضغط الجهازي وتروية البطين الأيمن (RCA) مع زيادة أقل في المقاومة الرئوية مقارنة بالأدوية الأخرى."
  },
  {
    "id": 69,
    "category": "تخدير قلب وأعصاب",
    "title": "بطء قلب شديد (38 bpm) أثناء جراحة شريان سباتي (Carotid Endarterectomy)",
    "desc": "أثناء تحفيز الجيب السباتي جراحياً هبط النبض إلى 38 bpm والضغط 82/46.",
    "hr": 38,
    "sbp": 82,
    "dbp": 46,
    "spo2": 98,
    "rr": 14,
    "etco2": 35,
    "temp": 36.6,
    "bestDrugs": [
      "Atropine"
    ],
    "avoidDrugs": [
      "Phenylephrine",
      "Fentanyl"
    ],
    "correctReason": "تحفيز الجيب السباتي يطلق منعكساً مبهمياً حاداً ← Atropine IV (مع حقن الجراح ليدوكائين موضعياً) يعيد النبض وتروية الدماغ فوراً."
  },
  {
    "id": 70,
    "category": "تخدير قلب وأعصاب",
    "title": "مريض جراحة دماغ متشنج بعد الإفاقة بسبب فرط أفيونات وتنفس 6/دقيقة",
    "desc": "مريض بعد جراحة عصبية: RR 6/min، EtCO2 58 (يرفع ICP!)، وحدقتان نقطيتان.",
    "hr": 66,
    "sbp": 144,
    "dbp": 84,
    "spo2": 89,
    "rr": 6,
    "etco2": 58,
    "temp": 36.6,
    "bestDrugs": [
      "Naloxone"
    ],
    "avoidDrugs": [
      "Fentanyl",
      "Propofol"
    ],
    "correctReason": "ارتفاع CO2 يوسّع أوعية الدماغ ويرفع ICP بشدة! جرعات صغيرة معايرة من Naloxone تعكس التثبيط الأفيوني وتعيد التهوية وخفض CO2 بأمان."
  },
  {
    "id": 71,
    "category": "تخدير أطفال ومسنين",
    "title": "بطء قلب حاد ونقص أكسجة في رضيع (6 أشهر) أثناء التنظير",
    "desc": "رضيع 6 أشهر أثناء محاولة تنبيب طويلة: هبط النبض إلى 54 bpm وSpO2 إلى 78%.",
    "hr": 54,
    "sbp": 72,
    "dbp": 42,
    "spo2": 78,
    "rr": 18,
    "etco2": 48,
    "temp": 36.7,
    "bestDrugs": [
      "Atropine",
      "Epinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "correctReason": "بعد التهوية بـ 100% O2 (السبب الأول لبطء قلب الأطفال هو نقص الأكسجة!)، يُعطى Atropine (0.02 mg/kg IV) أو Epinephrine إذا استمر بطء القلب < 60 مع ضعف التروية."
  },
  {
    "id": 72,
    "category": "تخدير أطفال ومسنين",
    "title": "تحريض طفل 5 سنوات مصاب بربو خفيف بدون كانيولا",
    "desc": "طفل 5 سنوات يخشى الإبر، مقبل على جراحة فتق إربي.",
    "hr": 108,
    "sbp": 98,
    "dbp": 60,
    "spo2": 98,
    "rr": 20,
    "etco2": 36,
    "temp": 36.8,
    "bestDrugs": [
      "Sevoflurane"
    ],
    "avoidDrugs": [
      "Succinylcholine",
      "Bupivacaine"
    ],
    "correctReason": "Sevoflurane غير مخرّش وموسّع للقصبات وهو الخيار الذهبي عالمياً للتحريض الاستنشاقي في الأطفال."
  },
  {
    "id": 73,
    "category": "تخدير أطفال ومسنين",
    "title": "تشنج حنجرة شديد في طفل بعد نزع الأنبوب مع هبوط SpO2 لـ 74%",
    "desc": "طفل 3 سنوات بعد استئصال لوزتين: صرير ثم انسداد كامل وهبوط SpO2 لـ 74%.",
    "hr": 140,
    "sbp": 96,
    "dbp": 58,
    "spo2": 74,
    "rr": 28,
    "etco2": 56,
    "temp": 36.8,
    "bestDrugs": [
      "Propofol",
      "Succinylcholine"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Atropine"
    ],
    "correctReason": "مع ضغط إيجابي بـ 100% O2، جرعة صغيرة من Propofol (0.5–1 mg/kg IV) أو Succinylcholine (0.5–1 mg/kg IV مع Atropine لمنع بطء القلب) تكسر التشنج وتنقذ الطفل فوراً!"
  },
  {
    "id": 74,
    "category": "تخدير أطفال ومسنين",
    "title": "تحريض مسن 84 سنة ضعيف البنية لجراحة كسر ورك",
    "desc": "مسن 84 سنة بضغط 102/58 وقصور قلب خفيف، يحتاج تحريضاً لطيفاً.",
    "hr": 78,
    "sbp": 102,
    "dbp": 58,
    "spo2": 96,
    "rr": 15,
    "etco2": 35,
    "temp": 36.4,
    "bestDrugs": [
      "Etomidate"
    ],
    "avoidDrugs": [
      "Propofol",
      "Ketamine"
    ],
    "correctReason": "المسنون شديدو الحساسية لـ Propofol (خطر هبوط ضغط شديد)؛ Etomidate يحافظ على ضغط الدم وتروية الدماغ والكلى بأمان فائق."
  },
  {
    "id": 75,
    "category": "تخدير أطفال ومسنين",
    "title": "تهدئة وتسكين لطفل 6 سنوات لرد كسر ساعد في الطوارئ",
    "desc": "طفل 6 سنوات بكسر ساعد مؤلم، مستقر، يحتاج رد كسر قصير.",
    "hr": 114,
    "sbp": 102,
    "dbp": 62,
    "spo2": 99,
    "rr": 20,
    "etco2": 36,
    "temp": 36.8,
    "bestDrugs": [
      "Ketamine"
    ],
    "avoidDrugs": [
      "Succinylcholine",
      "Bupivacaine"
    ],
    "correctReason": "Ketamine (1–1.5 mg/kg IV) يوفر تسكيناً وتخديراً ممتازين للأطفال مع الحفاظ الكامل على التنفس التلقائي ومنعكسات مجرى الهواء."
  },
  {
    "id": 76,
    "category": "تخدير أطفال ومسنين",
    "title": "هبوط ضغط لمسن 80 سنة بعد Spinal لجراحة ورك مع نبض 94",
    "desc": "مسن 80 سنة بعد تخدير نصفي، الضغط 78/44 والنبض 94 bpm.",
    "hr": 94,
    "sbp": 78,
    "dbp": 44,
    "spo2": 97,
    "rr": 14,
    "etco2": 35,
    "temp": 36.4,
    "bestDrugs": [
      "Phenylephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "correctReason": "Phenylephrine بجرعات معايرة (50 mcg IV) يعيد المقاومة الوعائية والضغط وتروية الدماغ سريعاً في المسنين دون تسرع قلب."
  },
  {
    "id": 77,
    "category": "تخدير أطفال ومسنين",
    "title": "هياج الإفاقة الشديد (Emergence Delirium) في طفل بعد Sevoflurane",
    "desc": "طفل 4 سنوات في الإفاقة يبكي بعنف ويتخبط بلا استجابة بعد Sevoflurane (SpO2 99%).",
    "hr": 134,
    "sbp": 104,
    "dbp": 62,
    "spo2": 99,
    "rr": 22,
    "etco2": 36,
    "temp": 36.8,
    "bestDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Atropine"
    ],
    "correctReason": "جرعة صغيرة من Propofol (0.5–1 mg/kg IV) أو Fentanyl (1 mcg/kg IV) تهدئ هياج الإفاقة الناتج عن Sevoflurane خلال دقيقة بأمان تام."
  },
  {
    "id": 78,
    "category": "تخدير أطفال ومسنين",
    "title": "تثبيط تنفس مسن 82 سنة في الإفاقة بعد جرعة أفيون",
    "desc": "مسن 82 سنة تلقّى أفيونات للجراحة: تنفسه 6/دقيقة وSpO2 85%.",
    "hr": 62,
    "sbp": 104,
    "dbp": 62,
    "spo2": 85,
    "rr": 6,
    "etco2": 58,
    "temp": 36.3,
    "bestDrugs": [
      "Naloxone"
    ],
    "avoidDrugs": [
      "Fentanyl",
      "Propofol"
    ],
    "correctReason": "المسنون أكثر حساسية للأفيونات؛ Naloxone بجرعات صغيرة معايرة (20–40 mcg IV) يعكس التثبيط التنفسي بأمان دون قفزة ضغط خطيرة."
  },
  {
    "id": 79,
    "category": "تخدير أطفال ومسنين",
    "title": "تخدير نصفي لمسن 79 سنة لجراحة بروستات (TURP)",
    "desc": "مسن 79 سنة مقبل على استئصال بروستات بالمنظار، يفضّل التخدير النصفي.",
    "hr": 74,
    "sbp": 134,
    "dbp": 76,
    "spo2": 97,
    "rr": 14,
    "etco2": 35,
    "temp": 36.5,
    "bestDrugs": [
      "Bupivacaine"
    ],
    "avoidDrugs": [
      "Ketamine",
      "Succinylcholine"
    ],
    "correctReason": "Bupivacaine داخل القراب هو الخيار القياسي لـ TURP لأنه يتيح بقاء المسن واعياً للكشف المبكر عن متلازمة TURP (نقص الصوديوم/التشوش الذهني)!"
  },
  {
    "id": 80,
    "category": "تخدير أطفال ومسنين",
    "title": "عكس Rocuronium لطفل 7 سنوات في نهاية جراحة بطن",
    "desc": "طفل 7 سنوات أُعطي Rocuronium، انتهت الجراحة وTOF = 1/4.",
    "hr": 104,
    "sbp": 98,
    "dbp": 60,
    "spo2": 99,
    "rr": 18,
    "etco2": 38,
    "temp": 36.7,
    "bestDrugs": [
      "Sugammadex"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Succinylcholine"
    ],
    "correctReason": "Sugammadex (2–4 mg/kg IV) معتمد للأطفال ويعكس Rocuronium بسرعة وموثوقية تامة."
  },
  {
    "id": 81,
    "category": "تخدير موضعي وألم",
    "title": "تخدير نصفي (Spinal) لجراحة طرف سفلي مدتها ساعتان",
    "desc": "رجل 46 سنة مقبل على جراحة ركبة مدتها ساعتان تحت تخدير نصفي.",
    "hr": 76,
    "sbp": 124,
    "dbp": 76,
    "spo2": 99,
    "rr": 14,
    "etco2": 36,
    "temp": 36.7,
    "bestDrugs": [
      "Bupivacaine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Succinylcholine"
    ],
    "correctReason": "Bupivacaine 0.5% داخل القراب يعطي إحصاراً حسياً وحركياً عميقاً يدوم 2–3 ساعات، وهو المعيار الذهبي لجراحات الأطراف السفلية."
  },
  {
    "id": 82,
    "category": "تخدير موضعي وألم",
    "title": "تسكين ألم حاد شديد (9/10) بعد جراحة بطن كبرى في PACU",
    "desc": "مريض 44 سنة في الإفاقة يشكو من ألم مبرح 9/10، ضغط 158/94، نبض 112، RR 22.",
    "hr": 112,
    "sbp": 158,
    "dbp": 94,
    "spo2": 98,
    "rr": 22,
    "etco2": 36,
    "temp": 36.6,
    "bestDrugs": [
      "Fentanyl"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Atropine"
    ],
    "correctReason": "Fentanyl (25–50 mcg IV معايرة كل 5 دقائق) سريع البدء (1–2 دقيقة) ولا يطلق هيستامين، وهو المسكن الأفيوني الأول للسيطرة الفورية على الألم الحاد في PACU."
  },
  {
    "id": 83,
    "category": "تخدير موضعي وألم",
    "title": "تسكين ألم مقاوم للأفيونات (Opioid-Tolerant Patient) بعد الجراحة",
    "desc": "مريض يتناول أفيونات مزمنة، يشكو من ألم شديد رغم جرعات Fentanyl المتكررة.",
    "hr": 106,
    "sbp": 146,
    "dbp": 88,
    "spo2": 97,
    "rr": 18,
    "etco2": 38,
    "temp": 36.7,
    "bestDrugs": [
      "Ketamine"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Succinylcholine"
    ],
    "correctReason": "جرعة مسكّنة تحت-تخديرية من Ketamine (0.1–0.3 mg/kg IV — مضاد NMDA) تكسر التحمل الأفيوني (Opioid Tolerance) وفرط التألم (Hyperalgesia) بفعالية مذهلة!"
  },
  {
    "id": 84,
    "category": "تخدير موضعي وألم",
    "title": "اضطراب نظم بطيني وهبوط ضغط فوري بعد حقن Bupivacaine في وريد بالخطأ",
    "desc": "أثناء إحصار عصب فخذي بـ Bupivacaine: تشنجات وهبوط ضغط 60/34 وتسرع بطيني!",
    "hr": 146,
    "sbp": 60,
    "dbp": 34,
    "spo2": 89,
    "rr": 18,
    "etco2": 28,
    "temp": 36.5,
    "bestDrugs": [
      "Lipid Emulsion 20%"
    ],
    "avoidDrugs": [
      "Bupivacaine",
      "Propofol"
    ],
    "correctReason": "Bupivacaine يلتصق بقنوات الصوديوم القلبية بقوة («Fast-in, Slow-out»)؛ **Lipid Emulsion 20% IV** هو الترياق الوحيد الذي يسحبه من القلب ويعكس السمية القلبية!"
  },
  {
    "id": 85,
    "category": "تخدير موضعي وألم",
    "title": "إحصار ضفيرة عضدية طويل الأمد لجراحة كتف",
    "desc": "مريض 38 سنة لجراحة منظار كتف يحتاج تسكيناً موضعياً طويل المفعول (8–12 ساعة).",
    "hr": 74,
    "sbp": 122,
    "dbp": 74,
    "spo2": 99,
    "rr": 14,
    "etco2": 36,
    "temp": 36.7,
    "bestDrugs": [
      "Bupivacaine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Atropine"
    ],
    "correctReason": "Bupivacaine (بتركيز 0.25%–0.5% تحت توجيه السونار مع التأكد من عدم الحقن الوريدي) يمنح تسكيناً موضعياً ممتداً ممتازاً لجراحة الكتف."
  },
  {
    "id": 86,
    "category": "تخدير موضعي وألم",
    "title": "تثبيط تنفسي حاد بعد جرعة زائدة من Fentanyl الوريدي",
    "desc": "مريض في PACU تلقّى Fentanyl متكرراً: تنفسه 5/دقيقة، SpO2 83%، غير مستجيب.",
    "hr": 60,
    "sbp": 102,
    "dbp": 60,
    "spo2": 83,
    "rr": 5,
    "etco2": 64,
    "temp": 36.5,
    "bestDrugs": [
      "Naloxone"
    ],
    "avoidDrugs": [
      "Fentanyl",
      "Propofol"
    ],
    "correctReason": "Naloxone IV يعكس التثبيط التنفسي الأفيوني فوراً مع ضرورة مراقبة المريض ≥ 2 ساعة تحسباً لعودة التثبيط (Renarcotization)."
  },
  {
    "id": 87,
    "category": "تخدير موضعي وألم",
    "title": "هبوط ضغط وتسرع قلب بعد جرعة تحفيز فوق الجافية (Epidural Bolus)",
    "desc": "مريض بعد 15 دقيقة من جرعة Bupivacaine فوق الجافية: الضغط 80/48 والنبض 106.",
    "hr": 106,
    "sbp": 80,
    "dbp": 48,
    "spo2": 98,
    "rr": 14,
    "etco2": 35,
    "temp": 36.6,
    "bestDrugs": [
      "Phenylephrine"
    ],
    "avoidDrugs": [
      "Bupivacaine",
      "Propofol"
    ],
    "correctReason": "الإحصار الودي فوق الجافية يوسّع الأوعية ← Phenylephrine IV يعيد المقاومة الوعائية والضغط سريعاً."
  },
  {
    "id": 88,
    "category": "تخدير موضعي وألم",
    "title": "تسكين ألم إجرائي قصير لتصريف خراج مؤلم في غرفة العمليات",
    "desc": "شاب 32 سنة يحتاج تسكيناً وتخديراً سريعاً لـ 10 دقائق لتصريف خراج.",
    "hr": 96,
    "sbp": 128,
    "dbp": 78,
    "spo2": 99,
    "rr": 16,
    "etco2": 36,
    "temp": 37.4,
    "bestDrugs": [
      "Propofol",
      "Fentanyl",
      "Ketamine"
    ],
    "avoidDrugs": [
      "Succinylcholine"
    ],
    "correctReason": "Propofol + Fentanyl (أو Ketamine) يمنحون تسكيناً وتخديراً قصيري المفعول بإفاقة سريعة ومريحة."
  },
  {
    "id": 89,
    "category": "تخدير موضعي وألم",
    "title": "تسمم عصبي مبكر بـ Bupivacaine (تشنجات فقط قبل هبوط الضغط)",
    "desc": "مريضة بعد إحصار عصبي بـ Bupivacaine بدأت بتشنجات معممة وضغطها 110/68.",
    "hr": 118,
    "sbp": 110,
    "dbp": 68,
    "spo2": 93,
    "rr": 18,
    "etco2": 38,
    "temp": 36.6,
    "bestDrugs": [
      "Lipid Emulsion 20%"
    ],
    "avoidDrugs": [
      "Bupivacaine",
      "Propofol"
    ],
    "correctReason": "توصي ASRA ببدء **Lipid Emulsion 20%** مبكراً فور ظهور العلامات العصبية الشديدة (التشنجات) لمنع تطور الحالة إلى توقف قلب بـ Bupivacaine!"
  },
  {
    "id": 90,
    "category": "تخدير موضعي وألم",
    "title": "تسكين ألم شديد لمريض مصاب بحرق دون تثبيط التنفس",
    "desc": "مريض حرق 20% يحتاج تغيير ضماد مؤلم جداً مع الحفاظ على التنفس التلقائي.",
    "hr": 112,
    "sbp": 124,
    "dbp": 74,
    "spo2": 98,
    "rr": 18,
    "etco2": 36,
    "temp": 36.9,
    "bestDrugs": [
      "Ketamine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Succinylcholine"
    ],
    "correctReason": "Ketamine يوفر تسكيناً قوياً للألم السطحي والعميق دون تثبيط مركز التنفس."
  },
  {
    "id": 91,
    "category": "إفاقة ومضاعفات",
    "title": "نقص أكسجة وارتفاع EtCO2 في PACU بعد Rocuronium دون عكس كافٍ",
    "desc": "مريض في PACU بعد جراحة بطن: SpO2 87%، تنفس متسارع سطحي، ضعف قبضة اليد.",
    "hr": 110,
    "sbp": 146,
    "dbp": 88,
    "spo2": 87,
    "rr": 26,
    "etco2": 52,
    "temp": 36.5,
    "bestDrugs": [
      "Sugammadex"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Fentanyl"
    ],
    "correctReason": "الضعف العضلي المتبقي بعد Rocuronium يُعكس فوراً بـ **Sugammadex 2 mg/kg IV**، مما يعيد قوة التنفس ويمنع الاستنشاق."
  },
  {
    "id": 92,
    "category": "إفاقة ومضاعفات",
    "title": "تثبيط تنفسي أفيوني في PACU مع حدقتين نقطيتين وRR = 5",
    "desc": "مريضة في PACU نائمة بعمق، RR 5/min، SpO2 84%، وحدقتان نقطيتان.",
    "hr": 62,
    "sbp": 106,
    "dbp": 62,
    "spo2": 84,
    "rr": 5,
    "etco2": 62,
    "temp": 36.4,
    "bestDrugs": [
      "Naloxone"
    ],
    "avoidDrugs": [
      "Fentanyl",
      "Propofol",
      "Sugammadex"
    ],
    "correctReason": "الثلاثي الكلاسيكي (خمول عميق + RR < 8 + حدقتان نقطيتان) يؤكد التثبيط الأفيوني ← **Naloxone IV** بجرعات معايرة يعيد التنفس خلال دقيقة."
  },
  {
    "id": 93,
    "category": "إفاقة ومضاعفات",
    "title": "هبوط ضغط حاد في PACU مع تسرع قلب 122 بعد نزيف داخلي أولي",
    "desc": "مريض بعد جراحة كبرى: الضغط 74/42، النبض 122، شحوب (أثناء تحضير الدم).",
    "hr": 122,
    "sbp": 74,
    "dbp": 42,
    "spo2": 95,
    "rr": 22,
    "etco2": 30,
    "temp": 36.1,
    "bestDrugs": [
      "Phenylephrine",
      "Norepinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "correctReason": "بالتوازي مع طلب الجراح ونقل الدم/السوائل، يُستخدم رافع ضغط مؤقت (Phenylephrine أو Norepinephrine) لحماية تروية الدماغ والقلب من الانهيار!"
  },
  {
    "id": 94,
    "category": "إفاقة ومضاعفات",
    "title": "تشنج حنجرة في PACU بعد نزع الأنبوب مع صرير وSpO2 80%",
    "desc": "مريض بعد نزع الأنبوب بدقيقتين: صرير شديد ثم انسداد كامل وSpO2 80%.",
    "hr": 132,
    "sbp": 148,
    "dbp": 88,
    "spo2": 80,
    "rr": 26,
    "etco2": 54,
    "temp": 36.6,
    "bestDrugs": [
      "Propofol",
      "Succinylcholine"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Atropine"
    ],
    "correctReason": "مع ضغط إيجابي بـ 100% O2، جرعة صغيرة من Propofol أو Succinylcholine تكسر التشنج الحنجري فوراً."
  },
  {
    "id": 95,
    "category": "إفاقة ومضاعفات",
    "title": "بطء قلب عرضي 40 bpm في PACU مع دوخة وهبوط ضغط 76/44",
    "desc": "مريض في PACU شعر بدوخة شديدة، النبض 40 bpm والضغط 76/44.",
    "hr": 40,
    "sbp": 76,
    "dbp": 44,
    "spo2": 97,
    "rr": 14,
    "etco2": 35,
    "temp": 36.4,
    "bestDrugs": [
      "Atropine"
    ],
    "avoidDrugs": [
      "Phenylephrine",
      "Fentanyl"
    ],
    "correctReason": "Atropine (0.5–1 mg IV) هو الخط الأول المعتمد (ACLS) لبطء القلب العرضي المصحوب بهبوط ضغط ودوخة."
  },
  {
    "id": 96,
    "category": "إفاقة ومضاعفات",
    "title": "صدمة تأقية متأخرة في PACU بعد إعطاء مسكن/مضاد وريدي",
    "desc": "مريضة في PACU ظهر لديها طفح واسع، صفير، وهبوط ضغط 64/38.",
    "hr": 136,
    "sbp": 64,
    "dbp": 38,
    "spo2": 88,
    "rr": 22,
    "etco2": 46,
    "temp": 36.6,
    "bestDrugs": [
      "Epinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Fentanyl"
    ],
    "correctReason": "Epinephrine (0.3–0.5 mg IM أو جرعات IV معايرة) هو العلاج الأول المنقذ للحياة في الصدمة التأقية."
  },
  {
    "id": 97,
    "category": "إفاقة ومضاعفات",
    "title": "ارتفاع ضغط وألم شديد 9/10 في PACU بعد جراحة صدر",
    "desc": "مريض في الإفاقة يصرخ من ألم 9/10، ضغطه 176/100 ونبضه 114.",
    "hr": 114,
    "sbp": 176,
    "dbp": 100,
    "spo2": 97,
    "rr": 22,
    "etco2": 36,
    "temp": 36.6,
    "bestDrugs": [
      "Fentanyl"
    ],
    "avoidDrugs": [
      "Naloxone",
      "Ephedrine"
    ],
    "correctReason": "Fentanyl IV بجرعات معايرة يسيطر على الألم الحاد سريعاً ويعيد الضغط والنبض للطبيعي."
  },
  {
    "id": 98,
    "category": "إفاقة ومضاعفات",
    "title": "ارتفاع حرارة متأخر (39.8°C) وEtCO2 = 64 في PACU بعد Sevoflurane",
    "desc": "مريض في PACU بعد جراحة تحت Sevoflurane: حرارة 39.8°C، نبض 142، وتصلب عضلي!",
    "hr": 142,
    "sbp": 128,
    "dbp": 78,
    "spo2": 92,
    "rr": 24,
    "etco2": 64,
    "temp": 39.8,
    "bestDrugs": [
      "Dantrolene"
    ],
    "avoidDrugs": [
      "Sevoflurane",
      "Succinylcholine"
    ],
    "correctReason": "قد يظهر فرط الحرارة الخبيث (MH) متأخراً في PACU ← **Dantrolene 2.5 mg/kg IV** فوراً مع تبريد و100% O2!"
  },
  {
    "id": 99,
    "category": "إفاقة ومضاعفات",
    "title": "تسمم متأخر بـ Bupivacaine في PACU بعد إحصار مستمر",
    "desc": "مريض في PACU على تسريب Bupivacaine: تشوش ذهني، تشنج، وهبوط ضغط 72/40.",
    "hr": 124,
    "sbp": 72,
    "dbp": 40,
    "spo2": 92,
    "rr": 18,
    "etco2": 32,
    "temp": 36.5,
    "bestDrugs": [
      "Lipid Emulsion 20%"
    ],
    "avoidDrugs": [
      "Bupivacaine",
      "Propofol"
    ],
    "correctReason": "أوقف تسريب Bupivacaine فوراً وأعطِ **Lipid Emulsion 20% IV** وفق بروتوكول ASRA لعكس LAST!"
  },
  {
    "id": 100,
    "category": "إفاقة ومضاعفات",
    "title": "توقف قلب مفاجئ في PACU بسبب انصمام رئوي كتلي / نزيف",
    "desc": "فقدان نبض مفاجئ في PACU وبدء CPR فوري.",
    "hr": 30,
    "sbp": 45,
    "dbp": 25,
    "spo2": 76,
    "rr": 10,
    "etco2": 14,
    "temp": 36.3,
    "bestDrugs": [
      "Epinephrine"
    ],
    "avoidDrugs": [
      "Propofol",
      "Bupivacaine"
    ],
    "correctReason": "Epinephrine (1 mg IV كل 3–5 دقائق) مع CPR عالي الجودة وعلاج السبب القابل للعكس (5Hs & 5Ts) هو بروتوكول ACLS المنقذ للحياة."
  }
];
