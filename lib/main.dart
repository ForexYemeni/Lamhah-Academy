import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_core.dart';
import 'core/deferred_page_loader.dart';
import 'core/luxury_shimmer_and_prefetch.dart';
import 'core/perf_cache.dart';
import 'core/translation_and_settings_service.dart';
import 'core/typography_service.dart';
import 'core/app_download_page.dart' deferred as app_download_lib;
import 'core/splash_screen.dart';
import 'core/web_entry.dart';
import 'features/auth/auth_pages.dart';
import 'features/auth/password_recovery.dart';
import 'features/certificates/verify_certificate_page.dart' deferred as verify_cert_lib;
import 'features/courses/course_deep_link_page.dart' deferred as course_deep_link_lib;
import 'features/drugs/drug_guide_page.dart' deferred as drug_guide_lib;
import 'features/portfolio/public_portfolio_page.dart' deferred as public_portfolio_lib;

/// Extracts <slug> from a `/p/<slug>` public portfolio deep link (path or hash form).
String? _extractPortfolioSlug(String name) {
  try {
    final cleaned = name.replaceFirst('/#', '');
    final match = RegExp(r'(?:^|/)p/([^/?#]+)').firstMatch(cleaned);
    if (match != null) {
      return Uri.decodeComponent(match.group(1)!).trim();
    }
    return null;
  } catch (_) {
    return null;
  }
}

/// Extracts <slug> from a `/course/<slug>` deep link (path or hash form).
String? _extractCourseSlug(String name) {
  try {
    var clean = name.trim();
    final hashIdx = clean.indexOf('#');
    if (hashIdx >= 0) {
      clean = clean.substring(hashIdx + 1);
    }
    final qIdx = clean.indexOf('?');
    if (qIdx >= 0) {
      clean = clean.substring(0, qIdx);
    }
    if (clean.startsWith('/course/')) {
      final slug = clean.substring('/course/'.length).replaceAll(RegExp(r'^/+|/+$'), '');
      if (slug.isNotEmpty) return slug;
    }
    return null;
  } catch (_) {
    return null;
  }
}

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

  // Capture recovery intent before Supabase can consume and remove auth tokens
  // from the browser URL. The auth event is still required to enable the form.
  final initialRecoveryLink = PasswordRecoveryLink.fromUri(webCurrentUri());

  // Flutter Web: enable the path URL strategy + rewrite legacy '#/route'
  // bookmarks, so public deep links (/verify?code=..., /download) actually
  // reach the router (no-op on mobile/desktop).
  bootstrapWebEntry();

  if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    runApp(const LamhahApp(configError: true));
    return;
  }

  try {
    await Future.wait([
      Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseKey,
        debug: false,
      ),
      LamhahPerfCache.instance.initPersistent(),
      LamhahTypographyService.instance
          .init()
          .timeout(const Duration(milliseconds: 400), onTimeout: () {}),
      AcademyTranslationService.instance
          .init()
          .timeout(const Duration(milliseconds: 400), onTimeout: () {}),
    ]);
    LamhahPerfCache.instance.ensureAuthBound(supabase);
    LamhahSmartPrefetcher.instance.schedulePrefetch();
    runApp(LamhahApp(initialRecoveryLink: initialRecoveryLink));
  } catch (e) {
    print('Supabase init error: $e');
    runApp(const LamhahApp(configError: true));
  }
}

class LamhahApp extends StatelessWidget {
  final bool configError;
  final PasswordRecoveryLink initialRecoveryLink;

  static const navy = LamhahColors.navy;
  static const blue = LamhahColors.blue;
  static const gold = LamhahColors.gold;

  const LamhahApp({super.key, this.configError = false,
    this.initialRecoveryLink = const PasswordRecoveryLink.none()});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Locale>(
        valueListenable: AcademyTranslationService.instance.locale,
        builder: (context, activeLocale, _) => _buildApp(context, activeLocale),
      );

  Widget _buildApp(BuildContext context, Locale activeLocale) {
    final isEn = activeLocale.languageCode == 'en';
    return ValueListenableBuilder<String>(
      valueListenable: LamhahTypographyService.instance.fontFamilyNotifier,
      builder: (context, activeFont, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: isEn ? 'Lamhah Medical Academy' : 'أكاديمية لمحة',
        locale: activeLocale,
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: buildLamhahTheme(fontFamily: activeFont).copyWith(
          actionIconTheme: ActionIconThemeData(
            backButtonIconBuilder: (context) => const Icon(
              Icons.arrow_back_rounded,
              size: 22,
            ),
          ),
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: _InstantPageTransitionsBuilder(),
              TargetPlatform.iOS: _InstantPageTransitionsBuilder(),
              TargetPlatform.linux: _InstantPageTransitionsBuilder(),
              TargetPlatform.macOS: _InstantPageTransitionsBuilder(),
              TargetPlatform.windows: _InstantPageTransitionsBuilder(),
            },
          ),
        ),
      builder: (context, child) {
        return Directionality(
          textDirection: isEn ? TextDirection.ltr : TextDirection.rtl,
          child: DefaultTextStyle.merge(
            style: TextStyle(
              fontFamily: activeFont,
              fontFamilyFallback: const [
                'Cairo',
                'Tajawal',
                'IBMPlexSansArabic',
                'Almarai',
                'sans-serif',
              ],
            ),
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      onGenerateRoute: (settings) {
        final name = settings.name ?? '';
        if (!configError && (isPasswordRecoveryRoute(name) ||
            PasswordRecoveryLink.fromUri(Uri.tryParse(name)).isRecovery)) {
          final link = initialRecoveryLink.isRecovery
              ? initialRecoveryLink
              : PasswordRecoveryLink.fromUri(Uri.tryParse(name));
          return MaterialPageRoute(
            builder: (_) => AuthGate(initialRecoveryLink: link.isRecovery ? link : const PasswordRecoveryLink.route()),
            settings: settings,
          );
        }
        if (name == '/download' || name.endsWith('/download')) {
          // The APK download page is for signed-in users only (admin request:
          // it must never appear before login, wherever it is opened from).
          if (supabase.auth.currentSession == null) {
            return MaterialPageRoute(builder: (_) => const AuthGate(), settings: settings);
          }
          return MaterialPageRoute(
            builder: (_) => DeferredPageLoader(
              loadLibrary: app_download_lib.loadLibrary,
              builder: () => app_download_lib.AppDownloadPage(),
              title: 'جاري تحميل صفحة التطبيق...',
            ),
            settings: settings,
          );
        }
        // Lamhah 2.0: public certificate verification deep link —
        // https://lamhah-academy.vercel.app/verify?code=LMH-... (no login needed).
        final verifyCode = _extractVerifyCode(name);
        if (verifyCode != null && verifyCode.isNotEmpty) {
          return MaterialPageRoute(
            builder: (_) => DeferredPageLoader(
              loadLibrary: verify_cert_lib.loadLibrary,
              builder: () => verify_cert_lib.VerifyCertificatePage(initialCode: verifyCode),
              title: 'جاري تحميل التحقق من الشهادة...',
            ),
            settings: settings,
          );
        }
        // Public Clinical Drug Guide (Arabic Supabase DB + OpenFDA +10,000 drugs) —
        // https://lamhah-academy.vercel.app/drugs
        if (name == '/drugs' || name.endsWith('/drugs') || name.contains('#/drugs')) {
          return MaterialPageRoute(
            builder: (_) => DeferredPageLoader(
              loadLibrary: drug_guide_lib.loadLibrary,
              builder: () => drug_guide_lib.DrugGuidePage(),
              title: 'جاري تحميل دليل الأدوية...',
            ),
            settings: settings,
          );
        }
        // Public Medical Portfolio / CV deep link —
        // https://lamhah-academy.vercel.app/#/p/<slug> or /p/<slug> (no login needed).
        final portfolioSlug = _extractPortfolioSlug(name);
        if (portfolioSlug != null && portfolioSlug.isNotEmpty) {
          return MaterialPageRoute(
            builder: (_) => DeferredPageLoader(
              loadLibrary: public_portfolio_lib.loadLibrary,
              builder: () => public_portfolio_lib.PublicMedicalPortfolioPage(slug: portfolioSlug),
              title: 'جاري تحميل الملف الطبي...',
            ),
            settings: settings,
          );
        }
        // Public course deep link for Google Search & sharing —
        // https://lamhah-academy.vercel.app/course/<slug>
        final courseSlug = _extractCourseSlug(name);
        if (courseSlug != null && courseSlug.isNotEmpty) {
          return MaterialPageRoute(
            builder: (_) => DeferredPageLoader(
              loadLibrary: course_deep_link_lib.loadLibrary,
              builder: () => course_deep_link_lib.CourseDeepLinkPage(slugOrId: courseSlug),
              title: 'جاري تحميل تفاصيل الدورة...',
            ),
            settings: settings,
          );
        }
        return null;
      },
      // Explicit initial route for web deep links — deterministic even if
      // the engine's defaultRouteName was captured before the path URL
      // strategy became active (null on mobile → normal behavior).
      initialRoute: configError ? null : webInitialRoute(),
      home: configError ? const ErrorPage() : _SplashGate(initialRecoveryLink: initialRecoveryLink),
      ),
    );
  }
}

class _SplashGate extends StatefulWidget {
  final PasswordRecoveryLink initialRecoveryLink;
  const _SplashGate({required this.initialRecoveryLink});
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
    return AuthGate(initialRecoveryLink: widget.initialRecoveryLink);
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

/// Zero-latency page transition builder so navigating between screens feels
/// instantaneous (~0.01s) on both Web and Mobile.
class _InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const _InstantPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}
