import 'package:flutter/material.dart';

const Color _kTmNavy = Color(0xFF123B70);
const Color _kTmBlue = Color(0xFF2475B9);
const Color _kTmGold = Color(0xFFE7C77A);

class _MindNode {
  final String id;
  final String title;
  final String subtitle;
  final Color color;
  final String criteria;
  final String actions;
  final String pitfalls;

  const _MindNode({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.criteria,
    required this.actions,
    required this.pitfalls,
  });
}

class _PathwayMindMap {
  final String id;
  final String titleAr;
  final String titleEn;
  final String triageLevel;
  final Color triageColor;
  final _MindNode root;
  final List<_MindNode> branches;
  final String quizQuestion;
  final List<String> quizOptions;
  final int quizCorrect;
  final String quizExplanation;

  const _PathwayMindMap({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.triageLevel,
    required this.triageColor,
    required this.root,
    required this.branches,
    required this.quizQuestion,
    required this.quizOptions,
    required this.quizCorrect,
    required this.quizExplanation,
  });
}

const List<_PathwayMindMap> _kMindMaps = [
  _PathwayMindMap(
    id: 'mm_esi',
    titleAr: 'خريطة نظام الفرز العالمي في الطوارئ (ESI 1–5)',
    titleEn: 'Emergency Severity Index — Hospital Triage',
    triageLevel: 'الفرز الأساسي',
    triageColor: Color(0xFFDC2626),
    root: _MindNode(
      id: 'esi_root',
      title: 'استقبال وفرز المريض (Triage)',
      subtitle: 'تقييم أولي خلال < 60 ثانية',
      color: _kTmNavy,
      criteria: 'فحص سريع لمجرى الهواء، التنفس، الدورة الدموية، والوعي (ABCDE).',
      actions: 'تصنيف المريض فوراً لأحد المستويات الخمسة وتوجيهه للقسم المناسب.',
      pitfalls: 'تأخير فرز مريض ألم الصدر أو السكتة الدماغية في قاعة الانتظار.',
    ),
    branches: [
      _MindNode(
        id: 'esi_1',
        title: '🔴 المستوى 1 — إنعاش فوري',
        subtitle: 'غرفة الإنعاش (Resus) فوراً',
        color: Color(0xFFDC2626),
        criteria: 'توقف قلب/تنفس، SpO2 < 85%، صدمة شديدة، GCS ≤ 8.',
        actions: 'تفعيل فريق الإنعاش فوراً، تأمين مجرى الهواء، مونيتور، خطين وريديين.',
        pitfalls: 'إضاعة الوقت بأخذ تاريخ مرضي مفصل قبل تثبيت ABC.',
      ),
      _MindNode(
        id: 'esi_2',
        title: '🟠 المستوى 2 — طارئ جداً',
        subtitle: 'تقييم طبيب خلال < 10 دقائق',
        color: Color(0xFFEA580C),
        criteria: 'ألم صدر قلبي، اشتباه سكتة، ألم شديد ≥ 8/10، تشوش ذهني حاد.',
        actions: 'تخطيط قلب ECG خلال 10 دقائق، فحص سكر فوري، تحاليل عاجلة.',
        pitfalls: 'التقليل من شأن ألم الصدر عند مرضى السكري أو كبار السن.',
      ),
      _MindNode(
        id: 'esi_3',
        title: '🟡 المستوى 3 — مستعجل',
        subtitle: 'موارد متعددة (مختبر + أشعة)',
        color: Color(0xFFD97706),
        criteria: 'علامات حيوية مستقرة نسبياً لكن يحتاج فحوصات ومراقبة (مثل ألم بطن، حمى).',
        actions: 'سحب تحاليل، أشعة/سونار، ثم قرار: رقود أم خروج.',
        pitfalls: 'إهمال إعادة فحص العلامات الحيوية؛ فقد يتدهور المريض للمستوى 2.',
      ),
      _MindNode(
        id: 'esi_4',
        title: '🟢 المستوى 4 و 5 — غير حرج',
        subtitle: 'عيادة سريعة / خروج آمن',
        color: Color(0xFF059669),
        criteria: 'حالات بسيطة مستقرة تحتاج مورداً واحداً أو لا تحتاج موارد (جرح سطحي، زكام).',
        actions: 'علاج عرضي، تثقيف المريض، وتعليمات العودة للطوارئ.',
        pitfalls: 'عدم إعطاء تعليمات علامات الخطر قبل الخروج.',
      ),
    ],
    quizQuestion: 'وصل مريض 60 سنة بألم صدري ضاغط وتعرق مع ضغط 100/65. ما مستوى الفرز الصحيح؟',
    quizOptions: [
      'المستوى 4 (عيادة سريعة)',
      'المستوى 2 (طارئ جداً — ECG خلال 10 دقائق)',
      'المستوى 5 (خروج مع مسكن)',
    ],
    quizCorrect: 1,
    quizExplanation: 'ألم الصدر الإقفاري يصنف مستوى 2 (أو 1 إذا كان غير مستقر) ويتطلب ECG خلال 10 دقائق.',
  ),
  _PathwayMindMap(
    id: 'mm_stemi',
    titleAr: 'مسار ألم الصدر الحاد (ER ← CCU ← الرقود ← الخروج)',
    titleEn: 'Acute Chest Pain / STEMI Pathway',
    triageLevel: 'ESI 1–2',
    triageColor: Color(0xFFB91C1C),
    root: _MindNode(
      id: 'st_root',
      title: 'استقبال ألم الصدر في الطوارئ (ER)',
      subtitle: 'ECG خلال 10 دقائق + Troponin',
      color: Color(0xFFB91C1C),
      criteria: 'ألم خلف القص، تعرق، غثيان، ضيق تنفس.',
      actions: 'ECG 12 قطب، Aspirin 300mg، مونيتور، خط وريدي، استبعاد تسلخ الأبهر.',
      pitfalls: 'انتظار نتيجة التروبونين عند وجود ارتفاع ST واضح في ECG.',
    ),
    branches: [
      _MindNode(
        id: 'st_ccu',
        title: '❤️ تحويل فوري إلى القسطرة / CCU',
        subtitle: 'STEMI أو NSTEMI عالي الخطورة',
        color: Color(0xFFDC2626),
        criteria: 'ارتفاع ST، ألم مستمر، اضطراب نظم، هبوط ضغط، أو ارتفاع تروبونين حاد.',
        actions: 'Primary PCI خلال < 90 دقيقة، DAPT، مراقبة ECG مستمرة 24–48 ساعة في CCU.',
        pitfalls: 'إيقاف مضادات الصفيحات بعد الدعامة أو عدم مراقبة البوتاسيوم والمغنيسيوم.',
      ),
      _MindNode(
        id: 'st_ward',
        title: '🏥 الانتقال من CCU إلى الرقود (Ward)',
        subtitle: 'معايير النزول (Step-Down)',
        color: _kTmBlue,
        criteria: 'خلو من الألم 24 ساعة، نظم قلبي مستقر، بدون روافع ضغط، وإيكو مطمئن.',
        actions: 'تحويل الأدوية للفموي (Statin, Beta-blocker, ACEi, DAPT) وتثقيف المريض.',
        pitfalls: 'نقل المريض للرقود قبل استقرار النظم أو ضبط قصور القلب.',
      ),
      _MindNode(
        id: 'st_dis',
        title: '✅ الخروج والمتابعة (Discharge)',
        subtitle: 'الوقاية الثانوية والتأهيل القلبي',
        color: Color(0xFF059669),
        criteria: 'استقرار كامل للعلامات الحيوية 24 ساعة وفهم المريض للخطة الدوائية.',
        actions: 'وصفة خروج دقيقة، إيقاف التدخين، موعد عيادة القلب خلال أسبوعين.',
        pitfalls: 'خروج المريض دون التأكد من التزامه بمضادات الصفيحات.',
      ),
    ],
    quizQuestion: 'متى يُنقل مريض STEMI من العناية القلبية (CCU) إلى قسم الرقود (General Ward)؟',
    quizOptions: [
      'بعد القسطرة بساعة واحدة مباشرة',
      'بعد استقرار النظم والضغط 24–48 ساعة دون ألم أو مضاعفات',
      'لا يُنقل للرقود بل يخرج مباشرة من القسطرة',
    ],
    quizCorrect: 1,
    quizExplanation: 'يتطلب المريض مراقبة 24–48 ساعة في CCU لاستبعاد اضطرابات النظم المتأخرة قبل النزول للرقود.',
  ),
  _PathwayMindMap(
    id: 'mm_sepsis',
    titleAr: 'مسار الصدمة الإنتانية (ER ← ICU ← الرقود ← الخروج)',
    titleEn: 'Sepsis & Septic Shock Pathway',
    triageLevel: 'ESI 1–2',
    triageColor: Color(0xFF7C3AED),
    root: _MindNode(
      id: 'sp_root',
      title: 'استقبال اشتباه الإنتان في الطوارئ (ER)',
      subtitle: 'حزمة الساعة الأولى (Hour-1 Bundle)',
      color: Color(0xFF7C3AED),
      criteria: 'حمى/انخفاض حرارة، تسرع قلب وتنفس، هبوط ضغط (MAP < 65)، Lactate > 2.',
      actions: 'سحب مزارع دم + قياس Lactate + سوائل 30 mL/kg + مضاد واسع الطيف خلال ساعة.',
      pitfalls: 'تأخير المضاد الحيوي بانتظار المزارع أو الأشعة.',
    ),
    branches: [
      _MindNode(
        id: 'sp_icu',
        title: '🩺 دخول العناية المركزة (ICU)',
        subtitle: 'صدمة إنتانية أو فشل أعضاء',
        color: _kTmNavy,
        criteria: 'استمرار هبوط الضغط رغم السوائل (حاجة لـ Norepinephrine) أو فشل تنفسي/كلوي.',
        actions: 'Norepinephrine لهدف MAP ≥ 65، السيطرة على المصدر، ومراجعة المزارع مع الأمراض المعدية.',
        pitfalls: 'إغراق المريض بالسوائل دون تقييم الاستجابة أو تأخير رافع الضغط.',
      ),
      _MindNode(
        id: 'sp_ward',
        title: '🏥 من ICU إلى الرقود (Step-Down)',
        subtitle: 'تحسن الدورة الدموية والالتهاب',
        color: _kTmBlue,
        criteria: 'إيقاف روافع الضغط > 24 ساعة، تحسن Lactate، واستقرار الأكسجة والوعي.',
        actions: 'تضييق المضاد الحيوي حسب المزرعة (De-escalation) والتحويل للفموي عند الإمكان.',
        pitfalls: 'الاستمرار بمضادات واسعة الطيف دون داعٍ بعد ظهور نتيجة المزرعة.',
      ),
      _MindNode(
        id: 'sp_dis',
        title: '✅ الخروج الآمن (Discharge)',
        subtitle: 'إكمال كورس المضاد والمتابعة',
        color: Color(0xFF059669),
        criteria: 'خلو من الحمى > 24 ساعة، تحسن WBC/CRP، وقدرة على تناول العلاج فموياً.',
        actions: 'خطة مضاد فموي محددة المدة وموعد متابعة مخبرية.',
        pitfalls: 'عدم توضيح علامات عودة العدوى للمريض.',
      ),
    ],
    quizQuestion: 'مريض إنتان أخذ 30 mL/kg سوائل في الطوارئ وما زال MAP = 56. ما القرار الصحيح؟',
    quizOptions: [
      'نقله لقسم الرقود العادي للمراقبة',
      'بدء Norepinephrine ونقله فوراً إلى العناية المركزة (ICU)',
      'إخراجه للمنزل مع مضاد فموي',
    ],
    quizCorrect: 1,
    quizExplanation: 'استمرار هبوط الضغط رغم السوائل يُشخّص صدمة إنتانية ويستدعي رافع ضغط ودخول ICU فوراً.',
  ),
  _PathwayMindMap(
    id: 'mm_dka',
    titleAr: 'مسار الحماض الكيتوني السكري (ER ← ICU/HDU ← الرقود)',
    titleEn: 'Diabetic Ketoacidosis (DKA) Pathway',
    triageLevel: 'ESI 2',
    triageColor: Color(0xFF0284C7),
    root: _MindNode(
      id: 'dka_root',
      title: 'استقبال مريض DKA في الطوارئ (ER)',
      subtitle: 'Glucose > 250 • pH < 7.3 • Ketones+',
      color: Color(0xFF0284C7),
      criteria: 'تنفس كوسماول، ألم بطن، قيء، جفاف شديد، رائحة أسيتون.',
      actions: 'سوائل 0.9% NaCl أولاً، فحص البوتاسيوم K+ قبل الإنسولين، ثم Regular Insulin IV.',
      pitfalls: 'إعطاء الإنسولين قبل التأكد أن البوتاسيوم ≥ 3.3 mEq/L!',
    ),
    branches: [
      _MindNode(
        id: 'dka_icu',
        title: '🩺 عناية مركزة / متوسطة (ICU/HDU)',
        subtitle: 'DKA شديد (pH < 7.0 أو تشوش وعي)',
        color: _kTmNavy,
        criteria: 'pH < 7.0، HCO3 < 10، هبوط وعي، أو اضطراب شوارد شديد.',
        actions: 'مراقبة سكر ساعية وشوارد كل 2–4 ساعات، إضافة D5% عند هبوط السكر < 200.',
        pitfalls: 'إيقاف الإنسولين الوريدي بمجرد نزول السكر قبل انغلاق Anion Gap.',
      ),
      _MindNode(
        id: 'dka_ward',
        title: '🏥 الانتقال للرقود (General Ward)',
        subtitle: 'انغلاق الفجوة الأنيونية (AG ≤ 12)',
        color: _kTmBlue,
        criteria: 'pH > 7.3، HCO3 ≥ 15، AG طبيعي، وقدرة المريض على الأكل.',
        actions: 'إعطاء إنسولين تحت الجلد قبل إيقاف الوريدي بـ 1–2 ساعة (Overlap).',
        pitfalls: 'إيقاف الإنسولين الوريدي قبل التداخل مع تحت الجلد فيعود الحماض فوراً.',
      ),
    ],
    quizQuestion: 'ما الشرط الأساسي لنقل مريض DKA من الإنسولين الوريدي في العناية إلى الرقود؟',
    quizOptions: [
      'نزول السكر تحت 250 فقط',
      'انغلاق الفجوة الأنيونية (AG) وتحسن pH > 7.3 مع تداخل SC Insulin',
      'توقف القيء لمدة ساعة واحدة',
    ],
    quizCorrect: 1,
    quizExplanation: 'لا يُوقف الإنسولين الوريدي حتى تنغلق الفجوة الأنيونية ويُعطى الإنسولين تحت الجلد قبل الإيقاف بـ 1–2 ساعة.',
  ),
  _PathwayMindMap(
    id: 'mm_or',
    titleAr: 'مسار البطن الحاد والعمليات (ER ← OR ← الإفاقة ← الرقود)',
    titleEn: 'Acute Abdomen & Surgical Pathway',
    triageLevel: 'ESI 2–3',
    triageColor: Color(0xFF0F766E),
    root: _MindNode(
      id: 'or_root',
      title: 'استقبال البطن الحاد في الطوارئ (ER)',
      subtitle: 'تقييم جراحي عاجل + استقرار',
      color: Color(0xFF0F766E),
      criteria: 'ألم بطني حاد، صلابة بطن (Guarding)، حمى، أو هبوط ضغط.',
      actions: 'صيام (NPO)، سوائل وريدية، فحوصات قبل الجراحة + فصيلة دم، سونار/CT، استدعاء الجراحة.',
      pitfalls: 'تأخير استدعاء الجراحة في حالات التهاب الصفاق أو النزيف الداخلي.',
    ),
    branches: [
      _MindNode(
        id: 'or_room',
        title: '🔪 غرفة العمليات والتخدير (OR)',
        subtitle: 'قائمة WHO لسلامة الجراحة',
        color: _kTmNavy,
        criteria: 'استطباب جراحي مؤكد (زائدة منثقبة، انسداد، نزيف داخلي).',
        actions: 'تقييم مجرى الهواء، مضاد حيوي وقائي قبل الشق، قائمة WHO (Sign In / Time Out).',
        pitfalls: 'تخطي التحقق من الهوية والموقع والحساسية قبل التخدير.',
      ),
      _MindNode(
        id: 'or_pacu',
        title: '🛏️ الإفاقة (PACU) ثم الرقود الجراحي',
        subtitle: 'مراقبة الألم، النزيف، والتنفس',
        color: _kTmBlue,
        criteria: 'اكتمال الإفاقة (Aldrete Score ≥ 9)، استقرار العلامات الحيوية، وضبط الألم.',
        actions: 'نقل لقسم الرقود الجراحي، حركة مبكرة، وقاية من الجلطات، وتدرج في التغذية.',
        pitfalls: 'إهمال مراقبة علامات النزيف الداخلي أو انخفاض الإشباع بعد التخدير.',
      ),
    ],
    quizQuestion: 'ما هو الترتيب الصحيح لمسار مريض التهاب الزائدة الدودية الحاد؟',
    quizOptions: [
      'الطوارئ ← الخروج ← العيادة',
      'الطوارئ (NPO وتجهيز) ← العمليات OR ← الإفاقة PACU ← الرقود الجراحي ← الخروج',
      'الطوارئ ← العناية القلبية CCU ← الخروج',
    ],
    quizCorrect: 1,
    quizExplanation: 'يمر المريض الجراحي بالتجهيز في الطوارئ، ثم العمليات بقائمة WHO، ثم الإفاقة، ثم الرقود الجراحي حتى الخروج الآمن.',
  ),
];

class HospitalTriageMindMapsPage extends StatefulWidget {
  const HospitalTriageMindMapsPage({super.key});

  @override
  State<HospitalTriageMindMapsPage> createState() =>
      _HospitalTriageMindMapsPageState();
}

class _HospitalTriageMindMapsPageState
    extends State<HospitalTriageMindMapsPage> {
  int _selectedMapIdx = 0;
  int? _selectedQuizAns;

  void _showNodeDetails(_MindNode node) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                        color: node.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(node.title,
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: node.color,
                            fontSize: 15)),
                  ),
                ],
              ),
              Text(node.subtitle,
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF64748B))),
              const Divider(height: 18),
              _detailRow('📋 معايير القرار:', node.criteria),
              const SizedBox(height: 8),
              _detailRow('⚡ التصرف السريري المضمون:', node.actions),
              const SizedBox(height: 8),
              _detailRow('⚠️ خطأ شائع يجب تجنبه:', node.pitfalls),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _kTmNavy, foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('فهمت — العودة للخريطة الذهنية'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: _kTmNavy,
                fontSize: 12.5)),
        const SizedBox(height: 2),
        Text(text, style: const TextStyle(fontSize: 12.5, height: 1.5)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final map = _kMindMaps[_selectedMapIdx];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _kTmNavy,
          foregroundColor: Colors.white,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('خرائط الفرز ومسار المريض في المستشفى',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: _kTmGold)),
              Text('استقبال الحالات • الفرز ESI • التحويل بين الأقسام',
                  style: TextStyle(fontSize: 10.5, color: Colors.white70)),
            ],
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            // Pathway Selector
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_kMindMaps.length, (i) {
                  final m = _kMindMaps[i];
                  final sel = i == _selectedMapIdx;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(m.titleAr.split('(').first.trim(),
                          style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: sel ? _kTmGold : _kTmNavy)),
                      selected: sel,
                      selectedColor: _kTmNavy,
                      backgroundColor: Colors.white,
                      onSelected: (_) => setState(() {
                        _selectedMapIdx = i;
                        _selectedQuizAns = null;
                      }),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 12),
            // Real Visual Mind-Map Canvas (InteractiveViewer + CustomPainter curves)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0A1F3D), _kTmNavy],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _kTmGold, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(map.titleAr,
                            style: const TextStyle(
                                color: _kTmGold,
                                fontWeight: FontWeight.w900,
                                fontSize: 13.5)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: map.triageColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(map.triageLevel,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '💡 اضغط على أي عقدة في الخريطة الذهنية لعرض معايير القرار والتصرف السريري (قابلة للتكبير والتصغير).',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                  const SizedBox(height: 12),
                  InteractiveViewer(
                    minScale: 0.85,
                    maxScale: 2.2,
                    child: Column(
                      children: [
                        // Root Node
                        _nodeCard(map.root, isRoot: true),
                        // Curved Connector Lines painted with CustomPainter
                        SizedBox(
                          height: 36,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _MindMapConnectorPainter(
                              branchCount: map.branches.length,
                              lineColor: _kTmGold,
                            ),
                          ),
                        ),
                        // Branch Nodes
                        ...map.branches.map((b) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _nodeCard(b, isRoot: false),
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Practical Triage Decision Mini-Quiz
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _kTmNavy.withValues(alpha: 0.18)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🎯 اختبار قرار الفرز والتحويل السريع:',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _kTmNavy,
                          fontSize: 13.5)),
                  const SizedBox(height: 6),
                  Text(map.quizQuestion,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 12.5)),
                  const SizedBox(height: 10),
                  ...List.generate(map.quizOptions.length, (i) {
                    final answered = _selectedQuizAns != null;
                    final isCorrect = i == map.quizCorrect;
                    final isPicked = _selectedQuizAns == i;
                    Color bg = const Color(0xFFF8FAFC);
                    Color border = const Color(0xFFCBD5E1);
                    if (answered) {
                      if (isCorrect) {
                        bg = const Color(0xFFECFDF5);
                        border = const Color(0xFF059669);
                      } else if (isPicked) {
                        bg = const Color(0xFFFEF2F2);
                        border = const Color(0xFFDC2626);
                      }
                    }
                    return InkWell(
                      onTap: answered
                          ? null
                          : () => setState(() => _selectedQuizAns = i),
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: border, width: 1.4),
                        ),
                        child: Text(map.quizOptions[i],
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w700)),
                      ),
                    );
                  }),
                  if (_selectedQuizAns != null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('✅ التفسير العلمي: ${map.quizExplanation}',
                          style: const TextStyle(
                              fontSize: 12,
                              color: _kTmNavy,
                              fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nodeCard(_MindNode node, {required bool isRoot}) {
    return InkWell(
      onTap: () => _showNodeDetails(node),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isRoot ? _kTmGold : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: isRoot ? Colors.white : node.color, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 36,
              decoration: BoxDecoration(
                color: isRoot ? _kTmNavy : node.color,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(node.title,
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isRoot ? _kTmNavy : node.color,
                          fontSize: 13)),
                  Text(node.subtitle,
                      style: TextStyle(
                          fontSize: 11.5,
                          color: isRoot
                              ? _kTmNavy.withValues(alpha: 0.85)
                              : const Color(0xFF475569))),
                ],
              ),
            ),
            Icon(Icons.touch_app_rounded,
                size: 18, color: isRoot ? _kTmNavy : node.color),
          ],
        ),
      ),
    );
  }
}

class _MindMapConnectorPainter extends CustomPainter {
  final int branchCount;
  final Color lineColor;

  _MindMapConnectorPainter(
      {required this.branchCount, required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;

    final startX = size.width / 2;
    final path = Path()
      ..moveTo(startX, 0)
      ..lineTo(startX, size.height * 0.5)
      ..moveTo(size.width * 0.15, size.height * 0.5)
      ..lineTo(size.width * 0.85, size.height * 0.5)
      ..moveTo(size.width * 0.15, size.height * 0.5)
      ..lineTo(size.width * 0.15, size.height)
      ..moveTo(startX, size.height * 0.5)
      ..lineTo(startX, size.height)
      ..moveTo(size.width * 0.85, size.height * 0.5)
      ..lineTo(size.width * 0.85, size.height);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MindMapConnectorPainter oldDelegate) => false;
}
