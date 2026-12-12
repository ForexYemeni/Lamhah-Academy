import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_core.dart';

/// شاشة تحميل فاخرة لأكاديمية لمحة
class LamhahSplashScreen extends StatefulWidget {
  final VoidCallback onFinished;
  final Future<void> Function()? initializer;
  const LamhahSplashScreen({super.key, required this.onFinished, this.initializer});

  @override
  State<LamhahSplashScreen> createState() => _LamhahSplashScreenState();
}

class _LamhahSplashScreenState extends State<LamhahSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _orbit;
  late final AnimationController _fadeIn;
  late final AnimationController _particle;

  bool _initialized = false;
  bool _error = false;
  String _errorMsg = '';

  final List<IconData> _orbitIcons = const [
    Icons.favorite_rounded,
    Icons.psychology_rounded,
    Icons.medical_services_rounded,
    Icons.local_hospital_rounded,
    Icons.healing_rounded,
    Icons.science_rounded,
    Icons.masks_rounded,
    Icons.monitor_heart_rounded,
    Icons.vaccines_rounded,
    Icons.remove_red_eye_rounded,
    Icons.child_care_rounded,
    Icons.personal_injury_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _orbit = AnimationController(vsync: this, duration: const Duration(seconds: 14))
      ..repeat();
    _fadeIn = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    _particle = AnimationController(vsync: this, duration: const Duration(seconds: 6))
      ..repeat();
    _fadeIn.forward();
    _runInit();
  }

  Future<void> _runInit() async {
    try {
      if (widget.initializer != null) {
        await widget.initializer!();
      } else {
        await Future.delayed(const Duration(milliseconds: 2200));
      }
      if (!mounted) return;
      setState(() => _initialized = true);
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) widget.onFinished();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = true; _errorMsg = e.toString(); });
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _orbit.dispose();
    _fadeIn.dispose();
    _particle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: LamhahColors.navy,
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.2),
                    radius: 1.6,
                    colors: [
                      LamhahColors.blue.withValues(alpha: 0.35),
                      LamhahColors.navy,
                      const Color(0xFF040B1F),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _orbit,
              builder: (context, _) => CustomPaint(size: size, painter: _RingPainter(_orbit.value, _pulse.value)),
            ),
            AnimatedBuilder(
              animation: _orbit,
              builder: (context, _) => CustomPaint(size: size, painter: _OrbitPainter(_orbit.value, _orbitIcons)),
            ),
            AnimatedBuilder(
              animation: _particle,
              builder: (context, _) => CustomPaint(size: size, painter: _ParticlesPainter(_particle.value)),
            ),
            FadeTransition(
              opacity: _fadeIn,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (context, child) {
                        final glow = 0.4 + 0.3 * math.sin(_pulse.value * math.pi);
                        final scale = 1.0 + 0.04 * math.sin(_pulse.value * math.pi * 2);
                        return Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 140, height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft, end: Alignment.bottomRight,
                                colors: [LamhahColors.gold, LamhahColors.goldDeep],
                              ),
                              boxShadow: [
                                BoxShadow(color: LamhahColors.gold.withValues(alpha: glow), blurRadius: 60, spreadRadius: 4),
                                BoxShadow(color: LamhahColors.blue.withValues(alpha: 0.4), blurRadius: 24, spreadRadius: 1),
                              ],
                            ),
                            child: Stack(alignment: Alignment.center, children: [
                              Container(
                                width: 122, height: 122,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 2),
                                ),
                              ),
                              Column(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.local_hospital_rounded, size: 52, color: Colors.white),
                                const SizedBox(height: 2),
                                Text('لمحة', style: TextStyle(
                                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 0.5,
                                  shadows: [Shadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 6, offset: const Offset(0, 2))],
                                )),
                              ]),
                            ]),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 28),
                    const Text('أكاديمية لمحة', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
                    const SizedBox(height: 6),
                    ShaderMask(
                      shaderCallback: (b) => const LinearGradient(colors: [LamhahColors.gold, LamhahColors.goldDeep]).createShader(b),
                      child: const Text('المعرفة الطبية تبدأ من هنا', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.4)),
                    ),
                    const SizedBox(height: 40),
                    if (_error)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(children: [
                          const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 32),
                          const SizedBox(height: 8),
                          Text(_errorMsg.length > 120 ? 'تعذر الاتصال. يرجى التحقق من الشبكة.' : _errorMsg,
                              style: const TextStyle(color: Colors.white70, fontSize: 13), textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: () { setState(() { _error = false; _errorMsg = ''; }); _runInit(); },
                            icon: const Icon(Icons.refresh_rounded, color: LamhahColors.gold),
                            label: const Text('إعادة المحاولة', style: TextStyle(color: LamhahColors.gold)),
                          ),
                        ]),
                      )
                    else
                      Column(children: [
                        SizedBox(width: 200, child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: AnimatedBuilder(
                            animation: _orbit,
                            builder: (_, __) => LinearProgressIndicator(
                              minHeight: 4,
                              backgroundColor: Colors.white.withValues(alpha: 0.12),
                              valueColor: const AlwaysStoppedAnimation<Color>(LamhahColors.gold),
                              value: _initialized ? 1.0 : null,
                            ),
                          ),
                        )),
                        const SizedBox(height: 12),
                        Text(_initialized ? 'جاهز ✓' : 'جاري التحميل...',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12, letterSpacing: 0.5)),
                      ]),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 22, left: 0, right: 0,
              child: FadeTransition(
                opacity: _fadeIn,
                child: Center(child: Text('Lamhah Academy v1.5.1',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11, letterSpacing: 0.8, fontWeight: FontWeight.w500))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double t; final double pulse;
  _RingPainter(this.t, this.pulse);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.0;
    for (int i = 0; i < 3; i++) {
      final r = 130.0 + i * 60.0 + 12 * math.sin(t * 2 * math.pi + i);
      final a = 0.08 - i * 0.02;
      paint.color = LamhahColors.gold.withValues(alpha: a < 0 ? 0 : a);
      canvas.drawCircle(center, r * (1 + 0.01 * pulse * i), paint);
    }
    paint.color = LamhahColors.blue.withValues(alpha: 0.12); paint.strokeWidth = 1.5;
    canvas.drawCircle(center, 310, paint);
  }
  @override bool shouldRepaint(covariant _RingPainter o) => true;
}

class _OrbitPainter extends CustomPainter {
  final double t; final List<IconData> icons;
  _OrbitPainter(this.t, this.icons);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (int i = 0; i < icons.length; i++) {
      final angle = (t * 2 * math.pi) + (i * 2 * math.pi / icons.length);
      final rx = 165.0 + (i % 3) * 25.0;
      final ry = 210.0 + (i % 3) * 30.0;
      final x = center.dx + rx * math.cos(angle);
      final y = center.dy + ry * math.sin(angle);
      final a = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(angle + math.pi / 2));
      final tp = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icons[i].codePoint),
          style: TextStyle(fontSize: 20 + (i % 2) * 4.0, fontFamily: icons[i].fontFamily, package: icons[i].fontPackage,
              color: Colors.white.withValues(alpha: a.clamp(0.1, 0.7))),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    }
  }
  @override bool shouldRepaint(covariant _OrbitPainter o) => true;
}

class _ParticlesPainter extends CustomPainter {
  final double t;
  _ParticlesPainter(this.t);
  static final List<Offset> _particles = List.generate(30, (i) {
    final r = math.Random(i * 37);
    return Offset(r.nextDouble(), r.nextDouble());
  });
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (int i = 0; i < _particles.length; i++) {
      final p = _particles[i];
      final y = ((p.dy + t * 0.15) % 1.0) * size.height;
      final x = p.dx * size.width;
      final a = 0.25 + 0.35 * math.sin(t * 2 * math.pi + i);
      paint.color = LamhahColors.gold.withValues(alpha: a.clamp(0.05, 0.4));
      canvas.drawCircle(Offset(x, y), 1.0 + (i % 3) * 0.8, paint);
    }
  }
  @override bool shouldRepaint(covariant _ParticlesPainter o) => true;
}
