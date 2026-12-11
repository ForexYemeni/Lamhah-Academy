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

class _AppDownloadPageState extends State<AppDownloadPage> {
  _VersionMeta? meta;
  bool loading = true;
  bool error = false;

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
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF0b1f3a), Color(0xFF1a2e5c), Color(0xFF0a2540)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: RefreshIndicator(
              onRefresh: _load,
              color: LamhahColors.gold,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: LamhahColors.gold.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.verified_rounded, color: Colors.greenAccent, size: 14),
                            SizedBox(width: 8),
                            Text('التطبيق الرسمي لأكاديمية لمحة', style: TextStyle(color: LamhahColors.gold, fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      Container(
                        width: 120, height: 120,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [LamhahColors.gold, LamhahColors.goldDeep]),
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [BoxShadow(color: LamhahColors.gold.withValues(alpha:0.45), blurRadius: 40, offset: const Offset(0,14))],
                        ),
                        child: const Icon(Icons.school_rounded, color: Color(0xFF0b1f3a), size: 64),
                      ),
                      const SizedBox(height: 24),
                      const Text('أكاديمية لمحة', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white), textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      const Text('تعلّم اليوم… واصنع مستقبلك', style: TextStyle(fontSize: 14, color: Colors.white70), textAlign: TextAlign.center),
                      const SizedBox(height: 20),
                      if (loading)
                        const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: LamhahColors.gold))
                      else
                        _VersionCard(meta: m, error: error),
                      const SizedBox(height: 24),
                      ..._features(),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity, height: 60,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: LamhahColors.gold,
                            foregroundColor: const Color(0xFF0b1f3a),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          ),
                          icon: const Icon(Icons.android_rounded, size: 28),
                          label: Text(error ? 'تحميل آخر إصدار من GitHub' : 'تحميل APK — الإصدار ${m.version}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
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
                          color: Colors.redAccent.withValues(alpha:0.15),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.redAccent.withValues(alpha:0.4)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 22),
                            SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '⚠️ هام قبل التثبيت',
                                    style: TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.bold, height: 1.6),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'إذا كان لديك أي إصدار سابق من التطبيق، قم بحذفه تماماً أولاً ثم ثبّت هذا الإصدار. من الآن فصاعداً جميع التحديثات القادمة ستُثبَّت تلقائياً فوق التطبيق بدون حاجة للحذف.',
                                    style: TextStyle(color: Colors.redAccent, fontSize: 11.5, height: 1.6),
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
                      const Text('امسح الكود بالهاتف لتحميل التطبيق مباشرة', style: TextStyle(color: Colors.white60, fontSize: 12)),
                      const SizedBox(height: 6),
                      Text(
                        error ? 'تأكد من الاتصال بالإنترنت ثم اسحب للأسفل للتحديث' : 'التحديث يعمل تلقائياً — آخر إصدار ${m.version}',
                        style: const TextStyle(color: Colors.white38, fontSize: 11),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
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
    final items = [
      (Icons.smart_toy_rounded, 'ذكاء اصطناعي', 'مساعد تعليمي ذكي متاح 24 ساعة'),
      (Icons.video_library_rounded, 'دورات طبية', 'محتوى طبي وأكاديمي من نخبة المدربين'),
      (Icons.workspace_premium_rounded, 'شهادات معتمدة', 'شهادات إلكترونية برقم تسلسلي فريد'),
      (Icons.menu_book_rounded, 'الأطلس الطبي', 'تشريح تفاعلي + حالات سريرية'),
    ];
    return items.map((e) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha:0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha:0.08)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: LamhahColors.gold.withValues(alpha:0.15), borderRadius: BorderRadius.circular(12)),
            child: Icon(e.$1, color: LamhahColors.gold, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.$2, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 2),
            Text(e.$3, style: const TextStyle(color: Colors.white60, fontSize: 12)),
          ])),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: error ? Colors.red.withValues(alpha:0.1) : Colors.white.withValues(alpha:0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: error ? Colors.red.withValues(alpha:0.3) : Colors.white.withValues(alpha:0.12)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: (error ? Colors.red : LamhahColors.gold).withValues(alpha:0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(error ? Icons.wifi_off_rounded : Icons.new_releases_rounded, color: error ? Colors.redAccent : LamhahColors.gold, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(error ? 'تعذر التحقق من الإصدار' : 'الإصدار الأحدث', style: const TextStyle(color: Colors.white60, fontSize: 11)),
          Text(
            error ? 'اضغط الزر أدناه للذهاب إلى صفحة التحميل' : 'v${meta.version}  (${meta.buildNumber})',
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(error ? 'أو اسحب للأسفل لإعادة المحاولة' : 'بحجم ${meta.size}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ])),
        if (!error)
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Colors.green, Colors.greenAccent]), borderRadius: BorderRadius.circular(20)), child: const Text('مستقر', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
      ]),
    );
  }
}

class _QrCard extends StatelessWidget {
  final String url;
  const _QrCard({required this.url});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha:0.25), blurRadius: 24, offset: const Offset(0,12))]),
      child: Column(children: [
        QrImageView(data: url, version: QrVersions.auto, size: 170),
        const SizedBox(height: 8),
        const Text('امسح بكاميرا الهاتف', style: TextStyle(color: Colors.black54, fontSize: 11, fontWeight: FontWeight.w600)),
      ]),
    );
  }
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
