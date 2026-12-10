import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_core.dart';
import 'features/auth/auth_pages.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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
    // Explicitly set functions URL to ensure it's correct regardless of SDK version
    try {
      // The functions URL must match the REST/realtime URL base
      final funcsUrl = '$supabaseUrl/functions/v1';
      Supabase.instance.client.functions.url = funcsUrl;
    } catch (_) {}
    await PlatformConfig.instance.refresh();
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
      home: configError ? const ErrorPage() : const AuthGate(),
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
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 54,
                      color: Colors.redAccent,
                    ),
                    SizedBox(height: 14),
                    Text(
                      'تعذر تهيئة الاتصال بقاعدة البيانات',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: LamhahColors.navy,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'يرجى التأكد من تمرير متغيرات SUPABASE_URL و SUPABASE_PUBLISHABLE_KEY عبر --dart-define في إعدادات البناء (GitHub Actions).',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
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
