import 'package:flutter/material.dart';

import '../../core/app_core.dart';

/// Luxury Clinical Pharmacy Suite:
/// 1) Multi-Drug Interaction Checker (2–5 drugs)
/// 2) IV Reconstitution, ER Antidotes & High-Alert Medications
/// 3) Side-by-Side Drug-to-Drug Comparison
class PharmacyClinicalToolsPage extends StatefulWidget {
  final List<Map<String, dynamic>> drugs;
  final int initialTab;
  const PharmacyClinicalToolsPage({
    super.key,
    required this.drugs,
    this.initialTab = 0,
  });

  @override
  State<PharmacyClinicalToolsPage> createState() => _PharmacyClinicalToolsPageState();
}

class _PharmacyClinicalToolsPageState extends State<PharmacyClinicalToolsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  // Interaction checker state
  final List<Map<String, dynamic>> _selectedForCheck = [];
  String _pickerQuery = '';

  // Comparison state
  Map<String, dynamic>? _drugA;
  Map<String, dynamic>? _drugB;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this, initialIndex: widget.initialTab.clamp(0, 3));
    if (widget.drugs.length >= 2) {
      _drugA = widget.drugs[0];
      _drugB = widget.drugs[1];
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  static const List<Map<String, String>> _knownSeverePairs = [
    {
      'a': 'sildenafil',
      'b': 'nitroglycerin',
      'level': 'خطير 🚨',
      'desc': 'هبوط ضغط دم حاد ومهدد للحياة! يُمنع الجمع بين مثبطات PDE-5 والنترات مطلقاً.',
    },
    {
      'a': 'sildenafil',
      'b': 'isosorbide',
      'level': 'خطير 🚨',
      'desc': 'هبوط ضغط دم قاتل — يجب فصل 24–48 ساعة على الأقل.',
    },
    {
      'a': 'warfarin',
      'b': 'aspirin',
      'level': 'خطير 🚨',
      'desc': 'ارتفاع شديد في خطر النزف الهضمي والدماغي — يتطلب مراقبة INR لصيقة.',
    },
    {
      'a': 'warfarin',
      'b': 'amiodarone',
      'level': 'خطير 🚨',
      'desc': 'أميودارون يضاعف تأثير الوارفارين ويرفع INR بشكل خطير — خفّض جرعة الوارفارين 30–50%.',
    },
    {
      'a': 'clopidogrel',
      'b': 'omeprazole',
      'level': 'متوسط ⚠️',
      'desc': 'أوميبرازول يقلل تنشيط كلوبيدوغريل — البديل الآمن: بانتوبرازول (Pantoprazole).',
    },
    {
      'a': 'vancomycin',
      'b': 'piperacillin',
      'level': 'خطير 🚨',
      'desc': 'ارتفاع ملحوظ في خطر القصور الكلوي الحاد (AKI) — راقب الكرياتينين يومياً أو بدّل إلى Cefepime/Meropenem.',
    },
    {
      'a': 'meropenem',
      'b': 'valpro',
      'level': 'خطير 🚨',
      'desc': 'ميروبينيم يخفض مستوى حمض الفالبرويك بأكثر من 70% مما يسبب نوبات صرعية متكررة!',
    },
    {
      'a': 'methotrexate',
      'b': 'nsaid',
      'level': 'خطير 🚨',
      'desc': 'مضادات الالتهاب تقلل طرح الميثوتريكسات وتسبب تسمماً قاتلاً في نخاع العظم.',
    },
    {
      'a': 'allopurinol',
      'b': 'azathioprine',
      'level': 'خطير 🚨',
      'desc': 'ألوبيورينول يضاعف سمية أزاثيوبرين 4 مرات ويسبب تثبيطاً حاداً لنخاع العظم!',
    },
    {
      'a': 'colchicine',
      'b': 'clarithromycin',
      'level': 'خطير 🚨',
      'desc': 'تداخل قاتل يرفع سمية الكولشيسين بشكل حاد — يُمنع الجمع بينهما.',
    },
    {
      'a': 'linezolid',
      'b': 'sertraline',
      'level': 'خطير 🚨',
      'desc': 'خطر مرتفع لمتلازمة السيروتونين (Serotonin Syndrome) — تجنب الجمع بينهما.',
    },
    {
      'a': 'lithium',
      'b': 'ibuprofen',
      'level': 'خطير 🚨',
      'desc': 'مضادات الالتهاب NSAIDs ترفع مستوى الليثيوم في الدم إلى حد السمية العصبية والكلوية.',
    },
  ];

  List<Map<String, String>> _analyzeInteractions() {
    final findings = <Map<String, String>>[];
    for (int i = 0; i < _selectedForCheck.length; i++) {
      for (int j = i + 1; j < _selectedForCheck.length; j++) {
        final d1 = _selectedForCheck[i];
        final d2 = _selectedForCheck[j];
        final g1 = (d1['generic_name'] ?? '').toString().toLowerCase();
        final g2 = (d2['generic_name'] ?? '').toString().toLowerCase();
        final a1 = (d1['arabic_name'] ?? g1).toString();
        final a2 = (d2['arabic_name'] ?? g2).toString();
        final int1 = (d1['interactions'] ?? '').toString().toLowerCase();
        final int2 = (d2['interactions'] ?? '').toString().toLowerCase();

        bool matched = false;
        for (final rule in _knownSeverePairs) {
          final ra = rule['a']!;
          final rb = rule['b']!;
          if ((g1.contains(ra) && g2.contains(rb)) || (g1.contains(rb) && g2.contains(ra))) {
            findings.add({
              'pair': '$a1  +  $a2',
              'level': rule['level']!,
              'desc': rule['desc']!,
            });
            matched = true;
            break;
          }
        }
        if (!matched) {
          final firstWord1 = g1.split(RegExp(r'[\s/\(]')).first;
          final firstWord2 = g2.split(RegExp(r'[\s/\(]')).first;
          if ((firstWord2.length >= 4 && int1.contains(firstWord2)) ||
              (firstWord1.length >= 4 && int2.contains(firstWord1))) {
            findings.add({
              'pair': '$a1  +  $a2',
              'level': 'متوسط ⚠️',
              'desc': 'تداخل دوائي مسجّل في البطاقة السريرية — راجع قسم التداخلات في بطاقة الدواء وعدّل الجرعة أو راقب المريض.',
            });
          }
        }
      }
    }
    return findings;
  }

  static const List<Map<String, String>> _ivGuide = [
    {'drug': 'Ceftriaxone (سيفترياكسون)', 'diluent': 'NS أو D5W (يُمنع مع الكالسيوم!)', 'vol': '50 – 100 mL', 'time': '30 دقيقة', 'alert': 'لا يُخلط أبداً مع محلول رينجر لاكتيت أو أي محلول يحتوي كالسيوم في حديثي الولادة!'},
    {'drug': 'Vancomycin (فانكومايسين)', 'diluent': 'NS أو D5W', 'vol': '200 – 250 mL', 'time': '60 – 120 دقيقة', 'alert': 'التسريب السريع يسبب متلازمة الرجل الأحمر (Red Man Syndrome) وهبوط الضغط.'},
    {'drug': 'Meropenem (ميروبينيم)', 'diluent': 'NS أو D5W', 'vol': '50 – 100 mL', 'time': '15 – 30 دقيقة', 'alert': 'يُستخدم خلال ساعات قليلة من الحل؛ عدّل الجرعة في القصور الكلوي.'},
    {'drug': 'Piperacillin/Tazobactam (تازوسين)', 'diluent': 'NS أو D5W', 'vol': '50 – 100 mL', 'time': '30 دقيقة', 'alert': 'لا يُخلط في نفس الخط مع الأمينوغليكوزيدات.'},
    {'drug': 'Amikacin (أميكاسين)', 'diluent': 'NS أو D5W', 'vol': '100 – 200 mL', 'time': '30 – 60 دقيقة', 'alert': 'راقب الكرياتينين ومستوى الدواء ووظيفة السمع.'},
    {'drug': 'Potassium Chloride (KCl)', 'diluent': 'NS (يفضل عن D5W)', 'vol': '500 – 1000 mL', 'time': '≤ 10 mEq/ساعة محيطياً', 'alert': '⚠️ دواء عالي الخطورة: يُمنع الحقن الوريدي المباشر (NEVER IV PUSH)!'},
    {'drug': 'Amiodarone (أميودارون)', 'diluent': 'D5W فقط!', 'vol': '100 mL للتحميل', 'time': '10 – 20 دقيقة للتحميل', 'alert': 'يُفضل خط وريدي مركزي للتركيزات العالية مع مراقبة ECG.'},
    {'drug': 'Phenytoin (فينيتوين)', 'diluent': 'NS فقط! (يترسب في D5W)', 'vol': '50 – 100 mL', 'time': '≤ 50 mg/دقيقة', 'alert': 'اغسل الخط بـ NS قبل وبعد الإعطاء وراقب ECG والضغط.'},
    {'drug': 'Magnesium Sulfate (كبريتات المغنيسيوم)', 'diluent': 'NS أو D5W', 'vol': '50 – 100 mL', 'time': '15 – 30 دقيقة', 'alert': 'جهّز الترياق Calcium Gluconate 10% وراقب المنعكسات والتنفس.'},
    {'drug': 'Acyclovir IV (أسيكلوفير)', 'diluent': 'NS أو D5W', 'vol': '100 mL', 'time': '≥ 60 دقيقة', 'alert': 'أعطِ سوائل وريدية كافية لمنع ترسب البلورات في الكلى.'},
    {'drug': 'Omeprazole IV (أوميبرازول)', 'diluent': 'NS أو D5W', 'vol': '100 mL', 'time': '20 – 30 دقيقة', 'alert': 'استخدم المذيب المرفق أولاً ثم خفّف في 100 mL.'},
    {'drug': 'Tranexamic Acid (ترانيكساميك)', 'diluent': 'NS أو D5W', 'vol': '100 mL', 'time': '10 دقائق', 'alert': 'التسريب السريع يسبب هبوط ضغط ودوار.'},
  ];

  static const List<Map<String, String>> _antidotes = [
    {'toxin': 'الباراسيتامول (Paracetamol)', 'antidote': 'N-Acetylcysteine (NAC)', 'note': 'الأكثر فعالية خلال أول 8 ساعات'},
    {'toxin': 'الأفيونات (Opioids / Morphine / Tramadol)', 'antidote': 'Naloxone (نالوكسون)', 'note': '0.4–2 mg IV/IM وتُكرر عند عودة تثبيط التنفس'},
    {'toxin': 'البنزوديازيبينات (Diazepam / Midazolam)', 'antidote': 'Flumazenil (فلومازينيل)', 'note': 'احذر التشنجات في التسمم المختلط'},
    {'toxin': 'الهيبارين (Heparin UFH)', 'antidote': 'Protamine Sulfate (بروتامين)', 'note': '1 mg لكل 100 وحدة هيبارين ببطء'},
    {'toxin': 'الوارفارين (Warfarin)', 'antidote': 'Vitamin K1 + PCC/FFP', 'note': 'حسب قيمة INR ووجود نزيف نشط'},
    {'toxin': 'المبيدات الفسفورية العضوية', 'antidote': 'Atropine + Pralidoxime (2-PAM)', 'note': 'الأتروبين حتى جفاف إفرازات الرئة'},
    {'toxin': 'حاصرات بيتا (Beta-Blockers)', 'antidote': 'Glucagon (غلوكاغون) IV', 'note': '3–10 mg IV مع مراقبة السكر والقلب'},
    {'toxin': 'حاصرات قنوات الكالسيوم (CCB)', 'antidote': 'Calcium Gluconate + High-Dose Insulin', 'note': 'مع دكستروز ومراقبة البوتاسيوم'},
    {'toxin': 'الحديد (Iron Overdose)', 'antidote': 'Deferoxamine (ديفيروكسامين)', 'note': 'تسريب وريدي 15 mg/kg/hr'},
    {'toxin': 'الميثانول وإيثيلين جلايكول', 'antidote': 'Fomepizole (أو الإيثانول الطبي)', 'note': 'مع حمض الفوليك أو الثيامين'},
    {'toxin': 'السيانيد (Cyanide / دخان الحرائق)', 'antidote': 'Hydroxocobalamin (Cyanokit)', 'note': '5 g IV خلال 15 دقيقة'},
    {'toxin': 'ميتهيموغلوبين الدم (Methemoglobinemia)', 'antidote': 'Methylene Blue (الميثيلين الأزرق)', 'note': '1–2 mg/kg IV (يُمنع في G6PD!)'},
    {'toxin': 'كبريتات المغنيسيوم (Mg Toxicity)', 'antidote': 'Calcium Gluconate 10%', 'note': '10 mL IV ببطء خلال 3-5 دقائق'},
    {'toxin': 'ارتفاع الحرارة الخبيث (Malignant Hyperthermia)', 'antidote': 'Dantrolene (دانترولين)', 'note': '2.5 mg/kg IV دفع سريع'},
  ];

  @override
  Widget build(BuildContext context) {
    final highAlertDrugs = widget.drugs.where((d) => d['is_high_alert'] == true).toList();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
          title: const Text('أدوات الصيدلة السريرية الفائقة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            indicatorColor: LamhahColors.gold,
            labelColor: LamhahColors.gold,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(text: 'فاحص التداخلات 🚨'),
              Tab(text: 'حلّ الوريدي 💉'),
              Tab(text: 'الترياقات وعالية الخطورة 🛡️'),
              Tab(text: 'مقارنة دواءين ⚖️'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            _buildInteractionTab(),
            _buildIvGuideTab(),
            _buildAntidotesAndHighAlertTab(highAlertDrugs),
            _buildComparisonTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractionTab() {
    final filtered = widget.drugs.where((d) {
      if (_pickerQuery.trim().isEmpty) return true;
      final q = _pickerQuery.trim().toLowerCase();
      return (d['generic_name'] ?? '').toString().toLowerCase().contains(q) ||
          (d['arabic_name'] ?? '').toString().toLowerCase().contains(q);
    }).take(25).toList();

    final findings = _analyzeInteractions();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [LamhahColors.navy, Color(0xFF17365E)]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('فاحص التداخلات الدوائية المتعدد (2 – 5 أدوية)',
                  style: TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 14.5)),
              SizedBox(height: 4),
              Text('اختر من قاعدة الـ 500 دواء لفحص التداخلات الخطيرة والمتوسطة فوراً مع البديل الآمن.',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_selectedForCheck.isNotEmpty) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _selectedForCheck
                .map((d) => Chip(
                      backgroundColor: LamhahColors.navy,
                      label: Text((d['arabic_name'] ?? d['generic_name'] ?? '').toString(),
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                      deleteIconColor: LamhahColors.gold,
                      onDeleted: () => setState(() => _selectedForCheck.remove(d)),
                    ))
                .toList(),
          ),
          const SizedBox(height: 10),
        ],
        if (_selectedForCheck.length >= 2) ...[
          if (findings.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFD1FAE5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF059669)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: Color(0xFF065F46)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('لا يوجد تداخل دوائي خطير مسجّل بين الأدوية المختارة ✓ (راجع دائماً الحالة الكلوية والجرعات).',
                        style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF065F46), fontSize: 12.5)),
                  ),
                ],
              ),
            )
          else
            ...findings.map((f) {
              final isSevere = f['level']!.contains('خطير');
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSevere ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isSevere ? const Color(0xFFDC2626) : const Color(0xFFD97706), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(f['pair']!, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: LamhahColors.navy)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isSevere ? const Color(0xFFDC2626) : const Color(0xFFD97706),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(f['level']!, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(f['desc']!, style: const TextStyle(fontSize: 12.5, height: 1.5, fontWeight: FontWeight.w700)),
                  ],
                ),
              );
            }),
          const SizedBox(height: 12),
        ],
        TextField(
          decoration: InputDecoration(
            hintText: 'ابحث لإضافة دواء للفحص (مثلاً: Warfarin, Sildenafil, Clopidogrel)...',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onChanged: (v) => setState(() => _pickerQuery = v),
        ),
        const SizedBox(height: 10),
        ...filtered.map((d) {
          final already = _selectedForCheck.any((x) => x['id'] == d['id']);
          return Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              dense: true,
              title: Text((d['arabic_name'] ?? d['generic_name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text((d['generic_name'] ?? '').toString(), style: const TextStyle(fontSize: 11.5)),
              trailing: Icon(already ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                  color: already ? const Color(0xFF059669) : LamhahColors.navy),
              onTap: () {
                setState(() {
                  if (already) {
                    _selectedForCheck.removeWhere((x) => x['id'] == d['id']);
                  } else if (_selectedForCheck.length < 5) {
                    _selectedForCheck.add(d);
                  } else {
                    showMessage(context, 'يمكن فحص حتى 5 أدوية في المرة الواحدة.');
                  }
                });
              },
            ),
          );
        }),
      ],
    );
  }

  Widget _buildIvGuideTab() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ..._ivGuide.map((item) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: LamhahColors.navy.withOpacity(0.15)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item['drug']!, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: LamhahColors.navy)),
                    const SizedBox(height: 6),
                    Text('• المحلول المذيب: ${item['diluent']}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    Text('• حجم التخفيف: ${item['vol']}  |  مدة التسريب: ${item['time']}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF0F766E))),
                    const SizedBox(height: 4),
                    Text('⚠️ ${item['alert']}', style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B), fontWeight: FontWeight.w700)),
                  ],
                ),
              )),
        ],
      );

  Widget _buildAntidotesAndHighAlertTab(List<Map<String, dynamic>> highAlert) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('🛡️ دليل الترياقات السريع في الطوارئ (Antidotes)',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: LamhahColors.navy)),
          const SizedBox(height: 8),
          ..._antidotes.map((a) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: LamhahColors.gold.withOpacity(0.6)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('التسمم بـ: ${a['toxin']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF991B1B))),
                    Text('الترياق: ${a['antidote']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF065F46))),
                    Text('ملاحظة: ${a['note']}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  ],
                ),
              )),
          const SizedBox(height: 16),
          Text('🚨 الأدوية عالية الخطورة في قاعدة البيانات (${highAlert.length} دواء)',
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: Color(0xFF991B1B))),
          const SizedBox(height: 8),
          ...highAlert.map((d) => Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  leading: const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626)),
                  title: Text((d['arabic_name'] ?? d['generic_name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
                  subtitle: Text((d['nursing_considerations'] ?? d['dosage'] ?? '').toString(),
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5)),
                ),
              )),
        ],
      );

  Widget _buildComparisonTab() {
    if (widget.drugs.length < 2) {
      return const Center(child: Text('لا توجد أدوية كافية للمقارنة.'));
    }
    Widget row(String title, String key) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: LamhahColors.navy)),
              const Divider(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text((_drugA?[key] ?? '—').toString(), style: const TextStyle(fontSize: 12, height: 1.45))),
                  const SizedBox(width: 12),
                  Expanded(child: Text((_drugB?[key] ?? '—').toString(), style: const TextStyle(fontSize: 12, height: 1.45))),
                ],
              ),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<Map<String, dynamic>>(
                value: _drugA,
                isExpanded: true,
                decoration: InputDecoration(labelText: 'الدواء الأول', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                items: widget.drugs
                    .take(100)
                    .map((d) => DropdownMenuItem(
                          value: d,
                          child: Text((d['arabic_name'] ?? d['generic_name'] ?? '').toString(), overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _drugA = v),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<Map<String, dynamic>>(
                value: _drugB,
                isExpanded: true,
                decoration: InputDecoration(labelText: 'الدواء الثاني', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                items: widget.drugs
                    .take(100)
                    .map((d) => DropdownMenuItem(
                          value: d,
                          child: Text((d['arabic_name'] ?? d['generic_name'] ?? '').toString(), overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _drugB = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        row('التصنيف العلاجي', 'category'),
        row('دواعي الاستعمال', 'indications'),
        row('الجرعة المعتمدة', 'dosage'),
        row('موانع الاستعمال', 'contraindications'),
        row('الحمل والرضاعة', 'pregnancy_lactation'),
        row('التداخلات الدوائية', 'interactions'),
        row('ملاحظات التمريض', 'nursing_considerations'),
      ],
    );
  }
}
