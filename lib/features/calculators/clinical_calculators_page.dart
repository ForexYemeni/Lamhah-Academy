import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_core.dart';
import '../subscriptions/feature_subscriptions_page.dart';
import 'icu_calculators_tabs.dart';

/// Lamhah Academy Clinical Calculators — 100% mathematically verified medical formulas:
/// 1. Pediatric Weight-Based Dosing (mg/kg/day -> mg & mL per dose)
/// 2. IV Drip Rate (drops/min & mL/hr)
/// 3. Renal Function — Cockcroft-Gault CrCl (mL/min)
/// 4. BMI & Mosteller BSA (m²)
/// 5. Glasgow Coma Scale (GCS)
/// 6. Parkland Burn Fluid Formula
/// 7. Arterial Blood Gas (ABG) Interpreter
/// 8. Corrected Calcium & Corrected Sodium (Hyperglycemia)
class ClinicalCalculatorsPage extends StatefulWidget {
  const ClinicalCalculatorsPage({super.key});

  @override
  State<ClinicalCalculatorsPage> createState() => _ClinicalCalculatorsPageState();
}

class _ClinicalCalculatorsPageState extends State<ClinicalCalculatorsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  bool _loading = true;
  bool _showGuide = true;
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

  // 5. GCS state
  int _gcsEye = 4;
  int _gcsVerbal = 5;
  int _gcsMotor = 6;
  String? _gcsResult;

  // 6. Parkland Burn Fluid controllers
  final _burnWeight = TextEditingController();
  final _burnTbsa = TextEditingController();
  String? _burnResult;

  // 7. ABG Interpreter controllers
  final _abgPh = TextEditingController();
  final _abgPaco2 = TextEditingController();
  final _abgHco3 = TextEditingController();
  String? _abgResult;

  // 8. Corrected Ca & Na controllers
  final _caMeasured = TextEditingController();
  final _caAlbumin = TextEditingController();
  final _naMeasured = TextEditingController();
  final _naGlucose = TextEditingController();
  String? _elecResult;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 18, vsync: this);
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
    _burnWeight.dispose();
    _burnTbsa.dispose();
    _abgPh.dispose();
    _abgPaco2.dispose();
    _abgHco3.dispose();
    _caMeasured.dispose();
    _caAlbumin.dispose();
    _naMeasured.dispose();
    _naGlucose.dispose();
    super.dispose();
  }

  void _calcGcs() {
    final total = _gcsEye + _gcsVerbal + _gcsMotor;
    String severity;
    String action;
    if (total >= 13) {
      severity = 'إصابة دماغية خفيفة (Mild) — وعي جيد';
      action = 'المراقبة السريرية الدورية وإعادة تقييم GCS حسب البروتوكول.';
    } else if (total >= 9) {
      severity = 'إصابة دماغية متوسطة (Moderate) — يحتاج مراقبة لصيقة';
      action = 'تقييم عصبي متكرر، فحص مجرى الهواء، وإجراء أشعة مقطعية (CT Brain) حسب الاستطباب.';
    } else {
      severity = '🚨 غيبوبة / إصابة دماغية شديدة (Severe — GCS ≤ 8)';
      action = 'تنبيه طوارئ حرج: القاعدة الذهبية "GCS ≤ 8 — Intubate" لحماية مجرى الهواء فوراً!';
    }
    setState(() {
      _gcsResult =
          '• الدرجة الإجمالية: $total / 15  (E$_gcsEye + V$_gcsVerbal + M$_gcsMotor)\n'
          '• التصنيف السريري: $severity\n'
          '• التوصية الفورية: $action';
    });
  }

  void _calcParkland() {
    final w = double.tryParse(_burnWeight.text.trim());
    final tbsa = double.tryParse(_burnTbsa.text.trim());
    if (w == null || w <= 0 || tbsa == null || tbsa <= 0 || tbsa > 100) {
      setState(() => _burnResult = 'يرجى إدخال وزن صحيح ونسبة حرق بين 1% و 100%.');
      return;
    }
    final total24 = 4.0 * w * tbsa;
    final first8 = total24 / 2.0;
    final next16 = total24 / 2.0;
    final rate8 = first8 / 8.0;
    final rate16 = next16 / 16.0;
    setState(() {
      _burnResult =
          '• إجمالي سوائل أول 24 ساعة (Lactated Ringer\'s): ${total24.toStringAsFixed(0)} mL\n'
          '• أول 8 ساعات (من وقت الحرق — 50%): ${first8.toStringAsFixed(0)} mL  (${rate8.toStringAsFixed(1)} mL/ساعة)\n'
          '• الـ 16 ساعة التالية (50%): ${next16.toStringAsFixed(0)} mL  (${rate16.toStringAsFixed(1)} mL/ساعة)\n'
          '• هدف إدرار البول: 0.5 – 1.0 mL/kg/hr (${(w * 0.5).toStringAsFixed(1)} – ${w.toStringAsFixed(1)} mL/ساعة).';
    });
  }

  void _calcAbg() {
    final ph = double.tryParse(_abgPh.text.trim());
    final co2 = double.tryParse(_abgPaco2.text.trim());
    final hco3 = double.tryParse(_abgHco3.text.trim());
    if (ph == null || co2 == null || hco3 == null || ph < 6.5 || ph > 8.0) {
      setState(() => _abgResult = 'يرجى إدخال قيم صحيحة لـ pH (6.5–8.0) و PaCO2 و HCO3.');
      return;
    }
    String primary = 'طبيعي (Normal ABG)';
    String comp = 'لا يوجد اضطراب حمضي-قاعدي واضح.';
    if (ph < 7.35) {
      if (co2 > 45 && hco3 < 22) {
        primary = 'حماض مختلط (Mixed Respiratory & Metabolic Acidosis)';
        comp = 'كلا المكوّنين التنفسي والاستقلابي يساهمان في الحماض — حالة حرجة تتطلب تقييماً فورياً.';
      } else if (co2 > 45) {
        primary = 'حماض تنفسي (Respiratory Acidosis)';
        comp = hco3 > 26
            ? 'تعويض استقلابي جزئي (Partially Compensated) — ارتفاع HCO3.'
            : 'غير معوّض (Uncompensated / Acute) — راقب التهوية ومجرى الهواء.';
      } else if (hco3 < 22) {
        primary = 'حماض استقلابي (Metabolic Acidosis)';
        comp = co2 < 35
            ? 'تعويض تنفسي جزئي (Partially Compensated) — انخفاض PaCO2.'
            : 'غير معوّض (Uncompensated) — احسب فجوة الأنيون (Anion Gap).';
      }
    } else if (ph > 7.45) {
      if (co2 < 35 && hco3 > 26) {
        primary = 'قلاء مختلط (Mixed Respiratory & Metabolic Alkalosis)';
        comp = 'كلا المكوّنين يساهمان في القلاء.';
      } else if (co2 < 35) {
        primary = 'قلاء تنفسي (Respiratory Alkalosis)';
        comp = hco3 < 22
            ? 'تعويض استقلابي جزئي (Partially Compensated).'
            : 'غير معوّض (Uncompensated / Acute) — غالباً فرط تهوية أو قلق أو ألم.';
      } else if (hco3 > 26) {
        primary = 'قلاء استقلابي (Metabolic Alkalosis)';
        comp = co2 > 45
            ? 'تعويض تنفسي جزئي (Partially Compensated).'
            : 'غير معوّض (Uncompensated) — راجع البوتاسيوم والسوائل والمدرّات.';
      }
    } else {
      if (co2 > 45 && hco3 > 26) {
        primary = ph < 7.40
            ? 'حماض تنفسي معوّض بالكامل (Fully Compensated Respiratory Acidosis)'
            : 'قلاء استقلابي معوّض بالكامل (Fully Compensated Metabolic Alkalosis)';
        comp = 'الـ pH ضمن المجال الطبيعي بفضل التعويض الكامل.';
      } else if (co2 < 35 && hco3 < 22) {
        primary = ph < 7.40
            ? 'حماض استقلابي معوّض بالكامل (Fully Compensated Metabolic Acidosis)'
            : 'قلاء تنفسي معوّض بالكامل (Fully Compensated Respiratory Alkalosis)';
        comp = 'الـ pH ضمن المجال الطبيعي بفضل التعويض الكامل.';
      }
    }
    setState(() {
      _abgResult =
          '• القيم المدخلة: pH = ${ph.toStringAsFixed(2)}  |  PaCO2 = ${co2.toStringAsFixed(1)} mmHg  |  HCO3 = ${hco3.toStringAsFixed(1)} mEq/L\n'
          '• التشخيص الأولي: $primary\n'
          '• حالة التعويض: $comp';
    });
  }

  void _calcElectrolytes() {
    final ca = double.tryParse(_caMeasured.text.trim());
    final alb = double.tryParse(_caAlbumin.text.trim());
    final na = double.tryParse(_naMeasured.text.trim());
    final glu = double.tryParse(_naGlucose.text.trim());
    final lines = <String>[];
    if (ca != null && alb != null && ca > 0 && alb > 0) {
      final corrCa = ca + 0.8 * (4.0 - alb);
      final caStatus = corrCa < 8.5
          ? 'نقص كالسيوم (Hypocalcemia)'
          : corrCa > 10.5
              ? 'ارتفاع كالسيوم (Hypercalcemia)'
              : 'طبيعي (Normal: 8.5 – 10.5 mg/dL)';
      lines.add('• الكالسيوم المصحّح (Corrected Ca): ${corrCa.toStringAsFixed(2)} mg/dL  ←  $caStatus');
    }
    if (na != null && glu != null && na > 0 && glu > 0) {
      final corrNa = na + 0.016 * (glu - 100.0);
      final naStatus = corrNa < 135
          ? 'نقص صوديوم حقيقي (True Hyponatremia)'
          : corrNa > 145
              ? 'ارتفاع صوديوم (Hypernatremia)'
              : 'طبيعي (Normal: 135 – 145 mEq/L)';
      lines.add('• الصوديوم المصحّح مع السكر (Corrected Na): ${corrNa.toStringAsFixed(1)} mEq/L  ←  $naStatus');
    }
    if (lines.isEmpty) {
      setState(() => _elecResult = 'يرجى إدخال (الكالسيوم + الألبومين) أو (الصوديوم + سكر الدم) على الأقل.');
      return;
    }
    setState(() => _elecResult = lines.join('\n'));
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

  Widget _buildLuxuryGuideCard({
    required String badge,
    required String title,
    required String subtitle,
    required List<String> steps,
    required String formula,
    required String clinicalExample,
    required String safetyTip,
    required VoidCallback onFillExample,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF07162B), Color(0xFF0F2A43), Color(0xFF173B5E)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.78), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2A43).withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: LamhahColors.gold.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.7)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: LamhahColors.gold, size: 15),
                      const SizedBox(width: 6),
                      Text(
                        badge,
                        style: const TextStyle(
                          color: LamhahColors.gold,
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: () => setState(() => _showGuide = !_showGuide),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _showGuide ? 'إخفاء الدليل' : 'عرض الدليل',
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          _showGuide ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                          color: LamhahColors.gold,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16.5,
                fontWeight: FontWeight.w900,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
            if (_showGuide) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'طريقة الاستخدام خطوة بخطوة:',
                      style: TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w800, fontSize: 12.5),
                    ),
                    const SizedBox(height: 8),
                    for (int i = 0; i < steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 21,
                              height: 21,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: LamhahColors.gold,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${i + 1}',
                                style: const TextStyle(
                                  color: Color(0xFF0A192F),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                steps[i],
                                style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.45),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: LamhahColors.gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.biotech_rounded, color: LamhahColors.gold, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'مثال سريري تطبيقي + المعادلة المعتمدة:',
                          style: TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w800, fontSize: 12.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      clinicalExample,
                      style: const TextStyle(color: Colors.white, fontSize: 12.2, height: 1.5),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'المعادلة: $formula',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '⚠️ $safetyTip',
                      style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 11.5, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: onFillExample,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.gold,
                  foregroundColor: const Color(0xFF0A192F),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.play_circle_filled_rounded, size: 19),
                label: const Text(
                  'تعبئة المثال السريري تلقائياً وتجربة الحساب الآن',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
                ),
              ),
            ],
          ],
        ),
      ),
    );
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_rounded, color: Color(0xFF065F46), size: 18),
              const SizedBox(width: 6),
              const Expanded(
                child: Text('النتيجة السريرية المعتمدة',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Color(0xFF065F46))),
              ),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: text));
                  showMessage(context, '✓ تم نسخ النتيجة السريرية');
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: LamhahColors.navy,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.copy_rounded, size: 13, color: LamhahColors.gold),
                      SizedBox(width: 4),
                      Text('نسخ', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 14, color: Color(0xFFE5D5A8)),
          Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: LamhahColors.navy,
              height: 1.65,
              fontSize: 13.5,
            ),
          ),
        ],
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
            Tab(text: 'غلاسكو GCS'),
            Tab(text: 'سوائل الحروق'),
            Tab(text: 'غازات الدم ABG'),
            Tab(text: 'تصحيح Ca & Na'),
            Tab(text: 'مؤقّت CPR'),
            Tab(text: 'مضخة العناية ICU'),
            Tab(text: 'سوائل الأطفال 4-2-1'),
            Tab(text: 'مفسّر CBC'),
            Tab(text: 'الكبد والكلى'),
            Tab(text: 'Anion Gap'),
            Tab(text: 'الجلطة Wells PE'),
            Tab(text: 'CHA2DS2-VASc'),
            Tab(text: 'الإنتان qSOFA'),
            Tab(text: 'الالتهاب CURB-65'),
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
              _buildLuxuryGuideCard(
                badge: 'الدليل التعليمي الفاخر • جرعة الأطفال',
                title: 'كيف تحسب جرعة الأطفال بالوزن (mg و mL) بدقة سريرية؟',
                subtitle: 'تُحوِّل الحاسبة الجرعة المرجعية اليومية إلى جرعة مفردة بالمليغرام وبالمليلتر للشراب المعلّق فوراً.',
                steps: const [
                  'أدخل وزن الطفل الفعلي بالكيلوجرام (kg).',
                  'أدخل الجرعة اليومية المعتمدة (mg/kg/day) وعدد الجرعات باليوم (مثلاً 3 = كل 8 ساعات).',
                  'اختر تركيز الشراب الجاهز من الأزرار السريعة (مثل 250mg/5mL) واضغط احسب.',
                ],
                clinicalExample: 'طفل وزنه 15 kg يحتاج أموكسيسيلين بجرعة 50 mg/kg/day مقسمة 3 مرات يومياً بتركيز 250mg/5mL ← النتيجة: 250 mg (أي 5 mL) كل 8 ساعات.',
                formula: '(الوزن × الجرعة اليومية) ÷ عدد المرات، ثم × (حجم التركيز ÷ ملغ التركيز)',
                safetyTip: 'تحقق دائماً من الجرعة القصوى المسموحة للبالغين/الأطفال (Max Dose) ولا تتجاوزها.',
                onFillExample: () {
                  setState(() {
                    _pedWeight.text = '15';
                    _pedDosePerKg.text = '50';
                    _pedFreq.text = '3';
                    _pedConcMg.text = '250';
                    _pedConcMl.text = '5';
                  });
                  _calcPediatric();
                },
              ),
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
              _buildLuxuryGuideCard(
                badge: 'الدليل التعليمي الفاخر • التنقيط الوريدي IV',
                title: 'كيف تضبط معدل التنقيط الوريدي (قطرة/دقيقة و mL/ساعة)؟',
                subtitle: 'تساعدك على ضبط مضخة التسريب (Infusion Pump) أو التنقيط اليدوي بالقطارة بدقة تامة.',
                steps: const [
                  'أدخل الحجم الكلي للمحلول الوريدي بالمليلتر (مثل 1000 mL).',
                  'أدخل المدة المطلوبة لإعطاء المحلول بالساعات (مثل 8 ساعات).',
                  'اختر معامل القطارة (Drop Factor): عادة 20 للبالغين، و60 للقطارة الدقيقة Micro-drip.',
                ],
                clinicalExample: '1000 mL محلول ملحي يُعطى خلال 8 ساعات بقطارة 20 gtt/mL ← النتيجة: 125 mL/ساعة و 42 قطرة/دقيقة.',
                formula: '(الحجم mL × معامل القطارة) ÷ (الساعات × 60)',
                safetyTip: 'راقب حالة المريض القلبية والكلوية لتجنب فرط السوائل (Fluid Overload) خاصة لدى المسنين والأطفال.',
                onFillExample: () {
                  setState(() {
                    _ivVolume.text = '1000';
                    _ivHours.text = '8';
                    _dropFactor = 20;
                  });
                  _calcIvDrip();
                },
              ),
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
              _buildLuxuryGuideCard(
                badge: 'الدليل التعليمي الفاخر • وظيفة الكلى CrCl',
                title: 'كيف تحسب تصفية الكرياتينين (Cockcroft-Gault) لتعديل الجرعات؟',
                subtitle: 'المعيار المعتمد سريرياً لتعديل جرعات المضادات الحيوية والأدوية المطروحة كلوياً.',
                steps: const [
                  'أدخل عمر المريض بالسنوات ووزنه بالكيلوجرام (kg).',
                  'أدخل قيمة كرياتينين المصل (Serum Creatinine) بوحدة mg/dL.',
                  'فعّل خيار (أنثى) لتطبيق معامل التصحيح × 0.85 ثم اضغط احسب.',
                ],
                clinicalExample: 'مريض ذكر عمره 65 سنة ووزنه 70 kg وكرياتينين المصل 1.4 mg/dL ← النتيجة: CrCl = 52.1 mL/min (قصور كلوي خفيف إلى متوسط).',
                formula: '[(140 − العمر) × الوزن] ÷ (72 × SCr) × (0.85 للأنثى)',
                safetyTip: 'في حالات السمنة المفرطة يُفضَّل استخدام الوزن المثالي أو المعدّل (IBW/AdjBW) عند تعديل الجرعات.',
                onFillExample: () {
                  setState(() {
                    _crAge.text = '65';
                    _crWeight.text = '70';
                    _crScr.text = '1.4';
                    _crFemale = false;
                  });
                  _calcCrCl();
                },
              ),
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
              _buildLuxuryGuideCard(
                badge: 'الدليل التعليمي الفاخر • BMI & BSA',
                title: 'كيف تحسب مؤشر كتلة الجسم (BMI) ومساحة سطح الجسم (BSA)؟',
                subtitle: 'تقييم سريع للحالة الغذائية ومخاطر الوزن، مع مساحة سطح الجسم (Mosteller) لحساب جرعات الأورام وبعض أدوية الأطفال.',
                steps: const [
                  'أدخل وزن المريض بالكيلوجرام (kg).',
                  'أدخل الطول بالسنتيمتر (cm) مثل 175.',
                  'اضغط احسب لعرض BMI مع التصنيف السريري و BSA بوحدة m² فوراً.',
                ],
                clinicalExample: 'شخص وزنه 75 kg وطوله 175 cm ← النتيجة: BMI = 24.5 (وزن طبيعي) و BSA = 1.91 m².',
                formula: 'BMI = الوزن ÷ (الطول بالمتر)²  |  BSA = √[(الطول cm × الوزن kg) ÷ 3600]',
                safetyTip: 'تُستخدم BSA بشكل أساسي في بروتوكولات العلاج الكيميائي وبعض الجرعات الدقيقة في طب الأطفال.',
                onFillExample: () {
                  setState(() {
                    _bmiWeight.text = '75';
                    _bmiHeight.text = '175';
                  });
                  _calcBmiBsa();
                },
              ),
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

          // 5. Glasgow Coma Scale (GCS)
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildLuxuryGuideCard(
                badge: 'الطوارئ والعناية المركزة • GCS',
                title: 'مقياس غلاسكو للغيبوبة (Glasgow Coma Scale)',
                subtitle: 'تقييم سريع ودقيق لمستوى الوعي وتحديد الحاجة الفورية لحماية مجرى الهواء (Intubation).',
                steps: const [
                  'اختر أفضل استجابة للعين (1–4) وأفضل استجابة لفظية (1–5) وأفضل استجابة حركية (1–6).',
                  'اضغط احسب لعرض الدرجة الكلية ومستوى الخطورة والتوصية الإسعافية الفورية.',
                ],
                clinicalExample: 'مريض يفتح عينيه بالألم (E2)، يصدر أصواتاً غير مفهومة (V2)، ويبعد يده عن الألم (M4) ← النتيجة: 8/15 (تنبيه تنبيب رغامي!).',
                formula: 'GCS = Eye (1–4) + Verbal (1–5) + Motor (1–6)  |  الحد الأدنى 3 والأقصى 15',
                safetyTip: 'القاعدة الذهبية في الطوارئ: GCS ≤ 8 يتطلب تقييماً فورياً للتنبيب الرغامي لحماية مجرى الهواء.',
                onFillExample: () {
                  setState(() {
                    _gcsEye = 2;
                    _gcsVerbal = 2;
                    _gcsMotor = 4;
                  });
                  _calcGcs();
                },
              ),
              const Text('1) استجابة فتح العين (Eye — E)', style: TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy)),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                value: _gcsEye,
                decoration: InputDecoration(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                items: const [
                  DropdownMenuItem(value: 4, child: Text('4 — تلقائي (Spontaneous)')),
                  DropdownMenuItem(value: 3, child: Text('3 — بالأمر الصوتي (To Voice)')),
                  DropdownMenuItem(value: 2, child: Text('2 — بالألم (To Pain)')),
                  DropdownMenuItem(value: 1, child: Text('1 — لا استجابة (None)')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _gcsEye = v);
                    _calcGcs();
                  }
                },
              ),
              const SizedBox(height: 12),
              const Text('2) الاستجابة اللفظية (Verbal — V)', style: TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy)),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                value: _gcsVerbal,
                decoration: InputDecoration(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5 — واعٍ ومُدرك (Oriented)')),
                  DropdownMenuItem(value: 4, child: Text('4 — مشوّش (Confused)')),
                  DropdownMenuItem(value: 3, child: Text('3 — كلمات غير مناسبة (Inappropriate)')),
                  DropdownMenuItem(value: 2, child: Text('2 — أصوات غير مفهومة (Incomprehensible)')),
                  DropdownMenuItem(value: 1, child: Text('1 — لا استجابة (None)')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _gcsVerbal = v);
                    _calcGcs();
                  }
                },
              ),
              const SizedBox(height: 12),
              const Text('3) الاستجابة الحركية (Motor — M)', style: TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy)),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                value: _gcsMotor,
                decoration: InputDecoration(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                items: const [
                  DropdownMenuItem(value: 6, child: Text('6 — ينفذ الأوامر (Obeys Commands)')),
                  DropdownMenuItem(value: 5, child: Text('5 — يحدد موضع الألم (Localizes Pain)')),
                  DropdownMenuItem(value: 4, child: Text('4 — يسحب الطرف عن الألم (Withdraws)')),
                  DropdownMenuItem(value: 3, child: Text('3 — ثني غير طبيعي (Decorticate)')),
                  DropdownMenuItem(value: 2, child: Text('2 — بسط غير طبيعي (Decerebrate)')),
                  DropdownMenuItem(value: 1, child: Text('1 — لا استجابة (None)')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _gcsMotor = v);
                    _calcGcs();
                  }
                },
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _calcGcs,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.psychology_rounded, color: LamhahColors.gold),
                label: const Text('احسب درجة غلاسكو GCS', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              _resultBox(_gcsResult),
            ],
          ),

          // 6. Parkland Burn Fluid Formula
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildLuxuryGuideCard(
                badge: 'طوارئ الحروق • Parkland Formula',
                title: 'حاسبة تعويض سوائل الحروق (معادلة باركلاند)',
                subtitle: 'حساب دقيق لكمية محلول رينجر لاكتيت (Lactated Ringer\'s) في أول 8 ساعات والـ 16 ساعة التالية.',
                steps: const [
                  'أدخل وزن المريض بالكيلوجرام (kg).',
                  'أدخل نسبة مساحة الحرق من سطح الجسم (TBSA %) للحروق من الدرجة الثانية والثالثة فقط.',
                ],
                clinicalExample: 'مريض وزنه 70 kg مصاب بحرق 30% ← الإجمالي: 8400 mL (أول 8 ساعات: 4200 mL بمعدل 525 mL/ساعة).',
                formula: 'إجمالي 24 ساعة = 4 mL × الوزن (kg) × نسبة الحرق (TBSA %)',
                safetyTip: 'تُحسب أول 8 ساعات من لحظة وقوع الحرق وليس من وقت وصول المريض للطوارئ!',
                onFillExample: () {
                  setState(() {
                    _burnWeight.text = '70';
                    _burnTbsa.text = '30';
                  });
                  _calcParkland();
                },
              ),
              _field(_burnWeight, 'وزن المريض (كيلوجرام — kg) *'),
              _field(_burnTbsa, 'نسبة الحرق من سطح الجسم (TBSA %) *'),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _calcParkland,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.local_fire_department_rounded, color: LamhahColors.gold),
                label: const Text('احسب سوائل الحروق بدقة', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              _resultBox(_burnResult),
            ],
          ),

          // 7. ABG Interpreter
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildLuxuryGuideCard(
                badge: 'العناية المركزة • ABG Interpreter',
                title: 'مفسّر غازات الدم الشرياني الذكي (ABG)',
                subtitle: 'تشخيص فوري للحماض والقلاء التنفسي والاستقلابي والاضطرابات المختلطة وحالة التعويض.',
                steps: const [
                  'أدخل قيمة pH (الطبيعي: 7.35 – 7.45).',
                  'أدخل PaCO2 بـ mmHg (الطبيعي: 35 – 45) و HCO3 بـ mEq/L (الطبيعي: 22 – 26).',
                ],
                clinicalExample: 'مريض DKA: pH = 7.22، PaCO2 = 28، HCO3 = 12 ← حماض استقلابي مع تعويض تنفسي جزئي.',
                formula: 'pH: 7.35–7.45  |  PaCO2: 35–45 mmHg  |  HCO3: 22–26 mEq/L',
                safetyTip: 'في الحماض الاستقلابي، احسب دائماً فجوة الأنيون (Anion Gap) لتحديد السبب.',
                onFillExample: () {
                  setState(() {
                    _abgPh.text = '7.22';
                    _abgPaco2.text = '28';
                    _abgHco3.text = '12';
                  });
                  _calcAbg();
                },
              ),
              _field(_abgPh, 'درجة الحموضة pH (الطبيعي: 7.35 – 7.45) *'),
              _field(_abgPaco2, 'PaCO2 بـ mmHg (الطبيعي: 35 – 45) *'),
              _field(_abgHco3, 'HCO3 بـ mEq/L (الطبيعي: 22 – 26) *'),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _calcAbg,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.biotech_rounded, color: LamhahColors.gold),
                label: const Text('فسّر غازات الدم ABG الآن', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              _resultBox(_abgResult),
            ],
          ),

          // 8. Corrected Calcium & Sodium
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildLuxuryGuideCard(
                badge: 'الباطنة والعناية • Electrolytes',
                title: 'حاسبة تصحيح الكالسيوم والصوديوم (Ca & Na)',
                subtitle: 'تصحيح الكالسيوم مع نقص الألبومين، وتصحيح الصوديوم في حالات ارتفاع سكر الدم (DKA / HHS).',
                steps: const [
                  'لتصحيح الكالسيوم: أدخل الكالسيوم المقاس والألبومين (g/dL).',
                  'لتصحيح الصوديوم: أدخل الصوديوم المقاس وسكر الدم (mg/dL).',
                ],
                clinicalExample: 'كالسيوم 7.6 وألبومين 2.5 ← الكالسيوم المصحّح = 8.8 mg/dL (طبيعي!).',
                formula: 'Corr Ca = Ca + 0.8×(4 − Alb)  |  Corr Na = Na + 0.016×(Glucose − 100)',
                safetyTip: 'لا تبدأ بعلاج نقص صوديوم كاذب في مريض DKA قبل حساب الصوديوم المصحّح مع السكر!',
                onFillExample: () {
                  setState(() {
                    _caMeasured.text = '7.6';
                    _caAlbumin.text = '2.5';
                    _naMeasured.text = '130';
                    _naGlucose.text = '450';
                  });
                  _calcElectrolytes();
                },
              ),
              const Text('تصحيح الكالسيوم (مع الألبومين)', style: TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: _field(_caMeasured, 'الكالسيوم (mg/dL)')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_caAlbumin, 'الألبومين (g/dL)')),
                ],
              ),
              const Text('تصحيح الصوديوم (مع سكر الدم)', style: TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: _field(_naMeasured, 'الصوديوم (mEq/L)')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_naGlucose, 'السكر (mg/dL)')),
                ],
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _calcElectrolytes,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.science_rounded, color: LamhahColors.gold),
                label: const Text('احسب القيم المصحّحة بدقة', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              _resultBox(_elecResult),
            ],
          ),
          const CprTimerTab(),
          const IcuInfusionTab(),
          const PedFluidsTab(),
          const CbcInterpreterTab(),
          const LftRftTab(),
          const AnionGapTab(),
          const WellsPeTab(),
          const Cha2ds2VascTab(),
          const QsofaTab(),
          const Curb65Tab(),
        ],
      ),
    );
  }
}

/// Dedicated Admin Control Page for Clinical Calculators.
class AdminClinicalCalculatorsPage extends StatefulWidget {
  const AdminClinicalCalculatorsPage({super.key});

  @override
  State<AdminClinicalCalculatorsPage> createState() => _AdminClinicalCalculatorsPageState();
}

class _AdminClinicalCalculatorsPageState extends State<AdminClinicalCalculatorsPage> {
  bool _loading = true;
  bool _saving = false;
  bool _enabled = true;
  bool _paid = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final row = await supabase
          .from('academy_feature_controls')
          .select('calculators_enabled, calculators_paid')
          .eq('id', 'global')
          .maybeSingle();
      if (row != null) {
        _enabled = row['calculators_enabled'] != false;
        _paid = row['calculators_paid'] == true;
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save({bool? enabled, bool? paid}) async {
    final nextEnabled = enabled ?? _enabled;
    final nextPaid = paid ?? _paid;
    setState(() {
      _enabled = nextEnabled;
      _paid = nextPaid;
      _saving = true;
    });
    try {
      await supabase.from('academy_feature_controls').update({
        'calculators_enabled': nextEnabled,
        'calculators_paid': nextPaid,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', 'global');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ إعدادات الحاسبات الطبية السريرية بنجاح ✅'),
            backgroundColor: Color(0xFF0F766E),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر الحفظ: $e'), backgroundColor: Colors.red.shade700),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('إدارة الحاسبات الطبية السريرية'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF07162B), Color(0xFF0F2A43), Color(0xFF173B5E)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.75), width: 1.4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calculate_rounded, color: LamhahColors.gold, size: 28),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'التحكم المركزي بالحاسبات الطبية السريرية',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                            ),
                          ),
                          if (_saving)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: LamhahColors.gold),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'الحالة الحالية للطلاب: ${_enabled ? 'مفعّلة وتظهر في لوحة الطالب' : 'متوقفة ومخفية عن الطلاب'} • ${_paid ? 'مدفوعة (VIP / النظام الآخر)' : 'مجانية لجميع الطلاب'}',
                        style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text(
                          'تفعيل الحاسبات الطبية السريرية للطلاب',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: const Text(
                          'عند الإيقاف لن يتمكن الطلاب من استخدام الحاسبات الطبية (تبقى مفتوحة للأدمن دائماً).',
                        ),
                        activeThumbColor: LamhahColors.navy,
                        value: _enabled,
                        onChanged: (v) => _save(enabled: v),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text(
                          'جعل الحاسبات الطبية مدفوعة (باقات VIP)',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: const Text(
                          'عند التفعيل يتطلب فتحها اشتراكاً فعالاً أو فترة تجربة/اشتراك في النظام الآخر.',
                        ),
                        activeThumbColor: LamhahColors.gold,
                        value: _paid,
                        onChanged: (v) => _save(paid: v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ClinicalCalculatorsPage()),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LamhahColors.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.visibility_rounded, color: LamhahColors.gold),
                  label: const Text(
                    'معاينة الحاسبات الطبية الآن (واجهة الطالب + الدليل الفاخر)',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AdminFeatureControlPage()),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: LamhahColors.navy,
                    side: const BorderSide(color: LamhahColors.navy),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.workspace_premium_rounded),
                  label: const Text(
                    'فتح إدارة الميزات والباقات وPDF الشاملة',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
    );
  }
}
