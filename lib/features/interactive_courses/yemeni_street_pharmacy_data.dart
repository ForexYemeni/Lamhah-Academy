/// Comprehensive, non-repetitive clinical content for:
/// «محاكي صيدلية الشارع اليمنية — Yemeni Street Pharmacy Simulator»
/// Covers real Yemeni community pharmacy counter cases, deep clinical modules,
/// Yemeni trade-name drug shelf, and proctored final exam.

class YemeniPharmacyCase {
  final String id;
  final String specialty;
  final String patientName;
  final String patientAgeGender;
  final String dialectQuote;
  final String hiddenClinicalContext;
  final String triagePrompt;
  final List<String> triageOptions;
  final int correctTriageIdx;
  final String triageReveal;
  final String dispensePrompt;
  final List<String> dispenseOptions;
  final int correctDispenseIdx;
  final String counselingPearl;
  final String redFlagWarning;
  final int revenueYer;
  final String difficulty;

  const YemeniPharmacyCase({
    required this.id,
    required this.specialty,
    required this.patientName,
    required this.patientAgeGender,
    required this.dialectQuote,
    required this.hiddenClinicalContext,
    required this.triagePrompt,
    required this.triageOptions,
    required this.correctTriageIdx,
    required this.triageReveal,
    required this.dispensePrompt,
    required this.dispenseOptions,
    required this.correctDispenseIdx,
    required this.counselingPearl,
    required this.redFlagWarning,
    required this.revenueYer,
    required this.difficulty,
  });
}

class YemeniDrugShelfItem {
  final String scientificName;
  final String yemeniTradeNames;
  final String category;
  final String dosing;
  final String pregnancySafety;
  final String redFlags;
  final String localAlternative;

  const YemeniDrugShelfItem({
    required this.scientificName,
    required this.yemeniTradeNames,
    required this.category,
    required this.dosing,
    required this.pregnancySafety,
    required this.redFlags,
    required this.localAlternative,
  });
}

const List<YemeniPharmacyCase> yemeniPharmacyCases = [
  YemeniPharmacyCase(
    id: 'yp_01',
    specialty: 'الحمل والرضاعة',
    patientName: 'أم محمد',
    patientAgeGender: 'أنثى • 27 سنة • حامل بالشهر الرابع',
    dialectQuote: 'يا دكتور عندي حرقان شديد بالمعدة وحموضة تطلع لصدري خاصة بعد الغداء، أبغى حبوب قوية تريحني بسرعة.',
    hiddenClinicalContext: 'حامل في الثلث الثاني (الأسبوع 16)، لا توجد علامات إنذار هضمية أو ارتفاع ضغط.',
    triagePrompt: 'ما هو أهم سؤال استجوابي تسأله قبل الصرف؟',
    triageOptions: [
      'هل تعانين من صداع شديد أو تورم مفاجئ أو ألم حاد أعلى يمين البطن (لاستبعاد تسمم الحمل)؟',
      'هل تفضلين شراب بنكهة النعناع أم الفراولة؟',
      'هل أكلتِ قات اليوم؟',
      'هل لديكِ حساسية من البنسلين؟',
    ],
    correctTriageIdx: 0,
    triageReveal: 'نفت المريضة أي صداع أو تورم أو ألم علوي أيمن؛ الأعراض ارتجاع مريئي حملي كلاسيكي (GERD in Pregnancy).',
    dispensePrompt: 'ما هو الخيار الصيدلاني الأكثر أماناً وفعالية من الرف؟',
    dispenseOptions: [
      'شراب Gaviscon (Sodium Alginate + Antacid) أو أقراص Calcium Carbonate بعد الوجبات وعند النوم',
      'أقراص Misoprostol (Cytotec) لحماية المعدة',
      'أقراص Bismuth Subsalicylate (Pepto-Bismol)',
      'أقراص Diclofenac Sodium 50mg لتخفيف الألم',
    ],
    correctDispenseIdx: 0,
    counselingPearl: 'يُعدّ Alginate (Gaviscon) و Calcium Carbonate خط الدفاع الأول الآمن تماماً في الحمل. يُنصح بتجنب الاستلقاء لمدة ساعتين بعد الأكل وتقسيم الوجبات، والفصل بساعتين بين مضاد الحموضة وحبوب الحديد.',
    redFlagWarning: 'تحذير قاتل: Misoprostol يسبب إجهاضاً ونزيفاً حاداً، و Bismuth يحتوي على الساليسيلات الممنوعة في الحمل!',
    revenueYer: 2500,
    difficulty: 'متوسط',
  ),
  YemeniPharmacyCase(
    id: 'yp_02',
    specialty: 'طب الأطفال',
    patientName: 'أبو يزن',
    patientAgeGender: 'طفل • سنتان • الوزن 12 كجم',
    dialectQuote: 'يا دكتور ابني عنده إسهال مائي من أمس 6 مرات مع شوية حرارة، أعطني مضاد حيوي قوي وشراب يوقف الإسهال فوراً.',
    hiddenClinicalContext: 'طفل عمره سنتان، إسهال مائي حاد بدون دم أو مخاط، يشرب السوائل بنشاط ولا يوجد خمول.',
    triagePrompt: 'ما هو السؤال الحاسم لتقييم خطورة الجفاف وسبب الإسهال؟',
    triageOptions: [
      'هل يوجد دم في البراز، وهل يتبول الطفل بشكل طبيعي ويشرب السوائل دون قيء مستمر؟',
      'ما هو لون حذاء الطفل؟',
      'هل أعطيته مضاداً حيوياً قبل 6 أشهر؟',
      'هل يأكل الطفل العسل؟',
    ],
    correctTriageIdx: 0,
    triageReveal: 'لا يوجد دم في البراز، التبول جيد، ولا يوجد قيء معند — إسهال فيروسي حاد بدون جفاف شديد.',
    dispensePrompt: 'ما هو الصرف الصيدلاني الذهبي المعتمد عالمياً من الرف؟',
    dispenseOptions: [
      'محلول الإماهة الفموية (ORS — مثل Hydran / Pedialyte) + شراب Zinc 20mg يومياً لمدة 10–14 يوماً + خافض حرارة Paracetamol عند اللزوم',
      'شراب Loperamide (Imodium) لإيقاف الإسهال فوراً',
      'شراب Ciprofloxacin للأطفال',
      'حقنة Ceftriaxone عضلية فوراً',
    ],
    correctDispenseIdx: 0,
    counselingPearl: 'محلول ORS والزنك هما حجر الأساس المنقذ للحياة في إسهال الأطفال؛ الزنك يقلل مدة وشدة الإسهال بنسبة 25% ويمنع تكراره لمدة 3 أشهر.',
    redFlagWarning: 'Loperamide ممنوع منعاً باتاً تحت سن السنتين (يسبب شلل أمعاء وتثبيط تنفس قاتل)، والمضاد الحيوي غير مبرر في الإسهال الفيروسي المائي!',
    revenueYer: 1800,
    difficulty: 'أساسي',
  ),
  YemeniPharmacyCase(
    id: 'yp_03',
    specialty: 'الأمراض المزمنة والتداخلات',
    patientName: 'الحاج صالح',
    patientAgeGender: 'ذكر • 62 سنة • مريض ضغط وقلب',
    dialectQuote: 'يا دكتور عندي ألم قوي في ركبتي من يومين، أعطني إبرة فولتارين أو حبوب كاتافلام لأني أستخدمها دايماً وتنفعني.',
    hiddenClinicalContext: 'يتناول Enalapril 10mg للضغط و Furosemide 40mg و Aspirin 81mg للقلب، ولديه قصور كلوي خفيف.',
    triagePrompt: 'ما هو السؤال الأهم قبل صرف أي مسكّن للحاج صالح؟',
    triageOptions: [
      'ما هي الأدوية المزمنة التي تتناولها يومياً (للضغط أو القلب أو الكلى أو المعدة)؟',
      'هل الألم في الركبة اليمنى أم اليسرى فقط؟',
      'هل تشرب الشاي الأحمر صباحاً؟',
      'كم عدد أبنائك؟',
    ],
    correctTriageIdx: 0,
    triageReveal: 'كشف الاستجواب أنه يتناول Enalapril (ACEi) + Furosemide (Diuretic) — إعطاء NSAIDs سيكمل «الثلاثية القاتلة للكلى Triple Whammy»!',
    dispensePrompt: 'ما هو البديل المسكّن الآمن والفعّال من الرف؟',
    dispenseOptions: [
      'Paracetamol 500mg–1g (مثل Panadol / Adol) مع جل موضعي خفيف أو كمادات دافئة ومراجعة طبيبه',
      'حقنة Diclofenac 75mg (Voltaren) عضلية فوراً',
      'أقراص Ibuprofen 600mg ثلاث مرات يومياً',
      'أقراص Ketorolac (Ketolac) لمدة أسبوع',
    ],
    correctDispenseIdx: 0,
    counselingPearl: 'الجمع بين (ACEi/ARB + Diuretic + NSAID) يُسمى Triple Whammy ويسبب فشلاً كلوياً حاداً (AKI) وارتفاع ضغط مفاجئ واحتباس سوائل.',
    redFlagWarning: 'صرف Voltaren أو Cataflam هنا قد يُدخل الحاج صالح العناية المركزة بفشل كلوي حاد أو نزيف معدي!',
    revenueYer: 1500,
    difficulty: 'متقدم',
  ),
  YemeniPharmacyCase(
    id: 'yp_04',
    specialty: 'أخطاء الوصفات (LASA)',
    patientName: 'الأخ طارق',
    patientAgeGender: 'ذكر • 48 سنة • وصفة مكتوبة بخط يد',
    dialectQuote: 'يا دكتور هذه وصفة الوالد من العيادة، مكتوب فيها دواء للسكر اسمه تقريباً Daonil أو Amaryl — والورقة شوية مو واضحة.',
    hiddenClinicalContext: 'المريض يعاني من السكري النوع الثاني، والوصفة بها اشتباه بين Glibenclamide (Daonil) و دواء ضغط مشابه أو جرعة مضاعفة.',
    triagePrompt: 'ما هو الإجراء الصيدلاني المهني الصحيح عند عدم وضوح اسم الدواء أو جرعته؟',
    triageOptions: [
      'الاتصال بالطبيب أو التحقق من العلبة السابقة والتشخيص الدقيق قبل الصرف، وعدم التخمين مطلقاً',
      'صرف أقرب دواء سكر متوفر على الرف وخلاص',
      'صرف نصف الجرعة من باب الاحتياط دون سؤال الطبيب',
      'إعطاء المريض أنسولين بدلاً من الحبوب',
    ],
    correctTriageIdx: 0,
    triageReveal: 'بالتحقق من العلبة السابقة تبيّن أن الوالد يستخدم Glimepiride 2mg (Amaryl) صباحاً قبل الإفطار وليس Daonil 5mg مرتين!',
    dispensePrompt: 'ما هي النصيحة الذهبية عند صرف Glimepiride (Amaryl 2mg)؟',
    dispenseOptions: [
      'يُؤخذ مرة واحدة يومياً مع أو قبل وجبة الإفطار مباشرة، مع التحذير من أعراض هبوط السكر (التعرق، الرجفة، الدوخة) وحمل قطعة سكر دائماً',
      'يُؤخذ عند النوم على معدة فارغة تماماً',
      'يُضاعف تلقائياً إذا أكل المريض وجبة دسمة',
      'يُوقف فور تحسن قراءة السكر في يوم واحد',
    ],
    correctDispenseIdx: 0,
    counselingPearl: 'مجموعة Sulfonylureas (مثل Amaryl و Daonil) تسبب هبوط سكر خطيراً إذا أُخذت دون وجبة؛ الالتزام بوجبة الإفطار ينقذ المريض من غيبوبة هبوط السكر.',
    redFlagWarning: 'التخمين في الوصفات غير الواضحة (LASA Errors) هو السبب رقم 1 لأخطاء الصرف القاتلة في الصيدليات!',
    revenueYer: 3200,
    difficulty: 'متوسط',
  ),
  YemeniPharmacyCase(
    id: 'yp_05',
    specialty: 'ترشيد المضادات الحيوية',
    patientName: 'الأخ نواف',
    patientAgeGender: 'ذكر • 24 سنة • طالب جامعي',
    dialectQuote: 'يا دكتور حلقي يوجعني من الصباح مع رشح وعطاس وزكام خفيف، أعطني شريط أوجمنتين 1000 أو أزيثرومايسين عشان أشفى بسرعة قبل الامتحان.',
    hiddenClinicalContext: 'أعراض زكام فيروسي (رشح + عطاس + احتقان خفيف)، بدون حمى عالية (>38.5) وبدون صديد على اللوزتين أو تضخم عقد لمفاوية.',
    triagePrompt: 'ما هي معايير Centor التي تسأل عنها للتمييز بين التهاب الحلق الفيروسي والبكتيري؟',
    triageOptions: [
      'وجود حمى عالية، غياب السعال والرشح، وجود بقع صديدية على اللوزتين، وتورم مؤلم في العقد اللمفاوية العنقية',
      'وجود عطاس شديد وسيلان أنف مائي فقط',
      'شرب الماء البارد ليلاً',
      'طول مدة الامتحان الجامعي',
    ],
    correctTriageIdx: 0,
    triageReveal: 'درجة Centor = 0 (رشح وعطاس بدون حمى وبدون صديد) — التهاب فيروسي بنسبة >90% لا يستفيد إطلاقاً من المضاد الحيوي!',
    dispensePrompt: 'ما هو الصرف الصيدلاني الذكي والمهني من الرف؟',
    dispenseOptions: [
      'خافض حرارة ومسكن (Paracetamol) + بخاخ محلول ملحي للأنف + أقراص استحلاب ملطفة للحلق (Strepsils) + مضاد هيستامين غير منوّم (Loratadine/Cetirizine) وسوائل دافئة',
      'Augmentin 1g مرتين يومياً لمدة 7 أيام',
      'Azithromycin 500mg + حقنة Dexamethasone عضلية',
      'Levofloxacin 500mg يومياً',
    ],
    correctDispenseIdx: 0,
    counselingPearl: 'إقناع المريض بلطف أن المضاد الحيوي لا يقتل الفيروسات بل يضعف المناعة ويسبب إسهالاً ومقاومة بكتيرية يرفع ثقته بك كصيدلي محترف!',
    redFlagWarning: 'صرف «خلطة البرد» (مضاد + كورتيزون ديكساميثازون + مسكن) ممارسة خطيرة ترفع السكر والضغط وتثبط المناعة وتسبب قرحة معدية!',
    revenueYer: 2000,
    difficulty: 'أساسي',
  ),
  YemeniPharmacyCase(
    id: 'yp_06',
    specialty: 'الطوارئ والإحالة الفورية',
    patientName: 'الأستاذ عبد الله',
    patientAgeGender: 'ذكر • 55 سنة • مدخّن ومريض سكري',
    dialectQuote: 'يا دكتور لي نصف ساعة أحس بضغط وثقل في نص صدري ويمتد لكتفي الأيسر مع تعرق بارد، أعطني فوار للحموضة لأني أظنها غازات بالمعدة.',
    hiddenClinicalContext: 'ألم صدري ضاغط نموذجي مع تعرق بارد وانتشار للكتف الأيسر لدى مريض سكري ومدخن — اشتباه قوي بجلطة قلبية حادة (Acute MI / ACS)!',
    triagePrompt: 'ما هو القرار الصيدلاني المنقذ للحياة في هذه اللحظة؟',
    triageOptions: [
      'الإحالة الفورية للطوارئ (الإسعاف) للاشتباه باحتشاء عضلة القلب الحاد، وإعطاؤه Aspirin 300mg مضغاً إن لم يكن لديه حساسية أو نزيف نشط',
      'صرف فوار Eno وشراب Gaviscon والطلب منه يرتاح بالبيت',
      'إعطاؤه حقنة مسكن Diclofenac عضلية',
      'الطلب منه شرب كوب نعناع ساخن والمشي لمدة ساعة',
    ],
    correctTriageIdx: 0,
    triageReveal: 'تم تحويل المريض فوراً للطوارئ وأُثبتت جلطة قلبية حادة STEMI — تدخلك السريع أنقذ حياته وعضلة قلبه!',
    dispensePrompt: 'لماذا يُعطى الأسبرين 300mg «مضغاً» وليس بلعاً في الاشتباه بالجلطة القلبية؟',
    dispenseOptions: [
      'لأن المضغ يسرّع امتصاص الأسبرين عبر الغشاء المخاطي للفم ويثبّط تجمّع الصفائح الدموية خلال دقائق',
      'لتحسين طعم الدواء فقط',
      'لأنه يمنع الحاجة لدخول المستشفى',
      'لأن البلع يبطل مفعول الدواء نهائياً',
    ],
    correctDispenseIdx: 0,
    counselingPearl: 'الصيدلي هو خط الدفاع الأول في المجتمع؛ تمييز «ألم الصدر القلبي» عن «الحموضة» في 30 ثانية ينقذ أرواحاً حقيقية كل يوم!',
    redFlagWarning: 'تأخير مريض الجلطة القلبية بفوار حموضة يعني موت جزء كبير من عضلة القلب أو الوفاة المفاجئة خلال دقائق!',
    revenueYer: 5000,
    difficulty: 'متقدم',
  ),
];

const List<YemeniDrugShelfItem> yemeniDrugShelf = [
  YemeniDrugShelfItem(
    scientificName: 'Amoxicillin + Clavulanic Acid',
    yemeniTradeNames: 'Augmentin • Amoclan • Megamox • Curam • Clamoxin',
    category: 'مضادات حيوية (Penicillins)',
    dosing: 'البالغون: 625mg كل 8 ساعات أو 1g كل 12 ساعة مع الأكل. الأطفال: 25–45 mg/kg/day مقسمة كل 12 ساعة.',
    pregnancySafety: 'آمن (Category B)',
    redFlags: 'حساسية البنسلين، إسهال مرتبط بالمضاد الحيوي، يرقان ركودي نادر.',
    localAlternative: 'Amoclan / Megamox (بدائل إقليمية ممتازة وأوفر سعراً من Augmentin الأصلي).',
  ),
  YemeniDrugShelfItem(
    scientificName: 'Omeprazole / Esomeprazole',
    yemeniTradeNames: 'Losec • Risek • Nexium • Esoprazole • Gastroloc',
    category: 'الجهاز الهضمي (PPIs)',
    dosing: '20–40mg مرة واحدة يومياً قبل الإفطار بـ 30–60 دقيقة.',
    pregnancySafety: 'آمن عند الحاجة (يفضل Alginate أولاً)',
    redFlags: 'تداخل Omeprazole مع Clopidogrel (Plavix) — يُستبدل بـ Pantoprazole عند مرضى دعامات القلب!',
    localAlternative: 'Risek / Gastroloc (أوفر سعراً بفعالية مطابقة).',
  ),
  YemeniDrugShelfItem(
    scientificName: 'Paracetamol (Acetaminophen)',
    yemeniTradeNames: 'Panadol • Adol • Fevadol • Cetal • Paramol',
    category: 'مسكنات وخافضات حرارة',
    dosing: 'البالغون: 500–1000mg كل 6–8 ساعات (الحد الأقصى 4g يومياً). الأطفال: 15 mg/kg/dose كل 6 ساعات.',
    pregnancySafety: 'الخيار الأول الأكثر أماناً في الحمل والرضاعة',
    redFlags: 'السمية الكبدية عند تجاوز 4 جرام يومياً أو جمعه مع أدوية البرد المركبة المحتوية على باراسيتامول!',
    localAlternative: 'Adol / Fevadol / Paramol.',
  ),
  YemeniDrugShelfItem(
    scientificName: 'Metformin HCl',
    yemeniTradeNames: 'Glucophage • Formit • Dialon • Cidophage • Metfor',
    category: 'أدوية السكري (Biguanides)',
    dosing: '500–1000mg مرتين يومياً مع أو بعد الوجبات مباشرة لتقليل اضطراب المعدة.',
    pregnancySafety: 'يُستخدم في سكري الحمل تحت إشراف الطبيب',
    redFlags: 'ممنوع إذا كان eGFR < 30 ml/min (خطر الحماض اللاكتيكي)، ويسبب نقص فيتامين B12 مع الاستخدام الطويل.',
    localAlternative: 'Formit / Cidophage / Metfor.',
  ),
  YemeniDrugShelfItem(
    scientificName: 'Amlodipine Besylate',
    yemeniTradeNames: 'Norvasc • Amlor • Amlocard • Vasopine • Alkapress',
    category: 'أدوية الضغط (Calcium Channel Blockers)',
    dosing: '5–10mg مرة واحدة يومياً في نفس الموعد.',
    pregnancySafety: 'يفضل Methyldopa أو Labetalol أو Nifedipine في الحمل',
    redFlags: 'تورم الكاحلين والقدمين (Peripheral Edema) عرض جانبي شائع وليس فشلاً كلوياً!',
    localAlternative: 'Amlocard / Alkapress / Vasopine.',
  ),
  YemeniDrugShelfItem(
    scientificName: 'Salbutamol (Albuterol)',
    yemeniTradeNames: 'Ventolin • Butalin • Farcolin • Salbovent',
    category: 'الجهاز التنفسي (SABA)',
    dosing: 'بخاخ: بختان عند اللزوم أو قبل المجهود. تبخيرة: 2.5–5mg مع محلول ملحي.',
    pregnancySafety: 'آمن جداً في الحمل للسيطرة على نوبات الربو',
    redFlags: 'تسارع ضربات القلب ورجفة اليدين ونقص البوتاسيوم مع الجرعات العالية.',
    localAlternative: 'Butalin / Farcolin.',
  ),
];

const List<Map<String, dynamic>> yemeniPharmacyModules = [
  {
    'title': 'الوحدة 1: فن الاستجواب الصيدلاني السريع (WWHAM & ASMETHOD)',
    'summary': 'كيف تدير حواراً مهنياً دقيقاً مع المريض اليمني في 60 ثانية وتكتشف العلامات الحمراء قبل صرف أي دواء.',
    'lessons': [
      {
        'title': 'بروتوكول WWHAM الذهبي على طاولة الصيدلية',
        'content':
            'كل مريض يدخل الصيدلية يطلب دواءً بالاسم أو يشتكي من عرض يحتاج 5 أسئلة سريعة لا تتجاوز دقيقة واحدة:\n\n'
            '1. W — Who (لمن الدواء؟): هل هو للمريض نفسه أم لطفل أم لحامل أم لمسن؟\n'
            '2. W — What are the symptoms (ما الأعراض بالضبط؟): هل هي أعراض بسيطة قابلة للعلاج الذاتي أم علامات خطر تستدعي الطوارئ؟\n'
            '3. H — How long (منذ متى؟): ألم الصدر منذ نصف ساعة يختلف جذرياً عن حموضة متكررة منذ أشهر.\n'
            '4. A — Action taken (ماذا جربت حتى الآن؟): لمنع تكرار نفس المادة الفعالة بأسماء تجارية مختلفة.\n'
            '5. M — Medication (ما أدويتك المزمنة؟): لاكتشاف التداخلات القاتلة مثل (ACEi + Diuretic + NSAID) أو (Warfarin + NSAID).',
      },
      {
        'title': 'قائمة العلامات الحمراء (Red Flags) التي تمنع الصرف وتوجب الإحالة الفورية',
        'content':
            'الصيدلي المحترف يعرف متى يقول «لا أصرف هذا الدواء — يجب التوجه للطوارئ الآن»:\n\n'
            '• ألم صدر ضاغط ينتشر للذراع أو الفك مع تعرق بارد.\n'
            '• ضيق تنفس مفاجئ مع ازرقاق أو صفير شديد.\n'
            '• صداع مفاجئ عنيف جداً («أسوأ صداع في حياتي») أو تيبس رقبة مع حمى.\n'
            '• طفل رضيع أقل من 3 أشهر بحرارة ≥ 38°C.\n'
            '• حامل في الثلث الثالث بصداع شديد وزغللة عينين وألم أعلى يمين البطن (تسمم حمل).',
      },
    ],
  },
  {
    'title': 'الوحدة 2: صرف الأدوية الآمن للحوامل والمرضعات',
    'summary': 'الدليل العملي الكامل للأدوية الآمنة والممنوعة في الثلث الأول والثاني والثالث من الحمل وأثناء الرضاعة.',
    'lessons': [
      {
        'title': 'جدول الأمان الدوائي في الحمل (المسكنات، المضادات، الحموضة، الحساسية)',
        'content':
            '• المسكنات: Paracetamol هو الخيار الأول الآمن في جميع أشهر الحمل. تُمنع NSAIDs (Ibuprofen, Diclofenac) تماماً في الثلث الثالث (بعد الأسبوع 28) لأنها تغلق القناة الشريانية للجنين وتقلل السائل الأمنيوسي.\n\n'
            '• المضادات الحيوية: Penicillins (Amoxicillin, Augmentin) و Cephalosporins و Azithromycin آمنة. تُمنع Tetracyclines (Doxycycline) و Fluoroquinolones (Ciprofloxacin) و Aminoglycosides.\n\n'
            '• الحموضة: Alginate (Gaviscon) و Calcium Carbonate خط أول، ثم Famotidine أو Omeprazole عند الحاجة.\n\n'
            '• الحساسية والزكام: Loratadine و Cetirizine آمنان، ويُفضل البخاخ الملحي للأنف بدلاً من مزيلات الاحتقان الفموية (Pseudoephedrine) في الثلث الأول.',
      },
    ],
  },
  {
    'title': 'الوحدة 3: حساب جرعات الأطفال بدقة الصيدلي الخبير',
    'summary': 'إتقان حساب الجرعات بالوزن (mg/kg) وتحويل التراكيز إلى ملليلتر (ml) دون أي خطأ حسابي.',
    'lessons': [
      {
        'title': 'المعادلة الذهبية لتحويل جرعة الطفل إلى (ml)',
        'content':
            'المعادلة الأهم على طاولة الصيدلية:\n'
            'الجرعة بالملليلتر (ml) = (الوزن بالكيلو × الجرعة المطلوبة mg/kg) ÷ تركيز الشراب (mg لكل 1ml)\n\n'
            'مثال تطبيقي واقعي:\n'
            'طفل وزنه 12 كجم يحتاج Paracetamol بجرعة 15 mg/kg، والشراب المتوفر تركيزه 120mg / 5ml (أي 24mg في كل 1ml):\n'
            '• الجرعة بالملليجرام = 12 × 15 = 180 mg\n'
            '• الجرعة بالملليلتر = 180 ÷ 24 = 7.5 ml كل 6 ساعات عند اللزوم.\n\n'
            'تنبيه: تأكد دائماً من استخدام السرنجة المدرّجة (Oral Syringe) وليس ملعقة الشاي المنزلية!',
      },
    ],
  },
  {
    'title': 'الوحدة 4: منع أخطاء الصرف والأدوية المتشابهة (LASA) والتداخلات القاتلة',
    'summary': 'حماية المريض والصيدلي من أشهر التداخلات الدوائية والأدوية المتشابهة في السوق اليمني.',
    'lessons': [
      {
        'title': 'أخطر 5 تداخلات دوائية تتكرر يومياً في الصيدليات',
        'content':
            '1. Triple Whammy: (Enalapril/Losartan + Furosemide + Diclofenac/Ibuprofen) ← فشل كلوي حاد!\n'
            '2. Omeprazole + Clopidogrel (Plavix) ← يقلل فعالية Plavix ويعرّض دعامة القلب للتجلط (استبدل Omeprazole بـ Pantoprazole)!\n'
            '3. Sildenafil (Viagra) + Nitrates (Isordil / Nitroglycerin) ← هبوط ضغط دم قاتل!\n'
            '4. Ciprofloxacin/Doxycycline + حديد أو كالسيوم أو مضاد حموضة ← يبطل امتصاص المضاد الحيوي (افصل بساعتين إلى 4 ساعات)!\n'
            '5. Warfarin + Metronidazole / Fluconazole / NSAIDs ← نزيف داخلي خطير!',
      },
    ],
  },
];

const List<Map<String, dynamic>> yemeniPharmacyExam = [
  {
    'question': 'ما هو الخيار الأول الأكثر أماناً لعلاج الحموضة والارتجاع المريئي لدى حامل في الشهر الرابع؟',
    'options': [
      'Sodium Alginate (Gaviscon) أو Calcium Carbonate',
      'Misoprostol (Cytotec)',
      'Bismuth Subsalicylate',
      'Diclofenac Sodium',
    ],
    'correct_index': 0,
    'explanation': 'يُعدّ Gaviscon و Calcium Carbonate خط الدفاع الأول الآمن في الحمل، بينما Misoprostol يسبب إجهاضاً.',
  },
  {
    'question': 'طفل عمره سنتان يعاني من إسهال مائي حاد بدون دم أو جفاف شديد؛ ما هو الصرف الصيدلاني الصحيح؟',
    'options': [
      'محلول الإماهة الفموية ORS + شراب Zinc لمدة 10–14 يوماً',
      'شراب Loperamide لإيقاف الإسهال فوراً',
      'شراب Ciprofloxacin لمدة 7 أيام',
      'حقنة Dexamethasone عضلية',
    ],
    'correct_index': 0,
    'explanation': 'ORS والزنك هما العلاج القياسي المعتمد، و Loperamide ممنوع تحت سن السنتين.',
  },
  {
    'question': 'مريض قلب يتناول Clopidogrel (Plavix) ويحتاج دواءً لحماية المعدة (PPI)؛ أي دواء هو الأنسب؟',
    'options': [
      'Pantoprazole',
      'Omeprazole 40mg',
      'Esomeprazole 40mg',
      'لا فرق بينها إطلاقاً',
    ],
    'correct_index': 0,
    'explanation': 'Omeprazole يثبط إنزيم CYP2C19 اللازم لتنشيط Clopidogrel، بينما Pantoprazole هو الخيار الآمن.',
  },
  {
    'question': 'ما هي «الثلاثية القاتلة للكلى» (Triple Whammy) التي يجب أن يمنعها الصيدلي؟',
    'options': [
      'ACEi/ARB + Diuretic + NSAID',
      'Paracetamol + Vitamin C + Zinc',
      'Amoxicillin + ORS + Probiotic',
      'Metformin + Vitamin B12 + Folic Acid',
    ],
    'correct_index': 0,
    'explanation': 'اجتماع مثبطات ACE/ARB مع مدرات البول ومضادات الالتهاب NSAIDs يسبب فشلاً كلوياً حاداً.',
  },
  {
    'question': 'مريض سكري ومدخن (55 سنة) يشكو من ألم صدري ضاغط ينتشر للكتف الأيسر مع تعرق بارد؛ ما هو الإجراء الفوري؟',
    'options': [
      'الإحالة الفورية للطوارئ + Aspirin 300mg مضغاً إن لم يوجد مانع',
      'صرف فوار للحموضة والراحة في المنزل',
      'إعطاء حقنة Voltaren عضلية',
      'صرف مضاد حيوي واسع الطيف',
    ],
    'correct_index': 0,
    'explanation': 'الأعراض نموذجية لاحتشاء عضلة القلب الحاد (Acute MI) وتستوجب الإحالة الفورية للطوارئ.',
  },
  {
    'question': 'لماذا يُمنع صرف Ibuprofen أو Diclofenac للحامل في الثلث الثالث من الحمل (بعد الأسبوع 28)؟',
    'options': [
      'لخطر الإغلاق المبكر للقناة الشريانية للجنين ونقص السائل الأمنيوسي',
      'لأنه يسبب زيادة وزن الأم فقط',
      'لأنه يقلل امتصاص فيتامين C',
      'لأنه يسبب تسوس الأسنان',
    ],
    'correct_index': 0,
    'explanation': 'NSAIDs تثبط البروستاجلاندين اللازم لبقاء القناة الشريانية مفتوحة لدى الجنين في الثلث الثالث.',
  },
  {
    'question': 'طفل وزنه 12 كجم يحتاج Paracetamol بجرعة 15mg/kg من شراب تركيزه 120mg/5ml؛ كم الجرعة بالملليلتر؟',
    'options': [
      '7.5 ml',
      '2.5 ml',
      '15 ml',
      '1.5 ml',
    ],
    'correct_index': 0,
    'explanation': '12 × 15 = 180mg، وبما أن كل 1ml يحتوي 24mg فإن 180 ÷ 24 = 7.5ml.',
  },
  {
    'question': 'مريض يتناول Sildenafil (Viagra)؛ أي دواء مما يلي يُشكل تداخلاً قاتلاً معه؟',
    'options': [
      'Nitrates (مثل Nitroglycerin / Isordil)',
      'Paracetamol',
      'Vitamin D3',
      'Saline Nasal Spray',
    ],
    'correct_index': 0,
    'explanation': 'الجمع بين Sildenafil والنترات يسبب توسعاً وعائياً شديداً وهبوط ضغط دم قاتل.',
  },
];
