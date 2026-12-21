import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'icu_scenarios_data.dart';

const Color _kIcuNavy = Color(0xFF123B70);
const Color _kIcuBlue = Color(0xFF2475B9);
const Color _kIcuGold = Color(0xFFE7C77A);

// ============================================================================
// 1. VENTILATOR SIMULATOR (Volume Control, Pressure Control, SIMV, PS)
// ============================================================================
class VentilatorSimulatorView extends StatefulWidget {
  const VentilatorSimulatorView({super.key});

  @override
  State<VentilatorSimulatorView> createState() =>
      _VentilatorSimulatorViewState();
}

class _VentilatorSimulatorViewState extends State<VentilatorSimulatorView> {
  String _mode = 'Volume Control';
  String _patientCase = 'ARDS (PBW 70 kg)';
  double _vt = 420; // mL
  double _rr = 18; // /min
  double _peep = 10; // cmH2O
  double _fio2 = 60; // %

  double get _compliance {
    if (_patientCase.startsWith('ARDS')) return 30; // stiff lung
    if (_patientCase.startsWith('COPD')) return 75; // high compliance, high resistance
    return 60; // normal
  }

  double get _resistance {
    if (_patientCase.startsWith('COPD')) return 18;
    if (_patientCase.startsWith('ARDS')) return 10;
    return 6;
  }

  double get _plateauPressure => _peep + (_vt / _compliance);
  double get _peakPressure => _plateauPressure + (_resistance * 0.65);
  double get _minuteVent => (_vt * _rr) / 1000.0;
  int get _estSpo2 {
    final base = _patientCase.startsWith('ARDS')
        ? 78.0
        : _patientCase.startsWith('COPD')
            ? 84.0
            : 94.0;
    final gain = (_fio2 - 21) * 0.25 + (_peep - 5) * 0.8;
    return (base + gain).clamp(72, 100).round();
  }

  List<String> get _warnings {
    final w = <String>[];
    if (_plateauPressure > 30) {
      w.add('⚠️ ضغط الهضبة Plateau Pressure (${_plateauPressure.toStringAsFixed(1)} cmH2O) يتجاوز الحد الآمن 30 — خطر رض ضغطي (Barotrauma)! خفّض Tidal Volume.');
    }
    if (_peakPressure > 35) {
      w.add('⚠️ ضغط الذروة Peak Pressure (${_peakPressure.toStringAsFixed(1)} cmH2O) مرتفع (>35) — تحقق من انسداد المجرى أو التشنج القصبي.');
    }
    if (_patientCase.startsWith('ARDS') && _vt > 480) {
      w.add('⚠️ في ARDS يجب الالتزام بالتهوية الوقائية للرئة (6 ml/kg PBW ≈ 420 mL).');
    }
    if (_patientCase.startsWith('COPD') && _rr > 18) {
      w.add('⚠️ معدل التنفس العالي في COPD يسبب احتباس هواء وAuto-PEEP! خفّض RR لإطالة زمن الزفير.');
    }
    if (_fio2 > 60) {
      w.add('ℹ️ FiO2 > 60% لفترات طويلة قد يسبب سمية أكسجينية — حاول تحسين PEEP وخفض FiO2 تدريجياً.');
    }
    if (w.isEmpty) {
      w.add('✅ إعدادات تعليمية متوازنة وآمنة ضمن سياق الحالة المختارة (Pplat < 30, SpO2 مناسب).');
    }
    return w;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _disclaimerBanner(),
        const SizedBox(height: 12),
        // Case & Mode selectors
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF0A192F),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kIcuGold.withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('VENTILATOR SIMULATOR — محاكي جهاز التنفس الصناعي',
                  style: TextStyle(
                      color: _kIcuGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 13)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['ARDS (PBW 70 kg)', 'COPD Exacerbation', 'Normal Lung (Post-Op)']
                    .map((c) {
                  final sel = _patientCase == c;
                  return ChoiceChip(
                    label: Text(c,
                        style: TextStyle(
                            color: sel ? const Color(0xFF0A192F) : Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 11)),
                    selected: sel,
                    selectedColor: _kIcuGold,
                    backgroundColor: const Color(0xFF172D4F),
                    onSelected: (_) => setState(() => _patientCase = c),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['Volume Control', 'Pressure Control', 'SIMV', 'Pressure Support']
                    .map((m) {
                  final sel = _mode == m;
                  return ChoiceChip(
                    label: Text(m,
                        style: TextStyle(
                            color: sel ? Colors.white : Colors.white70,
                            fontWeight: FontWeight.w800,
                            fontSize: 11)),
                    selected: sel,
                    selectedColor: _kIcuBlue,
                    backgroundColor: const Color(0xFF172D4F),
                    onSelected: (_) => setState(() => _mode = m),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              // Live Waveforms (Pressure, Volume, Flow)
              SizedBox(
                height: 130,
                width: double.infinity,
                child: CustomPaint(
                  painter: _VentWaveformPainter(
                    peakP: _peakPressure,
                    peep: _peep,
                    vt: _vt,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Outputs
              Row(
                children: [
                  _ventMetric('Peak P', '${_peakPressure.toStringAsFixed(1)}', 'cmH2O',
                      _peakPressure > 35 ? const Color(0xFFEF4444) : const Color(0xFF38BDF8)),
                  const SizedBox(width: 8),
                  _ventMetric('Plateau P', '${_plateauPressure.toStringAsFixed(1)}', 'cmH2O',
                      _plateauPressure > 30 ? const Color(0xFFEF4444) : const Color(0xFF22C55E)),
                  const SizedBox(width: 8),
                  _ventMetric('VE', _minuteVent.toStringAsFixed(1), 'L/min', _kIcuGold),
                  const SizedBox(width: 8),
                  _ventMetric('Est. SpO2', '$_estSpo2%', 'O2',
                      _estSpo2 < 90 ? const Color(0xFFEF4444) : const Color(0xFF22C55E)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Sliders
        _sliderCard('Tidal Volume (Vt)', _vt, 280, 750, '${_vt.round()} mL',
            (v) => setState(() => _vt = v)),
        _sliderCard('Respiratory Rate (RR)', _rr, 8, 30, '${_rr.round()} /min',
            (v) => setState(() => _rr = v)),
        _sliderCard('PEEP', _peep, 5, 20, '${_peep.round()} cmH2O',
            (v) => setState(() => _peep = v)),
        _sliderCard('FiO2', _fio2, 21, 100, '${_fio2.round()} %',
            (v) => setState(() => _fio2 = v)),
        const SizedBox(height: 10),
        // Physiological Feedback
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kIcuNavy.withValues(alpha: 0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('التفسير الفسيولوجي وتنبيهات السلامة:',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _kIcuNavy,
                      fontSize: 13)),
              const SizedBox(height: 8),
              ..._warnings.map((w) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(w,
                        style: const TextStyle(fontSize: 12.5, height: 1.5)),
                  )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ventMetric(String label, String val, String unit, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF102542),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Column(
          children: [
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 10)),
            const SizedBox(height: 2),
            Text(val,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w900, fontSize: 15)),
            Text(unit,
                style: const TextStyle(color: Colors.white54, fontSize: 9)),
          ],
        ),
      ),
    );
  }

  Widget _sliderCard(String title, double val, double min, double max,
      String badge, ValueChanged<double> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _kIcuNavy,
                      fontSize: 12.5)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: _kIcuNavy,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(badge,
                    style: const TextStyle(
                        color: _kIcuGold,
                        fontWeight: FontWeight.w900,
                        fontSize: 11.5)),
              ),
            ],
          ),
          Slider(
            value: val,
            min: min,
            max: max,
            activeColor: _kIcuBlue,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _VentWaveformPainter extends CustomPainter {
  final double peakP;
  final double peep;
  final double vt;

  _VentWaveformPainter({
    required this.peakP,
    required this.peep,
    required this.vt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF040D1A);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      bg,
    );

    final pPaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final vPaint = Paint()
      ..color = const Color(0xFF22C55E)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final fPaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    final pPath = Path();
    final vPath = Path();
    final fPath = Path();

    final ampP = ((peakP - peep) / 40.0).clamp(0.2, 1.0) * (size.height * 0.22);
    final ampV = (vt / 750.0).clamp(0.25, 1.0) * (size.height * 0.22);

    for (double x = 0; x < size.width; x += 2) {
      final cycle = (x % 90) / 90.0;
      // Pressure wave (top third)
      final yP = size.height * 0.28 -
          (cycle < 0.35 ? math.sin(cycle / 0.35 * math.pi) * ampP : 0);
      // Volume wave (middle third)
      final yV = size.height * 0.60 -
          (cycle < 0.45 ? math.sin(cycle / 0.45 * math.pi) * ampV : 0);
      // Flow wave (bottom third)
      final yF = size.height * 0.85 -
          (cycle < 0.25
              ? 12
              : cycle < 0.6
                  ? -10 * (1 - (cycle - 0.25) / 0.35)
                  : 0);

      if (x == 0) {
        pPath.moveTo(x, yP);
        vPath.moveTo(x, yV);
        fPath.moveTo(x, yF);
      } else {
        pPath.lineTo(x, yP);
        vPath.lineTo(x, yV);
        fPath.lineTo(x, yF);
      }
    }

    canvas.drawPath(pPath, pPaint);
    canvas.drawPath(vPath, vPaint);
    canvas.drawPath(fPath, fPaint);
  }

  @override
  bool shouldRepaint(covariant _VentWaveformPainter oldDelegate) =>
      oldDelegate.peakP != peakP ||
      oldDelegate.peep != peep ||
      oldDelegate.vt != vt;
}

// ============================================================================
// 2. ABG INTERACTIVE LAB
// ============================================================================
class _AbgCase {
  final String title;
  final String ph, paco2, hco3, pao2, sao2, lactate;
  final String question;
  final List<String> options;
  final int correct;
  final String explanation;

  const _AbgCase({
    required this.title,
    required this.ph,
    required this.paco2,
    required this.hco3,
    required this.pao2,
    required this.sao2,
    required this.lactate,
    required this.question,
    required this.options,
    required this.correct,
    required this.explanation,
  });
}

const List<_AbgCase> _abgCases = [
  _AbgCase(
    title: 'حالة ABG #1: مريض سكري نوع أول بقيء وتنفس كوسماول',
    ph: '7.14',
    paco2: '21',
    hco3: '7',
    pao2: '96',
    sao2: '98%',
    lactate: '2.1',
    question: 'ما هو التفسير الأدق لغازات الدم؟',
    options: [
      'حماض استقلابي مع تعويض تنفسي جزئي (DKA)',
      'حماض تنفسي حاد بدون تعويض',
      'قلاء استقلابي كامل التعويض',
    ],
    correct: 0,
    explanation: 'pH منخفض (7.14) مع انخفاض شديد في HCO3 (7) وهبوط تعويضي في PaCO2 (21) حسب معادلة Winter = حماض استقلابي (DKA).',
  ),
  _AbgCase(
    title: 'حالة ABG #2: مريض COPD شديد مع نعاس وتعب تنفسي',
    ph: '7.25',
    paco2: '70',
    hco3: '31',
    pao2: '51',
    sao2: '83%',
    lactate: '1.4',
    question: 'ما هو التفسير الأدق؟',
    options: [
      'حماض تنفسي حاد على مزمن مع نقص أكسجة (Acute-on-Chronic Respiratory Acidosis)',
      'قلاء تنفسي حاد',
      'حماض استقلابي لاكتيكي',
    ],
    correct: 0,
    explanation: 'pH < 7.35 مع ارتفاع PaCO2 (70) وارتفاع مزمن في HCO3 (31) ونقص PaO2 = فشل تنفسي نوع ثاني يستدعي BiPAP.',
  ),
  _AbgCase(
    title: 'حالة ABG #3: مريضة بقيء شديد مستمر بسبب تضيق بواب',
    ph: '7.52',
    paco2: '47',
    hco3: '38',
    pao2: '92',
    sao2: '97%',
    lactate: '1.1',
    question: 'ما هو التفسير الأدق؟',
    options: [
      'قلاء استقلابي مع تعويض تنفسي (Metabolic Alkalosis)',
      'حماض تنفسي حاد',
      'غازات دم طبيعية',
    ],
    correct: 0,
    explanation: 'pH مرتفع (7.52) مع ارتفاع HCO3 (38) وارتفاع تعويضي في PaCO2 = قلاء استقلابي بسبب فقدان حمض المعدة.',
  ),
  _AbgCase(
    title: 'حالة ABG #4: مريض صدمة إنتانية مع هبوط ضغط شديد',
    ph: '7.22',
    paco2: '28',
    hco3: '11',
    pao2: '78',
    sao2: '94%',
    lactate: '6.8',
    question: 'ما هو السبب الرئيسي للاضطراب؟',
    options: [
      'حماض استقلابي لاكتيكي عالي الفجوة الأنيونية بسبب نقص التروية',
      'قلاء تنفسي بسبب القلق',
      'حماض تنفسي أولي',
    ],
    correct: 0,
    explanation: 'اللاكتات 6.8 mmol/L مع pH 7.22 وHCO3 11 تشير لحماض لاكتيكي حاد ناتج عن نقص تروية الأنسجة.',
  ),
  _AbgCase(
    title: 'حالة ABG #5: شابة بضيق تنفس مفاجئ وألم صدري جنبي بعد رحلة طويلة',
    ph: '7.49',
    paco2: '27',
    hco3: '21',
    pao2: '60',
    sao2: '90%',
    lactate: '1.8',
    question: 'ما هو التفسير والتشخيص المرجح؟',
    options: [
      'قلاء تنفسي حاد مع نقص أكسجة — اشتباه انصمام رئوي (PE)',
      'حماض استقلابي',
      'فشل كلوي مزمن',
    ],
    correct: 0,
    explanation: 'فرط التهوية يخفض PaCO2 ويرفع pH، ومع نقص PaO2 (60) يجب استبعاد الانصمام الرئوي فوراً بـ CTPA.',
  ),
];

class AbgInteractiveLabView extends StatefulWidget {
  const AbgInteractiveLabView({super.key});

  @override
  State<AbgInteractiveLabView> createState() => _AbgInteractiveLabViewState();
}

class _AbgInteractiveLabViewState extends State<AbgInteractiveLabView> {
  int _idx = 0;
  final Map<int, int> _answers = {};

  @override
  Widget build(BuildContext context) {
    final c = _abgCases[_idx];
    final picked = _answers[_idx];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _disclaimerBanner(),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0A192F),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kIcuGold.withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('ABG INTERACTIVE LAB',
                      style: TextStyle(
                          color: _kIcuGold,
                          fontWeight: FontWeight.w900,
                          fontSize: 12)),
                  const Spacer(),
                  Text('${_idx + 1} / ${_abgCases.length}',
                      style: const TextStyle(
                          color: Colors.white70, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 8),
              Text(c.title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _abgChip('pH', c.ph),
                  _abgChip('PaCO2', '${c.paco2} mmHg'),
                  _abgChip('HCO3', '${c.hco3} mEq/L'),
                  _abgChip('PaO2', '${c.pao2} mmHg'),
                  _abgChip('SaO2', c.sao2),
                  _abgChip('Lactate', '${c.lactate} mmol/L'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(c.question,
            style: const TextStyle(
                fontWeight: FontWeight.w900, color: _kIcuNavy, fontSize: 14)),
        const SizedBox(height: 10),
        ...List.generate(c.options.length, (i) {
          final isSel = picked == i;
          final isRight = i == c.correct;
          Color bg = Colors.white;
          Color border = const Color(0xFFCBD5E1);
          if (picked != null) {
            if (isRight) {
              bg = const Color(0xFFECFDF5);
              border = const Color(0xFF059669);
            } else if (isSel) {
              bg = const Color(0xFFFEF2F2);
              border = const Color(0xFFDC2626);
            }
          }
          return InkWell(
            onTap: () => setState(() => _answers[_idx] = i),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border, width: 1.5),
              ),
              child: Text(c.options[i],
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          );
        }),
        if (picked != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F9FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _kIcuBlue.withValues(alpha: 0.4)),
            ),
            child: Text('الشرح العلمي: ${c.explanation}',
                style: const TextStyle(fontSize: 12.5, height: 1.6)),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _idx > 0 ? () => setState(() => _idx--) : null,
                child: const Text('الحالة السابقة'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _kIcuNavy, foregroundColor: Colors.white),
                onPressed: _idx < _abgCases.length - 1
                    ? () => setState(() => _idx++)
                    : null,
                child: const Text('الحالة التالية'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _abgChip(String k, String v) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF172D4F),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kIcuBlue.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Text(k, style: const TextStyle(color: Colors.white60, fontSize: 10)),
          Text(v,
              style: const TextStyle(
                  color: _kIcuGold, fontWeight: FontWeight.w900, fontSize: 13)),
        ],
      ),
    );
  }
}

// ============================================================================
// 3. IV DRUGS & INFUSION RATE CALCULATOR
// ============================================================================
class IcuIvDrugsAndCalculatorView extends StatefulWidget {
  const IcuIvDrugsAndCalculatorView({super.key});

  @override
  State<IcuIvDrugsAndCalculatorView> createState() =>
      _IcuIvDrugsAndCalculatorViewState();
}

class _IcuIvDrugsAndCalculatorViewState
    extends State<IcuIvDrugsAndCalculatorView> {
  final _doseCtrl = TextEditingController(text: '0.1');
  final _weightCtrl = TextEditingController(text: '70');
  final _concMgCtrl = TextEditingController(text: '4'); // mg in bag
  final _bagVolCtrl = TextEditingController(text: '50'); // mL
  String _unit = 'mcg/kg/min';
  String? _calcError;
  String? _calcResult;
  String? _calcSteps;

  static const List<Map<String, String>> _drugLibrary = [
    {
      'cat': 'Vasopressors',
      'name': 'Norepinephrine (Levophed)',
      'indication': 'الخط الأول في الصدمة الإنتانية والصدمة القلبية (هدف MAP ≥ 65).',
      'mechanism': 'منبه قوي لمستقبلات Alpha-1 مع تأثير Beta-1 معتدل.',
      'monitoring': 'مراقبة خط شرياني (Arterial Line)، تروية الأطراف، ويفضل عبر قسطرة مركزية.',
      'ref': 'SSC 2021–2025 | مراجعة: 2026-12',
    },
    {
      'cat': 'Inotropes',
      'name': 'Dobutamine',
      'indication': 'الصدمة القلبية وانخفاض النتاج القلبي بعد تأمين ضغط الدم.',
      'mechanism': 'منبه Beta-1 قوي يرفع الانقباضية والنتاج القلبي.',
      'monitoring': 'مراقبة ECG المستمرة (خطر تسرع قلب/اضطراب نظم) وضغط الدم.',
      'ref': 'AHA/ESC Heart Failure | مراجعة: 2026-12',
    },
    {
      'cat': 'Sedatives',
      'name': 'Propofol',
      'indication': 'تهدئة المرضى على جهاز التنفس الصناعي (بداية سريعة وإفاقة سريعة).',
      'mechanism': 'يعزز مستقبلات GABA-A المثبطة.',
      'monitoring': 'ضغط الدم (يسبب هبوط ضغط)، الدهون الثلاثية، ومتلازمة PRIS عند الجرعات العالية الطويلة.',
      'ref': 'SCCM PADIS Guidelines | مراجعة: 2026-12',
    },
    {
      'cat': 'Analgesics',
      'name': 'Fentanyl IV',
      'indication': 'تسكين الألم الشديد في العناية المركزة (أكثر استقراراً للضغط من المورفين).',
      'mechanism': 'منبه قوي لمستقبلات Mu الأفيونية.',
      'monitoring': 'معدل التنفس، مستوى الوعي (RASS)، ووظيفة الأمعاء.',
      'ref': 'SCCM PADIS Guidelines | مراجعة: 2026-12',
    },
    {
      'cat': 'Antibiotics',
      'name': 'Meropenem / Piperacillin-Tazobactam',
      'indication': 'تغطية تجريبية واسعة الطيف في الصدمة الإنتانية وHAP/VAP.',
      'mechanism': 'تثبيط بناء الجدار الخلوي البكتيري (تعديل الجرعة حسب eGFR).',
      'monitoring': 'وظائف الكلى، مزارع الدم لتضييق الطيف (De-escalation).',
      'ref': 'IDSA / SSC Guidelines | مراجعة: 2026-12',
    },
    {
      'cat': 'Anticoagulants',
      'name': 'Unfractionated Heparin (UFH)',
      'indication': 'الانصمام الرئوي، المتلازمة التاجية، والوقاية في الفشل الكلوي الشديد.',
      'mechanism': 'ينشط Antithrombin III لتثبيط Thrombin وFactor Xa.',
      'monitoring': 'aPTT كل 6 ساعات، الصفائح الدموية (مراقبة HIT). الترياق: Protamine Sulfate.',
      'ref': 'CHEST Antithrombotic Guidelines | مراجعة: 2026-12',
    },
    {
      'cat': 'Electrolyte Replacement',
      'name': 'Potassium Chloride (KCl) IV',
      'indication': 'تعويض نقص البوتاسيوم المتوسط والشديد.',
      'mechanism': 'تعويض مباشر (ممنوع تماماً إعطاء KCl بولص سريع!).',
      'monitoring': 'معدل أقصى 10 mEq/hr طرفياً و20 mEq/hr مركزياً مع مراقبة ECG مستمرة.',
      'ref': 'Merck Manual / ICU Safety | مراجعة: 2026-12',
    },
  ];

  void _calculate() {
    final dose = double.tryParse(_doseCtrl.text.trim());
    final weight = double.tryParse(_weightCtrl.text.trim());
    final concMg = double.tryParse(_concMgCtrl.text.trim());
    final bagVol = double.tryParse(_bagVolCtrl.text.trim());

    if (dose == null || weight == null || concMg == null || bagVol == null) {
      setState(() {
        _calcError = '⚠️ يرجى إدخال أرقام صحيحة في جميع الحقول.';
        _calcResult = null;
      });
      return;
    }
    if (dose <= 0 || weight <= 1 || weight > 250 || concMg <= 0 || bagVol <= 0) {
      setState(() {
        _calcError = '⚠️ القيم خارج الحدود المنطقية الآمنة (الوزن 2–250 كغ والقيم > 0).';
        _calcResult = null;
      });
      return;
    }

    final concMcgPerMl = (concMg * 1000.0) / bagVol;
    double mlPerHr;
    String steps;
    if (_unit == 'mcg/kg/min') {
      final mcgPerHr = dose * weight * 60.0;
      mlPerHr = mcgPerHr / concMcgPerMl;
      steps =
          '1) التركيز = ($concMg mg × 1000) / $bagVol mL = ${concMcgPerMl.toStringAsFixed(1)} mcg/mL\n'
          '2) الجرعة بالساعة = $dose × $weight كغ × 60 دقيقة = ${mcgPerHr.toStringAsFixed(1)} mcg/hr\n'
          '3) معدل التسريب = ${mcgPerHr.toStringAsFixed(1)} / ${concMcgPerMl.toStringAsFixed(1)} = ${mlPerHr.toStringAsFixed(2)} mL/hr';
    } else {
      final mcgPerHr = dose * 60.0;
      mlPerHr = mcgPerHr / concMcgPerMl;
      steps =
          '1) التركيز = ${concMcgPerMl.toStringAsFixed(1)} mcg/mL\n'
          '2) الجرعة بالساعة = $dose × 60 دقيقة = ${mcgPerHr.toStringAsFixed(1)} mcg/hr\n'
          '3) معدل التسريب = ${mlPerHr.toStringAsFixed(2)} mL/hr';
    }

    setState(() {
      _calcError = null;
      _calcResult = '${mlPerHr.toStringAsFixed(2)} mL/hr';
      _calcSteps = steps;
    });
  }

  @override
  void dispose() {
    _doseCtrl.dispose();
    _weightCtrl.dispose();
    _concMgCtrl.dispose();
    _bagVolCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _disclaimerBanner(),
        const SizedBox(height: 12),
        // Calculator
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kIcuNavy.withValues(alpha: 0.2), width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Infusion Rate Calculator — حاسبة معدل التسريب الوريدي',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _kIcuNavy,
                      fontSize: 14)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _unit,
                      decoration: const InputDecoration(
                        labelText: 'وحدة الجرعة',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'mcg/kg/min', child: Text('mcg/kg/min')),
                        DropdownMenuItem(value: 'mcg/min', child: Text('mcg/min')),
                      ],
                      onChanged: (v) => setState(() => _unit = v ?? 'mcg/kg/min'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _doseCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'الجرعة المطلوبة',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _weightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'الوزن (kg)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _concMgCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'الكمية بالكيس (mg)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _bagVolCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'حجم المحلول (mL)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _calculate,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _kIcuNavy, foregroundColor: Colors.white),
                  icon: const Icon(Icons.calculate_rounded),
                  label: const Text('احسب معدل التسريب الوريدي (mL/hr)',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              if (_calcError != null) ...[
                const SizedBox(height: 8),
                Text(_calcError!,
                    style: const TextStyle(
                        color: Color(0xFFDC2626), fontWeight: FontWeight.w700)),
              ],
              if (_calcResult != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF059669)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('النتيجة: $_calcResult',
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: Color(0xFF065F46))),
                      const SizedBox(height: 6),
                      Text(_calcSteps ?? '',
                          style: const TextStyle(fontSize: 12, height: 1.5)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('دليل الفئات الدوائية الأساسية في العناية المركزة (7 فئات):',
            style: TextStyle(
                fontWeight: FontWeight.w900, color: _kIcuNavy, fontSize: 14)),
        const SizedBox(height: 10),
        ..._drugLibrary.map((d) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _kIcuNavy,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(d['cat']!,
                            style: const TextStyle(
                                color: _kIcuGold,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(d['name']!,
                            style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: _kIcuNavy,
                                fontSize: 13.5)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('• الاستطباب: ${d['indication']}',
                      style: const TextStyle(fontSize: 12, height: 1.4)),
                  Text('• الآلية: ${d['mechanism']}',
                      style: const TextStyle(fontSize: 12, height: 1.4)),
                  Text('• المراقبة: ${d['monitoring']}',
                      style: const TextStyle(fontSize: 12, height: 1.4)),
                  const SizedBox(height: 4),
                  Text('📚 ${d['ref']}',
                      style: const TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w700)),
                ],
              ),
            )),
      ],
    );
  }
}

Widget _disclaimerBanner() {
  return Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFBEB),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFF59E0B)),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.health_and_safety_rounded,
            color: Color(0xFFD97706), size: 18),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            kIcuSafetyDisclaimer,
            style: TextStyle(
                fontSize: 11,
                color: Color(0xFF78350F),
                fontWeight: FontWeight.w700,
                height: 1.45),
          ),
        ),
      ],
    ),
  );
}
