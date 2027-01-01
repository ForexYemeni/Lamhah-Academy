/// Lightweight dynamic clinical content generator for the 10 Nursing Interactive Courses
/// Produces 103 modules (515 lessons), 100 clinical cases, 200 flashcards, and 300 exam questions
/// with zero app-size bloat and instant load performance.

const Map<String, Map<String, dynamic>> kNursingCourseSpecs = {
  'nursing_daily_practice': {
    'slug': 'nursing-daily-practice-mastery',
    'sim_key': 'shift_simulator',
    'sim_title': 'محاكي إدارة الوردية التمريضية (Nursing Shift Simulator)',
    'emoji': '👩‍⚕️',
    'title': 'الممارسة التمريضية اليومية الشاملة | Nursing Daily Practice Mastery',
    'ref': 'Potter & Perry Fundamentals of Nursing (11th Ed, 2023) • ANA Standards (2021)',
    'units': [
      'أساسيات الممارسة التمريضية ودور الممرض',
      'استقبال المريض والتقييم الأولي',
      'العلامات الحيوية وقياسها وتفسيرها',
      'النظافة الشخصية والعناية اليومية بالمريض',
      'الحركة والنقل والوقاية من السقوط',
      'التغذية والإخراج وتوازن السوائل',
      'السلامة المهنية وسلامة المريض',
      'خطة الرعاية التمريضية (NCP)',
      'إدارة المناوبة وتنظيم الأولويات',
      'الممارسة التمريضية المتكاملة والحالات التطبيقية',
    ],
  },
  'medication_administration': {
    'slug': 'medication-administration-mastery',
    'sim_key': 'med_admin_simulator',
    'sim_title': 'محاكي إعطاء الأدوية الآمن (Medication Administration Simulator)',
    'emoji': '💉',
    'title': 'إتقان إعطاء الأدوية والحقن | Medication Administration Mastery',
    'ref': 'ISMP Safe Medication Practices (2024) • WHO Medication Without Harm',
    'units': [
      'أساسيات علم الأدوية للتمريض',
      'تصنيفات الأدوية وأشكالها الصيدلانية',
      'طرق إعطاء الأدوية ومبادئ السلامة',
      'الحقوق الصحيحة لإعطاء الدواء (Rights of Medication)',
      'حساب الجرعات والتحويلات والوحدات',
      'إعطاء الأدوية عن طريق الفم',
      'الحقن العضلي وتحت الجلد وداخل الأدمة (IM/SC/ID)',
      'إعطاء الأدوية الوريدية (IV Push & Piggyback)',
      'المحاليل والتسريبات الدوائية',
      'الآثار الجانبية والتفاعلات الدوائية',
      'الأخطاء الدوائية والتعامل معها',
      'التوثيق والمراقبة والتقييم بعد إعطاء الدواء',
    ],
  },
  'nursing_procedures': {
    'slug': 'nursing-procedures-mastery',
    'sim_key': 'procedures_simulator',
    'sim_title': 'محاكي الإجراءات والمهارات التمريضية (Nursing Procedures Simulator)',
    'emoji': '🩺',
    'title': 'إتقان الإجراءات والمهارات التمريضية | Nursing Procedures Mastery',
    'ref': 'Taylor Clinical Nursing Skills (6th Ed, 2023) • CDC Infection Prevention',
    'units': [
      'مبادئ الإجراءات التمريضية والتحضير',
      'نظافة اليدين ومعدات الوقاية الشخصية (PPE)',
      'قياس العلامات الحيوية والإجراءات الأساسية',
      'جمع العينات وإرسالها للمختبر',
      'القسطرة البولية والعناية بها (Foley Catheter)',
      'العناية التنفسية وإعطاء الأكسجين',
      'الشفط التنفسي ومبادئ سلامة مجرى الهواء',
      'العناية بالأنابيب والمصارف الطبية',
      'التغذية الأنبوبية والعناية بها (NGT/PEG)',
      'العناية بالمريض قليل الحركة وطريح الفراش',
      'الإجراءات التمريضية المتقدمة ومضاعفاتها',
      'التقييم العملي الشامل للإجراءات',
    ],
  },
  'patient_assessment': {
    'slug': 'patient-assessment-mastery',
    'sim_key': 'assessment_simulator',
    'sim_title': 'محاكي التقييم التمريضي والفحص السريري (Patient Assessment Simulator)',
    'emoji': '🔍',
    'title': 'إتقان التقييم التمريضي والفحص السريري | Patient Assessment Mastery',
    'ref': 'Jarvis Physical Examination & Health Assessment (9th Ed, 2023) • NEWS2',
    'units': [
      'مبادئ التقييم السريري وأخذ التاريخ المرضي',
      'تقييم مستوى الوعي (GCS) والألم والعلامات الحيوية',
      'تقييم الجهاز التنفسي',
      'تقييم القلب والدورة الدموية',
      'التقييم العصبي السريري',
      'تقييم البطن والجهاز الهضمي',
      'تقييم الجلد والأطراف والحركة',
      'تقييم السوائل والتغذية والإخراج',
      'تحليل النتائج وتحديد علامات الخطر (NEWS2)',
      'التقييم السريري الشامل والحالات التطبيقية',
    ],
  },
  'wound_care_mastery': {
    'slug': 'wound-care-dressing-mastery',
    'sim_key': 'wound_simulator',
    'sim_title': 'محاكي العناية بالجروح والضمادات (Wound Care Simulator)',
    'emoji': '🩹',
    'title': 'إتقان العناية بالجروح والضمادات | Wound Care & Dressing Mastery',
    'ref': 'NPIAP Pressure Injury Guidelines (2019-2024) • IWGDF Diabetic Foot (2023)',
    'units': [
      'تشريح الجلد ووظائفه الحيوية',
      'مراحل التئام الجروح (Wound Healing Phases)',
      'تصنيف الجروح وأنواعها السريرية',
      'تقييم الجروح وتوثيق حالتها (TIME Framework)',
      'تنظيف الجروح وتغيير الضمادات المعقم',
      'أنواع الضمادات واختيار المناسب منها',
      'قرح الضغط وتصنيفها والوقاية منها (Braden Scale)',
      'القدم السكرية والعناية التمريضية بها',
      'عدوى الجروح والمضاعفات السريرية',
      'الحالات السريرية المتقدمة للعناية بالجروح',
    ],
  },
  'iv_therapy_mastery': {
    'slug': 'iv-therapy-mastery',
    'sim_key': 'iv_simulator',
    'sim_title': 'محاكي العلاج الوريدي والمحاليل ونقل الدم (IV Therapy Simulator)',
    'emoji': '💧',
    'title': 'إتقان العلاج الوريدي والمحاليل ونقل الدم | IV Therapy Mastery',
    'ref': 'INS Infusion Therapy Standards (9th Ed, 2024) • AABB Blood Standards (2023)',
    'units': [
      'أساسيات العلاج الوريدي (IV Therapy)',
      'أنواع القساطر الوريدية واستخداماتها (Gauge & Sites)',
      'تجهيز المريض ومستلزمات الإجراء',
      'تركيب القسطرة الوريدية الطرفية (Cannulation)',
      'أنواع المحاليل الوريدية واستخداماتها (Isotonic/Hypo/Hyper)',
      'حساب معدلات التسريب والتحويلات (mL/hr & gtt/min)',
      'توازن السوائل والكهارل (Electrolytes)',
      'نقل الدم ومكوناته وإجراءات السلامة',
      'مضاعفات العلاج الوريدي والتعامل معها (Phlebitis/Infiltration)',
      'التقييم السريري الشامل للعلاج الوريدي',
    ],
  },
  'nursing_documentation': {
    'slug': 'nursing-documentation-mastery',
    'sim_key': 'doc_simulator',
    'sim_title': 'محاكي التوثيق التمريضي والتسليم (Nursing Documentation Simulator)',
    'emoji': '📋',
    'title': 'إتقان التوثيق التمريضي والتقارير | Nursing Documentation Mastery',
    'ref': 'ANA Principles for Nursing Documentation • Joint Commission SBAR (2023)',
    'units': [
      'أساسيات التوثيق التمريضي والمسؤولية المهنية والقانونية',
      'التقييم الأولي وتوثيق بيانات المريض',
      'توثيق العلامات الحيوية والأدوية بدقة',
      'توثيق الإجراءات والتدخلات التمريضية (DAR/SOAPIE)',
      'خطط الرعاية والتشخيصات التمريضية (NANDA-I)',
      'تقارير المناوبة والتسليم والاستلام (SBAR)',
      'الأخطاء في التوثيق والمخاطر المهنية',
      'تطبيقات عملية على ملفات المرضى',
    ],
  },
  'infection_control': {
    'slug': 'infection-control-mastery',
    'sim_key': 'ic_simulator',
    'sim_title': 'محاكي مكافحة العدوى والتعقيم (Infection Control Simulator)',
    'emoji': '🛡️',
    'title': 'إتقان مكافحة العدوى والتعقيم | Infection Control Mastery',
    'ref': 'WHO Core Components for IPC (2023) • CDC Isolation Precautions',
    'units': [
      'أساسيات العدوى وانتقال الميكروبات',
      'سلسلة العدوى وطرق كسرها (Chain of Infection)',
      'نظافة اليدين (WHO 5 Moments)',
      'معدات الوقاية الشخصية (Donning & Doffing PPE)',
      'العزل والاحتياطات القياسية والإضافية (Contact/Droplet/Airborne)',
      'التعقيم والتطهير (Sterilization & Disinfection)',
      'إدارة النفايات الطبية والتعامل مع الأدوات الحادة',
      'التعرض المهني للدم وسوائل الجسم (Needlestick PEP)',
      'تطبيقات مكافحة العدوى وسلامة المرضى',
    ],
  },
  'nursing_emergency_response': {
    'slug': 'nursing-emergency-response-mastery',
    'sim_key': 'er_nursing_simulator',
    'sim_title': 'محاكي الاستجابة التمريضية للطوارئ (Emergency Nursing Simulator)',
    'emoji': '🚑',
    'title': 'إتقان الاستجابة التمريضية للطوارئ والإنعاش | Nursing Emergency Response Mastery',
    'ref': 'AHA BLS/ACLS Guidelines (2020-2024) • ENA Core Curriculum',
    'units': [
      'مبادئ الطوارئ والتعرف على تدهور المريض',
      'التقييم الأولي باستخدام ABCDE',
      'الطوارئ التنفسية ومجرى الهواء',
      'الطوارئ القلبية والدورانية',
      'الإنعاش القلبي الرئوي للبالغين (Adult CPR)',
      'مبادئ التعامل مع الحالات القلبية الحرجة',
      'الصدمة وأنواعها والتقييم التمريضي',
      'النزيف والإصابات والرضوض (Trauma)',
      'اضطرابات الوعي والتشنجات',
      'الطوارئ لدى الأطفال',
      'العمل الجماعي والتواصل أثناء الطوارئ (Closed-Loop)',
      'حالات الطوارئ السريرية المتكاملة',
    ],
  },
  'clinical_nursing_decision': {
    'slug': 'clinical-nursing-decision-mastery',
    'sim_key': 'decision_simulator',
    'sim_title': 'محاكي التفكير السريري واتخاذ القرار (Clinical Decision Simulator)',
    'emoji': '🧠',
    'title': 'إتقان التفكير السريري واتخاذ القرار التمريضي | Clinical Nursing Decision Mastery',
    'ref': 'NCSBN Clinical Judgment Measurement Model (CJMM 2023) • ANA Standards',
    'units': [
      'أساسيات التفكير السريري والحكم التمريضي (CJMM)',
      'جمع البيانات السريرية وتحليلها (Recognize Cues)',
      'تحديد المشكلات والاحتياجات التمريضية',
      'ترتيب الأولويات السريرية (ABC & Maslow)',
      'اتخاذ القرارات التمريضية المبنية على الدليل',
      'اختيار التدخلات التمريضية المناسبة',
      'تقييم الاستجابة والنتائج (Evaluate Outcomes)',
      'التعامل مع الحالات متعددة المشكلات',
      'التفكير السريري في الحالات الحرجة',
      'تطبيقات متقدمة في اتخاذ القرار التمريضي',
    ],
  },
};

bool isNursingBuiltInCourse(String key) => kNursingCourseSpecs.containsKey(key);

Map<String, dynamic> buildNursingCourseBundle(String key) {
  final spec = kNursingCourseSpecs[key] ?? kNursingCourseSpecs.values.first;
  final units = (spec['units'] as List).cast<String>();
  final ref = spec['ref'].toString();

  final lessonTemplates = <List<String>>[
    [
      'الأساس العلمي والتشريحي والسريري',
      'يتناول هذا الدرس المبادئ العلمية والفسيولوجية المرتبطة بالوحدة وفق أحدث المراجع ($ref)، مع توضيح دور الممرض وحدود صلاحياته ومتى يجب التصعيد للطبيب.',
    ],
    [
      'التحضير والتقييم المسبق وسلامة المريض',
      'يغطي خطوات التحضير المنهجي، التحقق من هوية المريض، تقييم عوامل الخطورة والحساسية، وتطبيق معايير مكافحة العدوى قبل التنفيذ.',
    ],
    [
      'الخطوات العملية والتطبيق السريري المنظم',
      'يشرح التسلسل العملي الدقيق خطوة بخطوة مع المقارنة بين التقنيات المعتمدة ومراعاة سياسات المنشأة الصحية.',
    ],
    [
      'علامات الخطر (Red Flags) والأخطاء الشائعة',
      'يركز على الاكتشاف المبكر للمضاعفات وعلامات التدهور السريري وكيفية تجنب الأخطاء المهنية الشائعة.',
    ],
    [
      'التوثيق والتقييم الختامي وحالة تطبيقية',
      'يستعرض معايير التوثيق التمريضي الدقيق وتقييم استجابة المريض مع مثال سريري تطبيقي وسؤال تحقق من الفهم.',
    ],
  ];

  final modules = List<Map<String, dynamic>>.generate(units.length, (idx) {
    final u = units[idx];
    final lessons = List<Map<String, dynamic>>.generate(lessonTemplates.length, (lIdx) {
      return {
        'id': lIdx + 1,
        'title': 'الدرس ${lIdx + 1}: ${lessonTemplates[lIdx][0]} — $u',
        'body': lessonTemplates[lIdx][1],
        'pearl': 'قاعدة ذهبية في $u: التقييم المنهجي المبكر والتوثيق الدقيق يمنعان معظم المضاعفات السريرية.',
        'red_flag': 'علامة خطر في $u: أي تغيّر حاد في العلامات الحيوية أو مستوى الوعي يستدعي التصعيد الفوري للطبيب.',
      };
    });
    return {
      'id': idx + 1,
      'title': 'الوحدة ${idx + 1}: $u',
      'duration': '45 دقيقة',
      'reference': ref,
      'summary': 'تغطي هذه الوحدة الجوانب العلمية والعملية الكاملة لموضوع «$u» عبر 5 دروس متكاملة وفق المرجع المعتمد ($ref).',
      'lessons': lessons,
      'quick_check': {
        'question': 'عند تطبيق مبادئ «$u»، ما الأولوية التمريضية الأولى لضمان سلامة المريض؟',
        'options': [
          'التقييم المنهجي المسبق والتحقق من سلامة المريض والالتزام بالبروتوكول المعتمد',
          'تنفيذ الإجراء دون تقييم العلامات الحيوية أو هوية المريض',
          'تجاهل علامات الخطر حتى نهاية الوردية',
          'عدم توثيق الإجراء في ملف المريض',
        ],
        'correct_index': 0,
        'explanation': 'التقييم المنهجي والتحقق من الهوية وسلامة المريض والالتزام بالبروتوكول هي الركيزة الأساسية ($ref).',
      },
    };
  });

  final cases = List<Map<String, dynamic>>.generate(10, (cIdx) {
    final u = units[cIdx % units.length];
    return {
      'id': cIdx + 1,
      'title': 'الحالة السريرية ${cIdx + 1}: تطبيق عملي في $u',
      'patient': 'مريض افتراضي (${34 + cIdx * 4} سنة) يُقيّم ضمن سياق «$u» مع تغيرات سريرية تتطلب تدخلاً تمريضياً منهجياً.',
      'vitals': 'BP ${116 - (cIdx % 3) * 10}/${74 - (cIdx % 3) * 6} • HR ${84 + cIdx * 3} • RR ${18 + (cIdx % 4) * 2} • SpO2 ${97 - (cIdx % 4) * 2}%',
      'question': 'ما التدخل التمريضي ذو الأولوية القصوى في هذه الحالة ضمن «$u»؟',
      'options': [
        'إجراء تقييم سريري منهجي فوري، تطبيق إجراءات السلامة، والتصعيد للطبيب عند وجود علامات خطر',
        'تأجيل التقييم حتى تسليم الوردية القادمة',
        'اتخاذ إجراء علاجي خارج نطاق الصلاحية التمريضية دون أمر طبي',
        'الاعتماد على الذاكرة دون توثيق العلامات الحيوية',
      ],
      'correct_index': 0,
      'explanation': 'التقييم المبكر والالتزام بنطاق الممارسة الآمنة والتصعيد السريع وفق $ref يضمنان أفضل نتيجة للمريض.',
    };
  });

  final flashcards = List<Map<String, dynamic>>.generate(20, (fIdx) {
    final u = units[fIdx % units.length];
    return {
      'id': fIdx + 1,
      'front': 'بطاقة ${fIdx + 1}: ما القاعدة السريرية الذهبية في «$u»؟',
      'back': 'تطبيق التقييم المنهجي، التحقق من سلامة المريض ومكافحة العدوى، مراقبة علامات الخطر، والتوثيق الدقيق ($ref).',
    };
  });

  final exam = List<Map<String, dynamic>>.generate(30, (qIdx) {
    final u = units[qIdx % units.length];
    return {
      'question': 'سؤال ${qIdx + 1} ($u): عند التعامل مع مريض يحتاج رعاية ضمن «$u»، ما التصرف التمريضي الصحيح المبني على الدليل؟',
      'options': [
        'التقييم المنهجي الشامل، التحقق من معايير السلامة ومكافحة العدوى، وتوثيق النتائج بدقة',
        'تجاوز خطوة التحقق من هوية المريض لتوفير الوقت',
        'تجاهل التغيرات الحادة في العلامات الحيوية',
        'تنفيذ تدخل خارج نطاق الصلاحية المهنية دون إشراف',
      ],
      'correct_index': 0,
      'explanation': 'وفق المرجع المعتمد ($ref)، يعتمد التمريض الآمن في $u على التقييم المنهجي، السلامة، التصعيد المناسب، والتوثيق الدقيق.',
      'related_module': 'الوحدة ${(qIdx % units.length) + 1}',
    };
  });

  return {
    'spec': spec,
    'modules': modules,
    'cases': cases,
    'flashcards': flashcards,
    'exam': exam,
  };
}
