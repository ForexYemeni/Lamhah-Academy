import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_core.dart';
import 'core/app_download_page.dart';
import 'core/splash_screen.dart';
import 'features/auth/auth_pages.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    runApp(const LamhahApp(configError: true));
    return;
  }

  try {
    // Capture the browser URL BEFORE Supabase.initialize() processes auth
    // callback codes (PKCE flow) and cleans the URL via history.replaceState.
    // This lets us detect password-recovery links reliably even if the
    // passwordRecovery event fires before the widget tree subscribes.
    captureInitialAuthUrl();

    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseKey,
      debug: false,
    );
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
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'أكاديمية لمحة',
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildLamhahTheme(),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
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
        return null;
      },
      home: configError ? const ErrorPage() : const _SplashGate(),
    );
  }
}

class _SplashGate extends StatefulWidget {
  const _SplashGate();
  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    if (_done) return const AuthGate();
    return LamhahSplashScreen(
      initializer: () async {
        try {
          await PlatformConfig.instance.refresh().timeout(const Duration(seconds: 6));
        } catch (_) {}
        await Future.delayed(const Duration(milliseconds: 800));
      },
      onFinished: () { if (mounted) setState(() => _done = true); },
    );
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
