// Course 8 Part 2: 30 Live Sepsis & Antimicrobial Simulators, 10 Cases, 20 Flashcards, 25 Exam Questions
const List<Map<String, dynamic>> kInfectiousSimulators = [
  {
    "id": "s1",
    "name": "01. Septic Shock — UTI Source (E. coli ESBL)",
    "diagnosis": "صدمة إنتانية من مصدر بولي (E. coli ESBL Bacteremia)",
    "organism": "E. coli (ESBL+)",
    "sensitivity": "Sensitive: Meropenem, Ertapenem | Resistant: Ceftriaxone",
    "vitals": {
      "hr": 130,
      "bp": "75/40",
      "map": 52,
      "rr": 28,
      "temp": 38.9,
      "spo2": 91,
      "uop": "15 mL/hr"
    },
    "labs": {
      "lactate": "4.8",
      "wbc": "18.5",
      "crp": "220",
      "pct": "12.3",
      "cr": "2.4"
    },
    "workup": "2× Blood Cultures، مزرعة بول، Lactate، CBC/BMP، سونار كلى لاستبعاد انسداد",
    "medications": "Meropenem 1g IV q8h (خلال ساعة!) + 30 mL/kg Ringer's Lactate + Norepinephrine لرفع MAP ≥ 65",
    "spectrum": "Broad (مناسب لـ ESBL)",
    "de_escalation": "نعم — إلى Ertapenem 1g IV يومياً أو PO حسب المزرعة بعد 48–72س",
    "next_step": "التأكد من عدم وجود حصوة سادّة (Source Control) وإعادة Lactate خلال ساعتين"
  },
  {
    "id": "s2",
    "name": "02. Severe CAP — Streptococcus pneumoniae (CURB-65 = 4)",
    "diagnosis": "التهاب رئوي مجتمعي شديد (Severe CAP — ICU)",
    "organism": "Streptococcus pneumoniae",
    "sensitivity": "Sensitive: Ceftriaxone, Levofloxacin, Penicillin",
    "vitals": {
      "hr": 122,
      "bp": "84/52",
      "map": 63,
      "rr": 34,
      "temp": 39.4,
      "spo2": 84,
      "uop": "25 mL/hr"
    },
    "labs": {
      "lactate": "3.4",
      "wbc": "21.0",
      "crp": "260",
      "pct": "9.8",
      "cr": "1.8"
    },
    "workup": "CXR، 2× Blood Cultures، Sputum Culture، مستضد البول لـ Legionella/Pneumococcus، ABG",
    "medications": "Ceftriaxone 2g IV q24h + Azithromycin 500mg IV q24h (أو Levofloxacin 750mg IV) + أكسجين ودعم ICU",
    "spectrum": "Targeted Broad (IDSA CAP)",
    "de_escalation": "نعم — التحويل لـ Amoxicillin PO عند الاستقرار السريري",
    "next_step": "تقييم الحاجة لـ BiPAP أو التنبيب ومراقبة الأكسجة"
  },
  {
    "id": "s3",
    "name": "03. Bacterial Meningitis — Neisseria meningitidis",
    "diagnosis": "التهاب سحايا بكتيري حاد مع طفح فرفري (Meningococcemia)",
    "organism": "Neisseria meningitidis",
    "sensitivity": "Sensitive: Ceftriaxone, Penicillin G",
    "vitals": {
      "hr": 134,
      "bp": "86/50",
      "map": 62,
      "rr": 26,
      "temp": 39.8,
      "spo2": 94,
      "uop": "30 mL/hr"
    },
    "labs": {
      "lactate": "3.9",
      "wbc": "24.2",
      "crp": "280",
      "pct": "18.5",
      "cr": "1.4"
    },
    "workup": "2× Blood Cultures، بزل قطني CSF (PMN > 1000, Gluc < 40, Prot > 100) — لا تؤخر المضاد للـ CT!",
    "medications": "Ceftriaxone 2g IV q12h + Vancomycin + Dexamethasone 0.15 mg/kg IV q6h (مع/قبل أول جرعة!) + عزل قطيرات (Droplet)",
    "spectrum": "Broad Empiric Meningitis",
    "de_escalation": "نعم — إيقاف Vancomycin والاكتفاء بـ Ceftriaxone 7 أيام عند تأكيد N. meningitidis",
    "next_step": "إعطاء وقاية للمخالطين المقربين (Ciprofloxacin 500mg PO أو Rifampicin)"
  },
  {
    "id": "s4",
    "name": "04. Necrotizing Fasciitis — Streptococcus pyogenes",
    "diagnosis": "التهاب لفافة ناخر مع صدمة سامة (Necrotizing Fasciitis)",
    "organism": "Streptococcus pyogenes (GAS)",
    "sensitivity": "Sensitive: Penicillin, Clindamycin, Vancomycin",
    "vitals": {
      "hr": 140,
      "bp": "72/44",
      "map": 53,
      "rr": 30,
      "temp": 39.2,
      "spo2": 92,
      "uop": "10 mL/hr"
    },
    "labs": {
      "lactate": "6.2",
      "wbc": "26.0",
      "crp": "310",
      "pct": "22.0",
      "cr": "2.8"
    },
    "workup": "تقييم جراحي فوري (لا تؤخر لـ MRI!)، مزارع دم وأنسجة، CK، LRINEC Score، Lactate",
    "medications": "Vancomycin IV + Piperacillin-Tazobactam 4.5g IV q6h + Clindamycin 900mg IV q8h (Anti-toxin!) + سوائل وNorepinephrine",
    "spectrum": "Ultra-Broad + Anti-Toxin",
    "de_escalation": "نعم — Penicillin G + Clindamycin بعد تأكيد GAS وتنضير الجرح",
    "next_step": "تنضير جراحي طارئ فوري (STAT Surgical Debridement — Source Control!)"
  },
  {
    "id": "s5",
    "name": "05. Infective Endocarditis — MRSA Bacteremia",
    "diagnosis": "التهاب شغاف صمام تاجي حاد (MRSA Endocarditis)",
    "organism": "Staphylococcus aureus (MRSA)",
    "sensitivity": "Sensitive: Vancomycin (MIC 1), Daptomycin | Resistant: Oxacillin",
    "vitals": {
      "hr": 118,
      "bp": "96/58",
      "map": 71,
      "rr": 24,
      "temp": 39.1,
      "spo2": 95,
      "uop": "35 mL/hr"
    },
    "labs": {
      "lactate": "2.6",
      "wbc": "17.4",
      "crp": "185",
      "pct": "6.4",
      "cr": "1.6"
    },
    "workup": "3× Blood Cultures قبل المضاد، TTE ثم TEE (رؤية Vegetations)، فحص صمات (Emboli)، استشارة جراحة قلب",
    "medications": "Vancomycin IV (AUC/MIC 400–600) أو Daptomycin 8–10 mg/kg IV يومياً لمدة 6 أسابيع",
    "spectrum": "Targeted Anti-MRSA",
    "de_escalation": "إعادة مزارع الدم كل 48 ساعة لتأكيد زوال التجرثم (Clearance)",
    "next_step": "تقييم جراحة الصمام عند فشل القلب أو خراج أو تنبت > 10 ملم"
  },
  {
    "id": "s6",
    "name": "06. Neutropenic Fever — Pseudomonas aeruginosa",
    "diagnosis": "حمى عدلية عالية الخطورة بعد الكيماوي (ANC 120)",
    "organism": "Pseudomonas aeruginosa",
    "sensitivity": "Sensitive: Cefepime, Meropenem, Pip-Tazo",
    "vitals": {
      "hr": 128,
      "bp": "88/54",
      "map": 65,
      "rr": 26,
      "temp": 39.0,
      "spo2": 94,
      "uop": "30 mL/hr"
    },
    "labs": {
      "lactate": "3.1",
      "wbc": "0.4 (ANC 120)",
      "crp": "190",
      "pct": "8.9",
      "cr": "1.3"
    },
    "workup": "2× Blood Cultures (طرفي + قسطرة مركزية)، CXR، مزرعة بول، عدم عمل فحص شرجي!",
    "medications": "Cefepime 2g IV q8h أو Piperacillin-Tazobactam 4.5g IV q6h خلال ≤ 60 دقيقة (+ Vancomycin إذا غير مستقر/قسطرة)",
    "spectrum": "Anti-Pseudomonal Broad",
    "de_escalation": "إيقاف Vancomycin بعد 48 ساعة إذا لم يظهر MRSA في المزارع",
    "next_step": "مراقبة الاستقرار وارتفاع ANC > 500"
  },
  {
    "id": "s7",
    "name": "07. MDR-TB — Rifampicin-Resistant Tuberculosis",
    "diagnosis": "سل رئوي مقاوم للأدوية المتعددة (MDR-TB)",
    "organism": "Mycobacterium tuberculosis (INH/RIF-R)",
    "sensitivity": "GeneXpert: Rifampicin-Resistant | Sensitive: Bedaquiline, Linezolid",
    "vitals": {
      "hr": 106,
      "bp": "110/68",
      "map": 82,
      "rr": 24,
      "temp": 38.4,
      "spo2": 91,
      "uop": "50 mL/hr"
    },
    "labs": {
      "lactate": "1.4",
      "wbc": "10.2",
      "crp": "88",
      "pct": "0.3",
      "cr": "0.9"
    },
    "workup": "Sputum AFB × 3، GeneXpert MTB/RIF، مزرعة وحساسية (DST)، CXR، ECG (مراقبة QTc لـ Bedaquiline)، CBC",
    "medications": "نظام BPaLM الفموي لمدة 6 أشهر (Bedaquiline + Pretomanid + Linezolid 600mg + Moxifloxacin) + عزل هوائي N95!",
    "spectrum": "Targeted MDR-TB (WHO 2024)",
    "de_escalation": "المتابعة الشهرية بمزارع البلغم ومراقبة QTc وCBC (سمية Linezolid)",
    "next_step": "عزل غرفة ضغط سالب (Airborne) وفحص المخالطين"
  },
  {
    "id": "s8",
    "name": "08. Severe Malaria — Plasmodium falciparum",
    "diagnosis": "ملاريا دماغية شديدة (Severe P. falciparum Malaria)",
    "organism": "Plasmodium falciparum (Parasitemia 8%)",
    "sensitivity": "Sensitive: IV Artesunate",
    "vitals": {
      "hr": 126,
      "bp": "88/52",
      "map": 64,
      "rr": 28,
      "temp": 40.1,
      "spo2": 92,
      "uop": "18 mL/hr"
    },
    "labs": {
      "lactate": "5.1",
      "wbc": "9.4",
      "crp": "170",
      "pct": "7.2",
      "cr": "2.6"
    },
    "workup": "Thick & Thin Blood Smear (حساب نسبة التطفل)، RDT، سكر دم فوري (خطر هبوط سكر!)، CBC (Hb 7.2)، Lactate",
    "medications": "IV Artesunate 2.4 mg/kg عند 0, 12, 24 ساعة ثم يومياً ← يليها كورس كامل من Artemether-Lumefantrine فموياً",
    "spectrum": "Targeted Antimalarial (WHO)",
    "de_escalation": "التحويل للفموي بعد ≥ 24 ساعة من IV Artesunate وتحسن الوعي",
    "next_step": "مراقبة هبوط السكر والانحلال المتأخر بعد Artesunate"
  },
  {
    "id": "s9",
    "name": "09. Severe Clostridioides difficile Colitis",
    "diagnosis": "التهاب قولون غشائي كاذب شديد (Severe C. difficile)",
    "organism": "Clostridioides difficile (Toxin A/B+)",
    "sensitivity": "Sensitive: Fidaxomicin PO, Vancomycin PO",
    "vitals": {
      "hr": 118,
      "bp": "92/56",
      "map": 68,
      "rr": 24,
      "temp": 38.8,
      "spo2": 96,
      "uop": "25 mL/hr"
    },
    "labs": {
      "lactate": "3.0",
      "wbc": "24.8",
      "crp": "210",
      "pct": "3.5",
      "cr": "2.1"
    },
    "workup": "Stool PCR / Toxin EIA، CBC (WBC > 15,000 = شديد)، Cr (> 1.5)، CT بطن عند الاشتباه بتضخم قولون سام",
    "medications": "Fidaxomicin 200mg PO BID (10 أيام) أو Vancomycin 125mg PO QID (10 أيام) — ممنوع Vancomycin IV! + إيقاف المضاد المسبب",
    "spectrum": "Narrow Luminal",
    "de_escalation": "عزل تلامسي + غسل اليدين بالماء والصابون (الكحول لا يقتل الأبواغ!)",
    "next_step": "في الحالة الصاعقة (Fulminant): Vancomycin 500mg PO + Metronidazole 500mg IV + استشارة جراحة"
  },
  {
    "id": "s10",
    "name": "10. Ventilator-Associated Pneumonia — MDR Acinetobacter",
    "diagnosis": "التهاب رئوي مرتبط بالتهوية (CRAB — MDR Acinetobacter)",
    "organism": "Acinetobacter baumannii (Carbapenem-R)",
    "sensitivity": "Sensitive: Sulbactam-Durlobactam, Colistin, Cefiderocol",
    "vitals": {
      "hr": 124,
      "bp": "86/50",
      "map": 62,
      "rr": 26,
      "temp": 39.2,
      "spo2": 86,
      "uop": "28 mL/hr"
    },
    "labs": {
      "lactate": "3.6",
      "wbc": "19.8",
      "crp": "240",
      "pct": "11.2",
      "cr": "1.7"
    },
    "workup": "CXR، مزرعة BAL/رغامي، 2× Blood Cultures، ABG، استشارة أمراض معدية ومكافحة عدوى",
    "medications": "Sulbactam-Durlobactam + Carbapenem (أو High-dose Ampicillin-Sulbactam + Polymyxin/Colistin حسب IDSA 2024)",
    "spectrum": "Targeted MDR-CRAB",
    "de_escalation": "المدة 7 أيام + عزل تلامسي صارم وتطبيق حزمة VAP",
    "next_step": "مراقبة وظائف الكلى والشوارد مع Colistin"
  },
  {
    "id": "s11",
    "name": "11. HIV with Severe PCP Pneumonia (CD4 = 45)",
    "diagnosis": "التهاب رئة بالمتكيسة الجؤجؤية (PCP — PaO2 58)",
    "organism": "Pneumocystis jirovecii",
    "sensitivity": "First-line: TMP-SMX + Prednisone",
    "vitals": {
      "hr": 122,
      "bp": "104/64",
      "map": 77,
      "rr": 32,
      "temp": 38.4,
      "spo2": 83,
      "uop": "40 mL/hr"
    },
    "labs": {
      "lactate": "2.1",
      "wbc": "4.2",
      "crp": "110",
      "pct": "0.4",
      "cr": "1.0"
    },
    "workup": "ABG (PaO2 < 70)، LDH مرتفع جداً، CXR/CT (Ground-glass ثنائي)، Beta-D-Glucan، BAL",
    "medications": "TMP-SMX (15–20 mg/kg/day TMP) IV لمدة 21 يوماً + Prednisone 40mg BID (لأن PaO2 < 70 mmHg!)",
    "spectrum": "Targeted Anti-PCP",
    "de_escalation": "بعد إتمام 21 يوماً: التحويل لجرعة الوقاية اليومية حتى يرتفع CD4 > 200",
    "next_step": "بدء علاج HIV (ART) خلال أسبوعين من بدء علاج PCP"
  },
  {
    "id": "s12",
    "name": "12. Cryptococcal Meningitis in HIV (CD4 = 32)",
    "diagnosis": "التهاب سحايا بالمستخفيات (Cryptococcal Meningitis)",
    "organism": "Cryptococcus neoformans",
    "sensitivity": "Sensitive: Amphotericin B + Flucytosine",
    "vitals": {
      "hr": 102,
      "bp": "118/72",
      "map": 87,
      "rr": 20,
      "temp": 38.2,
      "spo2": 97,
      "uop": "45 mL/hr"
    },
    "labs": {
      "lactate": "1.5",
      "wbc": "3.8",
      "crp": "42",
      "pct": "0.2",
      "cr": "1.1"
    },
    "workup": "CSF Opening Pressure (> 25 cmH2O!)، CSF CrAg (Cryptococcal Antigen)، India Ink، مزرعة فطريات",
    "medications": "Liposomal Amphotericin B + Flucytosine (أو جرعة واحدة عالية حسب WHO) ← ثم Fluconazole consolidation",
    "spectrum": "Targeted Antifungal",
    "de_escalation": "تأجيل بدء ART لمدة 4–6 أسابيع لمنع متلازمة IRIS القاتلة بالدماغ!",
    "next_step": "بزل قطني علاجي متكرر لخفض ضغط CSF < 20 cmH2O"
  },
  {
    "id": "s13",
    "name": "13. HSV Viral Encephalitis (Temporal Lobe)",
    "diagnosis": "التهاب دماغ فيروسي بالهربس (HSV-1 Encephalitis)",
    "organism": "Herpes Simplex Virus-1",
    "sensitivity": "Sensitive: IV Acyclovir",
    "vitals": {
      "hr": 108,
      "bp": "128/78",
      "map": 95,
      "rr": 20,
      "temp": 39.0,
      "spo2": 96,
      "uop": "45 mL/hr"
    },
    "labs": {
      "lactate": "1.8",
      "wbc": "11.0",
      "crp": "55",
      "pct": "0.2",
      "cr": "1.0"
    },
    "workup": "MRI Brain (إصابة الفص الصدغي!)، CSF PCR لـ HSV (لمفاويات + كريات حمراء + سكر طبيعي)، EEG",
    "medications": "Acyclovir 10 mg/kg IV q8h فوراً لمدة 14–21 يوماً مع إماهة وريدية جيدة (لمنع تبلور الكلى!)",
    "spectrum": "Targeted Antiviral",
    "de_escalation": "إيقاف المضادات البكتيرية إذا كانت مزارع البكتيريا سلبية وHSV PCR موجباً",
    "next_step": "مراقبة الكرياتينين والتشنجات"
  },
  {
    "id": "s14",
    "name": "14. Candidemia — Central Line-Associated (CLABSI)",
    "diagnosis": "تجرثم دم فطري مرتبط بالقسطرة المركزية (Candidemia)",
    "organism": "Candida glabrata",
    "sensitivity": "Sensitive: Caspofungin, Micafungin | Resistant: Fluconazole",
    "vitals": {
      "hr": 120,
      "bp": "88/54",
      "map": 65,
      "rr": 24,
      "temp": 38.9,
      "spo2": 94,
      "uop": "30 mL/hr"
    },
    "labs": {
      "lactate": "2.9",
      "wbc": "16.8",
      "crp": "175",
      "pct": "2.4",
      "cr": "1.5"
    },
    "workup": "مزارع دم متكررة يومياً، إزالة القسطرة المركزية فوراً، فحص قاع العين (استبعاد Endophthalmitis!)",
    "medications": "Micafungin 100mg IV q24h أو Caspofungin 70mg ثم 50mg IV يومياً لمدة 14 يوماً بعد أول مزرعة سلبية",
    "spectrum": "Targeted Echinocandin",
    "de_escalation": "إزالة القسطرة المركزية خطوة إلزامية للشفاء (Source Control)",
    "next_step": "إيكو قلب إذا استمرت مزارع الدم موجبة"
  },
  {
    "id": "s15",
    "name": "15. Rhinocerebral Mucormycosis in DKA",
    "diagnosis": "فطار عفني أنفي دماغي (Mucormycosis — نخر أسود بالأنف)",
    "organism": "Rhizopus / Mucorales",
    "sensitivity": "Sensitive: Liposomal Amphotericin B | Resistant: Voriconazole!",
    "vitals": {
      "hr": 126,
      "bp": "96/58",
      "map": 71,
      "rr": 28,
      "temp": 38.7,
      "spo2": 95,
      "uop": "35 mL/hr"
    },
    "labs": {
      "lactate": "3.2",
      "wbc": "19.0",
      "crp": "230",
      "pct": "1.8",
      "cr": "1.9"
    },
    "workup": "CT/MRI جيوب ودماغ، خزعة أنسجة فورية (خيطان عريضة غير مقسمة بزوايا 90°)، سكر الدم وABG",
    "medications": "Liposomal Amphotericin B 5–10 mg/kg IV يومياً + تصحيح DKA فوراً — ممنوع Voriconazole!",
    "spectrum": "Targeted Anti-Mucor",
    "de_escalation": "التحويل لـ Posaconazole أو Isavuconazole فموياً بعد الاستقرار والجراحة",
    "next_step": "تنضير جراحي عاجل للجيوب الأنفية (ENT/Neurosurgery STAT!)"
  },
  {
    "id": "s16",
    "name": "16. Acute Ascending Cholangitis (Charcot's Triad / Reynolds)",
    "diagnosis": "التهاب أقنية صفراوية صاعد حاد مع صدمة (Reynolds Pentad)",
    "organism": "E. coli / Klebsiella / Anaerobes",
    "sensitivity": "Sensitive: Pip-Tazo, Meropenem, Ceftriaxone+Metro",
    "vitals": {
      "hr": 132,
      "bp": "78/46",
      "map": 57,
      "rr": 26,
      "temp": 39.6,
      "spo2": 93,
      "uop": "18 mL/hr"
    },
    "labs": {
      "lactate": "4.2",
      "wbc": "22.5",
      "crp": "240",
      "pct": "15.0",
      "cr": "2.0"
    },
    "workup": "LFTs (Bilirubin 6.8, ALP مرتفع)، سونار بطن (توسع CBD وحصوة)، 2× Blood Cultures",
    "medications": "Piperacillin-Tazobactam 4.5g IV q6h (أو Ceftriaxone + Metronidazole) + سوائل + Norepinephrine",
    "spectrum": "Broad Biliary + Anaerobes",
    "de_escalation": "تضييق الطيف حسب مزارع الدم والصفراء (4–7 أيام بعد التصريف)",
    "next_step": "تصريف صفراوي عاجل بـ ERCP خلال ≤ 24 ساعة (Source Control!)"
  },
  {
    "id": "s17",
    "name": "17. Spontaneous Bacterial Peritonitis (SBP) in Cirrhosis",
    "diagnosis": "التهاب بريتوان بكتيري عفوي (SBP — PMN 680/µL)",
    "organism": "E. coli / Klebsiella",
    "sensitivity": "Sensitive: Ceftriaxone, Cefotaxime",
    "vitals": {
      "hr": 112,
      "bp": "92/56",
      "map": 68,
      "rr": 22,
      "temp": 38.4,
      "spo2": 96,
      "uop": "25 mL/hr"
    },
    "labs": {
      "lactate": "2.4",
      "wbc": "14.2",
      "crp": "135",
      "pct": "3.1",
      "cr": "1.9"
    },
    "workup": "بزل استسقاء تشخيصي (Paracentesis: PMN ≥ 250 خلية/ميكرولتر!) + زرع السائل في عبوات دم",
    "medications": "Ceftriaxone 2g IV q24h (5 أيام) + IV Albumin (1.5 g/kg اليوم 1 و1 g/kg اليوم 3 لمنع الفشل الكلوي!)",
    "spectrum": "Targeted 3rd-Gen Ceph",
    "de_escalation": "بعد الشفاء: وقاية ثانوية بـ Ciprofloxacin أو TMP-SMX",
    "next_step": "مراقبة وظائف الكلى (منع Hepatorenal Syndrome)"
  },
  {
    "id": "s18",
    "name": "18. Obstructive Pyelonephritis (Urosepsis with Stone)",
    "diagnosis": "التهاب كلية انسدادي بحصوة حالب (Obstructive Urosepsis)",
    "organism": "Proteus mirabilis / E. coli",
    "sensitivity": "Sensitive: Cefepime, Meropenem",
    "vitals": {
      "hr": 134,
      "bp": "80/48",
      "map": 59,
      "rr": 28,
      "temp": 39.7,
      "spo2": 93,
      "uop": "12 mL/hr"
    },
    "labs": {
      "lactate": "4.5",
      "wbc": "23.0",
      "crp": "250",
      "pct": "16.4",
      "cr": "2.5"
    },
    "workup": "CT KUB / سونار كلى (استسقاء كلية Hydronephrosis + حصوة)، مزارع دم وبول",
    "medications": "Cefepime 2g IV q8h أو Meropenem + 30 mL/kg سوائل + Norepinephrine",
    "spectrum": "Broad Gram-Negative",
    "de_escalation": "تضييق الطيف بعد مزرعة البول والدم",
    "next_step": "تصريف بولي طارئ فوري (Double-J Stent أو Percutaneous Nephrostomy) — المضاد وحده لا يكفي!"
  },
  {
    "id": "s19",
    "name": "19. Severe Dengue with Warning Signs (Hemorrhagic)",
    "diagnosis": "حمى ضنك شديدة مع علامات إنذار وتسرب بلازما",
    "organism": "Dengue Virus (Arbovirus)",
    "sensitivity": "Supportive Care — NO NSAIDs / Aspirin!",
    "vitals": {
      "hr": 128,
      "bp": "88/68",
      "map": 75,
      "rr": 26,
      "temp": 37.4,
      "spo2": 95,
      "uop": "20 mL/hr"
    },
    "labs": {
      "lactate": "3.1",
      "wbc": "2.6",
      "crp": "25",
      "pct": "0.2",
      "cr": "1.2"
    },
    "workup": "NS1 Antigen / Dengue IgM، CBC متسلسل (Hct ارتفع > 20% + صفائح 28,000!)، LFTs",
    "medications": "إماهة وريدية بلورية دقيقة ومقننة (Ringer's Lactate 5–10 mL/kg/hr ثم خفضها مع هبوط Hct) + Acetaminophen فقط!",
    "spectrum": "No Antibiotics Indicated (Viral!)",
    "de_escalation": "إيقاف أي مضاد حيوي غير ضروري — مراقبة Hct كل 4 ساعات",
    "next_step": "مراقبة ضغط النبض الضيق (≤ 20 mmHg) والنزيف"
  },
  {
    "id": "s20",
    "name": "20. Typhoid Fever (Enteric Fever — MDR S. Typhi)",
    "diagnosis": "حمى تيفية (Enteric Fever مع تباطؤ نبض نسبي Faget Sign)",
    "organism": "Salmonella enterica serovar Typhi",
    "sensitivity": "Sensitive: Ceftriaxone, Azithromycin | Resistant: Ciprofloxacin",
    "vitals": {
      "hr": 84,
      "bp": "104/66",
      "map": 79,
      "rr": 20,
      "temp": 39.8,
      "spo2": 97,
      "uop": "45 mL/hr"
    },
    "labs": {
      "lactate": "1.8",
      "wbc": "4.8",
      "crp": "140",
      "pct": "1.5",
      "cr": "1.0"
    },
    "workup": "Blood Cultures (الأدق في الأسبوع 1)، Stool Culture، CBC (قلة كريات بيض)، LFTs",
    "medications": "Ceftriaxone 2g IV q24h (10–14 يوماً) أو Azithromycin 1g ثم 500mg PO (في XDR: Meropenem)",
    "spectrum": "Targeted Anti-Typhoid",
    "de_escalation": "التحويل لـ Azithromycin PO عند زوال الحمى والاستقرار",
    "next_step": "مراقبة مضاعفات الأسبوع 3 (ثقب الأمعاء أو نزيف هضمي)"
  },
  {
    "id": "s21",
    "name": "21. Brucellosis (Undulant Fever + Sacroiliitis)",
    "diagnosis": "حمى مالطية حادة مع التهاب مفصل حرقفي (Brucellosis)",
    "organism": "Brucella melitensis",
    "sensitivity": "Sensitive: Doxycycline + Rifampicin / Gentamicin",
    "vitals": {
      "hr": 98,
      "bp": "116/72",
      "map": 87,
      "rr": 18,
      "temp": 38.9,
      "spo2": 98,
      "uop": "55 mL/hr"
    },
    "labs": {
      "lactate": "1.1",
      "wbc": "5.4",
      "crp": "78",
      "pct": "0.4",
      "cr": "0.9"
    },
    "workup": "Rose Bengal / Brucella Agglutination (≥ 1:160)، مزارع دم مطوّلة (تنبيه المختبر لسلامة الموظفين!)، LFTs",
    "medications": "Doxycycline 100mg PO BID (6 أسابيع) + Rifampicin 600–900mg PO يومياً (6 أسابيع) أو Gentamicin IV أول 7–10 أيام",
    "spectrum": "Targeted Combination (يمنع النكس)",
    "de_escalation": "العلاج الثنائي إلزامي لـ 6 أسابيع لتجنب النكس (Relapse)",
    "next_step": "استبعاد التهاب الشغاف أو الفقار عند استمرار الحمى"
  },
  {
    "id": "s22",
    "name": "22. Severe Diabetic Foot Infection (Wagner Grade 4)",
    "diagnosis": "عدوى قدم سكرية شديدة مع التهاب عظم وغاز (DFI)",
    "organism": "Polymicrobial (MRSA + Pseudomonas + Anaerobes)",
    "sensitivity": "Broad Empiric Coverage Required",
    "vitals": {
      "hr": 120,
      "bp": "94/58",
      "map": 70,
      "rr": 24,
      "temp": 38.8,
      "spo2": 95,
      "uop": "30 mL/hr"
    },
    "labs": {
      "lactate": "3.0",
      "wbc": "20.4",
      "crp": "210",
      "pct": "5.2",
      "cr": "1.8"
    },
    "workup": "أشعة/MRI قدم، Probe-to-Bone، Doppler شرياني (ABI)، مزرعة أنسجة عميقة/عظم (وليس مسحة سطحية!)",
    "medications": "Vancomycin IV + Piperacillin-Tazobactam 4.5g IV q6h (أو Meropenem) + ضبط السكر بالإنسولين",
    "spectrum": "Broad Polymicrobial",
    "de_escalation": "تضييق الطيف بناءً على مزرعة العظم العميقة بعد التنضير",
    "next_step": "تنضير جراحي عاجل وتقييم إعادة التروية الوعائية (Vascular Surgery)"
  },
  {
    "id": "s23",
    "name": "23. Septic Arthritis (Acute Native Knee — S. aureus)",
    "diagnosis": "التهاب مفصل ركبة إنتاني حاد (Septic Arthritis)",
    "organism": "Staphylococcus aureus",
    "sensitivity": "Pending (Empiric MRSA + Gram-)",
    "vitals": {
      "hr": 116,
      "bp": "112/68",
      "map": 83,
      "rr": 22,
      "temp": 39.1,
      "spo2": 97,
      "uop": "45 mL/hr"
    },
    "labs": {
      "lactate": "2.0",
      "wbc": "17.8",
      "crp": "195",
      "pct": "3.8",
      "cr": "1.1"
    },
    "workup": "بزل مفصل عاجل (Arthrocentesis: WBC 88,000، PMN 94%، صبغة غرام ومزرعة، استبعاد بلورات النقرس)",
    "medications": "Vancomycin IV + Ceftriaxone 2g IV يومياً (حتى ظهور المزرعة)",
    "spectrum": "Targeted Joint Empiric",
    "de_escalation": "التحويل لـ Cefazolin/Oxacillin إذا ثبت أنه MSSA",
    "next_step": "غسل وتصريف جراحي للمفصل بالمنظار (Orthopedic Washout STAT!)"
  },
  {
    "id": "s24",
    "name": "24. Aspiration Pneumonia / Lung Abscess",
    "diagnosis": "التهاب رئوي استنشاقي مع خراج رئوي متكهف",
    "organism": "Oral Anaerobes + Streptococci",
    "sensitivity": "Sensitive: Ampicillin-Sulbactam, Clindamycin",
    "vitals": {
      "hr": 112,
      "bp": "110/66",
      "map": 81,
      "rr": 24,
      "temp": 38.6,
      "spo2": 90,
      "uop": "40 mL/hr"
    },
    "labs": {
      "lactate": "1.9",
      "wbc": "18.2",
      "crp": "165",
      "pct": "2.9",
      "cr": "1.0"
    },
    "workup": "CXR / CT صدر (تكهف بمستوى هواء-سائل في الفص السفلي الأيمن)، مزرعة بلغم ودم، تقييم البلع",
    "medications": "Ampicillin-Sulbactam 3g IV q6h (أو Ceftriaxone + Metronidazole) لمدة 3–6 أسابيع للخراج الرئوي",
    "spectrum": "Anaerobic + Oral Flora",
    "de_escalation": "التحويل لـ Amoxicillin-Clavulanate PO بعد التحسن السريري",
    "next_step": "علاج طبيعي للصدر وتقييم تصريف إذا فشل الدواء"
  },
  {
    "id": "s25",
    "name": "25. Acute Bacterial Prostatitis with Sepsis",
    "diagnosis": "التهاب بروستات بكتيري حاد مع تجرثم دم",
    "organism": "E. coli",
    "sensitivity": "Sensitive: Ceftriaxone, Ciprofloxacin, TMP-SMX",
    "vitals": {
      "hr": 120,
      "bp": "92/56",
      "map": 68,
      "rr": 24,
      "temp": 39.4,
      "spo2": 96,
      "uop": "25 mL/hr"
    },
    "labs": {
      "lactate": "2.8",
      "wbc": "19.2",
      "crp": "180",
      "pct": "6.5",
      "cr": "1.4"
    },
    "workup": "مزرعة بول ودم — ممنوع تدليك البروستات (Prostatic Massage يفاقم الإنتان!)، سونار مثانة لاحتباس البول",
    "medications": "Ceftriaxone 2g IV أو Ciprofloxacin IV ← ثم Ciprofloxacin أو TMP-SMX فموياً لمدة 2–4 أسابيع (اختراق ممتاز للبروستات)",
    "spectrum": "Targeted Gram-Negative",
    "de_escalation": "التحويل للفموي بعد زوال الحمى لمدة 24–48 ساعة",
    "next_step": "قسطرة فوق العانة عند احتباس البول الشديد"
  },
  {
    "id": "s26",
    "name": "26. Pelvic Inflammatory Disease (PID) with Tubo-Ovarian Abscess",
    "diagnosis": "التهاب حوض حاد مع خراج بوقي مبيضي (PID / TOA)",
    "organism": "N. gonorrhoeae + C. trachomatis + Anaerobes",
    "sensitivity": "CDC 2021 Inpatient Regimen",
    "vitals": {
      "hr": 116,
      "bp": "102/62",
      "map": 75,
      "rr": 22,
      "temp": 39.0,
      "spo2": 98,
      "uop": "40 mL/hr"
    },
    "labs": {
      "lactate": "2.2",
      "wbc": "18.6",
      "crp": "170",
      "pct": "3.4",
      "cr": "0.9"
    },
    "workup": "اختبار حمل (استبعاد Ectopic!)، مسحات NAAT للسيلان والكلاميديا، سونار حوض (كتلة 6 سم)، HIV/Syphilis",
    "medications": "Ceftriaxone 1g IV q24h + Doxycycline 100mg q12h + Metronidazole 500mg q12h (إتمام 14 يوماً)",
    "spectrum": "Polymicrobial STI + Anaerobes",
    "de_escalation": "التحويل للفموي بعد 24–48 ساعة من التحسن السريري + علاج الشريك",
    "next_step": "تصريف الخراج (IR/جراحة) إذا كان > 7–8 سم أو لم يستجب خلال 48–72 ساعة"
  },
  {
    "id": "s27",
    "name": "27. Invasive Pulmonary Aspergillosis (Neutropenic)",
    "diagnosis": "داء الرشاشيات الرئوي الغازي (Invasive Aspergillosis)",
    "organism": "Aspergillus fumigatus",
    "sensitivity": "First-line: Voriconazole / Isavuconazole",
    "vitals": {
      "hr": 118,
      "bp": "106/64",
      "map": 78,
      "rr": 28,
      "temp": 38.8,
      "spo2": 88,
      "uop": "40 mL/hr"
    },
    "labs": {
      "lactate": "2.0",
      "wbc": "0.3",
      "crp": "160",
      "pct": "0.5",
      "cr": "1.1"
    },
    "workup": "CT صدر (علامة الهالة Halo Sign!)، Serum/BAL Galactomannan، Beta-D-Glucan، فحص LFTs",
    "medications": "Voriconazole 6 mg/kg IV q12h (يوم 1) ثم 4 mg/kg q12h (أو Isavuconazole) مع مراقبة مستوى الدواء TDM",
    "spectrum": "Targeted Anti-Mold",
    "de_escalation": "المدة 6–12 أسبوعاً على الأقل حتى تعافي المناعة واختفاء الآفات",
    "next_step": "مراقبة سمية الكبد واضطرابات الرؤية مع Voriconazole"
  },
  {
    "id": "s28",
    "name": "28. Severe COVID-19 Pneumonia (Hypoxemic)",
    "diagnosis": "التهاب رئوي شديد بـ COVID-19 مع نقص أكسجة (SpO2 86%)",
    "organism": "SARS-CoV-2",
    "sensitivity": "Antiviral + Immunomodulator (WHO/NIH)",
    "vitals": {
      "hr": 114,
      "bp": "116/72",
      "map": 87,
      "rr": 30,
      "temp": 38.7,
      "spo2": 86,
      "uop": "45 mL/hr"
    },
    "labs": {
      "lactate": "1.9",
      "wbc": "5.2 (Lymphopenia)",
      "crp": "145",
      "pct": "0.18",
      "cr": "1.0"
    },
    "workup": "PCR SARS-CoV-2، CXR/CT (ارتشاحات محيطية ثنائية)، D-Dimer، Ferritin، Procalcitonin (منخفض = لا عدوى بكتيرية!)",
    "medications": "Dexamethasone 6 mg IV/PO يومياً (10 أيام) + Remdesivir IV (5 أيام) + وقاية تخثر LMWH + أكسجين/HFNC (+ Baricitinib/Tocilizumab إذا تدهور)",
    "spectrum": "No Antibiotics Needed (PCT 0.18!)",
    "de_escalation": "تجنب المضادات الحيوية غير المبررة في العدوى الفيروسية النقية",
    "next_step": "وضعية الانبطاح اليقظ (Awake Proning) ومراقبة الأكسجة"
  },
  {
    "id": "s29",
    "name": "29. Needle Stick Injury — HIV / HBV Post-Exposure (PEP)",
    "diagnosis": "إصابة وخز بإبرة ملوثة من مريض HIV+ (Occupational Exposure)",
    "organism": "HIV / HBV Exposure Risk",
    "sensitivity": "CDC PEP Protocol (< 2–72 hours)",
    "vitals": {
      "hr": 94,
      "bp": "122/76",
      "map": 91,
      "rr": 18,
      "temp": 36.8,
      "spo2": 99,
      "uop": "Normal"
    },
    "labs": {
      "lactate": "1.0",
      "wbc": "7.2",
      "crp": "2",
      "pct": "0.05",
      "cr": "0.8"
    },
    "workup": "فحص المصدر (HIV 4th gen, HBsAg, HCV Ab) + فحص خط الأساس للممارس (HIV, Anti-HBs, Cr, LFTs)",
    "medications": "HIV PEP فوراً (خلال < 2 ساعة وحتى 72س): TDF/FTC + Dolutegravir لمدة 28 يوماً + HBIG/لقاح HBV إذا لم يكن محصناً",
    "spectrum": "3-Drug Antiretroviral PEP",
    "de_escalation": "متابعة فحص HIV بعد 6 أسابيع و3–4 أشهر",
    "next_step": "غسل مكان الوخز بالماء والصابون فوراً وعدم عصر الجرح"
  },
  {
    "id": "s30",
    "name": "30. Category III Dog Bite — Rabies & Tetanus PEP",
    "diagnosis": "عضة كلب ضال عميقة باليد (فئة III — خطر داء الكلب والكزاز)",
    "organism": "Rabies Virus + Pasteurella multocida + Anaerobes",
    "sensitivity": "WHO Rabies PEP + Amoxicillin-Clavulanate",
    "vitals": {
      "hr": 102,
      "bp": "124/78",
      "map": 93,
      "rr": 18,
      "temp": 37.1,
      "spo2": 99,
      "uop": "Normal"
    },
    "labs": {
      "lactate": "1.1",
      "wbc": "9.0",
      "crp": "12",
      "pct": "0.1",
      "cr": "0.9"
    },
    "workup": "تقييم عمق الجرح والأوتار والأعصاب، مراجعة تاريخ تطعيم الكزاز (Tdap) والكلب",
    "medications": "1) غسل الجرح بالماء والصابون 15 دقيقة | 2) RIG حول الجرح | 3) لقاح Rabies (أيام 0, 3, 7, 14) | 4) Tdap | 5) Amoxicillin-Clavulanate 875mg BID (5 أيام)",
    "spectrum": "PEP + Bite Prophylaxis",
    "de_escalation": "عدم خياطة الجرح العميق قبل حقن RIG!",
    "next_step": "متابعة علامات التهاب الجرح وإتمام جدول اللقاح"
  }
];

const List<Map<String, dynamic>> kInfectiousClinicalCases = [
  {
    "id": "c1",
    "title": "حالة 01: صدمة إنتانية من مصدر بولي (Hour-1 Bundle)",
    "patient": "رجل 72 سنة، سكري وضغط، حمى 38.9°C، BP 75/40 (MAP 52)، Lactate 4.8",
    "question": "ما التدخل الأول المنقذ للحياة وفق Surviving Sepsis Hour-1 Bundle؟",
    "options": [
      "الانتظار 6 ساعات لنتيجة المزرعة",
      "سحب مزارع الدم + مضاد واسع الطيف خلال ساعة + 30 mL/kg سوائل بلورية + Norepinephrine إذا بقي MAP < 65",
      "عمل CT بطن قبل أي مضاد حيوي",
      "إعطاء مدّر بول فقط"
    ],
    "correct_index": 1,
    "explanation": "تأخير المضاد الحيوي يزيد الوفيات ~7.6% كل ساعة؛ Hour-1 Bundle يشمل اللاكتات والمزارع والمضاد والسوائل وNorepinephrine."
  },
  {
    "id": "c2",
    "title": "حالة 02: التهاب رئوي مجتمعي شديد (CURB-65 = 4)",
    "patient": "رجل 70 سنة، تشوش وعي، RR 34، BP 84/52، Urea 11 mmol/L",
    "question": "ما مكان التنويم والعلاج التجريبي الأنسب؟",
    "options": [
      "علاج منزلي بـ Amoxicillin",
      "قبول ICU + Ceftriaxone 2g IV + Azithromycin 500mg IV (أو Levofloxacin)",
      "مضاد فطري فقط",
      "مراقبة بدون مضاد"
    ],
    "correct_index": 1,
    "explanation": "CURB-65 ≥ 3 يعني خطورة وفاة 22–40% ويستدعي ICU وعلاجاً ثنائياً وريدياً."
  },
  {
    "id": "c3",
    "title": "حالة 03: التهاب سحايا بكتيري لمريض عمره 64 سنة",
    "patient": "رجل 64 سنة، حمى 39.6°C، تيبس رقبة، تشوش، CSF: PMN 2400، سكر 22",
    "question": "ما الحزمة التجريبية الصحيحة؟",
    "options": [
      "Ceftriaxone + Vancomycin + Ampicillin (لـ Listeria) + Dexamethasone قبل/مع أول جرعة",
      "Amoxicillin فموي فقط",
      "Acyclovir وحده",
      "تأخير المضاد 4 ساعات للـ MRI"
    ],
    "correct_index": 0,
    "explanation": "فوق سن 50 يجب تغطية Listeria بـ Ampicillin مع Ceftriaxone وVancomycin وDexamethasone."
  },
  {
    "id": "c4",
    "title": "حالة 04: التهاب لفافة ناخر بالساق (Necrotizing Fasciitis)",
    "patient": "مريض سكري 55 سنة، ألم مبرّح بالساق مع فقاعات نزفية وفرقعة غازية وBP 74/44",
    "question": "ما الإجراء الحاسم المنقذ للحياة؟",
    "options": [
      "تنضير جراحي طارئ فوري (STAT Debridement) + Vancomycin + Pip-Tazo + Clindamycin",
      "كمادات دافئة ومضاد فموي",
      "انتظار MRI غداً",
      "رفع الساق فقط"
    ],
    "correct_index": 0,
    "explanation": "Necrotizing Fasciitis طوارئ جراحية قصوى مع تغطية واسعة وClindamycin لإيقاف السموم."
  },
  {
    "id": "c5",
    "title": "حالة 05: التهاب شغاف صمام تاجي بـ MRSA",
    "patient": "مريض 42 سنة، حمى مستمرة، نفخة جديدة، 3 مزارع دم إيجابية لـ MRSA",
    "question": "ما العلاج القياسي الأول؟",
    "options": [
      "Vancomycin IV (هدف AUC/MIC 400–600) لمدة 6 أسابيع + TEE",
      "Amoxicillin فموي 5 أيام",
      "Azithromycin 3 أيام",
      "Metronidazole"
    ],
    "correct_index": 0,
    "explanation": "MRSA Endocarditis يتطلب Vancomycin IV بجرعة AUC/MIC (أو Daptomycin) لـ 6 أسابيع مع TEE."
  },
  {
    "id": "c6",
    "title": "حالة 06: حمى عدلية بعد العلاج الكيماوي (ANC 100)",
    "patient": "مريضة 48 سنة بعد كيماوي بـ 10 أيام، حرارة 38.9°C، ANC = 100",
    "question": "ما الإجراء الإلزامي خلال 60 دقيقة؟",
    "options": [
      "مزارع دم ثم بدء Cefepime 2g IV أو Piperacillin-Tazobactam 4.5g IV خلال ≤ 60 دقيقة",
      "إرسالها للمنزل بخافض حرارة",
      "إجراء فحص شرجي أولاً",
      "الانتظار 12 ساعة"
    ],
    "correct_index": 0,
    "explanation": "الحمى العدلية طوارئ 60 دقيقة تتطلب مضاداً مضاداً لـ Pseudomonas فوراً."
  },
  {
    "id": "c7",
    "title": "حالة 07: سل رئوي مقاوم للريفامبيسين (MDR-TB)",
    "patient": "مريض 35 سنة، GeneXpert إيجابي لـ TB مع مقاومة Rifampicin",
    "question": "ما النظام العلاجي الحديث الموصى به من WHO 2024؟",
    "options": [
      "نظام BPaLM الفموي لمدة 6 أشهر (Bedaquiline + Pretomanid + Linezolid + Moxifloxacin) + عزل N95",
      "إعادة نفس أدوية RIPE",
      "Amoxicillin أسبوعاً",
      "بدون عزل"
    ],
    "correct_index": 0,
    "explanation": "BPaLM حقق ثورة في علاج MDR-TB بفعالية عالية ومدة 6 أشهر فقط."
  },
  {
    "id": "c8",
    "title": "حالة 08: ملاريا دماغية شديدة (P. falciparum)",
    "patient": "مسافر عائد بحمى 40°C وغيبوبة وParasitemia 9%",
    "question": "ما الدواء الأول المنقذ للحياة وفق WHO؟",
    "options": [
      "IV Artesunate 2.4 mg/kg فوراً ثم كورس فموي كامل",
      "Chloroquine فموي فقط",
      "Ceftriaxone فقط",
      "الانتظار للصباح"
    ],
    "correct_index": 0,
    "explanation": "IV Artesunate هو الخط الأول عالمياً للملاريا الشديدة ويخفض الوفيات بنسبة 35%."
  },
  {
    "id": "c9",
    "title": "حالة 09: إسهال شديد بـ C. difficile (WBC 24,000)",
    "patient": "مريض 68 سنة بعد أسبوع من Clindamycin، إسهال مائي 10 مرات، Toxin+",
    "question": "ما العلاج الأول الصحيح؟",
    "options": [
      "Fidaxomicin 200mg PO BID أو Vancomycin 125mg PO QID (10 أيام) — وليس IV!",
      "Vancomycin IV",
      "Loperamide فقط",
      "استمرار Clindamycin"
    ],
    "correct_index": 0,
    "explanation": "Vancomycin الوريدي لا يصل لتجويف الأمعاء؛ يجب إعطاؤه فموياً أو إعطاء Fidaxomicin PO."
  },
  {
    "id": "c10",
    "title": "حالة 10: مريض HIV بـ CD4 = 60 والتهاب رئة PCP",
    "patient": "مريض HIV، سعال جاف، SpO2 84%، PaO2 = 56 mmHg، LDH مرتفع",
    "question": "ما العلاج القياسي الصحيح؟",
    "options": [
      "TMP-SMX IV لمدة 21 يوماً + Prednisone (لأن PaO2 < 70 mmHg)",
      "Amoxicillin 5 أيام",
      "Acyclovir",
      "بدون ستيرويدات"
    ],
    "correct_index": 0,
    "explanation": "إضافة الستيرويدات لـ TMP-SMX عند PaO2 < 70 mmHg ينقذ الرئة ويخفض الوفيات."
  }
];

const List<Map<String, dynamic>> kInfectiousFlashcards = [
  {
    "front": "ما هي العناصر الخمسة لـ Hour-1 Sepsis Bundle؟",
    "back": "1) Lactate، 2) مزارع دم قبل المضاد، 3) مضاد واسع خلال ساعة، 4) 30 mL/kg سوائل، 5) Norepinephrine إذا بقي MAP < 65."
  },
  {
    "front": "ما عناصر مقياس CURB-65؟",
    "back": "Confusion, Urea > 7 mmol/L, RR ≥ 30, BP < 90/60, Age ≥ 65 (≥ 3 = ICU)."
  },
  {
    "front": "ما العلاج التجريبي للحمى العدلية (Neutropenic Fever)؟",
    "back": "Cefepime 2g IV q8h أو Piperacillin-Tazobactam 4.5g IV q6h خلال ≤ 60 دقيقة."
  },
  {
    "front": "ما علاج Necrotizing Fasciitis؟",
    "back": "تنضير جراحي فوري (STAT) + Vancomycin + Pip-Tazo + Clindamycin (Anti-toxin)."
  },
  {
    "front": "ما علاج السحايا البكتيري فوق سن 50؟",
    "back": "Ceftriaxone + Vancomycin + Ampicillin (لـ Listeria) + Dexamethasone قبل/مع أول جرعة."
  },
  {
    "front": "ما الهدف الحديث لجرعة Vancomycin؟",
    "back": "AUC/MIC بين 400–600 (أكثر أماناً للكلى من Trough وحده)."
  },
  {
    "front": "ما الخط الأول لعلاج C. difficile ولماذا يُمنع Vancomycin IV؟",
    "back": "Fidaxomicin PO أو Vancomycin PO (10 أيام)؛ لأن IV لا يعبر لتجويف الأمعاء!"
  },
  {
    "front": "ما علاج الزهري الأولي والثانوي؟",
    "back": "Benzathine Penicillin G 2.4 مليون وحدة IM جرعة واحدة."
  },
  {
    "front": "ما تعريف MDR-TB وما نظام WHO الحديث؟",
    "back": "مقاومة INH + Rifampicin؛ النظام الحديث: BPaLM الفموي لمدة 6 أشهر."
  },
  {
    "front": "ما توقيت ومدة HIV PEP؟",
    "back": "خلال ≤ 72 ساعة (الأفضل < 2 ساعة) لمدة 28 يوماً بـ 3 أدوية (TDF/FTC + Dolutegravir)."
  },
  {
    "front": "ما تعريف الصدمة الإنتانية في Sepsis-3؟",
    "back": "الحاجة لـ Vasopressors لإبقاء MAP ≥ 65 + Lactate > 2 mmol/L رغم السوائل الكافية."
  },
  {
    "front": "ما الخط الأول للملاريا الشديدة (P. falciparum)؟",
    "back": "IV Artesunate 2.4 mg/kg ثم كورس فموي كامل من Artemether-Lumefantrine."
  },
  {
    "front": "متى نضيف الستيرويدات في علاج PCP لمرضى HIV؟",
    "back": "عندما يكون PaO2 < 70 mmHg أو A-a gradient > 35."
  },
  {
    "front": "لماذا يُمنع Daptomycin في الالتهاب الرئوي؟",
    "back": "لأنه يتعطل بواسطة Surfactant الحويصلات الرئوية!"
  },
  {
    "front": "ما طيف أجيال السيفالوسبورينات (1 إلى 5)؟",
    "back": "1: Gram+ | 3: Gram- | 4 (Cefepime): واسع+Pseudomonas | 5 (Ceftaroline): يشمل MRSA."
  },
  {
    "front": "ما الخط الأول لعلاج ESBL Bacteremia؟",
    "back": "Carbapenem (Meropenem 1g IV q8h أو Ertapenem)."
  },
  {
    "front": "ما علامات الإنذار في حمى الضنك (Dengue)؟",
    "back": "ألم بطني شديد، قيء مستمر، نزيف، خمول، وارتفاع Hct ≥ 20% مع هبوط صفائح."
  },
  {
    "front": "ما الخط الأول لفطريات الدم (Candidemia)؟",
    "back": "Echinocandin (Caspofungin/Micafungin) + إزالة القسطرة المركزية + فحص قاع العين."
  },
  {
    "front": "ما علاج Mucormycosis وهل ينفع Voriconazole؟",
    "back": "Liposomal Amphotericin B + تنضير جراحي فوري (Voriconazole لا يعمل ضده!)."
  },
  {
    "front": "ما بروتوكول Rabies PEP لعضة فئة III؟",
    "back": "غسل 15 دقيقة + RIG حول الجرح (قبل أي خياطة!) + لقاح Rabies (أيام 0, 3, 7, 14)."
  }
];

const List<Map<String, dynamic>> kInfectiousFinalExam = [
  {
    "question": "1. أي مؤشر مخبري يُعد الأدق للتمييز بين العدوى البكتيرية والفيروسية وتوجيه إيقاف المضاد الحيوي؟",
    "options": [
      "ESR",
      "Procalcitonin (PCT)",
      "الهيماتوكريت",
      "البوتاسيوم"
    ],
    "correct_index": 1
  },
  {
    "question": "2. ما عناصر مقياس qSOFA السريع عند السرير؟",
    "options": [
      "RR ≥ 22، SBP ≤ 100، وتغير الوعي GCS < 15",
      "الحرارة فقط",
      "السكر والوزن",
      "الطول والنبض"
    ],
    "correct_index": 0
  },
  {
    "question": "3. ما الهدف الدوائي الحديث لجرعة Vancomycin وفق إرشادات IDSA؟",
    "options": [
      "AUC/MIC بين 400–600",
      "AUC/MIC = 50",
      "لا يحتاج مراقبة",
      "جرعة ثابتة للجميع"
    ],
    "correct_index": 0
  },
  {
    "question": "4. لماذا يُمنع استخدام Daptomycin في الالتهاب الرئوي (Pneumonia)؟",
    "options": [
      "لأنه يتعطل بواسطة Surfactant الرئوي",
      "لأنه لا يغطي Gram+",
      "لأنه يسبب إسهالاً فقط",
      "لأنه فموي فقط"
    ],
    "correct_index": 0
  },
  {
    "question": "5. ما الخط العلاجي الأول لعدوى الدم ببكتيريا ESBL (مثل E. coli ESBL+)؟",
    "options": [
      "Carbapenem (Meropenem)",
      "Amoxicillin",
      "Cefazolin",
      "Nitrofurantoin"
    ],
    "correct_index": 0
  },
  {
    "question": "6. أي سيفالوسبورين من الجيل الخامس يغطي MRSA؟",
    "options": [
      "Ceftaroline",
      "Cefazolin",
      "Cefuroxime",
      "Ceftriaxone"
    ],
    "correct_index": 0
  },
  {
    "question": "7. مريض CAP درجته 4 على CURB-65 — ما القرار الصحيح؟",
    "options": [
      "قبول ICU + Ceftriaxone IV + Azithromycin IV (أو Levofloxacin)",
      "علاج منزلي",
      "مضاد فطري",
      "مراقبة فقط"
    ],
    "correct_index": 0
  },
  {
    "question": "8. ما المدة القياسية لعلاج VAP غير المختلط وفق IDSA/ATS؟",
    "options": [
      "7 أيام",
      "30 يوماً",
      "يومان",
      "3 أشهر"
    ],
    "correct_index": 0
  },
  {
    "question": "9. ما النظام العلاجي الفموي الحديث لـ MDR-TB (WHO 2024)؟",
    "options": [
      "BPaLM لمدة 6 أشهر",
      "Amoxicillin أسبوعاً",
      "Acyclovir",
      "Fluconazole"
    ],
    "correct_index": 0
  },
  {
    "question": "10. لماذا يُمنع Nitrofurantoin في التهاب الحويضة والكلية (Pyelonephritis)؟",
    "options": [
      "لأنه لا يحقق تركيزاً علاجياً في أنسجة الكلى",
      "لأنه يرفع السكر",
      "لأنه يعالج الفيروسات",
      "لأنه وريدي فقط"
    ],
    "correct_index": 0
  },
  {
    "question": "11. ما العلاج الأول لعدوى السيلان (Uncomplicated Gonorrhea) حسب CDC؟",
    "options": [
      "Ceftriaxone 500 mg IM جرعة واحدة",
      "Metronidazole",
      "Nitrofurantoin",
      "Acyclovir"
    ],
    "correct_index": 0
  },
  {
    "question": "12. ما كمية السوائل البلورية المبدئية في Surviving Sepsis Hour-1 Bundle؟",
    "options": [
      "30 mL/kg",
      "5 mL/kg",
      "100 mL/kg",
      "0 mL"
    ],
    "correct_index": 0
  },
  {
    "question": "13. ما الدواء الأول لرفع MAP ≥ 65 في الصدمة الإنتانية؟",
    "options": [
      "Norepinephrine",
      "Atropine",
      "Furosemide",
      "Propofol"
    ],
    "correct_index": 0
  },
  {
    "question": "14. أي مضاد يُضاف لعلاج السحايا البكتيري فوق سن 50 لتغطية Listeria؟",
    "options": [
      "Ampicillin 2g IV q4h",
      "Metronidazole",
      "Azithromycin",
      "Fluconazole"
    ],
    "correct_index": 0
  },
  {
    "question": "15. ما الخط الأول للملاريا الشديدة (Severe P. falciparum Malaria) وفق WHO؟",
    "options": [
      "IV Artesunate",
      "Amoxicillin",
      "Ciprofloxacin",
      "Acyclovir"
    ],
    "correct_index": 0
  },
  {
    "question": "16. ما الدواء الممنوع في حمى الضنك (Dengue) لخطر النزيف؟",
    "options": [
      "الأسبرين ومضادات الالتهاب NSAIDs",
      "الباراسيتامول",
      "المحاليل البلورية",
      "الأكسجين"
    ],
    "correct_index": 0
  },
  {
    "question": "17. لماذا يُضاف Clindamycin في علاج Necrotizing Fasciitis؟",
    "options": [
      "لتثبيط إفراز السموم البكتيرية (Anti-toxin)",
      "كخافض حرارة",
      "لعلاج الفطريات",
      "لرفع الضغط"
    ],
    "correct_index": 0
  },
  {
    "question": "18. ما المهلة القصوى لبدء Cefepime/Pip-Tazo في الحمى العدلية (Neutropenic Fever)؟",
    "options": [
      "خلال ≤ 60 دقيقة",
      "بعد 12 ساعة",
      "بعد 3 أيام",
      "لا حاجة لمضاد"
    ],
    "correct_index": 0
  },
  {
    "question": "19. متى تُضاف الستيرويدات (Prednisone) إلى TMP-SMX في علاج PCP لدى مريض HIV؟",
    "options": [
      "عندما يكون PaO2 < 70 mmHg أو A-a > 35",
      "لا تُضاف أبداً",
      "عند CD4 > 500",
      "فقط عند الحمى"
    ],
    "correct_index": 0
  },
  {
    "question": "20. ما الخط الأول لعلاج فطريات الدم (Candidemia) في مريض ICU؟",
    "options": [
      "Echinocandin (Caspofungin/Micafungin) + إزالة القسطرة",
      "Metronidazole",
      "Acyclovir",
      "Ceftriaxone"
    ],
    "correct_index": 0
  },
  {
    "question": "21. ما العلاج الدوائي الأول لـ Mucormycosis في مريض DKA؟",
    "options": [
      "Liposomal Amphotericin B + تنضير جراحي فوري",
      "Voriconazole وحده",
      "Amoxicillin",
      "Oseltamivir"
    ],
    "correct_index": 0
  },
  {
    "question": "22. ما طريقة إعطاء Vancomycin لعلاج C. difficile Colitis؟",
    "options": [
      "فموياً (PO) — لأن الوريدي لا يصل لتجويف الأمعاء!",
      "وريدياً فقط",
      "عضلياً",
      "تحت الجلد"
    ],
    "correct_index": 0
  },
  {
    "question": "23. ما الوسيلة الإلزامية لتنظيف اليدين بعد ملامسة مريض C. difficile؟",
    "options": [
      "الماء والصابون (لأن الكحول لا يقتل الأبواغ)",
      "المعقم الكحولي فقط",
      "منديل جاف",
      "لا حاجة"
    ],
    "correct_index": 0
  },
  {
    "question": "24. ما نوع العزل والكمامة الإلزاميان لمريض السل الرئوي النشط (Active Pulmonary TB)؟",
    "options": [
      "عزل هوائي (Airborne — غرفة ضغط سالب + كمامة N95)",
      "عزل تلامسي فقط",
      "بدون كمامة",
      "كمامة قماشية"
    ],
    "correct_index": 0
  },
  {
    "question": "25. ما المهلة القصوى لبدء الوقاية بعد التعرض لـ HIV (HIV PEP)؟",
    "options": [
      "خلال ≤ 72 ساعة (والأفضل < ساعتين) لمدة 28 يوماً",
      "بعد أسبوعين",
      "بعد شهر",
      "لا يوجد PEP"
    ],
    "correct_index": 0
  }
];
