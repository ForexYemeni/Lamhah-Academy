import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'app_core.dart';

class AppDownloadPage extends StatefulWidget {
  const AppDownloadPage({super.key});

  @override
  State<AppDownloadPage> createState() => _AppDownloadPageState();
}

class _AppDownloadPageState extends State<AppDownloadPage> with TickerProviderStateMixin {
  _VersionMeta? meta;
  bool loading = true;
  bool error = false;

  late final AnimationController _heartbeatCtrl = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1200),
  )..repeat();

  late final AnimationController _ecgCtrl = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 3200),
  )..repeat();

  @override
  void dispose() {
    _heartbeatCtrl.dispose();
    _ecgCtrl.dispose();
    super.dispose();
  }

  double _pulseAt(double t, double offset) {
    final phase = ((t - offset) % 1.0);
    if (phase < 0.08) return 1.0;
    if (phase < 0.12) return 0.0;
    if (phase < 0.18) return 1.0;
    return 0.0;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Always hit the network with cache-busting to get the latest release
    const base = 'https://forexyemeni.github.io/Lamhah-Academy/version.json';
    final url = '$base?_cb=${DateTime.now().millisecondsSinceEpoch}&r=${Random().nextInt(999999)}';
    try {
      final res = await http.get(
        Uri.parse(url),
        headers: const {
          'Cache-Control': 'no-cache, no-store, must-revalidate',
          'Pragma': 'no-cache',
        },
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200 && mounted) {
        setState(() {
          meta = _VersionMeta.fromJson(jsonDecode(res.body));
          loading = false;
        });
        return;
      }
    } catch (_) {}
    // Fallback: redirect to GitHub releases page if version.json unreachable
    if (mounted) {
      setState(() {
        meta = _VersionMeta.releasesFallback();
        loading = false;
        error = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = meta ?? _VersionMeta.releasesFallback();
    const teal = Color(0xFF2DD4BF);
    const pulseRed = Color(0xFFEF4444);
    const lifeGreen = Color(0xFF10B981);
    const bgTop = Color(0xFF061528);
    const bgMid = Color(0xFF0A2A4A);
    const bgBot = Color(0xFF031224);

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [bgTop, bgMid, bgBot]),
            ),
          ),
          // Decorative medical symbols background
          Positioned(top: -80, right: -60,
            child: Icon(Icons.add_rounded, size: 320, color: teal.withValues(alpha:0.04))),
          Positioned(bottom: -100, left: -80,
            child: Icon(Icons.favorite_rounded, size: 280, color: pulseRed.withValues(alpha:0.05))),
          // Animated ECG traces
          Positioned(top: 200, left: 0, right: 0,
            child: SizedBox(height: 100, child: AnimatedBuilder(animation: _ecgCtrl,
              builder: (_, __) => CustomPaint(painter: _EcgPainter(progress: _ecgCtrl.value, color: teal.withValues(alpha:0.5)))))),
          Positioned(top: 360, left: 0, right: 0,
            child: SizedBox(height: 80, child: AnimatedBuilder(animation: _ecgCtrl,
              builder: (_, __) => CustomPaint(painter: _EcgPainter(progress: (_ecgCtrl.value + 0.4) % 1.0, color: pulseRed.withValues(alpha:0.3), strokeWidth: 1.3))))),
          SafeArea(
          child: Center(
            child: RefreshIndicator(
              onRefresh: _load,
              color: teal,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: teal.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: teal.withValues(alpha: 0.45)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedBuilder(animation: _heartbeatCtrl, builder: (_, __) {
                              final t = _heartbeatCtrl.value;
                              final scale = 1.0 + 0.35 * (_pulseAt(t, 0.0) + _pulseAt(t, 0.18));
                              return Transform.scale(scale: scale, child: const Icon(Icons.favorite_rounded, color: pulseRed, size: 14));
                            }),
                            const SizedBox(width: 8),
                            const Text('أكاديمية لمحة الطبية  •  التطبيق الرسمي', style: TextStyle(color: teal, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 30),
                      AnimatedBuilder(animation: _heartbeatCtrl, builder: (_, __) {
                        final t = _heartbeatCtrl.value;
                        final beat = 1.0 + 0.10 * (_pulseAt(t, 0.0) + _pulseAt(t, 0.18));
                        return Transform.scale(scale: beat, child: Container(
                          width: 130, height: 130,
                          decoration: BoxDecoration(shape: BoxShape.circle,
                            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                              colors: [teal, lifeGreen, Color(0xFF0D9488)]),
                            boxShadow: [
                              BoxShadow(color: teal.withValues(alpha:0.4), blurRadius: 40, offset: const Offset(0,14)),
                              BoxShadow(color: pulseRed.withValues(alpha:0.2), blurRadius: 60, offset: const Offset(0,6)),
                            ]),
                          child: Stack(alignment: Alignment.center, children: [
                            Container(width: 110, height: 110, decoration: BoxDecoration(shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withValues(alpha:0.25), width: 1.5))),
                            const Icon(Icons.medical_services_rounded, color: Colors.white, size: 58),
                            const Positioned(bottom: 12, right: 14,
                              child: Icon(Icons.favorite_rounded, color: Color(0xFFEF4444), size: 22)),
                          ]),
                        ));
                      }),
                      const SizedBox(height: 26),
                      const Text('أكاديمية لمحة', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5), textAlign: TextAlign.center),
                      const SizedBox(height: 6),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(width: 28, height: 2, color: teal.withValues(alpha:0.6)),
                        const SizedBox(width: 10),
                        const Text('تعلّم الطب… واصنع مستقبلاً صحياً', style: TextStyle(fontSize: 14, color: Colors.white70, fontWeight: FontWeight.w500)),
                        const SizedBox(width: 10),
                        Container(width: 28, height: 2, color: teal.withValues(alpha:0.6)),
                      ]),
                      const SizedBox(height: 20),
                      if (loading)
                        const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: LamhahColors.gold))
                      else
                        _VersionCard(meta: m, error: error),
                      const SizedBox(height: 24),
                      ..._features(),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity, height: 62,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: teal,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          ),
                          icon: const Icon(Icons.android_rounded, size: 28),
                          label: Text(error ? 'تحميل آخر إصدار' : 'تحميل التطبيق  •  الإصدار ${m.version}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, letterSpacing: 0.2)),
                          onPressed: () => _openUrl(m.apkUrl),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity, height: 50,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white38),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.open_in_browser_rounded, size: 22),
                          label: const Text('فتح النسخة على المتصفح', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          onPressed: () => _openUrl(m.webUrl),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Install notice banner
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: pulseRed.withValues(alpha:0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: pulseRed.withValues(alpha:0.35)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedBuilder(animation: _heartbeatCtrl, builder: (_, __) {
                              final s = 1.0 + 0.15 * _pulseAt(_heartbeatCtrl.value, 0.5);
                              return Transform.scale(scale: s, child: const Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 22));
                            }),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '⚠️ تنبيه قبل التثبيت',
                                    style: TextStyle(color: pulseRed, fontSize: 13, fontWeight: FontWeight.bold, height: 1.6),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'إذا كان لديك أي إصدار سابق من التطبيق، قم بحذفه أولاً ثم ثبّت هذا الإصدار. جميع التحديثات القادمة ستُثبَّت تلقائياً فوق التطبيق بدون حاجة للحذف.',
                                    style: const TextStyle(color: Color(0xFFFFCFCF), fontSize: 11.5, height: 1.6),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      _QrCard(url: m.apkUrl),
                      const SizedBox(height: 18),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.qr_code_2_rounded, color: teal.withValues(alpha:0.7), size: 14),
                        const SizedBox(width: 6),
                        const Text('امسح الكود بالهاتف لتحميل التطبيق مباشرة', style: TextStyle(color: Colors.white60, fontSize: 12)),
                      ]),
                      const SizedBox(height: 8),
                      Text(
                        error ? 'تأكد من الاتصال بالإنترنت ثم اسحب للأسفل للتحديث' : 'نظام التحديث التلقائي مفعل  •  آخر إصدار ${m.version}',
                        style: TextStyle(color: Colors.white.withValues(alpha:0.35), fontSize: 11),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح الرابط، يرجى نسخه يدوياً')),
        );
      }
    }
  }

  List<Widget> _features() {
    const teal = Color(0xFF2DD4BF);
    const gold = LamhahColors.gold;
    const pulse = Color(0xFFEF4444);
    const life = Color(0xFF10B981);
    final items = [
      (Icons.smart_toy_rounded, 'ذكاء اصطناعي طبي', 'مساعد ذكي للإجابة عن استفساراتك الطبية 24/7', teal),
      (Icons.video_library_rounded, 'محاضرات فيديو نقية', 'محتوى فيديو بدقة عالية يعمل داخل التطبيق بدون خروج', gold),
      (Icons.workspace_premium_rounded, 'شهادات معتمدة', 'شهادات إلكترونية برقم تسلسلي فريد بعد كل دورة', life),
      (Icons.medical_information_rounded, 'الأطلس والحالات', 'تشريح تفاعلي موسوعي + حالات سريرية عملية', pulse),
    ];
    return items.map((e) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha:0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: e.$4.withValues(alpha:0.25)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: e.$4.withValues(alpha:0.15), borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: e.$4.withValues(alpha:0.3), blurRadius: 8, offset: const Offset(0,2))]),
            child: Icon(e.$1, color: e.$4, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.$2, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 3),
            Text(e.$3, style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.4)),
          ])),
          Icon(Icons.chevron_left_rounded, color: Colors.white.withValues(alpha:0.3), size: 20),
        ]),
      ),
    )).toList();
  }
}

class _VersionCard extends StatelessWidget {
  final _VersionMeta meta;
  final bool error;
  const _VersionCard({required this.meta, required this.error});

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF2DD4BF);
    const life = Color(0xFF10B981);
    final accent = error ? const Color(0xFFEF4444) : teal;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha:0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha:0.35)),
        boxShadow: [BoxShadow(color: accent.withValues(alpha:0.1), blurRadius: 20, offset: const Offset(0,8))],
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: accent.withValues(alpha:0.15), borderRadius: BorderRadius.circular(12)),
          child: Icon(error ? Icons.wifi_off_rounded : Icons.health_and_safety_rounded, color: accent, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(error ? 'تعذر التحقق من الإصدار' : 'الإصدار الأحدث', style: const TextStyle(color: Colors.white60, fontSize: 11)),
          Text(
            error ? 'صفحة التحميل' : 'v${meta.version}  •  بناء ${meta.buildNumber}',
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(error ? 'تحقق من الاتصال ثم أعد المحاولة' : 'بحجم ${meta.size}  •  موقّع ومستقر', style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ])),
        if (!error)
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(gradient: const LinearGradient(colors: [life, Color(0xFF34D399)]), borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: life.withValues(alpha:0.4), blurRadius: 8)]), child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.verified_rounded, color: Colors.white, size: 12),
            SizedBox(width: 4),
            Text('مستقر', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
          ])),
      ]),
    );
  }
}

class _QrCard extends StatelessWidget {
  final String url;
  const _QrCard({required this.url});
  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF2DD4BF);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(color: teal.withValues(alpha:0.25), blurRadius: 30, offset: const Offset(0,12)),
          BoxShadow(color: Colors.black.withValues(alpha:0.15), blurRadius: 20, offset: const Offset(0,8)),
        ]),
      child: Column(children: [
        Stack(alignment: Alignment.center, children: [
          QrImageView(data: url, version: QrVersions.auto, size: 170,
            eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF061528)),
            dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Color(0xFF061528))),
          Container(padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF061528), width: 2),
              boxShadow: [BoxShadow(color: teal.withValues(alpha:0.4), blurRadius: 12)]),
            child: const Icon(Icons.medical_services_rounded, color: Color(0xFFEF4444), size: 28)),
        ]),
        const SizedBox(height: 10),
        const Text('امسح بكاميرا الهاتف', style: TextStyle(color: Colors.black54, fontSize: 11, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _EcgPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;
  _EcgPainter({required this.progress, required this.color, this.strokeWidth = 1.8});

  static double _fastSin(double v) {
    // Taylor series approximation for sine - good enough for ECG waveform
    return v - v*v*v/6 + v*v*v*v*v/120;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final glow = Paint()
      ..color = color.withValues(alpha:0.2)
      ..strokeWidth = strokeWidth + 4
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final w = size.width;
    final h = size.height;
    final mid = h * 0.65;
    final segLen = w * 0.18;
    const pi = 3.141592653589793;

    path.moveTo(0, mid);
    for (double x = 0; x <= w; x += 1.5) {
      final rel = ((x - w * progress) % segLen + segLen) % segLen;
      double y = mid;
      if (rel < 2) {
        y = mid - 6 * _fastSin(rel / 2 * pi);
      } else if (rel >= 10 && rel < 13) {
        y = mid + 6 * ((rel - 10) / 3);
      } else if (rel >= 13 && rel < 17) {
        y = mid - (h * 0.55) * _fastSin((rel - 13) / 4 * pi);
      } else if (rel >= 17 && rel < 21) {
        y = mid + 18 * _fastSin((rel - 17) / 4 * pi);
      } else if (rel >= 28 && rel < 42) {
        y = mid - 14 * _fastSin((rel - 28) / 14 * pi);
      }
      path.lineTo(x, y);
    }

    canvas.drawPath(path, glow);
    canvas.drawPath(path, paint);
    final cx = (w * progress) % w;
    canvas.drawCircle(Offset(cx, mid), 3, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _EcgPainter old) => old.progress != progress;
}

class _VersionMeta {
  final String version;
  final int buildNumber;
  final String apkUrl;
  final String webUrl;
  final String size;
  const _VersionMeta({required this.version, required this.buildNumber, required this.apkUrl, required this.webUrl, required this.size});
  factory _VersionMeta.fromJson(Map<String, dynamic> j) => _VersionMeta(
    version: (j['version'] ?? '').toString().isEmpty ? '—' : (j['version'] ?? '').toString(),
    buildNumber: (j['build_number'] as num?)?.toInt() ?? 0,
    apkUrl: (j['apk_url'] ?? 'https://github.com/ForexYemeni/Lamhah-Academy/releases/latest').toString(),
    webUrl: (j['web_url'] ?? 'https://forexyemeni.github.io/Lamhah-Academy/').toString(),
    size: (j['apk_size_mb'] != null) ? '${j['apk_size_mb']} MB' : '—',
  );
  /// Fallback when version.json is unreachable: point user directly to GitHub Releases
  factory _VersionMeta.releasesFallback() => const _VersionMeta(
    version: 'الأحدث',
    buildNumber: 0,
    apkUrl: 'https://github.com/ForexYemeni/Lamhah-Academy/releases/latest',
    webUrl: 'https://forexyemeni.github.io/Lamhah-Academy/',
    size: '—',
  );
}
