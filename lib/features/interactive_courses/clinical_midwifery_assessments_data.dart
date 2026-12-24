// Course 7 Part 2: 10 Live CTG Patterns, 10 Obstetric Emergency Cases, 20 Flashcards, 25 Exam Questions
const List<Map<String, dynamic>> kMidwiferyCtgPatterns = [
  {
    "id": "normal",
    "name": "1. Normal (Category I)",
    "category": "Category I — مطمئن",
    "fhr_baseline": 140,
    "variability": "Moderate (12 bpm)",
    "toco_freq": "3 / 10 min",
    "maternal": {
      "bp": "118/74",
      "hr": 82,
      "spo2": 99,
      "temp": 36.8,
      "rr": 16
    },
    "diagnosis": "تخطيط طبيعي (Category I — Reassuring)",
    "physiology": "خط أساس طبيعي (110–160 bpm)، تقلب معتدل (6–25 bpm)، تسارعات موجودة، وغياب أي تباطؤ متأخر أو متغير — يؤكد أكسجة جنينية ممتازة.",
    "first_action": "متابعة المخاض بشكل طبيعي مع إعادة التقييم الدوري حسب البروتوكول.",
    "delivery_decision": "Continue Labor (استمرار الولادة الطبيعية بأمان)"
  },
  {
    "id": "tachycardia",
    "name": "2. Fetal Tachycardia (>160 bpm)",
    "category": "Category II — مشتبه",
    "fhr_baseline": 176,
    "variability": "Moderate (10 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "112/70",
      "hr": 114,
      "spo2": 97,
      "temp": 38.6,
      "rr": 22
    },
    "diagnosis": "تسرع نبض الجنين (Fetal Tachycardia > 160 bpm)",
    "physiology": "أشيع الأسباب: حمى الأم أو التهاب المشيماء والسلى (Chorioamnionitis)، جفاف الأم، قلق/أدوية، أو بداية نقص أكسجة جنيني.",
    "first_action": "تقييم حرارة الأم وإعطاء سوائل وريدية + خافض حرارة + مضادات حيوية عند الاشتباه بـ Chorioamnionitis.",
    "delivery_decision": "Treat Cause & Monitor Closely (علاج السبب والمراقبة اللصيقة)"
  },
  {
    "id": "bradycardia",
    "name": "3. Fetal Bradycardia (<110 bpm)",
    "category": "Category III — طوارئ",
    "fhr_baseline": 92,
    "variability": "Minimal (3 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "88/54",
      "hr": 118,
      "spo2": 95,
      "temp": 36.9,
      "rr": 22
    },
    "diagnosis": "تباطؤ نبض الجنين الحاد (Fetal Bradycardia < 110 bpm)",
    "physiology": "هبوط حاد في التروية المشيمية (هبوط ضغط الأم بعد Epidural، انفصال مشيمة، تدلي حبل سري، أو تمزق رحم).",
    "first_action": "Intrauterine Resuscitation فوراً: Left Lateral + إيقاف Oxytocin + IV Bolus + فحص PV لاستبعاد Cord Prolapse!",
    "delivery_decision": "STAT C-Section / Operative Delivery إذا لم يتحسن خلال دقائق"
  },
  {
    "id": "early_decel",
    "name": "4. Early Decelerations",
    "category": "Category I — طبيعي",
    "fhr_baseline": 136,
    "variability": "Moderate (10 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "120/76",
      "hr": 84,
      "spo2": 99,
      "temp": 36.9,
      "rr": 18
    },
    "diagnosis": "تباطؤ مبكر متزامن مع الانقباضة (Early Decelerations)",
    "physiology": "انضغاط رأس الجنين الطبيعي في الحوض (Head Compression) يحفّز العصب المبهم (Vagal Reflex) — يبدأ وينتهي مع الانقباضة تماماً.",
    "first_action": "لا يحتاج تدخلاً طارئاً — طمأنة الأم ومتابعة تقدم المخاض الطبيعي.",
    "delivery_decision": "Continue Labor (طبيعي تماماً)"
  },
  {
    "id": "late_decel",
    "name": "5. Late Decelerations",
    "category": "Category II/III — خطر",
    "fhr_baseline": 148,
    "variability": "Minimal (4 bpm)",
    "toco_freq": "5 / 10 min",
    "maternal": {
      "bp": "148/94",
      "hr": 98,
      "spo2": 96,
      "temp": 37.0,
      "rr": 20
    },
    "diagnosis": "تباطؤ متأخر متكرر (Recurrent Late Decelerations)",
    "physiology": "قصور مشيمي (Uteroplacental Insufficiency) يؤدي لنقص أكسجة الجنين وحماض؛ يبدأ الهبوط بعد قمة الانقباضة ويعود ببطء بعد انتهائها.",
    "first_action": "Intrauterine Resuscitation فوراً: وضعية الجانب الأيسر + إيقاف Oxytocin + سوائل IV + أكسجين عند الحاجة.",
    "delivery_decision": "Expedited / Operative Delivery إذا استمر رغم الإنعاش"
  },
  {
    "id": "variable_decel",
    "name": "6. Variable Decelerations",
    "category": "Category II — انضغاط حبل",
    "fhr_baseline": 142,
    "variability": "Moderate (10 bpm)",
    "toco_freq": "4 / 10 min",
    "maternal": {
      "bp": "116/72",
      "hr": 88,
      "spo2": 98,
      "temp": 37.0,
      "rr": 18
    },
    "diagnosis": "تباطؤ متغير (Variable Decelerations)",
    "physiology": "انضغاط الحبل السري (Cord Compression) يسبب هبوطاً مفاجئاً وحاداً (< 30 ثانية للحضيض) بأشكال متغيرة (V/W).",
    "first_action": "تغيير وضعية الأم (الجانب الأيسر/الأيمن) + فحص مهبلي لاستبعاد Cord Prolapse + إيقاف Oxytocin إذا تكرر.",
    "delivery_decision": "Monitor & Reassess — ولادة عاجلة إذا أصبح معقداً أو مصحوباً بـ Absent Variability"
  },
  {
    "id": "prolonged_decel",
    "name": "7. Prolonged Deceleration (>2 min)",
    "category": "Category III — طوارئ",
    "fhr_baseline": 96,
    "variability": "Minimal (3 bpm)",
    "toco_freq": "6 / 10 min",
    "maternal": {
      "bp": "92/58",
      "hr": 116,
      "spo2": 95,
      "temp": 37.1,
      "rr": 24
    },
    "diagnosis": "تباطؤ مطوّل (> 2 دقيقة وأقل من 10 دقائق)",
    "physiology": "انقطاع أكسجة حاد (فرط تنبيه رحمي، هبوط ضغط شديد، تدلي حبل سري، أو انفصال مشيمة).",
    "first_action": "إيقاف Oxytocin فوراً + Left Lateral + IV Bolus + Tocolytic (Terbutaline 0.25 mg SC) + فحص PV عاجل.",
    "delivery_decision": "STAT C-Section / Operative Delivery خلال دقائق إذا لم يرتد النبض"
  },
  {
    "id": "sinusoidal",
    "name": "8. Sinusoidal Pattern",
    "category": "Category III — فقر دم حاد",
    "fhr_baseline": 135,
    "variability": "Absent (Sinusoidal Wave)",
    "toco_freq": "3 / 10 min",
    "maternal": {
      "bp": "114/72",
      "hr": 96,
      "spo2": 98,
      "temp": 36.9,
      "rr": 18
    },
    "diagnosis": "النمط الجيبي الحقيقي (True Sinusoidal Pattern)",
    "physiology": "موجة ناعمة متكررة (3–5 دورات/دقيقة) لمدة ≥ 20 دقيقة — علامة كلاسيكية لفقر دم جنيني حاد جداً (Rh Isoimmunization، Vasa Previa، نزيف جنيني-أمومي).",
    "first_action": "تفعيل فريق الطوارئ التوليدية وحديثي الولادة وتحضير دم O-Negative للوليد فوراً!",
    "delivery_decision": "Immediate STAT C-Section (ولادة قيصرية فورية)"
  },
  {
    "id": "cat3_emergency",
    "name": "9. Category III Tracing (طوارئ)",
    "category": "Category III — حرج جداً",
    "fhr_baseline": 152,
    "variability": "Absent (0 bpm)",
    "toco_freq": "5 / 10 min",
    "maternal": {
      "bp": "156/100",
      "hr": 106,
      "spo2": 95,
      "temp": 37.2,
      "rr": 22
    },
    "diagnosis": "تخطيط الفئة الثالثة (Category III — Absent Variability + Recurrent Late Decels)",
    "physiology": "يدل بقوة على حماض استقلابي جنيني حاد (Fetal Acidemia) وخطر أذية دماغية إقفارية إذا استمر المخاض.",
    "first_action": "Intrauterine Resuscitation فوري أثناء التحضير المباشر لغرفة العمليات دون أي تأخير!",
    "delivery_decision": "STAT C-Section / Immediate Operative Delivery"
  },
  {
    "id": "absent_var",
    "name": "10. Absent Variability with Contractions",
    "category": "Category II/III — خطر",
    "fhr_baseline": 138,
    "variability": "Absent (0 bpm)",
    "toco_freq": "5 / 10 min",
    "maternal": {
      "bp": "124/78",
      "hr": 92,
      "spo2": 97,
      "temp": 37.1,
      "rr": 18
    },
    "diagnosis": "غياب التقلب مع انقباضات منتظمة (Absent Variability)",
    "physiology": "تثبيط الجهاز العصبي المركزي للجنين بسبب نقص الأكسجة/الحماض (أو أدوية مثبطة مثل الأفيونات/MgSO4 — يجب استبعادها).",
    "first_action": "مراجعة الأدوية، تطبيق Intrauterine Resuscitation، وتحفيز فروة الرأس الجنينية (Fetal Scalp Stimulation)؛ إذا استمر غياب التقلب ← ولادة عاجلة.",
    "delivery_decision": "Expedited Delivery إذا لم تعد Moderate Variability"
  }
];

const List<Map<String, dynamic>> kMidwiferyClinicalCases = [
  {
    "id": "case_pph_01",
    "title": "حالة 01: نزيف حاد بعد الولادة المهبلية (PPH — Tone)",
    "patient": "امرأة 28 سنة، G3P2، عمر الحمل 39 أسبوعاً",
    "vitals": "BP 85/50 | HR 128 | RR 24 | SpO2 94% | Temp 37.0°C",
    "finding": "بعد ولادة طبيعية للمشيمة، استمر النزيف المهبلي بكمية 900 مل خلال 15 دقيقة، والرحم رخو (Boggy) عند الجس.",
    "question": "ما التدخل الأول المنقذ للحياة؟",
    "options": [
      "Bakri Balloon فوراً",
      "Bimanual Uterine Massage + Oxytocin IM/IV + IV Fluids + TXA 1g IV",
      "Hysterectomy طارئ",
      "إعطاء Misoprostol فقط"
    ],
    "correct_index": 1,
    "explanation": "الرحم الرخو (Tone — 70%) هو السبب الأول لـ PPH. الخط الأول: تدليك الرحم + Oxytocin + سوائل + Tranexamic Acid 1g IV. Bakri خطوة ثانية عند فشل الأدوية."
  },
  {
    "id": "case_eclampsia_02",
    "title": "حالة 02: نوبة تشنج ارتعاجية أثناء المخاض (Eclampsia)",
    "patient": "امرأة 24 سنة بكرية G1P0، عمر الحمل 36 أسبوعاً",
    "vitals": "BP 176/114 | HR 116 | RR 22 | SpO2 92% | Temp 37.1°C",
    "finding": "أصيبت المريضة فجأة بنوبة تشنج توتري رمعي معمم لمدة دقيقة أثناء المخاض، ولديها بيلة بروتينية +3.",
    "question": "ما هو الدواء الأول الأهم لإيقاف ومنع تكرار التشنجات بعد تأمين مجرى الهواء والوضعية الجانبية؟",
    "options": [
      "Diazepam فموي",
      "Magnesium Sulfate (MgSO4) 4–6g IV Loading ثم 1–2g/hr Maintenance",
      "Ergometrine IM",
      "Furosemide IV"
    ],
    "correct_index": 1,
    "explanation": "MgSO4 هو الدواء الأول عالمياً لمنع وعلاج تشنجات Eclampsia، بالتوازي مع خفض الضغط بـ Labetalol/Hydralazine ثم التخطيط للولادة بعد الاستقرار."
  },
  {
    "id": "case_sd_03",
    "title": "حالة 03: عسر ولادة الكتفين (Shoulder Dystocia)",
    "patient": "امرأة 32 سنة مصابة بسكري الحمل، G2P1، عمر الحمل 40 أسبوعاً",
    "vitals": "BP 126/80 | HR 104 | RR 22 | SpO2 98%",
    "finding": "بعد ولادة رأس الجنين ارتدّ الرأس للخلف نحو العجان (Turtle Sign) ولم ينزل الكتف الأمامي رغم الدفع.",
    "question": "ما المناورة الأولى التي يجب تنفيذها فوراً بعد استدعاء المساعدة؟",
    "options": [
      "الضغط بقوة على قاع الرحم (Fundal Pressure)",
      "مناورة McRoberts + الضغط فوق العانة (Suprapubic Pressure)",
      "شد رأس الجنين لأسفل بقوة",
      "إعطاء Oxytocin جرعة عالية"
    ],
    "correct_index": 1,
    "explanation": "McRoberts + Suprapubic Pressure تحل أكثر من 50% من الحالات فوراً. أما Fundal Pressure فممنوع قطعياً لأنه يمزق الرحم ويزيد الانحشار!"
  },
  {
    "id": "case_cord_04",
    "title": "حالة 04: تدلي الحبل السري بعد تمزق الأغشية (Cord Prolapse)",
    "patient": "امرأة 30 سنة، G4P3، عمر الحمل 38 أسبوعاً (وضعية مقعدية غير منغرسة)",
    "vitals": "BP 118/74 | HR 96 | FHR 82 bpm",
    "finding": "مباشرة بعد انفجار كيس الماء هبط نبض الجنين إلى 82 bpm، وعند الفحص المهبلي جُسّت عروة حبل سري نابض أمام الجزء المتقدم!",
    "question": "ما التصرف الطارئ الفوري المنقذ لحياة الجنين؟",
    "options": [
      "سحب الحبل السري للخارج",
      "إبقاء اليد داخل المهبل لرفع الجزء المتقدم عن الحبل + وضعية Knee-Chest/Trendelenburg + STAT C-Section",
      "ترك المريضة على ظهرها والانتظار",
      "إعطاء Oxytocin لتسريع الولادة"
    ],
    "correct_index": 1,
    "explanation": "تبقى اليد رافعةً للجزء المتقدم دون انقطاع لمنع انضغاط الحبل السري حتى استخراج الجنين في القيصرية الطارئة."
  },
  {
    "id": "case_late_05",
    "title": "حالة 05: تباطؤ متأخر متكرر على شاشة CTG",
    "patient": "امرأة 29 سنة، G2P1، عمر الحمل 41 أسبوعاً على تحريض Oxytocin",
    "vitals": "BP 110/68 | HR 94 | FHR 145 مع Recurrent Late Decelerations",
    "finding": "أظهر تخطيط CTG انقباضات متكررة (6/10 دقائق) مع هبوط متأخر متكرر في FHR بعد كل انقباضة.",
    "question": "ما الحزمة الأولى الصحيحة للإنعاش داخل الرحم (Intrauterine Resuscitation)؟",
    "options": [
      "رفع جرعة Oxytocin",
      "إيقاف Oxytocin فوراً + وضعية الجانب الأيسر + سوائل وريدية Bolus + تقييم Tocolytic",
      "إبقاء المريضة على ظهرها",
      "عدم فعل شيء"
    ],
    "correct_index": 1,
    "explanation": "فرط التنبيه الرحمي يخفض التروية المشيمية؛ إيقاف Oxytocin والوضعية الجانبية اليسرى والسوائل تعيد الأكسجة للجنين."
  },
  {
    "id": "case_abruption_06",
    "title": "حالة 06: انفصال المشيمة المبكر (Placenta Abruption)",
    "patient": "امرأة 35 سنة مدخنة ومصابة بارتفاع ضغط مزمن، G3P2، عمر الحمل 34 أسبوعاً",
    "vitals": "BP 90/56 | HR 126 | FHR 95 bpm",
    "finding": "ألم بطني مفاجئ وحاد جداً مع نزيف مهبلي داكن، والرحم صلب كالخشب (Woody Uterus) ومؤلم للغاية بالجس.",
    "question": "ما التشخيص الأرجح والإجراء الفوري؟",
    "options": [
      "Placenta Abruption — خطان وريديان وسوائل/دم + تحاليل تخثر (DIC) + ولادة طارئة فورية",
      "مخاض طبيعي بسيط",
      "التهاب مسالك بولية",
      "الانتظار حتى الأسبوع 37"
    ],
    "correct_index": 0,
    "explanation": "الألم الحاد + Woody Uterus + ضائقة جنينية = Placenta Abruption مهددة للحياة وللجنين وتستدعي إنعاشاً وولادة عاجلة."
  },
  {
    "id": "case_previa_07",
    "title": "حالة 07: نزيف غير مؤلم في الأسبوع 33 (Placenta Previa)",
    "patient": "امرأة 31 سنة، سابقة قيصريتين، G3P2، عمر الحمل 33 أسبوعاً",
    "vitals": "BP 114/70 | HR 96 | FHR 144 bpm",
    "finding": "نزيف مهبلي أحمر فاتح غير مؤلم، والرحم لين تماماً والجنين مستقر.",
    "question": "ما القاعدة الذهبية الأولى عند التعامل مع هذه الحالة؟",
    "options": [
      "إجراء فحص مهبلي إصبعي (PV) فوراً",
      "منع الفحص المهبلي قطعياً (NO PV!) + سونار بطني لتحديد موقع المشيمة + خط وريدي ومراقبة",
      "تحريض الولادة بـ Misoprostol",
      "إعطاء Ergometrine"
    ],
    "correct_index": 1,
    "explanation": "الفحص المهبلي في Placenta Previa قد يمزق المشيمة ويسبب نزيفاً صاعقاً قاتلاً."
  },
  {
    "id": "case_severe_pe_08",
    "title": "حالة 08: تسمم حمل بسمات شديدة في الأسبوع 32",
    "patient": "امرأة 27 سنة، G1P0، عمر الحمل 32 أسبوعاً",
    "vitals": "BP 168/112 | HR 92 | Plt 86,000 | AST 140",
    "finding": "صداع شديد وزغللة بصرية، ضغط 168/112، صفائح 86,000، وارتفاع أنزيمات الكبد.",
    "question": "ما خطة التدبير الصحيحة فوراً؟",
    "options": [
      "إرسالها للمنزل مع راحة فقط",
      "MgSO4 للوقاية من التشنجات + Labetalol/Nifedipine لخفض الضغط + Betamethasone 12mg IM لنضج الرئة وتقييم التوقيت العاجل للولادة",
      "إعطاء Ergometrine",
      "إيقاف السوائل تماماً دون دواء"
    ],
    "correct_index": 1,
    "explanation": "سمات شديدة (BP ≥ 160/110 + Plt < 100k + أنزيمات مرتفعة) تستدعي MgSO4 وخافض ضغط عاجل وستيرويد للرئة مع التخطيط للولادة."
  },
  {
    "id": "case_nrp_09",
    "title": "حالة 09: إنعاش مولود بـ Apgar 4 (NRP)",
    "patient": "مولود كامل النمو (39 أسبوعاً) وُلد رخواً ولا يتنفس تلقائياً",
    "vitals": "HR 74 bpm | Apnea | Cyanotic | Flaccid",
    "finding": "بعد 30 ثانية من التدفئة والتجفيف وفتح مجرى الهواء والتحفيز، لا يزال المولود بدون تنفس ونبضه 74 bpm.",
    "question": "ما الخطوة التالية الإلزامية وفق خوارزمية NRP؟",
    "options": [
      "الانتظار حتى الدقيقة 5 لحساب Apgar",
      "بدء التهوية بالضغط الإيجابي (PPV) بهواء الغرفة 21% فوراً مع تطبيق MR. SOPA إذا لم يرتفع الصدر",
      "بدء ضغطات الصدر فوراً قبل PPV",
      "إعطاء Epinephrine فوراً"
    ],
    "correct_index": 1,
    "explanation": "HR < 100 أو Apnea يستدعي بدء PPV فوراً خلال الدقيقة الذهبية — التهوية الفعالة هي أهم خطوة في NRP."
  },
  {
    "id": "case_endo_10",
    "title": "حالة 10: حمى وألم رحمي في اليوم الثالث بعد القيصرية",
    "patient": "امرأة 26 سنة، اليوم الثالث بعد ولادة قيصرية طارئة",
    "vitals": "BP 104/64 | HR 116 | Temp 38.9°C | RR 22",
    "finding": "حمى 38.9°C، ألم واضح عند جس قاع الرحم، وهلابة (Lochia) كريهة الرائحة.",
    "question": "ما التشخيص الأرجح والخط العلاجي الأول؟",
    "options": [
      "Postpartum Endometritis — بدء Clindamycin + Gentamicin IV مع سوائل ومراقبة الإنتان",
      "Postpartum Blues",
      "التهاب ثدي بسيط",
      "وضع طبيعي بعد القيصرية"
    ],
    "correct_index": 0,
    "explanation": "الحمى + الألم الرحمي + الهلابة الكريهة بعد القيصرية = Endometritis ويُعالج بـ Clindamycin + Gentamicin IV."
  }
];

const List<Map<String, dynamic>> kMidwiferyFlashcards = [
  {
    "front": "الفرق بين Early وLate Deceleration؟",
    "back": "Early = انضغاط رأس الجنين (متزامن مع الانقباضة، طبيعي). Late = قصور مشيمي (يبدأ بعد قمة الانقباضة، خطر)."
  },
  {
    "front": "ما هي قاعدة 4 T's لأسباب PPH؟",
    "back": "Tone (70% رخاوة رحم) — Trauma (20%) — Tissue (10%) — Thrombin (1%)."
  },
  {
    "front": "ما المدى العلاجي لـ MgSO4 وعلامة تسممه الأولى؟",
    "back": "المدى 4–7 mEq/L؛ غياب المنعكسات الرضفية عند 8–10 → أوقف الدواء وأعطِ Calcium Gluconate 1g IV!"
  },
  {
    "front": "ما هي العناصر الخمسة لـ Apgar Score؟",
    "back": "Appearance, Pulse, Grimace, Activity, Respiration (0/1/2 لكل عنصر في الدقيقة 1 و5)."
  },
  {
    "front": "ما أول مناورة في Shoulder Dystocia وما الممنوع؟",
    "back": "أول مناورة: McRoberts + Suprapubic Pressure. الممنوع قطعياً: Fundal Pressure!"
  },
  {
    "front": "متى تُعطى حقنة Anti-D للأم Rh-Negative؟",
    "back": "عند الأسبوع 28 من الحمل وخلال 72 ساعة بعد الولادة (إذا كان المولود Rh+)."
  },
  {
    "front": "اذكر مثالاً كلاسيكياً لـ WHO MEC 4 لحبوب COC؟",
    "back": "الشقيقة مع هالة (Migraine with Aura) أو التدخين ≥ 15 سيجارة بعمر ≥ 35 سنة."
  },
  {
    "front": "ما أخطر وقت لحدوث نزيف ما بعد الولادة (PPH)؟",
    "back": "أول ساعتين بعد الولادة (المرحلة الرابعة) — فحص VS والرحم كل 15 دقيقة."
  },
  {
    "front": "ما هي مناورات Leopold الأربعة؟",
    "back": "1) Fundal، 2) Lateral، 3) Pawlik's، 4) Pelvic Grip."
  },
  {
    "front": "في NRP: متى نبدأ ضغطات الصدر وما النسبة؟",
    "back": "عندما يبقى HR < 60 bpm بعد 30 ثانية من PPV فعّالة — بنسبة 3:1."
  },
  {
    "front": "ما علامات انفصال المشيمة المبكر (Placenta Abruption)؟",
    "back": "ألم بطني حاد + رحم خشبي صلب (Woody Uterus) + ضائقة جنينية + نزيف داكن/مخفي."
  },
  {
    "front": "ما تعريف فرط التنبيه الرحمي (Tachysystole) وعلاجه؟",
    "back": "> 5 انقباضات في 10 دقائق → أوقف Oxytocin + Left Lateral + Terbutaline 0.25mg SC."
  },
  {
    "front": "ما قاعدة McDonald لارتفاع قاع الرحم (SFH)؟",
    "back": "بعد الأسبوع 24: SFH بالسم ≈ عمر الحمل بالأسابيع (± 2 سم)."
  },
  {
    "front": "ما معايير الشدة في تسمم الحمل (Severe Features)؟",
    "back": "BP ≥ 160/110، Plt < 100,000، Cr > 1.1، أنزيمات كبد ≥ 2×، وذمة رئوية، صداع/اضطراب بصري."
  },
  {
    "front": "ما هي متلازمة HELLP؟",
    "back": "Hemolysis + Elevated Liver enzymes + Low Platelets (< 100,000) — طوارئ توليدية."
  },
  {
    "front": "ما الفرق الجوهري بين Placenta Previa وAbruption؟",
    "back": "Previa: نزيف أحمر غير مؤلم ورحم لين (ممنوع PV!). Abruption: ألم حاد ورحم خشبي وضائقة جنينية."
  },
  {
    "front": "ما زاوية Episiotomy Mediolateral ولماذا؟",
    "back": "45°–60° من خط الوسط — تقي من تمزقات المصرة الشرجية (OASIS الدرجة 3 و4)."
  },
  {
    "front": "ما نموذج المشورة GATHER في تنظيم الأسرة؟",
    "back": "Greet, Ask, Tell, Help, Explain, Return."
  },
  {
    "front": "ما تعريف Prolonged Deceleration على CTG؟",
    "back": "هبوط FHR ≥ 15 bpm لأكثر من 2 دقيقة وأقل من 10 دقائق — طوارئ توليدية!"
  },
  {
    "front": "ما الإجراء الأول الفوري في تدلي الحبل السري (Cord Prolapse)؟",
    "back": "رفع الجزء المتقدم باليد داخل المهبل + Knee-Chest/Trendelenburg + STAT C-Section."
  }
];

const List<Map<String, dynamic>> kMidwiferyFinalExam = [
  {
    "question": "1. كم عدد الزيارات الموصى بها في نموذج WHO 2016 لمتابعة الحامل (ANC)؟",
    "options": [
      "3 زيارات",
      "8 زيارات على الأقل",
      "زيارة واحدة",
      "20 زيارة"
    ],
    "correct_index": 1,
    "explanation": "اعتمدت WHO 2016 نموذج 8 زيارات على الأقل لتكثيف الرعاية في الثلث الثالث وخفض وفيات ما حول الولادة."
  },
  {
    "question": "2. ما الفترة المثلى لإعطاء لقاح Tdap للحامل في كل حمل؟",
    "options": [
      "8–12 أسبوعاً",
      "27–36 أسبوعاً",
      "بعد الولادة بـ 6 أشهر",
      "ممنوع في الحمل"
    ],
    "correct_index": 1,
    "explanation": "إعطاء Tdap بين 27–36 أسبوعاً في كل حمل يحقق أعلى عبور للأجسام المضادة عبر المشيمة لحماية المولود من السعال الديكي."
  },
  {
    "question": "3. ما هو الإجراء الأهم في بروتوكول AMTSL الذي يخفض خطر PPH بنسبة > 60%؟",
    "options": [
      "إعطاء Oxytocin 10 IU IM خلال دقيقة من ولادة الجنين",
      "الانتظار ساعتين قبل فحص الرحم",
      "شد الحبل السري بعنف بدون دعم الرحم",
      "إعطاء مضاد حيوي فقط"
    ],
    "correct_index": 0,
    "explanation": "إعطاء Oxytocin 10 IU IM (أو Carbetocin) خلال دقيقة من الولادة هو الركيزة الأهم في AMTSL ويخفض PPH بأكثر من 60%."
  },
  {
    "question": "4. ما هي أخطر فترة لحدوث نزيف ما بعد الولادة (PPH)؟",
    "options": [
      "المرحلة الرابعة (أول ساعتين بعد الولادة)",
      "الأسبوع السادس بعد الولادة",
      "الأسبوع 20 من الحمل",
      "المرحلة الأولى الكامنة"
    ],
    "correct_index": 0,
    "explanation": "المرحلة الرابعة (أول ساعتين بعد الولادة) هي ذروة حدوث نزيف ما بعد الولادة وتتطلب فحص الرحم والعلامات الحيوية كل 15 دقيقة."
  },
  {
    "question": "5. ما المدى الطبيعي لخط أساس نبض الجنين (Baseline FHR) على تخطيط CTG؟",
    "options": [
      "80–100 bpm",
      "110–160 bpm",
      "170–200 bpm",
      "60–90 bpm"
    ],
    "correct_index": 1,
    "explanation": "خط الأساس الطبيعي لنبض الجنين على CTG هو 110–160 نبضة/دقيقة وفق تصنيف ACOG وFIGO."
  },
  {
    "question": "6. ما المدى الطبيعي لتقلب نبض الجنين (Moderate Variability)؟",
    "options": [
      "0 bpm",
      "6–25 bpm",
      "> 40 bpm",
      "1–2 bpm"
    ],
    "correct_index": 1,
    "explanation": "التقلب المعتدل (6–25 bpm) هو أقوى مؤشر مطمئن على سلامة الجهاز العصبي الذاتي وعدم وجود حماض جنيني."
  },
  {
    "question": "7. على ماذا يدل التباطؤ المتأخر المتكرر (Recurrent Late Decelerations) على CTG؟",
    "options": [
      "انضغاط رأس الجنين الطبيعي",
      "قصور التروية المشيمية (Uteroplacental Insufficiency) ونقص أكسجة الجنين",
      "نوم الجنين الطبيعي",
      "وضعية طبيعية"
    ],
    "correct_index": 1,
    "explanation": "التباطؤ المتأخر المتكرر ينتج عن قصور التروية المشيمية ونقص أكسجة الجنين ويستدعي الإنعاش داخل الرحم فوراً."
  },
  {
    "question": "8. ما السبب الأشيع للتباطؤ المتغير (Variable Decelerations) على CTG؟",
    "options": [
      "انضغاط الحبل السري (Cord Compression)",
      "حمى الأم",
      "نضج الرئة",
      "تخدير موضعي"
    ],
    "correct_index": 0,
    "explanation": "التباطؤ المتغير المفاجئ (شكل V/W) ينجم عن انضغاط الحبل السري ويستدعي تغيير الوضعية وفحص PV لاستبعاد التدلي."
  },
  {
    "question": "9. ما الدلالة السريرية للنمط الجيبي الحقيقي (True Sinusoidal Pattern) على CTG؟",
    "options": [
      "فقر دم جنيني حاد جداً (Category III — ولادة طارئة!)",
      "تخطيط طبيعي مطمئن",
      "نوم الجنين",
      "مخاض كاذب"
    ],
    "correct_index": 0,
    "explanation": "النمط الجيبي الحقيقي (True Sinusoidal) يشير إلى فقر دم جنيني حاد قاتل (Category III) ويستدعي ولادة طارئة فورية."
  },
  {
    "question": "10. ما المناورة الأولى الفورية عند حدوث عسر ولادة الكتفين (Shoulder Dystocia)؟",
    "options": [
      "Fundal Pressure",
      "McRoberts Maneuver + Suprapubic Pressure",
      "شد الرأس بقوة",
      "الانتظار 10 دقائق"
    ],
    "correct_index": 1,
    "explanation": "مناورة McRoberts مع الضغط فوق العانة (Suprapubic) تنجح في تحرير الكتف المنحشر في 50–60% من الحالات؛ ويُمنع Fundal Pressure قطعياً."
  },
  {
    "question": "11. ما الإجراء الفوري الأول عند اكتشاف تدلي الحبل السري (Umbilical Cord Prolapse)؟",
    "options": [
      "رفع الجزء المتقدم باليد داخل المهبل + Knee-Chest/Trendelenburg + STAT C-Section",
      "سحب الحبل للخارج",
      "إعطاء Oxytocin",
      "ترك المريضة تمشي"
    ],
    "correct_index": 0,
    "explanation": "رفع الجزء المتقدم باليد داخل المهبل وإبقاء اليد حتى استخراج الجنين في القيصرية الطارئة هو الإجراء المنقذ لحياة الجنين في تدلي الحبل السري."
  },
  {
    "question": "12. ما الزاوية الصحيحة لبضع الفرج الجانبي المتوسط (Mediolateral Episiotomy) للوقاية من OASIS؟",
    "options": [
      "45°–60° من خط الوسط",
      "0° عمودي تماماً",
      "180°",
      "90°"
    ],
    "correct_index": 0,
    "explanation": "بضع الفرج الجانبي المتوسط بزاوية 45°–60° يحمي المصرة الشرجية ويخفض خطر تمزقات الدرجة 3 و4 (OASIS)."
  },
  {
    "question": "13. امرأة في الأسبوع 33 بنزيف مهبلي أحمر فاتح غير مؤلم ورحم لين — ما الإجراء الممنوع قطعياً؟",
    "options": [
      "الفحص المهبلي الإصبعي (PV)",
      "السونار البطني",
      "تركيب خط وريدي",
      "مراقبة FHR"
    ],
    "correct_index": 0,
    "explanation": "النزيف غير المؤلم في الثلث الثالث يشتبه بـ Placenta Previa ويُمنع الفحص المهبلي الإصبعي قطعياً حتى يستبعدها السونار!"
  },
  {
    "question": "14. ما العلامة الجسّية الكلاسيكية لانفصال المشيمة المبكر (Placenta Abruption)؟",
    "options": [
      "رحم صلب كالخشب ومؤلم جداً (Woody Uterus)",
      "رحم لين وغير مؤلم",
      "غياب الألم تماماً",
      "ارتفاع حرارة فقط"
    ],
    "correct_index": 0,
    "explanation": "الرحم الخشبي الصلب المؤلم (Woody Uterus) مع الضائقة الجنينية هو العلامة الكلاسيكية لانفصال المشيمة المبكر."
  },
  {
    "question": "15. ما الدواء المعطى بين 24–34 أسبوعاً في الولادة المبكرة لتسريع نضج رئة الجنين؟",
    "options": [
      "Betamethasone 12 mg IM كل 24 ساعة (جرعتان)",
      "Ergometrine",
      "Aspirin 500 mg",
      "Metformin"
    ],
    "correct_index": 0,
    "explanation": "جرعتا Betamethasone 12 mg IM بفاصل 24 ساعة بين 24–34 أسبوعاً تخفضان RDS وIVH ووفيات الخدج بأكثر من 40%."
  },
  {
    "question": "16. ما السبب الأشيع لنزيف ما بعد الولادة (PPH — 70% من الحالات)؟",
    "options": [
      "رخاوة الرحم (Uterine Atony — Tone)",
      "اضطراب التخثر (Thrombin)",
      "التهاب البول",
      "فقر الدم فقط"
    ],
    "correct_index": 0,
    "explanation": "رخاوة الرحم (Uterine Atony — Tone) تمثل 70% من أسباب نزيف ما بعد الولادة الأولي."
  },
  {
    "question": "17. أي دواء من أدوية PPH يُمنع قطعياً في مريضة Preeclampsia وارتفاع الضغط؟",
    "options": [
      "Ergometrine (Methylergonovine)",
      "Oxytocin",
      "Tranexamic Acid",
      "Misoprostol"
    ],
    "correct_index": 0,
    "explanation": "Ergometrine يسبب تضيقاً وعائياً شديداً ويُمنع قطعياً في ارتفاع الضغط وPreeclampsia لخطر النزيف الدماغي."
  },
  {
    "question": "18. ما الترياق النوعي الفوري لتسمم كبريتات المغنيسيوم (MgSO4 Toxicity)؟",
    "options": [
      "Calcium Gluconate 1g (10 mL of 10%) IV ببطء",
      "Atropine",
      "Naloxone",
      "Vitamin K"
    ],
    "correct_index": 0,
    "explanation": "عند تسمم MgSO4 (غياب المنعكس الرضفي أو هبوط التنفس) نوقف التسريب فوراً ونعطي Calcium Gluconate 1g (10%) IV ببطء."
  },
  {
    "question": "19. ما المعايير الثلاثة لمتلازمة HELLP؟",
    "options": [
      "Hemolysis + Elevated Liver enzymes + Low Platelets",
      "Hypertension + Edema + Labor",
      "Headache + Epilepsy + Low BP",
      "Hypoglycemia + Fever + Pain"
    ],
    "correct_index": 0,
    "explanation": "متلازمة HELLP تتكون من انحلال الدم (Hemolysis) وارتفاع إنزيمات الكبد ونقص الصفائح (< 100,000) وتستدعي ولادة عاجلة بعد الاستقرار."
  },
  {
    "question": "20. ما الخط العلاجي الأول لالتهاب بطانة الرحم بعد القيصرية (Postpartum Endometritis)؟",
    "options": [
      "Clindamycin + Gentamicin IV",
      "إيقاف الرضاعة فقط",
      "مسكن فموي",
      "مضاد فطري"
    ],
    "correct_index": 0,
    "explanation": "التهاب بطانة الرحم النفاسي متعدد الجراثيم (هوائية ولاهوائية)، لذا المعيار الذهبي هو Clindamycin + Gentamicin IV."
  },
  {
    "question": "21. ما أكثر وسيلة منع حمل طارئ فعالية (> 99%) حتى 120 ساعة؟",
    "options": [
      "اللولب النحاسي (Copper IUD)",
      "الواقي الذكري",
      "حبوب الحديد",
      "الرضاعة فقط"
    ],
    "correct_index": 0,
    "explanation": "اللولب النحاسي (Copper IUD) خلال 120 ساعة هو الأكثر فعالية (> 99%) لمنع الحمل الطارئ ولا تتأثر فعاليته بالوزن."
  },
  {
    "question": "22. أي حالة مما يلي تُصنّف WHO MEC 4 (ممنوع مطلقاً) لحبوب COC؟",
    "options": [
      "الشقيقة مع هالة (Migraine with Aura)",
      "عمر 25 سنة سليمة",
      "فقر دم خفيف",
      "الرضاعة بعد سنتين"
    ],
    "correct_index": 0,
    "explanation": "الشقيقة المصحوبة بهالة (Migraine with Aura) تُصنّف WHO MEC 4 لحبوب COC بسبب ارتفاع خطر السكتة الدماغية الإقفارية."
  },
  {
    "question": "23. ما هي الخطوة الأهم في إنعاش حديثي الولادة (NRP) إذا كان HR < 100 أو توقف تنفس؟",
    "options": [
      "بدء التهوية بالضغط الإيجابي (PPV) فوراً مع MR. SOPA عند الحاجة",
      "الانتظار 5 دقائق",
      "ضغطات الصدر قبل التهوية",
      "إعطاء سوائل فموية"
    ],
    "correct_index": 0,
    "explanation": "التهوية الفعّالة بالضغط الإيجابي (PPV) بهواء الغرفة 21% مع MR. SOPA هي الخطوة الأهم والأكثر إنقاذاً في NRP."
  },
  {
    "question": "24. ما نسبة ضغطات الصدر إلى التهوية في إنعاش حديثي الولادة (NRP) عندما يبقى HR < 60؟",
    "options": [
      "3:1 (90 ضغطة + 30 نفس/دقيقة)",
      "30:2",
      "15:2",
      "5:1"
    ],
    "correct_index": 0,
    "explanation": "نسبة ضغطات الصدر إلى التهوية في NRP هي 3:1 (90 ضغطة + 30 نفس/دقيقة) مع رفع الأكسجين إلى 100%."
  },
  {
    "question": "25. متى يُعد اليرقان عند حديث الولادة مرضياً (Pathologic Jaundice) دائماً؟",
    "options": [
      "إذا ظهر خلال أول 24 ساعة من العمر",
      "إذا ظهر في اليوم الرابع وخفّ تلقائياً",
      "إذا كان الوليد يرضع جيداً في اليوم 5",
      "لا يوجد يرقان مرضي"
    ],
    "correct_index": 0,
    "explanation": "أي يرقان يظهر خلال أول 24 ساعة من عمر الوليد يُعد مرضياً دائماً (انحلال دم أو إنتان) ويستدعي فحص Bilirubin فوراً."
  }
];
