import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// ============================================================================
/// LAMHAH ACADEMY — CPR LIVE LAB (V2)
/// Cardiac monitor (10 rhythms) + Virtual AED + Compression trainer +
/// Team roles + Drug timer (Epinephrine q3-5min) + 2-min cycle timer.
/// Royal Navy (#0A1628) + Gold (#D4AF37) + White | 100% Arabic RTL
/// ============================================================================
class LamhahLiveCprLabWidget extends StatefulWidget {
  const LamhahLiveCprLabWidget({super.key});

  @override
  State<LamhahLiveCprLabWidget> createState() => _LamhahLiveCprLabWidgetState();
}

class _LamhahLiveCprLabWidgetState extends State<LamhahLiveCprLabWidget>
    with TickerProviderStateMixin {
  static const Color _navy = Color(0xFF0A1628);
  static const Color _navySoft = Color(0xFF13294B);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _bg = Color(0xFFF8FAFC);

  late final AnimationController _ecgAnim;

  // Monitor state
  int _selectedRhythm = 3; // VF default

  // AED state
  bool _aedPower = false;
  bool _aedPads = false;
  bool _aedAnalyzed = false;
  String _aedStatus = 'اضغط تشغيل (Power) لبدء جهاز AED الافتراضي.';

  // Compression trainer state
  final List<DateTime> _tapTimes = [];
  int _measuredCpm = 0;
  int _compressionCount = 0;

  // Team roles state
  String _selectedRole = 'قائد الفريق (Team Leader)';

  // Drug timer (Epinephrine q3-5min) + 2-min cycle timer
  Timer? _drugTimer;
  Timer? _cycleTimer;
  int _epiCountdown = 0; // seconds remaining
  int _epiDoses = 0;
  int _cycleCountdown = 0; // seconds remaining
  bool _labRunning = false;

  static const _rhythms = [
    (name: 'Normal Sinus Rhythm', hr: 78, bp: '120/78', spo2: 99, etco2: 38, pulse: true, shockable: false, mode: 'nsr'),
    (name: 'Sinus Bradycardia', hr: 44, bp: '86/54', spo2: 96, etco2: 35, pulse: true, shockable: false, mode: 'nsr'),
    (name: 'Sinus Tachycardia', hr: 132, bp: '108/68', spo2: 97, etco2: 32, pulse: true, shockable: false, mode: 'nsr'),
    (name: 'Ventricular Fibrillation (VF)', hr: 0, bp: '0/0', spo2: 72, etco2: 12, pulse: false, shockable: true, mode: 'vf'),
    (name: 'Pulseless VT (pVT)', hr: 190, bp: '0/0', spo2: 74, etco2: 14, pulse: false, shockable: true, mode: 'vt'),
    (name: 'Asystole', hr: 0, bp: '0/0', spo2: 68, etco2: 8, pulse: false, shockable: false, mode: 'flat'),
    (name: 'PEA (لا يوجد نبض رغم الموجة!)', hr: 88, bp: '0/0', spo2: 75, etco2: 11, pulse: false, shockable: false, mode: 'nsr'),
    (name: 'Atrial Fibrillation', hr: 126, bp: '112/70', spo2: 96, etco2: 36, pulse: true, shockable: false, mode: 'nsr'),
    (name: 'SVT', hr: 178, bp: '94/60', spo2: 95, etco2: 33, pulse: true, shockable: false, mode: 'nsr'),
    (name: 'Organized Rhythm (ROSC)', hr: 92, bp: '104/66', spo2: 95, etco2: 41, pulse: true, shockable: false, mode: 'nsr'),
  ];

  static const _teamRoles = {
    'قائد الفريق (Team Leader)': 'يوزع الأدوار، يراقب جودة CPR، يتخذ قرارات ACLS، ويضمن التواصل المغلق (Closed-Loop).',
    'الضاغط (Compressor)': 'ينفذ 100-120 ضغطة/دقيقة بعمق 5-6 سم وارتداد كامل، ويتبدل كل دقيقتين.',
    'إدارة مجرى الهواء (Airway)': 'يفتح مجرى الهواء، يهوّي بـ BVM (30:2 أو نفس كل 6 ثوانٍ بعد ETT) ويراقب EtCO2.',
    'مشغل AED / Monitor': 'يضع الأقطاب، يحلل النظم كل دقيقتين، يضمن الأمان (Clear!) ويعطي الصدمة عند اللزوم.',
    'الوريد والأدوية (IV/IO)': 'يفتح IV/IO ويجهز Epinephrine وAmiodarone ويدفع 20 mL ملحي بعد كل جرعة.',
    'المسجل (Recorder)': 'يضبط المؤقت كل دقيقتين ويوثق أوقات الصدمات والأدوية والـ Hs & Ts.',
  };

  @override
  void initState() {
    super.initState();
    _ecgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _ecgAnim.dispose();
    _drugTimer?.cancel();
    _cycleTimer?.cancel();
    super.dispose();
  }

  void _recordCompressionTap() {
    final now = DateTime.now();
    setState(() {
      _compressionCount++;
      _tapTimes.add(now);
      _tapTimes.removeWhere((t) => now.difference(t).inSeconds > 5);
      if (_tapTimes.length >= 2) {
        final spanMs =
            _tapTimes.last.difference(_tapTimes.first).inMilliseconds;
        if (spanMs > 0) {
          _measuredCpm = (((_tapTimes.length - 1) * 60000) / spanMs).round();
        }
      }
    });
  }

  void _startLabTimers() {
    _drugTimer?.cancel();
    _cycleTimer?.cancel();
    setState(() {
      _labRunning = true;
      _epiCountdown = 180; // 3 minutes
      _epiDoses = 0;
      _cycleCountdown = 120; // 2 minutes
    });
    _drugTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (_epiCountdown > 0) {
          _epiCountdown--;
        } else {
          _epiCountdown = 180;
          _epiDoses++;
        }
      });
    });
    _cycleTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (_cycleCountdown > 0) {
          _cycleCountdown--;
        } else {
          _cycleCountdown = 120;
        }
      });
    });
  }

  void _stopLabTimers() {
    _drugTimer?.cancel();
    _cycleTimer?.cancel();
    setState(() => _labRunning = false);
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final r = _rhythms[_selectedRhythm];
    final cpmGood = _measuredCpm >= 100 && _measuredCpm <= 120;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        // 1. Live Cardiac Monitor
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF050B14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold, width: 1.6),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.monitor_heart_rounded,
                      color: _gold, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      r.name,
                      style: const TextStyle(
                          color: _gold,
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: r.pulse
                          ? const Color(0xFF10B981).withValues(alpha: 0.25)
                          : const Color(0xFFEF4444).withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      r.pulse ? 'النبض: موجود ✓' : 'النبض: غائب ✕',
                      style: TextStyle(
                        color: r.pulse
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFFFCA5A5),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 46,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _ecgAnim,
                  builder: (_, __) => CustomPaint(
                    painter: _CprEcgPainter(
                      phase: _ecgAnim.value,
                      mode: r.mode,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _mStat('HR', '${r.hr}', const Color(0xFF22C55E)),
                  _mStat('BP', r.bp, const Color(0xFFF59E0B)),
                  _mStat('SpO2', '${r.spo2}%', const Color(0xFF38BDF8)),
                  _mStat('EtCO2', '${r.etco2}', const Color(0xFFEAB308)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Rhythm selector (10 rhythms)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(_rhythms.length, (i) {
              final sel = _selectedRhythm == i;
              return Padding(
                padding: const EdgeInsets.only(left: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() {
                    _selectedRhythm = i;
                    _aedAnalyzed = false;
                    _aedStatus = 'تم تغيير النظم — أعد التحليل بجهاز AED.';
                  }),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: sel ? _navy : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: sel ? _gold : Colors.black12),
                    ),
                    child: Text(
                      _rhythms[i].name,
                      style: TextStyle(
                        color: sel ? _gold : _navy,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 14),
        // 2. Virtual AED Simulator
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: _gold.withValues(alpha: 0.65)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'محاكي جهاز مزيل الرجفان الآلي (Virtual AED)',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _navy,
                      fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(_aedStatus,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _navySoft)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: () => setState(() {
                        _aedPower = true;
                        _aedStatus =
                            'الجهاز يعمل ✓ — الخطوة التالية: إلصاق الأقطاب على الصدر.';
                      }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            _aedPower ? const Color(0xFF10B981) : _navy,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('1. تشغيل Power'),
                    ),
                    ElevatedButton(
                      onPressed: !_aedPower
                          ? null
                          : () => setState(() {
                                _aedPads = true;
                                _aedStatus =
                                    'تم لصق الأقطاب ✓ — اضغط تحليل النظم (Analyze) دون لمس المريض.';
                              }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            _aedPads ? const Color(0xFF10B981) : _navySoft,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('2. إلصاق الأقطاب'),
                    ),
                    ElevatedButton(
                      onPressed: !_aedPads
                          ? null
                          : () => setState(() {
                                _aedAnalyzed = true;
                                _aedStatus = r.shockable
                                    ? '⚡ SHOCK ADVISED (${r.name}) — تأكد من ابتعاد الجميع (Clear!) واضغط Shock.'
                                    : '✕ NO SHOCK ADVISED (${r.name}) — الصدمة ممنوعة! استأنف CPR فوراً.';
                              }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _gold,
                        foregroundColor: _navy,
                      ),
                      child: const Text('3. تحليل Analyze'),
                    ),
                    ElevatedButton(
                      onPressed: (!_aedAnalyzed || !r.shockable)
                          ? null
                          : () => setState(() {
                                _selectedRhythm = 9; // ROSC
                                _aedAnalyzed = false;
                                _aedStatus =
                                    '✓ تم إعطاء الصدمة بأمان! استأنف الضغطات الصدرية فوراً لمدة دقيقتين.';
                              }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('4. صدمة SHOCK ⚡'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // 3. Chest Compression Trainer
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: _navy.withValues(alpha: 0.2)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                const Text(
                  'مدرب جودة الضغطات الصدرية (الهدف: 100-120 ضغطة/دقيقة)',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _navy,
                      fontSize: 13.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'السرعة الحالية: $_measuredCpm / دقيقة • عدد الضغطات: $_compressionCount',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: _measuredCpm == 0
                        ? Colors.black54
                        : cpmGood
                            ? const Color(0xFF047857)
                            : const Color(0xFFDC2626),
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _recordCompressionTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _navy,
                    foregroundColor: _gold,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.favorite_rounded),
                  label: const Text('اضغط بإيقاع منتظم (Chest Compression)',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // 4. Drug timer + 2-min cycle timer
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: _gold.withValues(alpha: 0.65)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'مؤقت الأدوية ودورة الدقيقتين (Drug & Cycle Timers)',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _navy,
                      fontSize: 13.5),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _navy,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            const Text('الإبينفرين (كل 3 دقائق)',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 11)),
                            const SizedBox(height: 4),
                            Text(_fmt(_epiCountdown),
                                style: const TextStyle(
                                    color: _gold,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 22)),
                            Text('الجرعات: $_epiDoses',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _navySoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            const Text('دورة الدقيقتين (تبديل الضاغط)',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 11)),
                            const SizedBox(height: 4),
                            Text(_fmt(_cycleCountdown),
                                style: const TextStyle(
                                    color: _gold,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 22)),
                            const Text('تحليل النظم عند الصفر',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _startLabTimers,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: _navy,
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('بدء المؤقتات',
                            style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _stopLabTimers,
                        icon: const Icon(Icons.stop_rounded),
                        label: const Text('إيقاف',
                            style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ),
                if (_labRunning)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'المؤقتات تعمل — تابع دورة الدقيقتين وجرعات الإبينفرين كل 3 دقائق.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, color: Colors.black54),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // 5. Resuscitation Team Roles
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('محاكي أدوار فريق الإنعاش (Resuscitation Team):',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _navy,
                        fontSize: 13.5)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _teamRoles.keys.map((role) {
                    final sel = _selectedRole == role;
                    return InkWell(
                      onTap: () => setState(() => _selectedRole = role),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: sel ? _navy : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          role,
                          style: TextStyle(
                            color: sel ? _gold : _navy,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Text(
                  _teamRoles[_selectedRole] ?? '',
                  style: const TextStyle(fontSize: 12.5, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _mStat(String k, String v, Color c) => Column(
        children: [
          Text(k, style: TextStyle(color: c, fontSize: 10.5, fontWeight: FontWeight.w800)),
          Text(v, style: TextStyle(color: c, fontSize: 15, fontWeight: FontWeight.w900)),
        ],
      );
}

class _CprEcgPainter extends CustomPainter {
  final double phase;
  final String mode;

  _CprEcgPainter({required this.phase, required this.mode});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = mode == 'vf' || mode == 'vt'
          ? const Color(0xFFEF4444)
          : const Color(0xFF22C55E)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    final midY = size.height * 0.55;
    for (double x = 0; x <= size.width; x += 2) {
      double y = midY;
      if (mode == 'flat') {
        y = midY;
      } else if (mode == 'vf') {
        y = midY +
            math.sin((x * 0.14) + phase * 18) * 10 +
            math.cos((x * 0.27) + phase * 11) * 6;
      } else if (mode == 'vt') {
        y = midY + math.sin((x * 0.18) + phase * 20) * 16;
      } else {
        final t = ((x / size.width) * 3.0 + phase) % 1.0;
        if (t > 0.15 && t < 0.22) {
          y -= math.sin((t - 0.15) / 0.07 * math.pi) * 6;
        } else if (t >= 0.30 && t < 0.34) {
          y += 5;
        } else if (t >= 0.34 && t < 0.40) {
          y -= 20;
        } else if (t >= 0.40 && t < 0.45) {
          y += 8;
        } else if (t >= 0.55 && t < 0.72) {
          y -= math.sin((t - 0.55) / 0.17 * math.pi) * 9;
        }
      }
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CprEcgPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.mode != mode;
}
