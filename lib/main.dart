import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_core.dart';
import 'core/app_download_page.dart';
import 'core/splash_screen.dart';
import 'core/translation_and_settings_service.dart';
import 'core/web_entry.dart';
import 'features/auth/auth_pages.dart';
import 'features/certificates/verify_certificate_page.dart';

/// Extracts ?code= from a /verify deep link (path or hash form).
String? _extractVerifyCode(String name) {
  try {
    final lower = name.toLowerCase();
    final isVerify = lower.startsWith('/verify') ||
        lower.contains('#/verify') ||
        lower.endsWith('/verify');
    if (!isVerify) return null;
    final qIndex = name.indexOf('?');
    if (qIndex < 0) return null;
    final uri = Uri(query: name.substring(qIndex + 1));
    return uri.queryParameters['code'];
  } catch (_) {
    return null;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Flutter Web: enable the path URL strategy + rewrite legacy '#/route'
  // bookmarks, so public deep links (/verify?code=..., /download) actually
  // reach the router (no-op on mobile/desktop).
  bootstrapWebEntry();

  if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    runApp(const LamhahApp(configError: true));
    return;
  }

  try {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseKey,
      debug: false,
    );
    await AcademyTranslationService.instance.init();
    runApp(const LamhahApp());
  } catch (e) {
    print('Supabase init error: $e');
    runApp(const LamhahApp(configError: true));
  }
}

class LamhahApp extends StatelessWidget {
  final bool configError;

  static const navy = LamhahColors.navy;
  static const blue = LamhahColors.blue;
  static const gold = LamhahColors.gold;

  const LamhahApp({super.key, this.configError = false});

  @override
  Widget build(BuildContext context) {
    final trSvc = AcademyTranslationService.instance;
    return ValueListenableBuilder<Locale>(
      valueListenable: trSvc.locale,
      builder: (context, activeLocale, _) {
        final isEn = activeLocale.languageCode == 'en';
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: isEn ? 'Lamhah Medical Academy' : 'أكاديمية لمحة',
          locale: activeLocale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildLamhahTheme(),
          builder: (context, child) {
            return Directionality(
              textDirection: isEn ? TextDirection.ltr : TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            );
          },
      onGenerateRoute: (settings) {
        final name = settings.name ?? '';
        if (name == '/download' || name.endsWith('/download')) {
          // The APK download page is for signed-in users only (admin request:
          // it must never appear before login, wherever it is opened from).
          if (supabase.auth.currentSession == null) {
            return MaterialPageRoute(builder: (_) => const AuthGate(), settings: settings);
          }
          return MaterialPageRoute(builder: (_) => const AppDownloadPage(), settings: settings);
        }
        // Lamhah 2.0: public certificate verification deep link —
        // https://lamhaacademy.web.app/verify?code=LMH-... (no login needed).
        final verifyCode = _extractVerifyCode(name);
        if (verifyCode != null && verifyCode.isNotEmpty) {
          return MaterialPageRoute(
            builder: (_) => VerifyCertificatePage(initialCode: verifyCode),
            settings: settings,
          );
        }
        return null;
      },
      // Explicit initial route for web deep links — deterministic even if
      // the engine's defaultRouteName was captured before the path URL
      // strategy became active (null on mobile → normal behavior).
          initialRoute: configError ? null : webInitialRoute(),
          home: configError ? const ErrorPage() : const _SplashGate(),
        );
      },
    );
  }
}

class _SplashGate extends StatefulWidget {
  const _SplashGate();
  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  @override
  void initState() {
    super.initState();
    // Refresh platform config in background without blocking first render.
    PlatformConfig.instance.refresh().timeout(const Duration(seconds: 6)).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    return const AuthGate();
  }
}

class ErrorPage extends StatelessWidget {
  const ErrorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_rounded, size: 54, color: Colors.redAccent),
                    SizedBox(height: 14),
                    Text('تعذر تهيئة الاتصال بقاعدة البيانات', textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                    SizedBox(height: 8),
                    Text('يرجى التأكد من تمرير متغيرات SUPABASE_URL و SUPABASE_PUBLISHABLE_KEY عبر --dart-define في إعدادات البناء (GitHub Actions).',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
