// Course 7 Extra: 20 Additional Authentic Midwifery & Obstetrics Simulators (Total = 30 Simulators)
const List<Map<String, dynamic>> kMidwiferyExtraCtgPatterns = [
  {
    "id": "late_decel",
    "name": "11. Preeclampsia with Severe Features (34w)",
    "category": "Category II — تسمم حمل شديد",
    "fhr_baseline": 146,
    "variability": "Minimal (4 bpm)",
    "toco_freq": "3 / 10 min",
    "maternal": {
      "bp": "172/112",
      "hr": 98,
      "spo2": 96,
      "temp": 37.0,
      "rr": 20
    },
    "diagnosis": "تسمم حمل بسمات شديدة (Severe Preeclampsia — BP ≥ 160/110)",
    "workup": "CBC (صفائح < 100k)، LFTs (AST/ALT)، Creatinine (> 1.1)، Urine P/C Ratio، LDH/Uric Acid، سونار Doppler للجنين",
    "medications": "MgSO4 (4–6g IV Loading ثم 1–2g/hr) + Labetalol 20 mg IV (أو Nifedipine 10–20 mg PO) لخفض BP < 160/110 + Betamethasone 12 mg IM إذا < 34w",
    "physiology": "تضيق وعائي معمم وأذية بطانية تسبب نقص تروية مشيمية (Late Decels) وخطر نزيف دماغي أو ارتعاج (Eclampsia).",
    "first_action": "بدء MgSO4 وخافض الضغط الوريدي فوراً + Left Lateral + مراقبة المنعكسات والتنفس وإدرار البول.",
    "delivery_decision": "Delivery at ≥ 34w بعد استقرار الأم (فوراً إذا تدهورت الأم أو الجنين)"
  },
  {
    "id": "cat3_emergency",
    "name": "12. Eclampsia Seizure during Labor",
    "category": "Category III — طوارئ ارتعاج",
    "fhr_baseline": 98,
    "variability": "Minimal (3 bpm)",
    "toco_freq": "5 / 10 min",
    "maternal": {
      "bp": "184/118",
      "hr": 124,
      "spo2": 90,
      "temp": 37.3,
      "rr": 24
    },
    "diagnosis": "نوبة ارتعاج (Eclampsia) مع تباطؤ نبض الجنين أثناء النوبة",
    "workup": "ABCDE فوري، CBC + صفائح، LFTs/Cr/Coagulation (استبعاد HELLP/DIC)، ABG، تقييم وعي الأم بعد النوبة",
    "medications": "MgSO4 4–6g IV خلال 15–20 د ثم 2g/hr (الترياق: Calcium Gluconate 1g IV) + Labetalol IV / Hydralazine IV + أكسجين 100%",
    "physiology": "التشنج يسبب نقص أكسجة أمومي مؤقت وتباطؤ FHR؛ استقرار الأم وإيقاف التشنج يعيد نبض الجنين خلال دقائق.",
    "first_action": "وضعية الجانب الأيسر، حماية مجرى الهواء، أكسجين، وإعطاء MgSO4 IV فوراً — لا تدفع للقيصرية أثناء النوبة قبل استقرار الأم!",
    "delivery_decision": "Expedited Delivery بعد استقرار الأم وتوقف النوبة"
  },
  {
    "id": "late_decel",
    "name": "13. HELLP Syndrome (32w)",
    "category": "Category II/III — متلازمة HELLP",
    "fhr_baseline": 152,
    "variability": "Minimal (4 bpm)",
    "toco_freq": "2 / 10 min",
    "maternal": {
      "bp": "164/106",
      "hr": 106,
      "spo2": 96,
      "temp": 37.1,
      "rr": 22
    },
    "diagnosis": "متلازمة HELLP (انحلال دم + ارتفاع أنزيمات الكبد + صفائح 62,000)",
    "workup": "CBC + Peripheral Smear (Schistocytes)، LDH > 600، AST/ALT ≥ 2×، Bilirubin، PT/INR/Fibrinogen، Type & Crossmatch",
    "medications": "MgSO4 IV + Labetalol/Nifedipine + نقل صفائح دموية إذا Plt < 50,000 قبل القيصرية + Betamethasone إذا كانت مستقرة < 34w",
    "physiology": "اعتلال أوعية دقيقة خثاري يسبب انحلال دم وأذية كبدية حادة وخطر تمزق الكبد (ألم شرسوفي/أعلى أيمن).",
    "first_action": "تثبيت الضغط وإعطاء MgSO4 وتحويل فوري لمركز عناية ثالثية مع تحضير الدم والصفائح.",
    "delivery_decision": "Prompt Delivery بعد الاستقرار (العلاج الشافي الوحيد)"
  },
  {
    "id": "tachycardia",
    "name": "14. Postpartum Hemorrhage (PPH — Uterine Atony)",
    "category": "طوارئ نزيف — Tone 70%",
    "fhr_baseline": 140,
    "variability": "Postpartum (Mother Monitor)",
    "toco_freq": "Boggy Uterus",
    "maternal": {
      "bp": "82/48",
      "hr": 134,
      "spo2": 93,
      "temp": 36.6,
      "rr": 26
    },
    "diagnosis": "نزيف حاد ما بعد الولادة بسبب رخاوة الرحم (PPH — 1100 mL)",
    "workup": "CBC، Type & Crossmatch، Coagulation Profile (PT/aPTT/Fibrinogen)، حساب Shock Index (HR÷SBP ≥ 1.0)",
    "medications": "Oxytocin 10 IU IM + 40 IU IV + Tranexamic Acid 1g IV + Ergometrine 0.2 mg IM (إن لم يكن BP مرتفعاً) + Carboprost 250 mcg IM + Misoprostol 800 mcg",
    "physiology": "فشل انقباض الألياف العضلية للرحم يترك الأوعية الحلزونية مفتوحة مما يسبب نزيفاً صاعقاً (70% من حالات PPH).",
    "first_action": "تدليك الرحم بكلتا اليدين (Bimanual Massage) + خطان وريديان 16G + Oxytocin + TXA 1g IV ← ثم Bakri Balloon.",
    "delivery_decision": "Bakri Balloon / B-Lynch / MTP (1:1:1) عند استمرار النزيف"
  },
  {
    "id": "bradycardia",
    "name": "15. Placenta Abruption (Woody Uterus)",
    "category": "Category III — انفصال مشيمة",
    "fhr_baseline": 90,
    "variability": "Minimal (3 bpm)",
    "toco_freq": "6 / 10 min (Tetanic)",
    "maternal": {
      "bp": "88/54",
      "hr": 128,
      "spo2": 94,
      "temp": 36.8,
      "rr": 24
    },
    "diagnosis": "انفصال مشيمة مبكر شديد (Severe Placenta Abruption)",
    "workup": "CBC، Type & Crossmatch (4 وحدات دم)، Fibrinogen (< 200 ينذر بـ DIC!)، PT/aPTT، Kleihauer-Betke للأم Rh-",
    "medications": "إنعاش سوائل ودم (PRBC/FFP/Cryoprecipitate) + Anti-D 300 mcg IM للأم Rh-Negative",
    "physiology": "انفصال المشيمة يقطع الأكسجة عن الجنين ويحرر الثرومبوبلاستين مسبباً استهلاك عوامل التخثر (DIC).",
    "first_action": "خطان وريديان واسعان + نقل دم مبكر + مراقبة DIC + تحضير غرفة العمليات فوراً.",
    "delivery_decision": "STAT C-Section فوري (إذا كان الجنين حياً)"
  },
  {
    "id": "normal",
    "name": "16. Placenta Previa with Painless Bleeding (33w)",
    "category": "نزيف غير مؤلم — NO PV!",
    "fhr_baseline": 144,
    "variability": "Moderate (12 bpm)",
    "toco_freq": "1 / 10 min",
    "maternal": {
      "bp": "110/68",
      "hr": 98,
      "spo2": 98,
      "temp": 36.9,
      "rr": 18
    },
    "diagnosis": "مشيمة منزاحة مركزية مع نزيف غير مؤلم (Placenta Previa)",
    "workup": "سونار بطني/مهبلي حذر لتأكيد موقع المشيمة (ممنوع الفحص الإصبعي PV!)، CBC، Type & Screen، فحص Rh",
    "medications": "Betamethasone 12 mg IM × 2 (24–34w) + Anti-D للأم Rh- + سوائل/دم عند الحاجة",
    "physiology": "تغطية المشيمة لعنق الرحم تؤدي لنزيف أحمر فاتح غير مؤلم عند تمدد القطعة السفلية.",
    "first_action": "وضع لوحة (NO PV!) + خطان وريديان + مراقبة الأم والجنين وسونار لتحديد الخطة.",
    "delivery_decision": "Scheduled C-Section at 36–37w (أو STAT C-Section إذا اشتد النزيف)"
  },
  {
    "id": "bradycardia",
    "name": "17. Umbilical Cord Prolapse after ROM",
    "category": "Category III — تدلي الحبل السري",
    "fhr_baseline": 80,
    "variability": "Minimal (2 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "118/74",
      "hr": 106,
      "spo2": 98,
      "temp": 36.9,
      "rr": 22
    },
    "diagnosis": "تدلي الحبل السري الصريح (Overt Umbilical Cord Prolapse)",
    "workup": "فحص مهبلي فوري لتأكيد النبض في الحبل وعدم إخراجه أو ضغطه، تقييم توسع عنق الرحم",
    "medications": "إيقاف Oxytocin + Terbutaline 0.25 mg SC لإرخاء الرحم أثناء النقل + ملء المثانة بـ 500 mL Saline إذا تأخرت العملية",
    "physiology": "انضغاط الحبل السري بين رأس الجنين والحوض يقطع الأكسجة تماماً ويسبب وفاة الجنين خلال دقائق.",
    "first_action": "رفع الجزء المتقدم بيدك داخل المهبل دون توقف + وضعية Knee-Chest/Trendelenburg + تفعيل STAT C-Section.",
    "delivery_decision": "Category 1 STAT C-Section (خلال < 15–30 دقيقة)"
  },
  {
    "id": "variable_decel",
    "name": "18. Shoulder Dystocia (Turtle Sign)",
    "category": "طوارئ ميكانيكية — HELPERR",
    "fhr_baseline": 122,
    "variability": "Moderate (8 bpm)",
    "toco_freq": "5 / 10 min",
    "maternal": {
      "bp": "128/80",
      "hr": 112,
      "spo2": 97,
      "temp": 37.0,
      "rr": 24
    },
    "diagnosis": "عسر ولادة الكتفين (Shoulder Dystocia — علامة السلحفاة)",
    "workup": "توثيق وقت ولادة الرأس بالثواني، فحص المولود بعد الولادة لاستبعاد كسر الترقوة وأذية Erb's Palsy، فحص الأم لـ PPH",
    "medications": "تحضير Oxytocin 10 IU IM + TXA 1g IV لاحتمال PPH بعد المناورات + فريق NRP جاهز للوليد",
    "physiology": "انحشار الكتف الأمامي خلف الارتفاق العاني؛ الضغط فوق قاع الرحم (Fundal Pressure) ممنوع قطعياً!",
    "first_action": "استدعاء المساعدة + McRoberts Maneuver + Suprapubic Pressure ← ثم Woods/Rubin/Posterior Arm.",
    "delivery_decision": "Immediate Vaginal Rescue Maneuvers (HELPERR) — توثيق كل ثانية"
  },
  {
    "id": "tachycardia",
    "name": "19. Chorioamnionitis (Intraamniotic Infection)",
    "category": "Category II — عدوى داخل الرحم",
    "fhr_baseline": 178,
    "variability": "Moderate (8 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "108/66",
      "hr": 118,
      "spo2": 97,
      "temp": 39.1,
      "rr": 22
    },
    "diagnosis": "التهاب المشيماء والسلى (Chorioamnionitis)",
    "workup": "CBC (WBC > 15,000)، مزارع دم إذا وُجد إنتان، فحص السائل الأمنيوسي (رائحة كريهة) وألم الرحم",
    "medications": "Ampicillin 2g IV كل 6 ساعات + Gentamicin 5 mg/kg IV كل 24 ساعة (+ Clindamycin 900 mg IV إذا أُجريت قيصرية) + Acetaminophen 1g IV",
    "physiology": "عدوى صاعدة بعد تمزق الأغشية تسبب حمى أمومية وتسرعاً جنينياً وخطر إنتان وليدي ورخاوة رحم (PPH).",
    "first_action": "بدء المضادات الحيوية الوريدية وخافض الحرارة والسوائل فوراً وإبلاغ فريق حديثي الولادة.",
    "delivery_decision": "Proceed to Delivery (التوليد المهبلي مفضل ما لم يوجد استطباب للقيصرية)"
  },
  {
    "id": "bradycardia",
    "name": "20. Uterine Rupture (VBAC Emergency)",
    "category": "Category III — تمزق الرحم",
    "fhr_baseline": 76,
    "variability": "Absent (0 bpm)",
    "toco_freq": "Loss of Tone!",
    "maternal": {
      "bp": "74/44",
      "hr": 140,
      "spo2": 92,
      "temp": 36.5,
      "rr": 28
    },
    "diagnosis": "تمزق الرحم أثناء محاولة ولادة مهبلية بعد قيصرية (Uterine Rupture — VBAC)",
    "workup": "فحص سريري فوري (فقدان نزول الرأس Loss of Station + ألم بطني حاد + اختفاء الانقباضات + نزيف)، CBC، Type & Crossmatch",
    "medications": "إيقاف Oxytocin فوراً + إنعاش دموي كتلي MTP (1:1:1) + سوائل سريعة + تحضير تخدير عام عاجل",
    "physiology": "انفتاح ندبة القيصرية السابقة يؤدي لخروج الجنين للبطن ونزيف داخلي صاعق يهدد حياة الأم والجنين.",
    "first_action": "إعلان طوارئ قصوى (Code OB) + خطان وريديان 16G + نقل فوري لغرفة العمليات.",
    "delivery_decision": "Immediate Emergency Laparotomy & STAT C-Section"
  },
  {
    "id": "normal",
    "name": "21. Preterm Labor at 30 Weeks",
    "category": "مخاض مبكر — 30 أسبوعاً",
    "fhr_baseline": 148,
    "variability": "Moderate (10 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "114/72",
      "hr": 88,
      "spo2": 99,
      "temp": 36.9,
      "rr": 18
    },
    "diagnosis": "مخاض مبكر حقيقي في الأسبوع 30 (Preterm Labor < 32w)",
    "workup": "فحص منظار مهبلي (استبعاد ROM)، مسحة GBS، تحليل ومزرعة بول، سونار طول عنق الرحم (< 25 mm) ووزن الجنين",
    "medications": "1) Betamethasone 12 mg IM كل 24س × 2 | 2) Nifedipine 20 mg PO (Tocolysis لـ 48 ساعة) | 3) MgSO4 IV لحماية دماغ الجنين (< 32w) | 4) Penicillin G لـ GBS",
    "physiology": "تأخير الولادة 48 ساعة يتيح لـ Betamethasone إنضاج رئة الخديج ولـ MgSO4 حماية دماغه من الشلل الدماغي.",
    "first_action": "بدء حزمة الخداج الثلاثية (Steroids + Tocolysis + MgSO4 Neuroprotection) وتحويل لمركز به NICU.",
    "delivery_decision": "Delay 48h if safe — NICU team ready at delivery"
  },
  {
    "id": "sinusoidal",
    "name": "22. Vasa Previa Rupture (Fetal Exsanguination)",
    "category": "Category III — نزيف جنيني صاعق",
    "fhr_baseline": 94,
    "variability": "Absent (Sinusoidal)",
    "toco_freq": "3 / 10 min",
    "maternal": {
      "bp": "118/74",
      "hr": 94,
      "spo2": 99,
      "temp": 36.8,
      "rr": 18
    },
    "diagnosis": "تمزق أوعية متقدمة (Ruptured Vasa Previa — نزيف دم جنيني)",
    "workup": "لا تضيع الوقت في اختبار Apt! الترابط بين تمزق الأغشية + النزيف + هبوط FHR الحاد كافٍ للقيصرية الفورية",
    "medications": "تحضير دم O-Negative للوليد (10–20 mL/kg) + فريق NRP كامل بانتظار الوليد",
    "physiology": "أوعية الجنين غير المحمية تعبر فوق عنق الرحم؛ تمزقها ينزف كامل دم الجنين (~250 mL) خلال دقائق!",
    "first_action": "إعلان STAT C-Section خلال دقائق وتنبيه طبيب حديثي الولادة لتجهيز نقل دم فوري للوليد.",
    "delivery_decision": "Immediate Crash C-Section (كل دقيقة حاسمة!)"
  },
  {
    "id": "tachycardia",
    "name": "23. Gestational Diabetes (GDM) — Intrapartum Hyperglycemia",
    "category": "مراقبة سكر أثناء المخاض",
    "fhr_baseline": 164,
    "variability": "Moderate (10 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "126/78",
      "hr": 94,
      "spo2": 98,
      "temp": 37.0,
      "rr": 18
    },
    "diagnosis": "ارتفاع سكر دم الأم أثناء المخاض (Intrapartum Hyperglycemia 215 mg/dL)",
    "workup": "فحص سكر دم الأم كل 1–2 ساعة أثناء المخاض النشط (الهدف 70–110 mg/dL)، تقدير وزن الجنين (Macrosomia)",
    "medications": "Regular Insulin IV Infusion حسب البروتوكول للحفاظ على سكر 70–110 mg/dL + فحص سكر الوليد بعد 30–60 دقيقة من الولادة",
    "physiology": "ارتفاع سكر الأم أثناء المخاض يحفز بنكرياس الجنين لإفراز إنسولين زائد، مما يسبب هبوط سكر حاداً للوليد فور الولادة!",
    "first_action": "ضبط سكر الأم بالإنسولين الوريدي ومراقبة علامات Macrosomia (خطر Shoulder Dystocia).",
    "delivery_decision": "Continue Labor with strict glucose control (C-section if EFW ≥ 4.5 kg)"
  },
  {
    "id": "bradycardia",
    "name": "24. Amniotic Fluid Embolism (AFE — Catastrophic Collapse)",
    "category": "Category III — انصمام سائل أمنيوسي",
    "fhr_baseline": 70,
    "variability": "Absent (0 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "62/36",
      "hr": 146,
      "spo2": 76,
      "temp": 36.7,
      "rr": 34
    },
    "diagnosis": "انصمام السائل الأمنيوسي (Amniotic Fluid Embolism — AFE)",
    "workup": "تشخيص سريري باستبعاد الأسباب الأخرى: هبوط أكسجة مفاجئ + صدمة + DIC شديد (Fibrinogen < 100، PT/aPTT مطوّل)",
    "medications": "دعم ACLS فوري (تنبيب + O2 100%) + Norepinephrine/Epinephrine + بروتوكول A-OK (Atropine + Ondansetron + Ketorolac) + MTP (1:1:1) + TXA 1g IV",
    "physiology": "دخول السائل الأمنيوسي لدورة الأم يسبب تضيقاً رئوياً حاداً وفشل بطين أيمن وتخثراً منتشراً داخل الأوعية (DIC).",
    "first_action": "تفعيل Code Blue + Code OB، إنعاش الأم (ABCDE) وإزاحة الرحم لليسار، وPerimortem C-Section خلال 4 دقائق عند توقف القلب!",
    "delivery_decision": "Immediate Delivery / Perimortem C-Section (قاعدة 4 دقائق)"
  },
  {
    "id": "normal",
    "name": "25. Rh-Negative Mother — Postpartum Anti-D Protocol",
    "category": "وقاية Rh — Anti-D",
    "fhr_baseline": 138,
    "variability": "Moderate (12 bpm)",
    "toco_freq": "Postpartum",
    "maternal": {
      "bp": "116/74",
      "hr": 80,
      "spo2": 99,
      "temp": 36.8,
      "rr": 16
    },
    "diagnosis": "أم Rh-Negative ولدت طفلاً Rh-Positive (وقاية Anti-D)",
    "workup": "فحص فصيلة دم الحبل السري للوليد (Rh+)، اختبار Coombs المباشر للوليد، اختبار Rosette/Kleihauer-Betke لحساب النزيف الجنيني-الأمومي",
    "medications": "Rho(D) Immune Globulin (Anti-D) 300 mcg IM خلال 72 ساعة من الولادة (جرعة إضافية إذا زاد النزيف الجنيني > 30 mL)",
    "physiology": "تمنع حقنة Anti-D تحسس جهاز مناعة الأم وتكوين أجسام مضادة قد تسبب انحلال دم قاتل (Hydrops Fetalis) في الحمل القادم.",
    "first_action": "تأكيد فصيلة الوليد وإعطاء Anti-D 300 mcg IM وتوثيق رقم التشغيلة قبل خروج الأم.",
    "delivery_decision": "Postpartum Prophylaxis Completed ✓"
  },
  {
    "id": "tachycardia",
    "name": "26. Postpartum Endometritis / Maternal Sepsis",
    "category": "إنتان نفاسي — Sepsis",
    "fhr_baseline": 140,
    "variability": "Postpartum (Day 3)",
    "toco_freq": "Tender Uterus",
    "maternal": {
      "bp": "88/54",
      "hr": 124,
      "spo2": 95,
      "temp": 39.4,
      "rr": 24
    },
    "diagnosis": "التهاب بطانة الرحم النفاسي مع إنتان (Postpartum Endometritis)",
    "workup": "مزارع دم × 2، CBC، Lactate، تحليل بول، سونار حوض (استبعاد بقايا مشيمة Retained Products)",
    "medications": "Clindamycin 900 mg IV كل 8س + Gentamicin 5 mg/kg IV كل 24س (+ Ampicillin إذا لم تتحسن خلال 48س) + سوائل 30 mL/kg IV",
    "physiology": "عدوى متعددة الجراثيم (هوائية ولاهوائية) في بطانة الرحم خاصة بعد القيصرية الطارئة وتمزق الأغشية المطوّل.",
    "first_action": "تطبيق حزمة الإنتان خلال ساعة (مزارع + مضادات حيوية وريدية + سوائل + لاكتات).",
    "delivery_decision": "IV Antibiotics حتى زوال الحمى لمدة 24–48 ساعة"
  },
  {
    "id": "normal",
    "name": "27. Neonatal Resuscitation (NRP — Apgar 4, HR 54)",
    "category": "طوارئ حديثي الولادة — NRP",
    "fhr_baseline": 54,
    "variability": "Newborn HR < 60!",
    "toco_freq": "Post-Delivery",
    "maternal": {
      "bp": "118/74",
      "hr": 86,
      "spo2": 99,
      "temp": 36.8,
      "rr": 16
    },
    "diagnosis": "اختناق وليدي حاد (Neonatal Asphyxia — HR 54 bpm رغم PPV)",
    "workup": "تقييم التنفس وHR عبر ECG الوليد + Pulse Oximetry في اليد اليمنى (Pre-ductal SpO2)، فحص غازات الحبل السري",
    "medications": "O2 100% + تنبيب رغامي + ضغطات صدر 3:1 (90 ضغطة + 30 نفس/د) + Epinephrine IV (0.01–0.03 mg/kg عبر الوريد السري UV) + Normal Saline 10 mL/kg عند الصدمة",
    "physiology": "استمرار HR < 60 بعد 30 ثانية من PPV الفعّالة (التي ترفع الصدر بعد MR. SOPA) يستدعي ضغطات الصدر وإيبينيفرين.",
    "first_action": "تطبيق MR. SOPA وتأكيد ارتفاع الصدر ← بدء ضغطات الصدر 3:1 + أكسجين 100% + تحضير Epinephrine UV.",
    "delivery_decision": "NICU Admission & Therapeutic Hypothermia Assessment"
  },
  {
    "id": "tachycardia",
    "name": "28. Acute Mastitis vs Breast Abscess (Postpartum)",
    "category": "رعاية ما بعد الولادة",
    "fhr_baseline": 136,
    "variability": "Postpartum (Day 14)",
    "toco_freq": "Breast Care",
    "maternal": {
      "bp": "114/72",
      "hr": 106,
      "spo2": 99,
      "temp": 38.9,
      "rr": 18
    },
    "diagnosis": "التهاب ثدي حاد (Acute Lactational Mastitis — S. aureus)",
    "workup": "فحص سريري للثدي (احمرار مثلثي وألم؛ استبعاد كتلة متموجة Fluctuant = خراج يحتاج سونار وتصريف!)",
    "medications": "Dicloxacillin 500 mg PO كل 6س أو Cephalexin 500 mg (أو Clindamycin في MRSA) لمدة 10–14 يوماً + Ibuprofen للتسكين",
    "physiology": "ركود الحليب مع شقوق الحلمة يسمح بدخول المكورات العنقودية؛ استمرار الرضاعة وتفريغ الثدي أساسي للشفاء!",
    "first_action": "بدء المضاد الحيوي وتشجيع استمرار الرضاعة الطبيعية والكمادات الدافئة قبل الرضاعة والباردة بعدها.",
    "delivery_decision": "Outpatient Antibiotics + Continue Breastfeeding"
  },
  {
    "id": "normal",
    "name": "29. Postpartum Depression vs Psychosis (EPDS 18)",
    "category": "الصحة النفسية النفاسية",
    "fhr_baseline": 138,
    "variability": "Postpartum (Week 3)",
    "toco_freq": "Mental Health",
    "maternal": {
      "bp": "118/74",
      "hr": 92,
      "spo2": 99,
      "temp": 36.8,
      "rr": 18
    },
    "diagnosis": "اكتئاب حاد ما بعد الولادة / اشتباه ذهان نفاسي (EPDS = 18)",
    "workup": "مقياس Edinburgh (EPDS ≥ 13)، استبعاد أسباب عضوية (TSH، CBC لفقر الدم)، تقييم خطر إيذاء النفس أو الوليد",
    "medications": "في PPD: Sertraline (آمن مع الرضاعة!) + علاج نفسي CBT | في Postpartum Psychosis: تنويم طارئ + مضادات ذهان وحماية الوليد",
    "physiology": "الهبوط الحاد في الإستروجين والبروجستيرون مع الحرمان من النوم يحفّز اضطرابات المزاج النفاسية.",
    "first_action": "تقييم السلامة الفورية للأم والوليد، عدم ترك الأم وحدها إذا وُجدت هلوسات، وتحويل عاجل للطب النفسي.",
    "delivery_decision": "Urgent Psychiatric Evaluation & Safety Plan"
  },
  {
    "id": "variable_decel",
    "name": "30. Twin Delivery — Second Twin Distress (TTTS/Malpresentation)",
    "category": "ولادة توأم — طوارئ التوأم الثاني",
    "fhr_baseline": 118,
    "variability": "Moderate (8 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "120/76",
      "hr": 98,
      "spo2": 98,
      "temp": 36.9,
      "rr": 20
    },
    "diagnosis": "ضائقة التوأم الثاني بعد ولادة التوأم الأول (Twin B Variable Decels)",
    "workup": "سونار فوري عند السرير لتحديد وضعية التوأم الثاني (رأسي أم مقعدي/معترض)، مراقبة CTG مستمرة لـ Twin B",
    "medications": "Oxytocin Infusion حسب الحاجة إذا توقفت الانقباضات + تجهيز Nitroglycerin IV إذا احتيج لإرخاء الرحم للتدوير الداخلي + تحضير أدوية PPH",
    "physiology": "بعد ولادة التوأم الأول ينكمش الرحم مما قد يسبب انفصال مشيمة جزئياً أو تدلي حبل سري أو تغيّر وضعية التوأم الثاني.",
    "first_action": "سونار فوري لتأكيد الوضعية ومراقبة FHR المستمرة وتجهيز غرفة العمليات والـ NRP لتوأمين.",
    "delivery_decision": "Guided Vaginal Delivery / Breech Extraction / Emergency C-Section"
  }
];
