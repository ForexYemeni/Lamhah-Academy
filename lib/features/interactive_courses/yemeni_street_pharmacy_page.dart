import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_core.dart';
import 'built_in_course_content_registry.dart';
import 'interactive_exam_widget.dart';
import 'rich_medical_lesson_renderer.dart';
import '../lesson_questions/lesson_questions_feature.dart';
import 'yemeni_street_pharmacy_data.dart';

/// Royal Emerald-Navy × 24K Gold Interactive Simulator:
/// «محاكي صيدلية الشارع اليمنية — Yemeni Street Pharmacy Simulator»
class YemeniStreetPharmacyPage extends StatefulWidget {
  final Map<String, dynamic> course;
  const YemeniStreetPharmacyPage({super.key, required this.course});

  @override
  State<YemeniStreetPharmacyPage> createState() =>
      _YemeniStreetPharmacyPageState();
}

class _YemeniStreetPharmacyPageState extends State<YemeniStreetPharmacyPage>
    with SingleTickerProviderStateMixin {
  static const Color _emeraldDark = Color(0xFF06201D);
  static const Color _navyDeep = Color(0xFF0A1D3D);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _goldLight = Color(0xFFF5D76E);
  static const Color _bg = Color(0xFFF4F6FA);

  late final TabController _tabs;
  bool _soundEnabled = true;

  // Live Shift HUD State
  int _caseIdx = 0;
  int _step = 0; // 0 = Triage, 1 = Dispense, 2 = Enter Price, 3 = Debrief
  int? _pickedTriage;
  int? _pickedDispense;
  final TextEditingController _priceCtrl = TextEditingController();
  String _priceFeedback = '';
  double _reputation = 4.6;
  int _safetyScore = 100;
  int _revenueYer = 0;
  int _patientsServed = 0;

  // Drug Shelf (1,032+ Yemeni Market Drugs from Supabase)
  String _drugQuery = '';
  String _selectedCategory = 'الكل';
  List<Map<String, dynamic>> _remoteDrugs = [];
  int _totalDrugsCount = 1032;
  bool _loadingDrugs = false;
  Timer? _drugSearchDebounce;

  static const List<String> _drugCategories = [
    'الكل',
    'مضادات حيوية',
    'مسكنات وخافضات حرارة',
    'قلب وضغط',
    'أدوية السكري',
    'الجهاز الهضمي',
    'الجهاز التنفسي',
    'الحساسية والزكام',
    'الجلدية',
    'فيتامينات ومكملات',
    'سيولة الدم',
    'دهون وكوليسترول',
    'الغدد الصماء',
    'المسالك البولية',
    'العيون والأذن',
    'الأعصاب والدوار',
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _fetchRemoteDrugs();
  }

  @override
  void dispose() {
    _drugSearchDebounce?.cancel();
    _priceCtrl.dispose();
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _fetchRemoteDrugs() async {
    setState(() => _loadingDrugs = true);
    try {
      var q = supabase.from('yemeni_pharmacy_drugs').select();
      if (_selectedCategory != 'الكل') {
        q = q.eq('category', _selectedCategory);
      }
      final term = _drugQuery.trim();
      if (term.isNotEmpty) {
        q = q.or(
          'scientific_name.ilike.%$term%,yemeni_trade_names.ilike.%$term%,category.ilike.%$term%',
        );
      }
      final rows = await q.order('id', ascending: true).limit(80);
      if (!mounted) return;
      setState(() {
        _remoteDrugs = List<Map<String, dynamic>>.from(rows as List);
        _loadingDrugs = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingDrugs = false);
    }
  }

  void _playFeedback({required bool positive}) {
    if (!_soundEnabled) return;
    SystemSound.play(SystemSoundType.click);
    if (positive) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  void _selectTriage(int idx, YemeniPharmacyCase c) {
    if (_step != 0) return;
    final ok = idx == c.correctTriageIdx;
    _playFeedback(positive: ok);
    setState(() {
      _pickedTriage = idx;
      if (ok) {
        _reputation = (_reputation + 0.1).clamp(1.0, 5.0);
      } else {
        _reputation = (_reputation - 0.2).clamp(1.0, 5.0);
        _safetyScore = (_safetyScore - 10).clamp(0, 100);
      }
      _step = 1;
    });
  }

  void _selectDispense(int idx, YemeniPharmacyCase c) {
    if (_step != 1) return;
    final ok = idx == c.correctDispenseIdx;
    _playFeedback(positive: ok);
    setState(() {
      _pickedDispense = idx;
      if (!ok) {
        _reputation = (_reputation - 0.4).clamp(1.0, 5.0);
        _safetyScore = (_safetyScore - 20).clamp(0, 100);
      }
      _priceCtrl.text = '${c.revenueYer}';
      _step = 2; // Proceed to student pricing step
    });
  }

  void _confirmPriceAndCollect(YemeniPharmacyCase c) {
    final entered = int.tryParse(_priceCtrl.text.trim()) ?? 0;
    if (entered <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال سعر صحيح بالريال اليمني')),
      );
      return;
    }
    final fairMax = (c.revenueYer * 1.35).round();
    final isFair = entered <= fairMax;
    _playFeedback(positive: isFair);
    setState(() {
      _patientsServed += 1;
      _revenueYer += entered;
      if (isFair) {
        _reputation = (_reputation + 0.15).clamp(1.0, 5.0);
        _priceFeedback =
            '💬 رد المريض: «الله يبارك في رزقك يا دكتور، سعرك ($entered ر.ي) عادل وطيب!» (+0.15 للسمعة)';
      } else {
        _reputation = (_reputation - 0.25).clamp(1.0, 5.0);
        _priceFeedback =
            '💬 رد المريض: «غالي شوية يا دكتور! متوسط السعر في السوق حول ${c.revenueYer} ر.ي، بس بأخذه المرة هذي.» (-0.25 للسمعة)';
      }
      _step = 3;
    });
  }

  void _nextPatient() {
    _playFeedback(positive: true);
    setState(() {
      _caseIdx = (_caseIdx + 1) % yemeniPharmacyCases.length;
      _step = 0;
      _pickedTriage = null;
      _pickedDispense = null;
      _priceCtrl.clear();
      _priceFeedback = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.course['title'] ?? 'محاكي صيدلية الشارع اليمنية')
        .toString();
    final mergedModules = BuiltInCourseContentRegistry.resolveList(
      widget.course,
      'modules_json',
      yemeniPharmacyModules,
    );
    final mergedExam = BuiltInCourseContentRegistry.resolveList(
      widget.course,
      'exam_json',
      yemeniPharmacyExam,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: _emeraldDark,
          foregroundColor: Colors.white,
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          actions: [
            IconButton(
              tooltip: _soundEnabled ? 'كتم التنبيهات الصوتية' : 'تفعيل الصوت',
              icon: Icon(
                _soundEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                color: _goldLight,
              ),
              onPressed: () => setState(() => _soundEnabled = !_soundEnabled),
            ),
          ],
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            indicatorColor: _goldLight,
            indicatorWeight: 3,
            labelColor: _goldLight,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: const [
              Tab(text: '🏪 الشيفت الحي'),
              Tab(text: '📚 المنهج الموسوعي'),
              Tab(text: '💊 رف الأدوية اليمني'),
              Tab(text: '🎓 الاختبار والشهادة'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            _buildLiveShiftTab(),
            _buildCurriculumTab(mergedModules),
            _buildDrugShelfTab(),
            InteractiveExamWidget(
              course: widget.course,
              exam: mergedExam,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveShiftTab() {
    final c = yemeniPharmacyCases[_caseIdx];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Royal Live Shift HUD
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_emeraldDark, _navyDeep],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.75), width: 1.4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _hudMetric('⭐ السمعة', _reputation.toStringAsFixed(1)),
              _hudMetric('🛡️ السلامة', '$_safetyScore%'),
              _hudMetric('💰 الدخل', '$_revenueYer ر.ي'),
              _hudMetric('👥 المرضى', '$_patientsServed'),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Patient Arrival Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold.withOpacity(0.45)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: _emeraldDark,
                    child: const Icon(Icons.person_rounded, color: _goldLight),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.patientName,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: _navyDeep,
                          ),
                        ),
                        Text(
                          c.patientAgeGender,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _emeraldDark.withOpacity(0.09),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      c.specialty,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: _emeraldDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _gold.withOpacity(0.5)),
                ),
                child: Text(
                  '«${c.dialectQuote}»',
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    fontWeight: FontWeight.w700,
                    color: _navyDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Step 1: Smart Triage Question
        _buildStepHeader('الخطوة 1: الاستجواب الصيدلاني الذكي', _step >= 0),
        const SizedBox(height: 8),
        Text(
          c.triagePrompt,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14.5,
            color: _navyDeep,
          ),
        ),
        const SizedBox(height: 10),
        ...List.generate(c.triageOptions.length, (i) {
          final isPicked = _pickedTriage == i;
          final isCorrect = i == c.correctTriageIdx;
          Color borderColor = Colors.grey.shade300;
          Color bgColor = Colors.white;
          if (_step >= 1) {
            if (isCorrect) {
              borderColor = Colors.green;
              bgColor = Colors.green.withOpacity(0.08);
            } else if (isPicked) {
              borderColor = Colors.red;
              bgColor = Colors.red.withOpacity(0.08);
            }
          }
          return GestureDetector(
            onTap: () => _selectTriage(i, c),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: 1.4),
              ),
              child: Text(
                c.triageOptions[i],
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.5,
                ),
              ),
            ),
          );
        }),

        if (_step >= 1) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Text(
              '🔎 نتيجة الاستجواب: ${c.triageReveal}',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: _navyDeep,
                height: 1.5,
              ),
            ),
          ),

          // Step 2: Dispense from Yemeni Shelf
          _buildStepHeader('الخطوة 2: الصرف الآمن من رف الصيدلية', true),
          const SizedBox(height: 8),
          Text(
            c.dispensePrompt,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: _navyDeep,
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(c.dispenseOptions.length, (i) {
            final isPicked = _pickedDispense == i;
            final isCorrect = i == c.correctDispenseIdx;
            Color borderColor = Colors.grey.shade300;
            Color bgColor = Colors.white;
            if (_step >= 2) {
              if (isCorrect) {
                borderColor = Colors.green;
                bgColor = Colors.green.withOpacity(0.08);
              } else if (isPicked) {
                borderColor = Colors.red;
                bgColor = Colors.red.withOpacity(0.08);
              }
            }
            return GestureDetector(
              onTap: () => _selectDispense(i, c),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor, width: 1.4),
                ),
                child: Text(
                  c.dispenseOptions[i],
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
              ),
            );
          }),
        ],

        if (_step == 2) ...[
          const SizedBox(height: 6),
          _buildStepHeader('الخطوة 3: تسعير الوصفة وتحصيل المبلغ (ر.ي)', true),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withOpacity(0.65), width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'أدخل السعر الذي ستطلبه من المريض بالريال اليمني (متوسط السوق العادل: ~${c.revenueYer} ر.ي):',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: _navyDeep,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: 'مثال: ${c.revenueYer}',
                          suffixText: 'ر.ي',
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _emeraldDark,
                        foregroundColor: _goldLight,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: _gold),
                        ),
                      ),
                      onPressed: () => _confirmPriceAndCollect(c),
                      child: const Text(
                        'تحصيل السعر',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        if (_step >= 3) ...[
          if (_priceFeedback.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBF0),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _gold),
              ),
              child: Text(
                _priceFeedback,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _navyDeep,
                  fontSize: 13.5,
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '💡 الخلاصة الصيدلانية والنصيحة للمريض:',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: _emeraldDark,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  c.counselingPearl,
                  style: const TextStyle(height: 1.6, fontSize: 13.5),
                ),
                const Divider(height: 20),
                Text(
                  '⚠️ ${c.redFlagWarning}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Colors.red.shade800,
                    height: 1.5,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _emeraldDark,
                foregroundColor: _goldLight,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: _gold),
                ),
              ),
              onPressed: _nextPatient,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text(
                'استقبال المريض التالي في الصيدلية',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCurriculumTab(List<Map<String, dynamic>> modules) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: modules.length,
      itemBuilder: (context, i) {
        final m = modules[i];
        final lessons =
            List<Map<String, dynamic>>.from((m['lessons'] as List?) ?? []);
        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: _gold.withOpacity(0.35)),
          ),
          child: ExpansionTile(
            initiallyExpanded: i == 0,
            title: Text(
              (m['title'] ?? '').toString(),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: _navyDeep,
                fontSize: 14.5,
              ),
            ),
            subtitle: Text(
              (m['summary'] ?? '').toString(),
              style: const TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            children: lessons.map((l) {
              return Container(
                width: double.infinity,
                margin:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (l['title'] ?? '').toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _emeraldDark,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    RichMedicalLessonRenderer(
                      rawContent: (l['content'] ?? '').toString(),
                      accentColor: _emeraldDark,
                    ),
                    LessonAskQuestionCard(
                      courseType: 'simulator',
                      courseId: 'yemeni-street-pharmacy-simulator',
                      courseTitle: 'محاكي صيدلية الشارع اليمنية',
                      lessonId: (l['title'] ?? 'lesson').toString(),
                      lessonTitle: (l['title'] ?? 'درس المحاكي').toString(),
                      instructorId: null,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildDrugShelfTab() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_emeraldDark, _navyDeep]),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _gold.withOpacity(0.7)),
          ),
          child: Row(
            children: [
              const Icon(Icons.medication_liquid_rounded, color: _goldLight),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'رف الأدوية اليمني الموسوعي • $_totalDrugsCount دواء متاح بالأسماء التجارية والأسعار',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: TextField(
            onChanged: (v) {
              _drugQuery = v;
              _drugSearchDebounce?.cancel();
              _drugSearchDebounce = Timer(
                const Duration(milliseconds: 280),
                _fetchRemoteDrugs,
              );
            },
            decoration: InputDecoration(
              hintText: 'ابحث في 1,032 دواء بالاسم العلمي أو التجاري في اليمن...',
              prefixIcon: const Icon(Icons.search_rounded, color: _emeraldDark),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: _gold.withOpacity(0.5)),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: _drugCategories.length,
            itemBuilder: (context, i) {
              final cat = _drugCategories[i];
              final selected = cat == _selectedCategory;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  selectedColor: _emeraldDark,
                  labelStyle: TextStyle(
                    color: selected ? _goldLight : _navyDeep,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedCategory = cat);
                    _fetchRemoteDrugs();
                  },
                ),
              );
            },
          ),
        ),
        Expanded(
          child: _loadingDrugs && _remoteDrugs.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: _emeraldDark),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _remoteDrugs.length,
                  itemBuilder: (context, i) {
                    final d = _remoteDrugs[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _gold.withOpacity(0.4)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${d['scientific_name']} (${d['dosage_form']})',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: _navyDeep,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBF0),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _gold),
                                ),
                                child: Text(
                                  '~${d['fair_price_yer']} ر.ي',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: _emeraldDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '🏷️ الأسماء التجارية: ${d['yemeni_trade_names']}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _emeraldDark,
                            ),
                          ),
                          const Divider(height: 14),
                          Text('💊 الجرعة: ${d['dosing']}',
                              style: const TextStyle(height: 1.5, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text('🤰 الحمل: ${d['pregnancy_safety']}',
                              style: const TextStyle(height: 1.5, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(
                            '⚠️ تحذير: ${d['red_flags']}',
                            style: TextStyle(
                              height: 1.5,
                              fontSize: 13,
                              color: Colors.red.shade800,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '💰 البديل الأوفر: ${d['local_alternative']}',
                            style: const TextStyle(
                              height: 1.5,
                              fontSize: 13,
                              color: Colors.teal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _hudMetric(String label, String val) {
    return Column(
      children: [
        Text(
          val,
          style: const TextStyle(
            color: _goldLight,
            fontWeight: FontWeight.w900,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildStepHeader(String text, bool active) {
    return Row(
      children: [
        Icon(
          Icons.verified_rounded,
          color: active ? _emeraldDark : Colors.grey,
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 14,
            color: active ? _emeraldDark : Colors.grey,
          ),
        ),
      ],
    );
  }
}
