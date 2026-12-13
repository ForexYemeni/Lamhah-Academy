import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'app_core.dart';

class AppVersionInfo {
  final String version;
  final int buildNumber;
  final String apkUrl;
  final String webUrl;
  final String changelog;
  final int minBuild;
  final bool forceUpdate;

  const AppVersionInfo({
    required this.version,
    required this.buildNumber,
    required this.apkUrl,
    required this.webUrl,
    required this.changelog,
    required this.minBuild,
    required this.forceUpdate,
  });

  factory AppVersionInfo.fromJson(Map<String, dynamic> j) => AppVersionInfo(
    version: (j['version'] ?? '1.0.0').toString(),
    buildNumber: (j['build_number'] as num?)?.toInt() ?? 0,
    apkUrl: (j['apk_url'] ?? '').toString(),
    webUrl: (j['web_url'] ?? '').toString(),
    changelog: (j['changelog'] ?? '').toString(),
    minBuild: (j['min_build'] as num?)?.toInt() ?? 0,
    forceUpdate: j['force_update'] == true,
  );
}

class AppUpdater {
  /// URL to fetch version.json from. Uses versionJsonUrl() which returns
  /// the same-origin URL on web (works for preview channels and production)
  /// and falls back to the production URL on native platforms.
  static String get versionUrl => versionJsonUrl();

  /// Web download page URL. Uses downloadPageUrl() for same-origin on web.
  static String get downloadPage => downloadPageUrl();

  static const String apkFallback =
      'https://github.com/ForexYemeni/Lamhah-Academy/releases/latest';

  /// Fetch version.json with aggressive cache-busting so the user
  /// always gets the very latest manifest (no stale browser cache).
  static Future<AppVersionInfo?> fetchLatest() async {
    try {
      // Bust both browser and CDN caches: random param + no-cache headers
      final uri = Uri.parse('$versionUrl?_cb=${DateTime.now().millisecondsSinceEpoch}&r=${Random().nextInt(999999)}');
      final res = await http.get(
        uri,
        headers: const {
          'Cache-Control': 'no-cache, no-store, must-revalidate',
          'Pragma': 'no-cache',
          'Expires': '0',
        },
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      return AppVersionInfo.fromJson(jsonDecode(res.body));
    } catch (_) {
      return null;
    }
  }

  static Future<(int, AppVersionInfo?)> checkNeedsUpdate() async {
    final pkg = await PackageInfo.fromPlatform();
    final current = int.tryParse(pkg.buildNumber) ?? 0;
    final latest = await fetchLatest();
    if (latest == null) return (current, null);
    if (latest.buildNumber > current) return (current, latest);
    return (current, null);
  }

  static Future<bool> showUpdateDialog(BuildContext context, AppVersionInfo info, {bool forced = false}) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: !forced,
      builder: (c) => PopScope(
        canPop: !forced,
        child: Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors:[LamhahColors.goldDeep, LamhahColors.gold]),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: LamhahColors.gold.withValues(alpha:0.4), blurRadius: 20, offset: const Offset(0,8))],
                  ),
                  child: const Icon(Icons.download_rounded, color: Colors.white, size: 40),
                ),
                const SizedBox(height: 18),
                Text(
                  forced ? 'تحديث إجباري' : 'يتوفر تحديث جديد',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: LamhahColors.navy),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'الإصدار ${info.version}  •  build ${info.buildNumber}',
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: LamhahColors.softBlue,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    info.changelog.isEmpty ? '• تحسينات في الأداء\n• إصلاحات عامة' : info.changelog,
                    style: const TextStyle(fontSize: 13, color: LamhahColors.navy, height: 1.7),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: LamhahColors.goldDeep,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.download_rounded),
                    label: Text(
                      forced ? 'تحميل التحديث الآن' : 'تحميل التحديث',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    onPressed: () async {
                      Navigator.pop(c, true);
                      // Prefer direct APK; fall back to releases/latest
                      final target = info.apkUrl.isNotEmpty ? info.apkUrl : apkFallback;
                      await launchUrl(Uri.parse(target), mode: LaunchMode.externalApplication);
                    },
                  ),
                ),
                if (!forced) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('لاحقاً', style: TextStyle(color: Colors.black54)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return result ?? false;
  }

  static Future<bool> guardStartup(BuildContext context) async {
    final (_, info) = await checkNeedsUpdate();
    if (info == null) return true;
    final pkg = await PackageInfo.fromPlatform();
    final currentBuild = int.tryParse(pkg.buildNumber) ?? 0;
    final forced = info.forceUpdate || (info.minBuild > 0 && currentBuild < info.minBuild);
    await showUpdateDialog(context, info, forced: forced);
    if (forced) return false;
    return true;
  }
}
