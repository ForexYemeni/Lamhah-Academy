import 'package:flutter/material.dart';
import 'interactive_exam_widget.dart';
import 'nursing_courses_data.dart';

/// Royal Luxury Interactive Nursing Courses Engine (10 Specialized Courses + 10 Dedicated Simulators)
class NursingMasteryInteractivePage extends StatefulWidget {
  final Map<String, dynamic> course;

  const NursingMasteryInteractivePage({super.key, required this.course});

  @override
  State<NursingMasteryInteractivePage> createState() =>
      _NursingMasteryInteractivePageState();
}

class _NursingMasteryInteractivePageState
    extends State<NursingMasteryInteractivePage>
    with TickerProviderStateMixin {
  static const _navyDark = Color(0xFF07162B);
  static const _navy = Color(0xFF0F2A43);
  static const _blue = Color(0xFF173B5E);
  static const _gold = Color(0xFF06B6D4);
  static const _goldLight = Color(0xFF22D3EE);

  late final TabController _tabs;
  final Set<int> _completedModules = {};
  final Map<int, int> _quickChecks = {};
  final Map<int, int> _caseAnswers = {};

  // Dedicated Simulator state
  int _simStep = 0;
  int _simScore = 0;
  int? _simPicked;
  final Set<int> _simScoredSteps = {};

  // Flashcards state
  int _fcIndex = 0;
  bool _fcFlipped = false;
  final Set<int> _knownCards = {};

  String get _key => (widget.course['built_in_key'] ?? 'nursing_daily_practice').toString();

  late final Map<String, dynamic> _bundle;

  Map<String, dynamic> get _spec =>
      Map<String, dynamic>.from(_bundle['spec'] as Map);

  List<Map<String, dynamic>> get _modules =>
      (_bundle['modules'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  List<Map<String, dynamic>> get _cases =>
      (_bundle['cases'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  List<Map<String, dynamic>> get _flashcards =>
      (_bundle['flashcards'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  List<Map<String, dynamic>> get _exam =>
      (_bundle['exam'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  @override
  void initState() {
    super.initState();
    _bundle = buildNursingCourseBundle(_key);
    _tabs = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _dedicatedSimScenarios() {
    switch (_spec['sim_key']) {
      case 'shift_simulator':
        return [
          {
            'header': '👩‍⚕️ وردية الصباح — 4 مرضى في الجناح الباطني',
            'data': 'المريض A: SpO2 هبط إلى 87% مع ضيق نفس • المريض B: موعد قياس حرارة روتيني • المريض C: يطلب ماء • المريض D: خروج اليوم.',
            'prompt': 'من المريض الذي تبدأ بتقييمه فوراً وفق أولويات ABC؟',
            'options': [
              {'label': 'المريض A (SpO2 87% وضيق نفس) فوراً وتقييم مجرى الهواء والأكسجين', 'ok': true, 'fb': 'صحيح! أولوية ABC تضع تهديد التنفس والأكسجة في المرتبة الأولى دائماً.'},
              {'label': 'المريض D لتسريع أوراق الخروج', 'ok': false, 'fb': 'خطأ: تأخير تقييم نقص الأكسجة قد يؤدي لتوقف تنفسي.'},
              {'label': 'المريض B لقياس الحرارة الروتيني', 'ok': false, 'fb': 'خطأ: المهام الروتينية لا تسبق الحالة الحرجة.'},
            ],
          },
          {
            'header': '👩‍⚕️ الوقاية من السقوط وتوازن السوائل',
            'data': 'مريض 78 سنة يتناول مدرات بول ويحاول النهوض للحمام بمفرده مع دوخة خفيفة.',
            'prompt': 'ما الإجراء التمريضي الآمن فوراً؟',
            'options': [
              {'label': 'مساعدته على الجلوس ببطء، تقييم ضغط الدم الانتصابي، رفع حواجز السرير وتفعيل جرس النداء', 'ok': true, 'fb': 'قرار تمريضي ممتاز يمنع السقوط وكسور الورك.'},
              {'label': 'تركه يمشي وحده لتشجيع الاستقلالية', 'ok': false, 'fb': 'خطير: الدوخة ومدرات البول ترفع خطر السقوط الحاد.'},
            ],
          },
        ];
      case 'med_admin_simulator':
        return [
          {
            'header': '💉 التحقق من الأمر الدوائي (Rights of Medication)',
            'data': 'أمر دوائي: Amoxicillin 500mg PO • ملف المريض: حساسية تأقية شديدة موثّقة للبنسلين (Anaphylaxis) • الوزن 70 كغم.',
            'prompt': 'ما القرار التمريضي الصحيح قبل الإعطاء؟',
            'options': [
              {'label': 'إيقاف الإعطاء فوراً، إبلاغ الطبيب والصيدلي لتغيير الدواء، وتوثيق الإجراء', 'ok': true, 'fb': 'صحيح 100%! التحقق من الحساسية يحمي المريض من صدمة تأقية قاتلة (ISMP 2024).'},
              {'label': 'إعطاء نصف الجرعة للتجربة', 'ok': false, 'fb': 'خطأ قاتل: الحساسية التأقية لا تعتمد على حجم الجرعة.'},
            ],
          },
          {
            'header': '💉 حساب جرعة الحقن الآمن',
            'data': 'الأمر الدوائي: 250 mg من دواء متوفر بتركيز 500 mg في كل 2 mL.',
            'prompt': 'كم الحجم الصحيح للسحب بالمحقنة؟',
            'options': [
              {'label': '1.0 mL بالضبط (250 ÷ 500 × 2 = 1 mL)', 'ok': true, 'fb': 'حساب دقيق 100%! تحقق دائماً من المعادلة (المطلوب ÷ المتوفر × الحجم).'},
              {'label': '2.0 mL', 'ok': false, 'fb': 'خطأ: 2 mL تعطي 500 mg أي ضعف الجرعة!'},
            ],
          },
        ];
      case 'procedures_simulator':
        return [
          {
            'header': '🩺 تركيب القسطرة البولية المعقمة (Foley Catheter)',
            'data': 'أثناء إدخال القسطرة البولية، لمست اليد المعقمة حافة السرير غير المعقمة.',
            'prompt': 'ما الإجراء الصحيح للحفاظ على التعقيم ومنع CAUTI؟',
            'options': [
              {'label': 'إيقاف الإجراء، استبدال القفاز/القسطرة بأدوات معقمة جديدة قبل الإدخال', 'ok': true, 'fb': 'صحيح 100%! كسر الحقل المعقم يستوجب استبدال الأدوات فوراً لمنع عدوى المسالك.'},
              {'label': 'الاستمرار سريعاً لتوفير الأدوات', 'ok': false, 'fb': 'خطأ: يؤدي مباشرةً لعدوى المسالك البولية المرتبطة بالقسطرة (CAUTI).'},
            ],
          },
        ];
      case 'assessment_simulator':
        return [
          {
            'header': '🔍 تقييم NEWS2 واكتشاف التدهور المبكر',
            'data': 'RR 26 • SpO2 90% • BP 92/58 • HR 118 • Temp 38.9°C • ارتباك حديث (New Confusion).',
            'prompt': 'ما التصرف السريري الصحيح وفق نظام NEWS2؟',
            'options': [
              {'label': 'تصعيد عاجل فوري للطبيب وفريق الاستجابة السريعة مع مراقبة مستمرة', 'ok': true, 'fb': 'ممتاز! مجموع NEWS2 مرتفع جداً ويشير لتدهور حرج/إنتان يستدعي تدخلاً فورياً.'},
              {'label': 'إعادة القياس بعد 4 ساعات فقط', 'ok': false, 'fb': 'خطير جداً: التأخير في NEWS2 المرتفع يرفع الوفيات.'},
            ],
          },
        ];
      case 'wound_simulator':
        return [
          {
            'header': '🩹 تقييم قرحة ضغط وإطار TIME',
            'data': 'قرحة في المنطقة العجزية بعمق يصل للطبقة تحت الجلد مع إفرازات متوسطة وأنسجة صفراء (Slough).',
            'prompt': 'ما التصنيف والخطة التمريضية المناسبة وفق NPIAP؟',
            'options': [
              {'label': 'المرحلة 3 (Stage 3) — تنظيف بمحلول ملحي معقم، ضمادة ماصة للرطوبة (Foam/Alginate)، وتقليب المريض كل ساعتين', 'ok': true, 'fb': 'تقييم وخطة مثالية وفق إرشادات NPIAP!'},
              {'label': 'ترك الجرح مكشوفاً للهواء بدون تقليب المريض', 'ok': false, 'fb': 'خطأ: الجفاف والضغط المستمر يمنعان التئام الجرح.'},
            ],
          },
        ];
      case 'iv_simulator':
        return [
          {
            'header': '💧 حساب معدل التسريب الوريدي ومضاعفات القسطرة',
            'data': 'أمر طبي: 1000 mL Normal Saline خلال 8 ساعات عبر مضخة تسريب • وملاحظة احمرار وألم وتورم عند موقع القسطرة.',
            'prompt': 'ما معدل التسريب الصحيح والتصرف مع موقع القسطرة؟',
            'options': [
              {'label': 'المعدل 125 mL/hr + إيقاف التسريب وإزالة القسطرة فوراً بسبب علامات Phlebitis/Infiltration وتركيب قسطرة بموقع جديد', 'ok': true, 'fb': 'صحيح 100% وفق معايير INS (2024)!'},
              {'label': 'ضبط المضخة على 250 mL/hr والاستمرار بنفس القسطرة', 'ok': false, 'fb': 'خطأ مضاعف في الحساب والسلامة!'},
            ],
          },
        ];
      case 'doc_simulator':
        return [
          {
            'header': '📋 تسليم الوردية بنظام SBAR وتصحيح أخطاء التوثيق',
            'data': 'مريض يعاني من ألم صدري مفاجئ وهبوط ضغط. تريد إبلاغ الطبيب المناوب هاتفياً.',
            'prompt': 'ما الصيغة الاحترافية لتقرير SBAR؟',
            'options': [
              {'label': 'Situation (ألم صدري الآن) -> Background (تاريخ قلبي) -> Assessment (BP 88/54, HR 116) -> Recommendation (حضور عاجل وECG)', 'ok': true, 'fb': 'تواصل سريري احترافي 100% وفق معايير Joint Commission!'},
              {'label': 'إرسال رسالة عامة: المريض ليس بخير تعال لاحقاً', 'ok': false, 'fb': 'غير احترافي ويؤخر إنقاذ المريض.'},
            ],
          },
        ];
      case 'ic_simulator':
        return [
          {
            'header': '🛡️ اختيار نوع العزل ومعدات الوقاية (PPE)',
            'data': 'مريض مُشتبه بإصابته بالسل الرئوي النشط (Active Pulmonary TB) في قسم الطوارئ.',
            'prompt': 'ما احتياطات العزل الصحيحة وفق CDC/WHO؟',
            'options': [
              {'label': 'عزل هوائي (Airborne Precautions): غرفة ضغط سالب + كمامة N95 مختبرة الإحكام', 'ok': true, 'fb': 'صحيح 100%! السل الرئوي ينتقل عبر الهباء الجوي (Airborne).'},
              {'label': 'عزل تلامسي فقط بدون كمامة N95', 'ok': false, 'fb': 'خطر عدوى مرتفع للطواقم والمرضى.'},
            ],
          },
        ];
      case 'er_nursing_simulator':
        return [
          {
            'header': '🚑 استجابة طارئة وفق ABCDE وإرشادات AHA',
            'data': 'مريض بالغ انهار فجأة في الممر: لا يستجيب، لا يتنفس طبيعياً، ولا يوجد نبض سباتي خلال 10 ثوانٍ.',
            'prompt': 'ما الخطوة الأولى الفورية وفق إرشادات AHA (2020-2024)؟',
            'options': [
              {'label': 'تفعيل نظام الطوارئ وطلب AED والبدء فوراً بضغطات صدرية عالية الجودة (100–120/دقيقة بعمق 5–6 سم)', 'ok': true, 'fb': 'استجابة إنقاذ مثالية! الضغطات المبكرة عالية الجودة أساس النجاة.'},
              {'label': 'الانتظار 5 دقائق حتى يصل الطبيب', 'ok': false, 'fb': 'كل دقيقة تأخير تقلل فرص النجاة بنسبة 7–10%!'},
            ],
          },
        ];
      default:
        return [
          {
            'header': '🧠 محاكي الحكم السريري (NCSBN CJMM)',
            'data': 'مريض بعد عملية جراحية كبرى: هبوط ضغط تدريجي 94/60، تسارع نبض 114، شحوب، وزيادة تصريف الدم في المصرف الجراحي.',
            'prompt': 'ما التحليل السريري والقرار التمريضي الأنسب؟',
            'options': [
              {'label': 'اشتباه نزيف ما بعد الجراحة/صدمة نقص حجم -> تقييم فوري، رفع القدمين إذا سمحت الحالة، إبلاغ الجراح فوراً وتجهيز السوائل/فصيلة الدم', 'ok': true, 'fb': 'حكم سريري متقدم 100% يربط البيانات (Cues) بالقرار المنقذ للحياة!'},
              {'label': 'إعطاء مسكن ألم والانتظار حتى الصباح', 'ok': false, 'fb': 'خطير: إخفاء الأعراض دون معالجة النزيف يهدد الحياة.'},
            ],
          },
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.course['title'] ?? _spec['title'] ?? '').toString();
    final emoji = (_spec['emoji'] ?? '🩺').toString();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$emoji $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14.5),
              ),
              const Text(
                'أكاديمية لمحة الطبية — تعلّم اليوم… واصنع مستقبلك',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white70, fontSize: 10.5),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            indicatorColor: _gold,
            indicatorWeight: 3,
            labelColor: _goldLight,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.2),
            tabs: [
              Tab(text: '📚 الوحدات (${_modules.length})'),
              const Tab(text: '🧪 المحاكي السريري'),
              Tab(text: '🩺 الحالات (${10})'),
              Tab(text: '🃏 البطاقات (${20})'),
              Tab(text: '🏆 الاختبار (${30})'),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              color: const Color(0xFFFFFBEB),
              child: const Text(
                '⚠️ تنبيه تعليمي طبي: هذه الدورة والمحاكي أداة تعليمية تدريبية ولا تُغني عن التدريب العملي المعتمد أو الإشراف السريري أو بروتوكولات المنشأة الصحية.',
                style: TextStyle(color: Color(0xFF92400E), fontSize: 10.5, fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _buildModulesTab(),
                  _buildSimulatorTab(),
                  _buildCasesTab(),
                  _buildFlashcardsTab(),
                  InteractiveExamWidget(
                    course: widget.course,
                    exam: _exam,
                    certificateNote:
                        'شهادة إتمام تعليمية من أكاديمية لمحة الطبية — ليست اعتماداً وزارياً أو مهنياً رسمياً',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModulesTab() {
    final progress = _modules.isEmpty ? 0.0 : _completedModules.length / _modules.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_navyDark, _navy, _blue]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold.withValues(alpha: 0.75)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('📊 تقدمك (${_modules.length} وحدة • ${_modules.length * 5} درساً)',
                      style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 13.5)),
                  Text('${_completedModules.length}/${_modules.length}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: progress, minHeight: 8, backgroundColor: Colors.white12, color: _gold),
              ),
            ],
          ),
        ),
        ...List.generate(_modules.length, (i) {
          final m = _modules[i];
          final done = _completedModules.contains(i);
          final lessons = (m['lessons'] as List?)?.whereType<Map>().toList() ?? [];
          final qc = m['quick_check'] as Map?;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: done ? Colors.green : _gold.withValues(alpha: 0.35)),
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              leading: CircleAvatar(
                backgroundColor: done ? Colors.green : _navy,
                child: Text('${i + 1}', style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900)),
              ),
              title: Text((m['title'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _navyDark)),
              subtitle: Text('📖 ${lessons.length} دروس متكاملة • ⏱️ ${m['duration'] ?? ''}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
              children: [
                Text((m['summary'] ?? '').toString(), style: const TextStyle(fontSize: 12.5, height: 1.55)),
                const SizedBox(height: 10),
                ...lessons.map((l) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blueGrey.shade100),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((l['title'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.8, color: _blue)),
                          const SizedBox(height: 5),
                          Text((l['body'] ?? '').toString(), style: const TextStyle(fontSize: 12.2, height: 1.5)),
                          const SizedBox(height: 5),
                          Text('💎 ${l['pearl'] ?? ''}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFB45309))),
                          Text('🚨 ${l['red_flag'] ?? ''}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFB91C1C))),
                        ],
                      ),
                    )),
                if (qc != null) _buildQuickCheck(i, qc),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() => done ? _completedModules.remove(i) : _completedModules.add(i)),
                    style: ElevatedButton.styleFrom(backgroundColor: done ? Colors.green : _navy, foregroundColor: Colors.white),
                    icon: Icon(done ? Icons.check_circle : Icons.task_alt),
                    label: Text(done ? 'تم إتمام الوحدة ✓' : 'تحديد الوحدة كمكتملة'),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildQuickCheck(int idx, Map qc) {
    final opts = (qc['options'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final correct = (qc['correct_index'] as num?)?.toInt() ?? 0;
    final picked = _quickChecks[idx];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('⚡ ${qc['question'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
          const SizedBox(height: 6),
          ...List.generate(opts.length, (i) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: InkWell(
                  onTap: () => setState(() => _quickChecks[idx] = i),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: picked == null ? Colors.white : (i == correct ? Colors.green.shade50 : (picked == i ? Colors.red.shade50 : Colors.white)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Text(opts[i], style: const TextStyle(fontSize: 12)),
                  ),
                ),
              )),
          if (picked != null)
            Text('💡 ${qc['explanation'] ?? ''}', style: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700, color: _navy)),
        ],
      ),
    );
  }

  Widget _buildSimulatorTab() {
    final scenarios = _dedicatedSimScenarios();
    final safeStep = _simStep.clamp(0, scenarios.length - 1);
    final sc = scenarios[safeStep];
    final opts = (sc['options'] as List).cast<Map<String, dynamic>>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_navyDark, _navy, _blue]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold, width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text((_spec['sim_title'] ?? 'المحاكي السريري').toString(),
                        style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 14.5)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: _gold.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(99), border: Border.all(color: _gold)),
                    child: Text('🏆 $_simScore نقطة', style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ],
              ),
              if (scenarios.length > 1) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: List.generate(scenarios.length, (i) => InkWell(
                        onTap: () => setState(() { _simStep = i; _simPicked = null; }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: safeStep == i ? _gold : Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _gold.withValues(alpha: 0.6)),
                          ),
                          child: Text('سيناريو ${i + 1}', style: TextStyle(color: safeStep == i ? _navyDark : Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                        ),
                      )),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _gold.withValues(alpha: 0.45))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(sc['header'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: _navyDark)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFF0F4FA), borderRadius: BorderRadius.circular(12)),
                child: Text(sc['data'].toString(), style: const TextStyle(fontSize: 12.6, height: 1.5, fontWeight: FontWeight.w700, color: _navy)),
              ),
              const SizedBox(height: 12),
              Text(sc['prompt'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _blue)),
              const SizedBox(height: 10),
              ...List.generate(opts.length, (i) {
                final o = opts[i];
                final revealed = _simPicked != null;
                final picked = _simPicked == i;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() {
                      _simPicked = i;
                      if ((o['ok'] == true) && !_simScoredSteps.contains(safeStep)) {
                        _simScoredSteps.add(safeStep);
                        _simScore += 20;
                      }
                    }),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: revealed ? ((o['ok'] == true) ? Colors.green.shade50 : (picked ? Colors.red.shade50 : Colors.white)) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: revealed && (o['ok'] == true) ? Colors.green : (picked ? Colors.red : Colors.grey.shade300)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(o['label'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                          if (revealed && (picked || (o['ok'] == true))) ...[
                            const SizedBox(height: 6),
                            Text(o['fb'].toString(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: (o['ok'] == true) ? Colors.green.shade900 : Colors.red.shade900)),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _cases.length,
      itemBuilder: (ctx, i) {
        final c = _cases[i];
        final opts = (c['options'] as List).map((e) => e.toString()).toList();
        final correct = (c['correct_index'] as num).toInt();
        final picked = _caseAnswers[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _gold.withValues(alpha: 0.45))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: _navyDark)),
              const SizedBox(height: 6),
              Text('👤 ${c['patient']}', style: const TextStyle(fontSize: 12.2)),
              Text('💓 ${c['vitals']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _blue)),
              const Divider(height: 16),
              Text(c['question'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
              const SizedBox(height: 8),
              ...List.generate(opts.length, (idx) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      onTap: () => setState(() => _caseAnswers[i] = idx),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: picked == null ? Colors.white : (idx == correct ? Colors.green.shade50 : (picked == idx ? Colors.red.shade50 : Colors.white)),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Text(opts[idx], style: const TextStyle(fontSize: 12.2)),
                      ),
                    ),
                  )),
              if (picked != null)
                Text('💡 ${c['explanation']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _navy)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFlashcardsTab() {
    final safeIdx = _fcIndex.clamp(0, _flashcards.length - 1);
    final card = _flashcards[safeIdx];
    final cardId = (card['id'] as num).toInt();
    final mastered = _knownCards.contains(cardId);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('بطاقة ${safeIdx + 1} من ${_flashcards.length} • المتقنة: ${_knownCards.length}',
            textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, color: _navy)),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setState(() => _fcFlipped = !_fcFlipped),
          child: Container(
            constraints: const BoxConstraints(minHeight: 220),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: _fcFlipped ? [const Color(0xFF064E3B), const Color(0xFF047857)] : [_navyDark, _navy, _blue]),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _gold, width: 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_fcFlipped ? '💡 الإجابة العلمية' : '❓ اضغط لقلب البطاقة', style: const TextStyle(color: _goldLight, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                Text((_fcFlipped ? card['back'] : card['front']).toString(),
                    textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15.5, height: 1.5)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: OutlinedButton(onPressed: safeIdx > 0 ? () => setState(() { _fcIndex--; _fcFlipped = false; }) : null, child: const Text('السابقة'))),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: () => setState(() => mastered ? _knownCards.remove(cardId) : _knownCards.add(cardId)),
                style: ElevatedButton.styleFrom(backgroundColor: mastered ? Colors.green : _gold, foregroundColor: mastered ? Colors.white : _navyDark),
                child: Text(mastered ? 'متقنة ✓' : 'أتقنتها'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(onPressed: safeIdx < _flashcards.length - 1 ? () => setState(() { _fcIndex++; _fcFlipped = false; }) : null, child: const Text('التالية'))),
          ],
        ),
      ],
    );
  }
}
