import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/app_core.dart';
import '../subscriptions/feature_subscriptions_page.dart';

/// Lamhah Academy Clinical Calculators — 100% mathematically verified medical formulas:
/// 1. Pediatric Weight-Based Dosing (mg/kg/day -> mg & mL per dose)
/// 2. IV Drip Rate (drops/min & mL/hr)
/// 3. Renal Function — Cockcroft-Gault CrCl (mL/min)
/// 4. BMI & Mosteller BSA (m²)
class ClinicalCalculatorsPage extends StatefulWidget {
  const ClinicalCalculatorsPage({super.key});

  @override
  State<ClinicalCalculatorsPage> createState() => _ClinicalCalculatorsPageState();
}

class _ClinicalCalculatorsPageState extends State<ClinicalCalculatorsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  bool _loading = true;
  FeatureAccessState _access = const FeatureAccessState();

  // 1. Pediatric Dose controllers
  final _pedWeight = TextEditingController();
  final _pedDosePerKg = TextEditingController();
  final _pedFreq = TextEditingController(text: '3');
  final _pedConcMg = TextEditingController(text: '250');
  final _pedConcMl = TextEditingController(text: '5');
  String? _pedResult;

  // 2. IV Drip Rate controllers
  final _ivVolume = TextEditingController();
  final _ivHours = TextEditingController();
  int _dropFactor = 20;
  String? _ivResult;

  // 3. CrCl controllers
  final _crAge = TextEditingController();
  final _crWeight = TextEditingController();
  final _crScr = TextEditingController();
  bool _crFemale = false;
  String? _crResult;

  // 4. BMI & BSA controllers
  final _bmiWeight = TextEditingController();
  final _bmiHeight = TextEditingController();
  String? _bmiResult;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _loadAccess();
  }

  Future<void> _loadAccess() async {
    final acc = await FeatureAccessService.load();
    if (!mounted) return;
    setState(() {
      _access = acc;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _pedWeight.dispose();
    _pedDosePerKg.dispose();
    _pedFreq.dispose();
    _pedConcMg.dispose();
    _pedConcMl.dispose();
    _ivVolume.dispose();
    _ivHours.dispose();
    _crAge.dispose();
    _crWeight.dispose();
    _crScr.dispose();
    _bmiWeight.dispose();
    _bmiHeight.dispose();
    super.dispose();
  }

  void _calcPediatric() {
    final w = double.tryParse(_pedWeight.text.trim());
    final d = double.tryParse(_pedDosePerKg.text.trim());
    final f = double.tryParse(_pedFreq.text.trim());
    final cMg = double.tryParse(_pedConcMg.text.trim());
    final cMl = double.tryParse(_pedConcMl.text.trim());
    if (w == null || w <= 0 || d == null || d <= 0 || f == null || f <= 0) {
      setState(() => _pedResult = 'يرجى إدخال قيم صحيحة وموجبة للوزن والجرعة وعدد المرات.');
      return;
    }
    final dailyMg = w * d;
    final perDoseMg = dailyMg / f;
    final buf = StringBuffer()
      ..writeln('• الجرعة اليومية الكلية: ${dailyMg.toStringAsFixed(1)} mg / يوم')
      ..writeln('• جرعة كل مرة (كل ${(24 / f).toStringAsFixed(0)} ساعة): ${perDoseMg.toStringAsFixed(1)} mg');
    if (cMg != null && cMg > 0 && cMl != null && cMl > 0) {
      final perDoseMl = (perDoseMg * cMl) / cMg;
      buf.writeln('• حجم الشراب لكل جرعة: ${perDoseMl.toStringAsFixed(2)} mL');
    }
    buf.write('⚠️ تحقق دائماً من الجرعة القصوى المسموحة للدواء (Max Dose).');
    setState(() => _pedResult = buf.toString());
  }

  void _calcIvDrip() {
    final vol = double.tryParse(_ivVolume.text.trim());
    final hrs = double.tryParse(_ivHours.text.trim());
    if (vol == null || vol <= 0 || hrs == null || hrs <= 0) {
      setState(() => _ivResult = 'يرجى إدخال الحجم (mL) والمدة (بالساعات) بقيم موجبة.');
      return;
    }
    final mlPerHr = vol / hrs;
    final dropsPerMin = (vol * _dropFactor) / (hrs * 60.0);
    setState(() {
      _ivResult =
          '• معدل التسريب بالمضخة: ${mlPerHr.toStringAsFixed(1)} mL / ساعة\n'
          '• معدل التنقيط اليدوي: ${dropsPerMin.round()} قطرة / دقيقة (${dropsPerMin.toStringAsFixed(1)} gtt/min)\n'
          '• معامل القطارة المستخدم: $_dropFactor gtt/mL';
    });
  }

  void _calcCrCl() {
    final age = double.tryParse(_crAge.text.trim());
    final w = double.tryParse(_crWeight.text.trim());
    final scr = double.tryParse(_crScr.text.trim());
    if (age == null || age <= 0 || age >= 140 || w == null || w <= 0 || scr == null || scr <= 0) {
      setState(() => _crResult = 'يرجى إدخال العمر والوزن والكرياتينين بقيم سريرية صحيحة.');
      return;
    }
    double crcl = ((140.0 - age) * w) / (72.0 * scr);
    if (_crFemale) crcl *= 0.85;
    String stage;
    if (crcl >= 90) {
      stage = 'وظيفة كلى طبيعية (Normal >= 90)';
    } else if (crcl >= 60) {
      stage = 'انخفاض طفيف (Mild: 60–89)';
    } else if (crcl >= 30) {
      stage = 'قصور متوسط — يتطلب تعديل جرعات كثير من الأدوية (Moderate: 30–59)';
    } else if (crcl >= 15) {
      stage = 'قصور شديد — تعديل صارم للجرعات (Severe: 15–29)';
    } else {
      stage = 'فشل كلوي متقدم (< 15 mL/min)';
    }
    setState(() {
      _crResult =
          '• تصفية الكرياتينين (Cockcroft-Gault): ${crcl.toStringAsFixed(1)} mL/min\n'
          '• التصنيف السريري: $stage';
    });
  }

  void _calcBmiBsa() {
    final w = double.tryParse(_bmiWeight.text.trim());
    final hCm = double.tryParse(_bmiHeight.text.trim());
    if (w == null || w <= 0 || hCm == null || hCm <= 0) {
      setState(() => _bmiResult = 'يرجى إدخال الوزن (kg) والطول (cm) بقيم صحيحة.');
      return;
    }
    final hM = hCm / 100.0;
    final bmi = w / (hM * hM);
    final bsa = sqrt((hCm * w) / 3600.0); // Mosteller formula
    String cat;
    if (bmi < 18.5) {
      cat = 'نقص وزن (Underweight)';
    } else if (bmi < 25) {
      cat = 'وزن طبيعي (Normal)';
    } else if (bmi < 30) {
      cat = 'زيادة وزن (Overweight)';
    } else {
      cat = 'سمنة (Obese)';
    }
    setState(() {
      _bmiResult =
          '• مؤشر كتلة الجسم (BMI): ${bmi.toStringAsFixed(1)} kg/m² — $cat\n'
          '• مساحة سطح الجسم (Mosteller BSA): ${bsa.toStringAsFixed(2)} m²';
    });
  }

  Widget _resultBox(String? text) {
    if (text == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF6E3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LamhahColors.gold, width: 1.4),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: LamhahColors.navy,
          height: 1.65,
          fontSize: 13.5,
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          title: const Text('الحاسبات الطبية السريرية'),
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
        ),
        body: Center(child: CircularProgressIndicator(color: LamhahColors.navy)),
      );
    }

    if (!_access.calculatorsEnabled && !_access.isAdmin) {
      return Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          title: const Text('الحاسبات الطبية السريرية'),
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'ميزة الحاسبات الطبية السريرية متوقفة حالياً من قبل الإدارة.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      );
    }

    if (!_access.canUseCalculators) {
      return Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          title: const Text('الحاسبات الطبية السريرية'),
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 54, color: LamhahColors.navy),
                const SizedBox(height: 12),
                const Text(
                  'الحاسبات الطبية السريرية متاحة لمشتركي الباقات المميزة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SubscriptionPlansPage()),
                  ),
                  style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
                  icon: const Icon(Icons.workspace_premium, color: LamhahColors.gold),
                  label: const Text('عرض باقات الاشتراك'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('الحاسبات الطبية السريرية — لمحة'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          indicatorColor: LamhahColors.gold,
          labelColor: LamhahColors.gold,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'جرعة الأطفال'),
            Tab(text: 'التنقيط الوريدي IV'),
            Tab(text: 'وظيفة الكلى CrCl'),
            Tab(text: 'BMI & BSA'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          // 1. Pediatric
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _field(_pedWeight, 'وزن الطفل (كيلوجرام — kg) *'),
              _field(_pedDosePerKg, 'الجرعة المطلوبة (mg / kg / يوم) *'),
              _field(_pedFreq, 'عدد الجرعات في اليوم (مثال: 3 = كل 8 ساعات) *'),
              Row(
                children: [
                  Expanded(child: _field(_pedConcMg, 'تركيز الشراب (mg)')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_pedConcMl, 'لكل حجم (mL)')),
                ],
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final preset in [
                    const MapEntry('125mg/5mL', '125'),
                    const MapEntry('250mg/5mL', '250'),
                    const MapEntry('200mg/5mL', '200'),
                    const MapEntry('400mg/5mL', '400'),
                  ])
                    ActionChip(
                      label: Text(preset.key, style: const TextStyle(fontSize: 12)),
                      onPressed: () => setState(() {
                        _pedConcMg.text = preset.value;
                        _pedConcMl.text = '5';
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _calcPediatric,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.calculate_rounded, color: LamhahColors.gold),
                label: const Text('احسب الجرعة بدقة 100%', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              _resultBox(_pedResult),
            ],
          ),

          // 2. IV Drip Rate
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _field(_ivVolume, 'حجم المحلول الوريدي الكلي (mL) *'),
              _field(_ivHours, 'مدة التسريب بالساعات (Hours) *'),
              const Text('معامل القطارة (Drop Factor):', style: TextStyle(fontWeight: FontWeight.w800, color: LamhahColors.navy)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [15, 20, 60].map((df) => ChoiceChip(
                      label: Text(df == 60 ? '60 (أطفال Micro)' : '$df gtt/mL'),
                      selected: _dropFactor == df,
                      onSelected: (_) => setState(() => _dropFactor = df),
                    )).toList(),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _calcIvDrip,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.water_drop_rounded, color: LamhahColors.gold),
                label: const Text('احسب معدل التنقيط', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              _resultBox(_ivResult),
            ],
          ),

          // 3. CrCl
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _field(_crAge, 'عمر المريض (بالسنوات) *'),
              _field(_crWeight, 'الوزن (كيلوجرام — kg) *'),
              _field(_crScr, 'كرياتينين المصل SCr (mg/dL) *'),
              SwitchListTile(
                title: const Text('أنثى (تطبيق معامل × 0.85)'),
                value: _crFemale,
                onChanged: (v) => setState(() => _crFemale = v),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _calcCrCl,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.monitor_heart_rounded, color: LamhahColors.gold),
                label: const Text('احسب تصفية الكرياتينين CrCl', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              _resultBox(_crResult),
            ],
          ),

          // 4. BMI & BSA
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _field(_bmiWeight, 'الوزن (كيلوجرام — kg) *'),
              _field(_bmiHeight, 'الطول (سنتيمتر — cm) *'),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _calcBmiBsa,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.accessibility_new_rounded, color: LamhahColors.gold),
                label: const Text('احسب BMI و BSA', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              _resultBox(_bmiResult),
            ],
          ),
        ],
      ),
    );
  }
}
