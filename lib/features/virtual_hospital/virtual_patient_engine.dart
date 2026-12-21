import 'package:flutter/material.dart';

const String kHospitalDisclaimer =
    '⚠️ تنبيه تعليمي طبي: جميع المرضى والسيناريوهات والنتائج في مستشفى لمحة الافتراضي تعليمية وافتراضية بالكامل، ومبنية على إرشادات سريرية دولية معتمدة، ولا تُعد بديلاً عن التدريب السريري المباشر أو الإشراف الطبي أو ترخيصاً لممارسة المهنة.';

class HospitalVitals {
  final int hr;
  final int sbp;
  final int dbp;
  final int spo2;
  final int rr;
  final double temp;
  final int gcs;
  final String rhythm;

  const HospitalVitals({
    required this.hr,
    required this.sbp,
    required this.dbp,
    required this.spo2,
    required this.rr,
    required this.temp,
    required this.gcs,
    required this.rhythm,
  });

  String get bpText => '$sbp/$dbp';
  int get map => ((sbp + 2 * dbp) / 3).round();
  bool get isCritical =>
      hr == 0 || hr > 130 || hr < 45 || map < 65 || spo2 < 90 || gcs <= 10;
}

class HospitalLabItem {
  final String category; // CBC, ABG, Electrolytes, Renal, Liver, Troponin, Coag, Glucose, Lactate, Culture, Urinalysis
  final String name;
  final String value;
  final String referenceRange;
  final bool isAbnormal;
  final String interpretation;

  const HospitalLabItem({
    required this.category,
    required this.name,
    required this.value,
    required this.referenceRange,
    required this.isAbnormal,
    required this.interpretation,
  });
}

class HospitalImagingItem {
  final String modality; // CXR, CT Brain, CT Chest, CT Abdomen, Ultrasound, EFAST
  final String title;
  final String findings;
  final String interpretation;

  const HospitalImagingItem({
    required this.modality,
    required this.title,
    required this.findings,
    required this.interpretation,
  });
}

class HospitalMedReview {
  final String drugName;
  final String dose;
  final String safetyNote;
  final bool hasInteractionOrAlert;

  const HospitalMedReview({
    required this.drugName,
    required this.dose,
    required this.safetyNote,
    required this.hasInteractionOrAlert,
  });
}

class JourneyDecision {
  final String id;
  final String label;
  final bool isCorrect;
  final int pointsDelta;
  final String rationale;
  final String patientResponse;
  final HospitalVitals nextVitals;

  const JourneyDecision({
    required this.id,
    required this.label,
    required this.isCorrect,
    required this.pointsDelta,
    required this.rationale,
    required this.patientResponse,
    required this.nextVitals,
  });
}

class JourneyStage {
  final String departmentCode; // ER, CCU, ICU, PICU, NICU, OR, ANESTHESIA, WARD, ID
  final String departmentTitleAr;
  final String stagePrompt;
  final List<JourneyDecision> decisions;
  final String? transferButtonLabel;

  const JourneyStage({
    required this.departmentCode,
    required this.departmentTitleAr,
    required this.stagePrompt,
    required this.decisions,
    this.transferButtonLabel,
  });
}

class VirtualPatientJourney {
  final String id;
  final String titleAr;
  final String titleEn;
  final String difficulty; // مبتدئ | متوسط | متقدم | خبير
  final List<String> pathwayDepartments;
  final String patientName;
  final String ageGender;
  final String allergies;
  final String chiefComplaint;
  final String history;
  final String physicalExam;
  final HospitalVitals initialVitals;
  final String ecgSummary;
  final String ecgDetails;
  final List<HospitalLabItem> labs;
  final List<HospitalImagingItem> imaging;
  final List<HospitalMedReview> pharmacyReview;
  final List<JourneyStage> stages;
  final String finalDiagnosis;
  final String scientificSummary;
  final List<String> references;

  const VirtualPatientJourney({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.difficulty,
    required this.pathwayDepartments,
    required this.patientName,
    required this.ageGender,
    required this.allergies,
    required this.chiefComplaint,
    required this.history,
    required this.physicalExam,
    required this.initialVitals,
    required this.ecgSummary,
    required this.ecgDetails,
    required this.labs,
    required this.imaging,
    required this.pharmacyReview,
    required this.stages,
    required this.finalDiagnosis,
    required this.scientificSummary,
    required this.references,
  });
}

class HospitalDepartmentMeta {
  final String id;
  final String code;
  final String nameAr;
  final String nameEn;
  final String description;
  final int scenariosCount;
  final String difficulty;
  final IconData icon;
  final Color accent;
  final String? linkedSimId; // 'emergency_center' or 'icu_simulation'
  final String? defaultJourneyId;

  const HospitalDepartmentMeta({
    required this.id,
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.description,
    required this.scenariosCount,
    required this.difficulty,
    required this.icon,
    required this.accent,
    this.linkedSimId,
    this.defaultJourneyId,
  });
}

const List<HospitalDepartmentMeta> kHospitalDepartments = [
  HospitalDepartmentMeta(
    id: 'dept_er',
    code: 'ER',
    nameAr: 'قسم الطوارئ والإنعاش',
    nameEn: 'EMERGENCY DEPARTMENT',
    description: 'استقبال الحالات الحرجة، توقف القلب، الصدمات، النزيف، السكتة، والتسمم (مرتبط بمركز لمحة للطوارئ).',
    scenariosCount: 14,
    difficulty: 'مبتدئ → خبير',
    icon: Icons.emergency_rounded,
    accent: Color(0xFFDC2626),
    linkedSimId: 'emergency_center',
  ),
  HospitalDepartmentMeta(
    id: 'dept_icu',
    code: 'ICU',
    nameAr: 'العناية المركزة',
    nameEn: 'INTENSIVE CARE UNIT',
    description: 'مراقبة الحالات الحرجة، التنفس الصناعي، الإنتان، ABG، ومتابعة الدورة الدموية (مرتبط بمحاكي ICU).',
    scenariosCount: 12,
    difficulty: 'متوسط → خبير',
    icon: Icons.monitor_heart_rounded,
    accent: Color(0xFF123B70),
    linkedSimId: 'icu_simulation',
  ),
  HospitalDepartmentMeta(
    id: 'dept_ccu',
    code: 'CCU',
    nameAr: 'العناية القلبية',
    nameEn: 'CORONARY CARE UNIT',
    description: 'احتشاء عضلة القلب STEMI، اضطرابات النظم، الصدمة القلبية، ومراقبة ECG المستمرة.',
    scenariosCount: 4,
    difficulty: 'متقدم',
    icon: Icons.favorite_rounded,
    accent: Color(0xFFB91C1C),
    defaultJourneyId: 'journey_stemi_er_ccu_ward',
  ),
  HospitalDepartmentMeta(
    id: 'dept_picu',
    code: 'PICU',
    nameAr: 'عناية الأطفال المركزة',
    nameEn: 'PEDIATRIC ICU',
    description: 'حالات الأطفال الحرجة، الجفاف الشديد، التشنجات، DKA، ومراقبة المؤشرات حسب العمر.',
    scenariosCount: 3,
    difficulty: 'متقدم',
    icon: Icons.child_care_rounded,
    accent: Color(0xFF0284C7),
    defaultJourneyId: 'journey_picu_dehydration',
  ),
  HospitalDepartmentMeta(
    id: 'dept_nicu',
    code: 'NICU',
    nameAr: 'عناية حديثي الولادة',
    nameEn: 'NEONATAL ICU',
    description: 'الخداج، ضائقة التنفس الوليدية RDS، اليرقان، انخفاض السكر، والإنعاش الوليدي.',
    scenariosCount: 3,
    difficulty: 'خبير',
    icon: Icons.crib_rounded,
    accent: Color(0xFF7C3AED),
    defaultJourneyId: 'journey_nicu_rds',
  ),
  HospitalDepartmentMeta(
    id: 'dept_or',
    code: 'OR',
    nameAr: 'قسم العمليات الجراحية',
    nameEn: 'OPERATING ROOM',
    description: 'تجهيز المريض، قائمة WHO لسلامة الجراحة، التعقيم، ومراحل العملية وما بعدها.',
    scenariosCount: 3,
    difficulty: 'متوسط',
    icon: Icons.medical_services_rounded,
    accent: Color(0xFF0F766E),
    defaultJourneyId: 'journey_or_anesthesia_ward',
  ),
  HospitalDepartmentMeta(
    id: 'dept_anesthesia',
    code: 'ANES',
    nameAr: 'قسم التخدير والإفاقة',
    nameEn: 'ANESTHESIA DEPARTMENT',
    description: 'تقييم مجرى الهواء Mallampati، أساسيات التخدير، التنبيب التعليمي، والمضاعفات والإفاقة.',
    scenariosCount: 3,
    difficulty: 'متقدم',
    icon: Icons.air_rounded,
    accent: Color(0xFF2563EB),
    defaultJourneyId: 'journey_or_anesthesia_ward',
  ),
  HospitalDepartmentMeta(
    id: 'dept_lab',
    code: 'LAB',
    nameAr: 'المختبر المركزي',
    nameEn: 'CENTRAL LABORATORY',
    description: 'CBC, ABG, Electrolytes, Renal, Liver, Troponin, Coag, Glucose, Lactate, Blood Culture, Urinalysis.',
    scenariosCount: 11,
    difficulty: 'مبتدئ → متقدم',
    icon: Icons.science_rounded,
    accent: Color(0xFF059669),
    defaultJourneyId: 'journey_sepsis_er_icu_id',
  ),
  HospitalDepartmentMeta(
    id: 'dept_radiology',
    code: 'RAD',
    nameAr: 'قسم الأشعة والتصوير',
    nameEn: 'RADIOLOGY DEPARTMENT',
    description: 'CXR, CT Brain, CT Chest, CT Abdomen, Ultrasound, EFAST مع تكبير وتحليل تعليمي.',
    scenariosCount: 6,
    difficulty: 'متوسط',
    icon: Icons.biotech_rounded,
    accent: Color(0xFF4F46E5),
    defaultJourneyId: 'journey_stemi_er_ccu_ward',
  ),
  HospitalDepartmentMeta(
    id: 'dept_ward',
    code: 'WARD',
    nameAr: 'قسم التنويم العام',
    nameEn: 'GENERAL WARD',
    description: 'متابعة المرضى بعد استقرارهم، تقييم العلامات الحيوية والأدوية، وخطة الخروج التعليمية.',
    scenariosCount: 4,
    difficulty: 'مبتدئ',
    icon: Icons.local_hospital_rounded,
    accent: Color(0xFF2475B9),
    defaultJourneyId: 'journey_stemi_er_ccu_ward',
  ),
  HospitalDepartmentMeta(
    id: 'dept_pharmacy',
    code: 'PHARM',
    nameAr: 'الصيدلية السريرية',
    nameEn: 'CLINICAL PHARMACY',
    description: 'مراجعة الأدوية، التداخلات الدوائية، الحساسية، حساب الجرعات، وسلامة الوصفات.',
    scenariosCount: 4,
    difficulty: 'متوسط',
    icon: Icons.medication_rounded,
    accent: Color(0xFFD97706),
    defaultJourneyId: 'journey_sepsis_er_icu_id',
  ),
  HospitalDepartmentMeta(
    id: 'dept_id',
    code: 'ID',
    nameAr: 'قسم الأمراض المعدية',
    nameEn: 'INFECTIOUS DISEASES',
    description: 'تفسير المزارع، اختيار المضادات الحيوية، مقاومة المضادات، ومكافحة العدوى والعزل.',
    scenariosCount: 3,
    difficulty: 'متقدم',
    icon: Icons.coronavirus_rounded,
    accent: Color(0xFF9333EA),
    defaultJourneyId: 'journey_sepsis_er_icu_id',
  ),
];

// ============================================================================
// VIRTUAL PATIENT JOURNEYS (Multi-department linked clinical trajectories)
// ============================================================================
const List<VirtualPatientJourney> kVirtualPatientJourneys = [
  // 1. ER -> CCU -> WARD (STEMI Full Hospital Journey)
  VirtualPatientJourney(
    id: 'journey_stemi_er_ccu_ward',
    titleAr: 'رحلة مريض احتشاء عضلة القلب الحاد (ER ← CCU ← التنويم)',
    titleEn: 'Anterior STEMI Full Hospital Journey',
    difficulty: 'متقدم',
    pathwayDepartments: ['ER', 'LAB/ECG', 'CCU', 'WARD'],
    patientName: 'سالم عبدالله (افتراضي)',
    ageGender: '59 سنة • ذكر',
    allergies: 'لا توجد حساسية معروفة',
    chiefComplaint: 'ألم صدري ضاغط شديد خلف القص ينتشر للذراع اليسرى منذ 40 دقيقة مع تعرق غزير.',
    history: 'سكري نوع 2، ارتفاع ضغط، مدخن.',
    physicalExam: 'شاحب ومتعرق، S4 خفيف، الرئتان صافيتان في القاعدتين، نبض محيطي متناظر.',
    initialVitals: HospitalVitals(
      hr: 108,
      sbp: 102,
      dbp: 68,
      spo2: 93,
      rr: 22,
      temp: 36.8,
      gcs: 15,
      rhythm: 'Sinus Tachycardia + ST Elevation V1-V4',
    ),
    ecgSummary: 'ارتفاع قطعة ST بمقدار 4 ملم في V1–V4 مع انخفاض مقابل في II, III, aVF',
    ecgDetails: 'Acute Anterior STEMI — يتطلب تفعيل قسطرة القلب الأولية Primary PCI خلال < 90 دقيقة.',
    labs: [
      HospitalLabItem(category: 'Troponin', name: 'hs-Troponin I', value: '1,420 ng/L', referenceRange: '< 19 ng/L', isAbnormal: true, interpretation: 'ارتفاع حاد يؤكد نخر عضلة القلب الحاد.'),
      HospitalLabItem(category: 'CBC', name: 'Hemoglobin / WBC', value: '14.2 g/dL / 11.8', referenceRange: '13-17 / 4-11', isAbnormal: false, interpretation: 'لا يوجد فقر دم يمنع مضادات التخثر.'),
      HospitalLabItem(category: 'Electrolytes', name: 'K+ / Mg++', value: '4.1 / 2.0 mEq/L', referenceRange: '3.5-5.0 / 1.7-2.2', isAbnormal: false, interpretation: 'شوارد مستقرة وتُراقب في CCU لتجنب اضطراب النظم.'),
      HospitalLabItem(category: 'Renal', name: 'Creatinine', value: '1.0 mg/dL', referenceRange: '0.7-1.3 mg/dL', isAbnormal: false, interpretation: 'وظيفة كلوية مناسبة لصبغة القسطرة.'),
    ],
    imaging: [
      HospitalImagingItem(modality: 'CXR', title: 'أشعة صدر متنقلة', findings: 'حجم القلب طبيعي، لا يوجد توسع منصفي أو وذمة رئوية حادة.', interpretation: 'تستبعد تسلخ الأبهر الظاهر وتؤكد استقرار التروية الرئوية.'),
    ],
    pharmacyReview: [
      HospitalMedReview(drugName: 'Aspirin 300 mg + Ticagrelor 180 mg', dose: 'Loading Dose', safetyNote: 'مضاد صفيحات مزدوج أساسي قبل القسطرة.', hasInteractionOrAlert: false),
      HospitalMedReview(drugName: 'Nitroglycerin SL', dose: '0.4 mg', safetyNote: 'يُمنع إذا كان الضغط < 90 أو تناول مثبطات PDE-5 خلال 24-48 ساعة.', hasInteractionOrAlert: true),
    ],
    stages: [
      JourneyStage(
        departmentCode: 'ER',
        departmentTitleAr: 'المرحلة 1 — قسم الطوارئ (ER)',
        stagePrompt: 'وصل المريض للتو بشكوى ألم صدري حاد وارتفاع ST في V1-V4. ما القرار الأولي الحاسم؟',
        transferButtonLabel: 'نقل المريض إلى العناية القلبية (CCU)',
        decisions: [
          JourneyDecision(
            id: 's1_a',
            label: 'إعطاء Aspirin 300mg + مضاد صفيحات ثانٍ + تفعيل القسطرة الأولية Primary PCI فوراً',
            isCorrect: true,
            pointsDelta: 30,
            rationale: 'إعادة التروية السريعة عبر Primary PCI مع DAPT هي المعيار الذهبي لإنقاذ عضلة القلب (ESC/AHA).',
            patientResponse: 'تحسن الألم تدريجياً، وتم فتح الشريان الأمامي النازل LAD بنجاح.',
            nextVitals: HospitalVitals(hr: 88, sbp: 118, dbp: 74, spo2: 97, rr: 17, temp: 36.8, gcs: 15, rhythm: 'Normal Sinus Rhythm (ST resolving)'),
          ),
          JourneyDecision(
            id: 's1_b',
            label: 'الانتظار 4 ساعات لإعادة التروبونين قبل اتخاذ قرار القسطرة',
            isCorrect: false,
            pointsDelta: -20,
            rationale: 'تأخير إعادة التروية في STEMI يوسع الاحتشاء ويؤدي لصدمة قلبية.',
            patientResponse: 'تدهور الضغط وظهرت خوارج انقباض بطينية متكررة!',
            nextVitals: HospitalVitals(hr: 124, sbp: 84, dbp: 52, spo2: 90, rr: 26, temp: 36.8, gcs: 14, rhythm: 'Sinus Tachycardia + Frequent PVCs'),
          ),
        ],
      ),
      JourneyStage(
        departmentCode: 'CCU',
        departmentTitleAr: 'المرحلة 2 — العناية القلبية (CCU)',
        stagePrompt: 'بعد القسطرة ونقل المريض إلى CCU، سجل المريض استقراراً في النظم. ما خطة المتابعة القلبية؟',
        transferButtonLabel: 'نقل المريض إلى قسم التنويم (General Ward)',
        decisions: [
          JourneyDecision(
            id: 's2_a',
            label: 'مراقبة ECG مستمرة 24-48 ساعة + Statin عالي الشدة + Beta-blocker وACEi حسب الضغط + إيكو قلب',
            isCorrect: true,
            pointsDelta: 30,
            rationale: 'المتابعة في CCU تقي من اضطرابات النظم المتأخرة وتبدأ العلاج الوقائي الثانوي.',
            patientResponse: 'استقرار كامل في النظم، EF 48%، ولا توجد مضاعفات.',
            nextVitals: HospitalVitals(hr: 74, sbp: 120, dbp: 76, spo2: 98, rr: 15, temp: 36.7, gcs: 15, rhythm: 'Normal Sinus Rhythm'),
          ),
          JourneyDecision(
            id: 's2_b',
            label: 'إيقاف مضادات الصفيحات بعد القسطرة مباشرة لتجنب النزيف',
            isCorrect: false,
            pointsDelta: -20,
            rationale: 'إيقاف DAPT مبكراً يسبب تخثر الدعامة الحاد (Acute Stent Thrombosis) المميت.',
            patientResponse: 'عودة ألم الصدر وارتفاع ST مجدداً!',
            nextVitals: HospitalVitals(hr: 118, sbp: 90, dbp: 58, spo2: 92, rr: 24, temp: 36.8, gcs: 15, rhythm: 'Recurrent ST Elevation'),
          ),
        ],
      ),
      JourneyStage(
        departmentCode: 'WARD',
        departmentTitleAr: 'المرحلة 3 — قسم التنويم وخطة الخروج (General Ward)',
        stagePrompt: 'المريض مستقر في اليوم الرابع وجاهز للتقييم للخروج. ما خطة الخروج التعليمية الصحيحة؟',
        decisions: [
          JourneyDecision(
            id: 's3_a',
            label: 'الالتزام بـ DAPT + Statin + إيقاف التدخين + تأهيل قلبي ومراجعة عيادة القلب خلال أسبوعين',
            isCorrect: true,
            pointsDelta: 20,
            rationale: 'الوقاية الثانوية والتأهيل القلبي يخفضان الوفيات وإعادة التنويم بشكل كبير.',
            patientResponse: 'تخرج المريض بحالة مستقرة وخطة متابعة واضحة.',
            nextVitals: HospitalVitals(hr: 70, sbp: 122, dbp: 76, spo2: 99, rr: 14, temp: 36.7, gcs: 15, rhythm: 'Normal Sinus Rhythm'),
          ),
        ],
      ),
    ],
    finalDiagnosis: 'احتشاء عضلة القلب الأمامي الحاد (Anterior STEMI) — معالج بالقسطرة الأولية',
    scientificSummary: 'تبدأ الرحلة في الطوارئ بالتشخيص الفوري عبر ECG وإعطاء DAPT وتفعيل Primary PCI، ثم المراقبة في CCU، وأخيراً التنويم وخطة الوقاية الثانوية.',
    references: ['ESC 2023 ACS Guidelines', 'AHA/ACC STEMI Guidelines'],
  ),

  // 2. ER -> ICU -> ID/PHARM -> WARD (Septic Shock Journey)
  VirtualPatientJourney(
    id: 'journey_sepsis_er_icu_id',
    titleAr: 'رحلة مريض الصدمة الإنتانية (ER ← المختبر ← ICU ← الأمراض المعدية والصيدلية)',
    titleEn: 'Septic Shock Multi-Department Journey',
    difficulty: 'خبير',
    pathwayDepartments: ['ER', 'LAB', 'ICU', 'ID/PHARM'],
    patientName: 'فاطمة حسن (افتراضية)',
    ageGender: '67 سنة • أنثى',
    allergies: 'حساسية من البنسلين (طفح شديد)',
    chiefComplaint: 'حمى شديدة، قشعريرة، وهبوط ضغط مع تشوش ذهني.',
    history: 'حصوات كلوية سابقة، التهاب مسالك بولية متكرر.',
    physicalExam: 'أطراف دافئة، ألم خاصرة يمنى، GCS 13، نقص إدرار بول.',
    initialVitals: HospitalVitals(
      hr: 126,
      sbp: 78,
      dbp: 44,
      spo2: 92,
      rr: 28,
      temp: 39.4,
      gcs: 13,
      rhythm: 'Sinus Tachycardia',
    ),
    ecgSummary: 'تسرع جيبي 126/دقيقة بدون تبدلات إقفارية حادة',
    ecgDetails: 'استجابة ديناميكية للصدمة الإنتانية.',
    labs: [
      HospitalLabItem(category: 'Lactate', name: 'Serum Lactate', value: '5.1 mmol/L', referenceRange: '< 2.0 mmol/L', isAbnormal: true, interpretation: 'نقص تروية نسيجي حاد (صدمة إنتانية).'),
      HospitalLabItem(category: 'CBC', name: 'WBC', value: '21,400 /µL', referenceRange: '4,000-11,000', isAbnormal: true, interpretation: 'ارتفاع حاد مع انحراف لليسار.'),
      HospitalLabItem(category: 'Blood Culture', name: 'Blood & Urine Culture', value: 'ESBL E. coli (بعد 24 ساعة)', referenceRange: 'Negative', isAbnormal: true, interpretation: 'جرثومة مقاومة تستدعي Carbapenem ومراجعة قسم الأمراض المعدية.'),
      HospitalLabItem(category: 'Renal', name: 'Creatinine', value: '2.4 mg/dL', referenceRange: '0.6-1.1 mg/dL', isAbnormal: true, interpretation: 'أذية كلوية حادة (AKI) تستوجب تعديل جرعات المضادات في الصيدلية السريرية.'),
    ],
    imaging: [
      HospitalImagingItem(modality: 'Ultrasound', title: 'سونار البطن والكلى', findings: 'استسقاء كلوي أيمن مع حصوة سادة.', interpretation: 'يتطلب تصريف المصدر (Source Control) عبر قسطرة بولية/دعامة حالب.'),
    ],
    pharmacyReview: [
      HospitalMedReview(drugName: 'Meropenem (Renal Adjusted)', dose: 'تعديل حسب eGFR', safetyNote: 'آمن مع حساسية البنسلين الخفيفة/المتوسطة وتغطية ممتازة لـ ESBL.', hasInteractionOrAlert: true),
      HospitalMedReview(drugName: 'Norepinephrine IV Infusion', dose: 'Titrate MAP ≥ 65', safetyNote: 'رافع الضغط الأول في الصدمة الإنتانية.', hasInteractionOrAlert: false),
    ],
    stages: [
      JourneyStage(
        departmentCode: 'ER',
        departmentTitleAr: 'المرحلة 1 — حزمة الساعة الأولى في الطوارئ (ER)',
        stagePrompt: 'المريضة في صدمة إنتانية (MAP 55, Lactate 5.1). ما التدخل الفوري؟',
        transferButtonLabel: 'نقل المريضة إلى العناية المركزة (ICU)',
        decisions: [
          JourneyDecision(
            id: 'sep1_a',
            label: 'سحب مزارع دم وبول + سوائل بلورية 30 mL/kg + مضاد حيوي واسع الطيف خلال ساعة',
            isCorrect: true,
            pointsDelta: 35,
            rationale: 'حزمة الساعة الأولى من Surviving Sepsis Campaign تنقذ الحياة.',
            patientResponse: 'تحسن جزئي في الضغط (MAP 60) مع الحاجة لرافع ضغط في ICU.',
            nextVitals: HospitalVitals(hr: 114, sbp: 88, dbp: 50, spo2: 95, rr: 24, temp: 38.9, gcs: 14, rhythm: 'Sinus Tachycardia'),
          ),
          JourneyDecision(
            id: 'sep1_b',
            label: 'تأخير المضاد الحيوي حتى تظهر نتيجة المزرعة بعد 48 ساعة',
            isCorrect: false,
            pointsDelta: -25,
            rationale: 'كل ساعة تأخير في المضاد الحيوي بالصدمة الإنتانية ترفع الوفيات بشكل حاد.',
            patientResponse: 'هبوط شديد في الضغط وتدهور الوعي!',
            nextVitals: HospitalVitals(hr: 138, sbp: 66, dbp: 38, spo2: 88, rr: 32, temp: 39.6, gcs: 10, rhythm: 'Severe Sinus Tachycardia'),
          ),
        ],
      ),
      JourneyStage(
        departmentCode: 'ICU',
        departmentTitleAr: 'المرحلة 2 — العناية المركزة والأمراض المعدية والصيدلية (ICU + ID + PHARM)',
        stagePrompt: 'الضغط لا يزال MAP 58 رغم السوائل، وظهرت نتيجة المزرعة ESBL E. coli مع AKI. ما القرار؟',
        decisions: [
          JourneyDecision(
            id: 'sep2_a',
            label: 'بدء Norepinephrine لهدف MAP ≥ 65 + تعديل المضاد إلى Meropenem بجرعة كلوية + تصريف الانسداد الكلوي',
            isCorrect: true,
            pointsDelta: 45,
            rationale: 'الجمع بين رافع الضغط الأول، وتضييق المضاد حسب المزرعة ووظيفة الكلى، والسيطرة على المصدر هو العلاج الكامل.',
            patientResponse: 'ارتفاع MAP إلى 72، انخفاض Lactate إلى 1.8، وعودة إدرار البول.',
            nextVitals: HospitalVitals(hr: 86, sbp: 114, dbp: 68, spo2: 98, rr: 16, temp: 37.2, gcs: 15, rhythm: 'Normal Sinus Rhythm'),
          ),
        ],
      ),
    ],
    finalDiagnosis: 'صدمة إنتانية بولية بجرثومة ESBL E. coli مع أذية كلوية حادة',
    scientificSummary: 'التكامل بين الطوارئ، المختبر، العناية المركزة، الأمراض المعدية، والصيدلية السريرية يضمن إنقاذ مريض الصدمة الإنتانية.',
    references: ['Surviving Sepsis Campaign 2021', 'IDSA Antimicrobial Stewardship'],
  ),

  // 3. PICU Journey
  VirtualPatientJourney(
    id: 'journey_picu_dehydration',
    titleAr: 'رحلة طفل في عناية الأطفال (PICU): جفاف شديد وصدمة نقص حجم',
    titleEn: 'Pediatric Hypovolemic Shock (PICU)',
    difficulty: 'متقدم',
    pathwayDepartments: ['ER', 'PICU', 'WARD'],
    patientName: 'عمر (طفل افتراضي)',
    ageGender: '3 سنوات • ذكر (14 كغ)',
    allergies: 'لا توجد',
    chiefComplaint: 'إسهال وقيء شديدان منذ 48 ساعة مع خمول وبرودة أطراف.',
    history: 'التهاب معدة وأمعاء حاد.',
    physicalExam: 'زمن امتلاء شعيري 4 ثوانٍ، عينان غائرتان، بكاء دون دموع.',
    initialVitals: HospitalVitals(hr: 164, sbp: 72, dbp: 44, spo2: 95, rr: 36, temp: 38.2, gcs: 13, rhythm: 'Sinus Tachycardia (Pediatric)'),
    ecgSummary: 'تسرع جيبي مناسب لصدمة نقص الحجم عند الأطفال',
    ecgDetails: 'لا يوجد اضطراب نظم أولي.',
    labs: [
      HospitalLabItem(category: 'Electrolytes', name: 'Na+ / K+ / HCO3', value: '136 / 3.4 / 14 mEq/L', referenceRange: '135-145 / 3.5-5.0 / 22-26', isAbnormal: true, interpretation: 'حماض استقلابي مرافق للجفاف الشديد.'),
      HospitalLabItem(category: 'Glucose', name: 'Blood Glucose', value: '62 mg/dL', referenceRange: '70-110 mg/dL', isAbnormal: true, interpretation: 'هبوط سكر حدي يستدعي المراقبة.'),
    ],
    imaging: [],
    pharmacyReview: [
      HospitalMedReview(drugName: 'Isotonic Crystalloid (0.9% NaCl)', dose: '20 mL/kg = 280 mL bolus', safetyNote: 'تُعطى سريعاً مع إعادة تقييم التروية والكبد والرئتين.', hasInteractionOrAlert: false),
    ],
    stages: [
      JourneyStage(
        departmentCode: 'PICU',
        departmentTitleAr: 'التدخل الحرج في PICU',
        stagePrompt: 'الطفل (14 كغ) في صدمة نقص حجم (HR 164, CRT 4s). ما الجرعة الإسعافية الصحيحة؟',
        decisions: [
          JourneyDecision(
            id: 'picu_a',
            label: 'إعطاء بلعة سوائل متساوية التوتر 20 mL/kg (280 mL) وإعادة تقييم التروية والسكر',
            isCorrect: true,
            pointsDelta: 80,
            rationale: 'حسب PALS، بلعة 20 mL/kg من السوائل البلورية هي الخط الأول لصدمة نقص الحجم عند الأطفال.',
            patientResponse: 'انخفض النبض إلى 122، تحسن CRT إلى < 2 ثانية، واستعاد الطفل نشاطه.',
            nextVitals: HospitalVitals(hr: 122, sbp: 94, dbp: 58, spo2: 99, rr: 24, temp: 37.5, gcs: 15, rhythm: 'Normal Sinus Rhythm (Pediatric)'),
          ),
        ],
      ),
    ],
    finalDiagnosis: 'صدمة نقص حجم بسبب التهاب معدة وأمعاء حاد (PICU)',
    scientificSummary: 'التعرف المبكر على علامات الصدمة المعاوضة عند الأطفال وحساب السوائل بالوزن (20 mL/kg) يمنع تدهور الحالة.',
    references: ['AHA PALS Guidelines'],
  ),

  // 4. NICU Journey
  VirtualPatientJourney(
    id: 'journey_nicu_rds',
    titleAr: 'رحلة حديث ولادة في (NICU): ضائقة التنفس الوليدية RDS',
    titleEn: 'Neonatal Respiratory Distress Syndrome (NICU)',
    difficulty: 'خبير',
    pathwayDepartments: ['NICU'],
    patientName: 'مولود خديج (افتراضي)',
    ageGender: '30 أسبوعاً حملياً • 1.3 كغ',
    allergies: 'لا توجد',
    chiefComplaint: 'أنين زفيري، سحب ضلعي، وتسرع تنفس بعد الولادة مباشرة.',
    history: 'ولادة مبكرة دون اكتمال جرعات الستيرويد قبل الولادة.',
    physicalExam: 'Grunting, Nasal flaring, Subcostal retractions.',
    initialVitals: HospitalVitals(hr: 156, sbp: 52, dbp: 30, spo2: 84, rr: 72, temp: 36.4, gcs: 15, rhythm: 'Neonatal Sinus Tachycardia'),
    ecgSummary: 'نظم جيبي وليدي طبيعي 156/دقيقة',
    ecgDetails: 'مراقبة SpO2 قبل القناة الشريانية (Pre-ductal).',
    labs: [
      HospitalLabItem(category: 'ABG', name: 'Capillary Blood Gas', value: 'pH 7.26 / PaCO2 56', referenceRange: '7.35-7.45 / 35-45', isAbnormal: true, interpretation: 'حماض تنفسي ناتج عن انخماص الأسناخ ونقص السرفكتانت.'),
    ],
    imaging: [
      HospitalImagingItem(modality: 'CXR', title: 'أشعة صدر وليدية', findings: 'مظهر الزجاج المغشى (Ground-glass) مع Air bronchograms.', interpretation: 'علامة كلاسيكية لضائقة التنفس الوليدية RDS.'),
    ],
    pharmacyReview: [
      HospitalMedReview(drugName: 'Exogenous Surfactant', dose: 'Intratracheal per NICU protocol', safetyNote: 'يُعطى عند الحاجة المستمرة لـ FiO2 مرتفع رغم CPAP.', hasInteractionOrAlert: false),
    ],
    stages: [
      JourneyStage(
        departmentCode: 'NICU',
        departmentTitleAr: 'التدبير في عناية حديثي الولادة (NICU)',
        stagePrompt: 'مولود 30 أسبوعاً بضائقة تنفس واضحة وSpO2 84%. ما الخطوة الأولى؟',
        decisions: [
          JourneyDecision(
            id: 'nicu_a',
            label: 'بدء CPAP أنفي مبكر (5-6 cmH2O) مع تدفئة في الحاضنة وتحضير Surfactant',
            isCorrect: true,
            pointsDelta: 80,
            rationale: 'الـ CPAP المبكر يمنع انخماص الأسناخ ويقلل الحاجة للتنبيب الميكانيكي (NRP/European RDS Guidelines).',
            patientResponse: 'تحسن SpO2 إلى 93% وتراجع السحب الضلعي.',
            nextVitals: HospitalVitals(hr: 142, sbp: 56, dbp: 34, spo2: 93, rr: 52, temp: 36.8, gcs: 15, rhythm: 'Normal Neonatal Rhythm'),
          ),
        ],
      ),
    ],
    finalDiagnosis: 'متلازمة ضائقة التنفس الوليدية (Neonatal RDS)',
    scientificSummary: 'التدفئة الفورية، CPAP المبكر، وإعطاء السرفكتانت عند الاستطباب هي ركائز تدبير RDS في NICU.',
    references: ['NRP 8th Edition', 'European Consensus Guidelines on RDS'],
  ),

  // 5. OR + Anesthesia + Ward Journey
  VirtualPatientJourney(
    id: 'journey_or_anesthesia_ward',
    titleAr: 'رحلة جراحة وتخدير متكاملة (العمليات OR ← التخدير ← الإفاقة والتنويم)',
    titleEn: 'Perioperative OR & Anesthesia Safety Journey',
    difficulty: 'متوسط',
    pathwayDepartments: ['OR', 'ANES', 'WARD'],
    patientName: 'خالد ناصر (افتراضي)',
    ageGender: '34 سنة • ذكر',
    allergies: 'لا توجد',
    chiefComplaint: 'التهاب زائدة دودية حاد محول لاستئصال بالمنظار.',
    history: 'صائم منذ 8 ساعات، ASA I، Mallampati I.',
    physicalExam: 'ألم حاد في الربع السفلي الأيمن (McBurney positive).',
    initialVitals: HospitalVitals(hr: 96, sbp: 124, dbp: 78, spo2: 99, rr: 18, temp: 38.0, gcs: 15, rhythm: 'Normal Sinus Rhythm'),
    ecgSummary: 'نظم جيبي طبيعي',
    ecgDetails: 'جاهز للتخدير العام.',
    labs: [
      HospitalLabItem(category: 'CBC', name: 'WBC', value: '15,200 /µL', referenceRange: '4,000-11,000', isAbnormal: true, interpretation: 'متوافق مع التهاب الزائدة الحاد.'),
    ],
    imaging: [
      HospitalImagingItem(modality: 'CT Abdomen', title: 'مقطعية البطن', findings: 'تسمك جدار الزائدة الدودية (11 ملم) مع ارتشاح دهني محيط.', interpretation: 'تؤكد التهاب الزائدة الحاد بدون انثقاب.'),
    ],
    pharmacyReview: [
      HospitalMedReview(drugName: 'Cefazolin + Metronidazole', dose: 'قبل الشق الجراحي بـ 30-60 دقيقة', safetyNote: 'الوقاية الجراحية بالمضادات الحيوية تقلل عدوى الجرح.', hasInteractionOrAlert: false),
    ],
    stages: [
      JourneyStage(
        departmentCode: 'OR',
        departmentTitleAr: 'المرحلة 1 — قائمة سلامة الجراحة والتخدير (OR & ANES)',
        stagePrompt: 'قبل بدء التخدير والشق الجراحي، ما الإجراء الإلزامي لسلامة المريض؟',
        decisions: [
          JourneyDecision(
            id: 'or_a',
            label: 'تنفيذ قائمة WHO لسلامة الجراحة (Sign In / Time Out) + تقييم مجرى الهواء + المضاد الوقائي',
            isCorrect: true,
            pointsDelta: 80,
            rationale: 'قائمة WHO تقلل الأخطاء الجراحية ومضاعفات التخدير بشكل مثبت عالمياً.',
            patientResponse: 'تمت العملية بالمنظار بنجاح وأفاق المريض بأمان ونُقل لقسم التنويم.',
            nextVitals: HospitalVitals(hr: 76, sbp: 120, dbp: 76, spo2: 99, rr: 14, temp: 37.0, gcs: 15, rhythm: 'Normal Sinus Rhythm'),
          ),
        ],
      ),
    ],
    finalDiagnosis: 'التهاب زائدة دودية حاد — استئصال آمن بالمنظار',
    scientificSummary: 'سلامة المريض الجراحي تعتمد على التقييم قبل التخدير، قائمة WHO، التعقيم، والمراقبة في الإفاقة والتنويم.',
    references: ['WHO Surgical Safety Checklist', 'ASA Standards for Basic Anesthetic Monitoring'],
  ),
];
