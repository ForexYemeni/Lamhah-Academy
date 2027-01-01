// Extra 20 Intrapartum Fetal CTG Clinical Scenarios (Total 30 CTG Scenarios)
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
    "id": "late_decel",
    "name": "14. Uterine Tachysystole with Recurrent Late Decelerations",
    "category": "Category II/III — فرط تنبيه رحمي",
    "fhr_baseline": 152,
    "variability": "Minimal (4 bpm)",
    "toco_freq": "7 / 10 min (Tachysystole)",
    "maternal": {
      "bp": "116/72",
      "hr": 94,
      "spo2": 98,
      "temp": 36.8,
      "rr": 20
    },
    "diagnosis": "فرط تنبيه رحمي (> 5 انقباضات/10د) مع تباطؤ متأخر متكرر أثناء تسريب Oxytocin",
    "workup": "تقييم فوري لمعدل تسريب Oxytocin، فحص مهبلي (PV) لتقييم التقدم واستبعاد Cord Prolapse",
    "medications": "إيقاف Oxytocin فوراً + بلعة 500 mL Ringer's Lactate + Terbutaline 0.25 mg SC لإرخاء الرحم",
    "physiology": "تقارب الانقباضات (> 5/10د) يمنع استعادة التروية الدموية عبر الشرايين اللولبية المشيمية ويسبب نقص أكسجة جنيني.",
    "first_action": "إيقاف Oxytocin فوراً + وضعية الجانب الأيسر (Left Lateral) + سوائل وريدية + Terbutaline 0.25 mg SC.",
    "delivery_decision": "مراقبة الاستجابة خلال 10–15 دقيقة؛ STAT C-Section إذا استمر التدهور"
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
    "name": "25. Normal Fetal Sleep Cycle (Transient Minimal Variability)",
    "category": "Category II مؤقت — نوم الجنين",
    "fhr_baseline": 136,
    "variability": "Minimal (4 bpm — 25 min)",
    "toco_freq": "3 / 10 min",
    "maternal": {
      "bp": "114/70",
      "hr": 82,
      "spo2": 99,
      "temp": 36.7,
      "rr": 16
    },
    "diagnosis": "دورة نوم جنيني طبيعية (Fetal Quiet Sleep — تستمر عادةً 20–40 دقيقة بدون تباطؤات)",
    "workup": "مراجعة التاريخ الدوائي (هل أخذت الأم أفيونات أو MgSO4؟)، مراقبة مستمرة لـ 20 دقيقة إضافية",
    "medications": "لا حاجة لأي دواء — طمأنة الأم وترطيب فموي وتغيير الوضعية",
    "physiology": "يمر الجنين الطبيعي بدورات نوم هادئ (20–40 دقيقة) ينخفض فيها التقلب مؤقتاً ثم يعود Moderate مع Accelerations.",
    "first_action": "تغيير وضعية الأم + تحفيز لطيف/مراقبة مستمرة حتى 40 دقيقة للتأكد من عودة Moderate Variability.",
    "delivery_decision": "متابعة المخاض الطبيعي (التدخل فقط إذا استمر Minimal > 40–50 دقيقة أو ظهرت Decelerations)"
  },
  {
    "id": "tachycardia",
    "name": "26. Maternal Fever & Intrapartum Fetal Tachycardia",
    "category": "Category II — حمى أمومية / تسرع جنيني",
    "fhr_baseline": 176,
    "variability": "Moderate (8 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "112/68",
      "hr": 116,
      "spo2": 98,
      "temp": 38.6,
      "rr": 22
    },
    "diagnosis": "تسرع قلب الجنين الثانوي لحمى الأم (اشتباه التهاب السلى والمشيمة Chorioamnionitis)",
    "workup": "قياس حرارة الأم، فحص إيلام الرحم ورائحة السائل الأمنيوسي، CBC، مزارع دم عند اللزوم",
    "medications": "Paracetamol 1 g IV لخفض الحرارة + سوائل وريدية + Ampicillin 2 g IV q6h + Gentamicin 5 mg/kg IV q24h",
    "physiology": "ارتفاع حرارة الأم يزيد معدل الأيض الجنيني واستهلاك الأكسجين ويرفع FHR بنحو 10–15 bpm لكل درجة مئوية.",
    "first_action": "خفض حرارة الأم بـ Paracetamol IV + سوائل وريدية + بدء المضادات الحيوية الوريدية وإبلاغ طبيب التوليد والأطفال.",
    "delivery_decision": "إتمام الولادة المهبلية إن أمكن (ليست استطباباً للقيصرية وحدها) مع تحضير فريق NRP"
  },
  {
    "id": "prolonged_decel",
    "name": "27. Epidural-Induced Maternal Hypotension (Prolonged Decel)",
    "category": "Category II/III — هبوط ضغط بعد الإيبيدورال",
    "fhr_baseline": 138,
    "variability": "Moderate (10 bpm before decel)",
    "toco_freq": "3 / 10 min",
    "maternal": {
      "bp": "78/46",
      "hr": 118,
      "spo2": 98,
      "temp": 36.8,
      "rr": 20
    },
    "diagnosis": "تباطؤ مطوّل (3 دقائق إلى 85 bpm) نتيجة هبوط ضغط الأم الحاد بعد جرعة Epidural",
    "workup": "قياس فوري لضغط الأم كل دقيقتين، استبعاد انضغاط الوريد الأجوف السفلي أو تدلي الحبل السري بـ PV",
    "medications": "بلعة سريعة 500–1000 mL Crystalloid IV + Phenylephrine 50–100 mcg IV أو Ephedrine 5–10 mg IV (بواسطة طبيب التخدير)",
    "physiology": "الإحصار الودي من Epidural يوسع الأوعية الدموية ويخفض ضغط الأم فتقل التروية المشيمية مؤقتاً.",
    "first_action": "وضعية الجانب الأيسر الكامل + بلعة سوائل وريدية سريعة + استدعاء طبيب التخدير لإعطاء رافع ضغط.",
    "delivery_decision": "غالباً يعود FHR للطبيعي خلال دقائق بعد تصحيح ضغط الأم؛ قيصرية طارئة فقط إذا فشل التعافي"
  },
  {
    "id": "variable_decel",
    "name": "28. Post-Term Oligohydramnios (Recurrent Variable Decels)",
    "category": "Category II — قلة السائل الأمنيوسي",
    "fhr_baseline": 142,
    "variability": "Moderate (9 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "120/76",
      "hr": 88,
      "spo2": 99,
      "temp": 36.8,
      "rr": 18
    },
    "diagnosis": "تباطؤات متغيرة متكررة وعميقة في حمل متجاوز الموعد (41+4w) مع قلة السائل الأمنيوسي (AFI < 5 cm)",
    "workup": "فحص PV لاستبعاد تدلي الحبل السري، تقييم وجود العقي (Meconium)، متابعة Variability",
    "medications": "إيقاف Oxytocin + تغيير الوضعية المتكرر + التفكير في Amnioinfusion (بإشراف طبيب التوليد)",
    "physiology": "نقص السائل الأمنيوسي يزيل الوسادة الواقية حول الحبل السري فينضغط مع كل انقباضة رحمية.",
    "first_action": "تغيير وضعية الأم (الجانب الأيمن/الأيسر/Knee-Chest) + فحص PV + إيقاف Oxytocin وإبلاغ الطبيب.",
    "delivery_decision": "مراقبة لصيقة أو Amnioinfusion؛ ولادة عاجلة إذا فُقدت Variability أو تحوّل لـ Category III"
  },
  {
    "id": "absent_var",
    "name": "29. Marked / Saltatory Variability (> 25 bpm — Acute Hypoxia)",
    "category": "Category II/III — تقلب مفرط حاد",
    "fhr_baseline": 148,
    "variability": "Marked / Saltatory (> 30 bpm)",
    "toco_freq": "5 / 10 min",
    "maternal": {
      "bp": "122/78",
      "hr": 96,
      "spo2": 98,
      "temp": 36.9,
      "rr": 20
    },
    "diagnosis": "نمط التقلب القافز المفرط (Saltatory Pattern > 25 bpm لأكثر من 30 دقيقة — إنذار نقص أكسجة متسارع)",
    "workup": "تقييم فرط التنبيه الرحمي، فحص PV، استبعاد انضغاط الحبل السري أو قصور مشيمي سريع التطور",
    "medications": "إيقاف Oxytocin فوراً + سوائل وريدية + Terbutaline 0.25 mg SC إذا وُجد Tachysystole",
    "physiology": "تذبذب عنيف وسريع في الجهاز العصبي الذاتي للجنين استجابةً لنقص أكسجة حاد متكرر (غالباً في المرحلة الثانية).",
    "first_action": "إيقاف Oxytocin + وضعية الجانب الأيسر + إيقاف الدفع مؤقتاً + استدعاء طبيب التوليد للتقييم العاجل.",
    "delivery_decision": "تسريع الولادة (مهبلية بأداة أو قيصرية) إذا استمر النمط > 30 دقيقة أو ظهر تباطؤ متأخر"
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
