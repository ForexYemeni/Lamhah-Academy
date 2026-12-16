import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Supabase config: build-time --dart-define values take precedence; the
// defaults below are the academy's PUBLIC publishable values (the Supabase
// anon key is designed to be public and ships inside every web/APK bundle,
// same as lib/core/app_core.dart on main). They are NOT secrets.
const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://ebsnhvrdabbvtcmzenqo.supabase.co',
);
const supabaseKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue:
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVic25odnJkYWJidnRjbXplbnFvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY4MjU1NjIsImV4cCI6MjExMjQwMTU2Mn0.sRicYHJzTPWZcpNn-H1YbtQ6jKxBj-mNsovsfFz5yy8',
);

final supabase = Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    runApp(const LamhahApp(configError: true));
    return;
  }

  try {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseKey,
    );
    runApp(const LamhahApp());
  } catch (_) {
    runApp(const LamhahApp(configError: true));
  }
}

class LamhahApp extends StatelessWidget {
  final bool configError;

  const LamhahApp({super.key, this.configError = false});

  static const navy = Color(0xFF123B70);
  static const blue = Color(0xFF2475B9);
  static const gold = Color(0xFFE7C77A);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'أكاديمية لمحة',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Arial',
        colorScheme: ColorScheme.fromSeed(seedColor: navy),
        scaffoldBackgroundColor: const Color(0xFFF5F7FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: navy,
          centerTitle: true,
        ),
      ),
      home: configError ? const ErrorPage() : const AuthGate(),
    );
  }
}

InputDecoration appInput(String label, IconData icon) {
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: LamhahApp.blue),
    filled: true,
    fillColor: const Color(0xFFF7F9FC),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  );
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

Widget pageLoading() {
  return const Scaffold(
    body: Center(child: CircularProgressIndicator()),
  );
}

// ======================================================
// AUTH GATE
// ======================================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = supabase.auth.currentSession;

        if (session == null) {
          return const LoginPage();
        }

        return UserDashboard(
          key: ValueKey(session.user.id),
        );
      },
    );
  }
}

// ======================================================
// LOGIN PAGE
// ======================================================

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool loading = false;
  bool hidePassword = true;

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      showMessage(context, 'أدخل البريد الإلكتروني وكلمة المرور');
      return;
    }

    setState(() => loading = true);

    try {
      await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) {
        showMessage(context, 'تعذر تسجيل الدخول. تحقق من اتصالك بالإنترنت.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [LamhahApp.blue, LamhahApp.navy],
                      ),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: LamhahApp.navy.withOpacity(.2),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      size: 48,
                      color: LamhahApp.gold,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'أكاديمية لمحة',
                    style: TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.bold,
                      color: LamhahApp.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'تعلّم اليوم… واصنع مستقبلك',
                    style: TextStyle(fontSize: 16, color: Colors.black54),
                  ),
                  const SizedBox(height: 35),
                  Card(
                    elevation: 2,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'تسجيل الدخول',
                            style: TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                              color: LamhahApp.navy,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'أدخل بيانات حسابك للمتابعة',
                            style: TextStyle(color: Colors.black54),
                          ),
                          const SizedBox(height: 25),
                          TextField(
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: appInput(
                              'البريد الإلكتروني',
                              Icons.email_outlined,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: passwordController,
                            obscureText: hidePassword,
                            onSubmitted: (_) => login(),
                            decoration: appInput(
                              'كلمة المرور',
                              Icons.lock_outline,
                            ).copyWith(
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    hidePassword = !hidePassword;
                                  });
                                },
                                icon: Icon(
                                  hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 25),
                          SizedBox(
                            height: 54,
                            child: FilledButton(
                              onPressed: loading ? null : login,
                              style: FilledButton.styleFrom(
                                backgroundColor: LamhahApp.navy,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: loading
                                  ? const CircularProgressIndicator(
                                      color: Colors.white,
                                    )
                                  : const Text(
                                      'دخول إلى الأكاديمية',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const RegisterPage(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.person_add_alt_1),
                            label: const Text('إنشاء حساب طالب جديد'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const InstructorApplicationPage(),
                                ),
                              );
                            },
                            child: const Text('أريد الانضمام كمدرّس'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'منصة تعليمية تصنع مستقبلك',
                    style: TextStyle(color: Colors.black45),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// STUDENT REGISTRATION
// ======================================================

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  bool loading = false;
  bool hidePassword = true;

  Future<void> register() async {
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirm = confirmController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      showMessage(context, 'يرجى تعبئة الاسم والبريد وكلمة المرور');
      return;
    }

    if (password.length < 6) {
      showMessage(context, 'يجب ألا تقل كلمة المرور عن 6 أحرف');
      return;
    }

    if (password != confirm) {
      showMessage(context, 'كلمتا المرور غير متطابقتين');
      return;
    }

    setState(() => loading = true);

    try {
      final result = await supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': name,
          'phone': phone,
        },
      );

      if (!mounted) return;

      if (result.session != null) {
        showMessage(context, 'تم إنشاء الحساب بنجاح');
        Navigator.pop(context);
      } else {
        showMessage(
          context,
          'تم إنشاء الحساب. تحقق من بريدك الإلكتروني لتأكيد التسجيل.',
        );
        Navigator.pop(context);
      }
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) {
        showMessage(context, 'تعذر إنشاء الحساب. حاول مرة أخرى.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إنشاء حساب طالب')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.school_rounded,
                        size: 55,
                        color: LamhahApp.blue,
                      ),
                      const SizedBox(height: 15),
                      const Text(
                        'مرحباً بك في أكاديمية لمحة',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: LamhahApp.navy,
                        ),
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        controller: nameController,
                        decoration: appInput('الاسم الكامل', Icons.person),
                      ),
                      const SizedBox(height: 13),
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: appInput('رقم الهاتف', Icons.phone),
                      ),
                      const SizedBox(height: 13),
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: appInput(
                          'البريد الإلكتروني',
                          Icons.email,
                        ),
                      ),
                      const SizedBox(height: 13),
                      TextField(
                        controller: passwordController,
                        obscureText: hidePassword,
                        decoration: appInput(
                          'كلمة المرور',
                          Icons.lock,
                        ).copyWith(
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() => hidePassword = !hidePassword);
                            },
                            icon: Icon(
                              hidePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      TextField(
                        controller: confirmController,
                        obscureText: true,
                        decoration: appInput(
                          'تأكيد كلمة المرور',
                          Icons.lock_outline,
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: loading ? null : register,
                          style: FilledButton.styleFrom(
                            backgroundColor: LamhahApp.navy,
                          ),
                          child: loading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text('إنشاء الحساب'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'سيتم إنشاء الحساب بصلاحية طالب تلقائياً.',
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
      ),
    );
  }
}

// ======================================================
// INSTRUCTOR APPLICATION
// ======================================================

class InstructorApplicationPage extends StatefulWidget {
  const InstructorApplicationPage({super.key});

  @override
  State<InstructorApplicationPage> createState() =>
      _InstructorApplicationPageState();
}

class _InstructorApplicationPageState
    extends State<InstructorApplicationPage> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final specialtyController = TextEditingController();
  final qualificationsController = TextEditingController();
  final experienceController = TextEditingController();
  final bioController = TextEditingController();
  final portfolioController = TextEditingController();
  final linkedinController = TextEditingController();
  final sampleController = TextEditingController();

  bool acceptedTerms = false;
  bool loading = false;

  Future<void> submitApplication() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      showMessage(context, 'يجب إنشاء حساب وتسجيل الدخول أولاً');
      return;
    }

    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        specialtyController.text.trim().isEmpty ||
        qualificationsController.text.trim().isEmpty ||
        bioController.text.trim().isEmpty) {
      showMessage(context, 'يرجى تعبئة الحقول الأساسية');
      return;
    }

    if (!acceptedTerms) {
      showMessage(context, 'يجب الموافقة على شروط الانضمام');
      return;
    }

    final years = int.tryParse(experienceController.text.trim()) ?? 0;

    if (years < 0 || years > 60) {
      showMessage(context, 'أدخل عدد سنوات خبرة صحيحاً');
      return;
    }

    setState(() => loading = true);

    try {
      final existing = await supabase
          .from('instructor_applications')
          .select('id,status')
          .eq('user_id', user.id)
          .maybeSingle();

      final data = {
        'user_id': user.id,
        'bio': bioController.text.trim(),
        'expertise': [specialtyController.text.trim()],
        'phone': phoneController.text.trim(),
        'qualifications': qualificationsController.text.trim(),
        'experience_years': years,
        'portfolio_url': _nullable(portfolioController.text),
        'linkedin_url': _nullable(linkedinController.text),
        'sample_work_url': _nullable(sampleController.text),
        'terms_accepted': true,
        'status': 'pending',
      };

      if (existing != null) {
        final status = existing['status']?.toString();

        if (status == 'approved') {
          throw Exception('تمت الموافقة على طلبك مسبقاً');
        }

        await supabase
            .from('instructor_applications')
            .update(data)
            .eq('id', existing['id'].toString());
      } else {
        await supabase.from('instructor_applications').insert(data);
      }

      await supabase.from('profiles').update({
        'full_name': nameController.text.trim(),
        'phone': phoneController.text.trim(),
      }).eq('id', user.id);

      if (!mounted) return;

      showMessage(context, 'تم إرسال طلب الانضمام للمراجعة');
      Navigator.pop(context);
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, 'تعذر إرسال الطلب: ${e.message}');
    } catch (e) {
      if (mounted) {
        showMessage(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String? _nullable(String value) {
    final v = value.trim();
    return v.isEmpty ? null : v;
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    specialtyController.dispose();
    qualificationsController.dispose();
    experienceController.dispose();
    bioController.dispose();
    portfolioController.dispose();
    linkedinController.dispose();
    sampleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('طلب الانضمام كمدرّس')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.workspace_premium,
                        color: LamhahApp.gold,
                        size: 55,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'انضم إلى نخبة مدرّسي لمحة',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: LamhahApp.navy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'أرسل بياناتك المهنية وسيقوم فريق الأكاديمية بمراجعتها.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 22),
                      _field(nameController, 'الاسم الكامل', Icons.person),
                      _field(phoneController, 'رقم الهاتف', Icons.phone),
                      _field(
                        specialtyController,
                        'التخصص أو المجال',
                        Icons.school,
                      ),
                      _field(
                        qualificationsController,
                        'المؤهلات والشهادات',
                        Icons.workspace_premium,
                        maxLines: 3,
                      ),
                      _field(
                        experienceController,
                        'سنوات الخبرة',
                        Icons.timeline,
                        keyboard: TextInputType.number,
                      ),
                      _field(
                        bioController,
                        'نبذة مهنية عنك',
                        Icons.description,
                        maxLines: 4,
                      ),
                      _field(
                        portfolioController,
                        'رابط معرض الأعمال (اختياري)',
                        Icons.link,
                        keyboard: TextInputType.url,
                      ),
                      _field(
                        linkedinController,
                        'رابط LinkedIn (اختياري)',
                        Icons.business,
                        keyboard: TextInputType.url,
                      ),
                      _field(
                        sampleController,
                        'رابط نموذج من أعمالك (اختياري)',
                        Icons.video_library,
                        keyboard: TextInputType.url,
                      ),
                      const SizedBox(height: 12),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: acceptedTerms,
                        onChanged: (v) {
                          setState(() => acceptedTerms = v ?? false);
                        },
                        title: const Text(
                          'أقر بصحة البيانات وأوافق على مراجعة طلبي وشروط الأكاديمية.',
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: loading ? null : submitApplication,
                          style: FilledButton.styleFrom(
                            backgroundColor: LamhahApp.navy,
                          ),
                          child: loading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text('إرسال طلب الانضمام'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'إرسال الطلب لا يمنح صلاحية المدرّس تلقائياً. '
                        'تفعيل الصلاحية يتطلب موافقة إدارة الأكاديمية.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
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

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
    TextInputType? keyboard,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboard,
        decoration: appInput(label, icon),
      ),
    );
  }
}

// ======================================================
// USER DASHBOARD
// ======================================================

class UserDashboard extends StatefulWidget {
  const UserDashboard({super.key});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  Map<String, dynamic>? profile;
  Map<String, dynamic>? application;

  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final result = await supabase
          .from('profiles')
          .select('full_name, role, account_status')
          .eq('id', user.id)
          .single();

      if (result['account_status'] != 'active') {
        await supabase.auth.signOut();
        return;
      }

      Map<String, dynamic>? app;

      if (result['role'] == 'student') {
        app = await supabase
            .from('instructor_applications')
            .select(
              'id,status,admin_note,created_at,'
              'specialty:expertise,experience_years',
            )
            .eq('user_id', user.id)
            .maybeSingle();
      }

      if (!mounted) return;

      setState(() {
        profile = result;
        application = app;
        loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'تعذر تحميل بيانات الحساب. تحقق من الاتصال والصلاحيات.';
          loading = false;
        });
      }
    }
  }

  Future<void> logout() async {
    await supabase.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading();

    if (error != null || profile == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(25),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 55, color: Colors.red),
                const SizedBox(height: 15),
                Text(error ?? 'تعذر تحميل الحساب'),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: logout,
                  child: const Text('العودة إلى تسجيل الدخول'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final role = profile!['role'] as String;
    final name = (profile!['full_name'] ?? '').toString();

    final title = switch (role) {
      'admin' => 'لوحة المدير',
      'instructor' => 'لوحة المدرّس',
      _ => 'لوحة الطالب',
    };

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'أكاديمية لمحة',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'تسجيل الخروج',
              onPressed: logout,
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: loadProfile,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [LamhahApp.blue, LamhahApp.navy],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مرحباً ${name.isEmpty ? 'بك' : name}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'تعلّم اليوم… واصنع مستقبلك',
                      style: TextStyle(color: LamhahApp.gold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: LamhahApp.navy,
                ),
              ),
              const SizedBox(height: 15),

              if (role == 'admin') ...[
                dashboardItem(
                  Icons.menu_book_rounded,
                  'إدارة الدورات',
                  'إضافة الدورات ومراجعتها ونشرها',
                ),
                dashboardItem(
                  Icons.people_alt_rounded,
                  'إدارة المستخدمين',
                  'متابعة الطلاب والمدرّسين',
                ),
                dashboardItem(
                  Icons.category_rounded,
                  'التصنيفات',
                  'تنظيم المجالات التعليمية',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CategoriesPage(),
                    ),
                  ),
                ),
                dashboardItem(
                  Icons.verified_user,
                  'طلبات انضمام المدرّسين',
                  'مراجعة الطلبات واتخاذ قرار القبول',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AdminApplicationsPage(),
                    ),
                  ),
                ),
                dashboardItem(
                  Icons.payments_rounded,
                  'طلبات الدفع',
                  'مراجعة طلبات الاشتراك',
                ),
              ] else if (role == 'instructor') ...[
                dashboardItem(
                  Icons.menu_book_rounded,
                  'دوراتي',
                  'إدارة المحتوى التعليمي',
                ),
                dashboardItem(
                  Icons.people_alt_rounded,
                  'الطلاب',
                  'متابعة المتعلمين',
                ),
              ] else ...[
                if (application != null)
                  ApplicationStatusCard(application: application!),
                dashboardItem(
                  Icons.school_rounded,
                  'الدورات التعليمية',
                  'اكتشف الدورات المتاحة',
                ),
                dashboardItem(
                  Icons.video_library_rounded,
                  'مكتبتي التعليمية',
                  'تابع المواد والدروس',
                ),
                dashboardItem(
                  Icons.quiz_rounded,
                  'الاختبارات',
                  'اختبر معلوماتك',
                ),
                dashboardItem(
                  Icons.workspace_premium_rounded,
                  'شهاداتي',
                  'شهاداتك وإنجازاتك',
                ),
                if (application == null ||
                    application!['status'] == 'rejected' ||
                    application!['status'] == 'needs_more_info')
                  dashboardItem(
                    Icons.school,
                    'التقديم كمدرّس',
                    'انضم إلى فريق مدرّسي الأكاديمية',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const InstructorApplicationPage(),
                      ),
                    ),
                  ),
              ],

              const SizedBox(height: 20),
              const Center(
                child: Text(
                  'أكاديمية لمحة ©',
                  style: TextStyle(color: Colors.black45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget dashboardItem(
    IconData icon,
    String title,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFEAF1FA),
          child: Icon(icon, color: LamhahApp.navy),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap ??
            () {
              showMessage(
                context,
                'هذه الوظيفة لم يتم تفعيلها بعد.',
              );
            },
      ),
    );
  }
}

// ======================================================
// APPLICATION STATUS CARD
// ======================================================

class ApplicationStatusCard extends StatelessWidget {
  final Map<String, dynamic> application;

  const ApplicationStatusCard({
    super.key,
    required this.application,
  });

  @override
  Widget build(BuildContext context) {
    final status = application['status']?.toString() ?? 'pending';

    final info = switch (status) {
      'approved' => (
          'تمت الموافقة على طلبك',
          'أصبحت صلاحية المدرّس مفعّلة في حسابك.',
          Colors.green,
          Icons.check_circle,
        ),
      'rejected' => (
          'لم تتم الموافقة على الطلب',
          'يمكنك مراجعة الملاحظة والتقديم مجدداً.',
          Colors.red,
          Icons.cancel,
        ),
      'needs_more_info' => (
          'الطلب يحتاج إلى استكمال',
          'يرجى مراجعة ملاحظة الإدارة وتحديث بياناتك.',
          Colors.orange,
          Icons.info,
        ),
      _ => (
          'طلبك قيد المراجعة',
          'سيقوم فريق الأكاديمية بمراجعة بياناتك.',
          LamhahApp.blue,
          Icons.hourglass_top,
        ),
    };

    final note = application['admin_note']?.toString() ?? '';

    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(info.$4, color: info.$3),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    info.$1,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: info.$3,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(info.$2),
            if (note.isNotEmpty) ...[
              const Divider(height: 24),
              const Text(
                'ملاحظة الإدارة:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              Text(note),
            ],
          ],
        ),
      ),
    );
  }
}

// ======================================================
// ADMIN INSTRUCTOR APPLICATIONS
// ======================================================

class AdminApplicationsPage extends StatefulWidget {
  const AdminApplicationsPage({super.key});

  @override
  State<AdminApplicationsPage> createState() =>
      _AdminApplicationsPageState();
}

class _AdminApplicationsPageState extends State<AdminApplicationsPage> {
  List<Map<String, dynamic>> applications = [];
  Map<String, Map<String, dynamic>> profiles = {};

  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    loadApplications();
  }

  Future<void> loadApplications() async {
    setState(() => loading = true);

    try {
      final rows = await supabase
          .from('instructor_applications')
          .select('*')
          .order('created_at', ascending: false);

      final list = List<Map<String, dynamic>>.from(rows);

      final ids = list
          .map((e) => e['user_id'].toString())
          .toList();

      Map<String, Map<String, dynamic>> profileMap = {};

      if (ids.isNotEmpty) {
        final profileRows = await supabase
            .from('profiles')
            .select('id,full_name,phone,role,account_status')
            .inFilter('id', ids);

        for (final row in profileRows) {
          final item = Map<String, dynamic>.from(row);
          profileMap[item['id'].toString()] = item;
        }
      }

      if (!mounted) return;

      setState(() {
        applications = list;
        profiles = profileMap;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(
        context,
        'تعذر تحميل الطلبات. تحقق من صلاحيات قاعدة البيانات.',
      );
    }
  }

  Future<String?> askAdminNote(String initial) async {
    final controller = TextEditingController(text: initial);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('ملاحظة الإدارة'),
          content: TextField(
            controller: controller,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'اكتب ملاحظة للمتقدم',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, controller.text.trim());
              },
              child: const Text('متابعة'),
            ),
          ],
        ),
      ),
    );

    controller.dispose();
    return result;
  }

  Future<void> review(
    Map<String, dynamic> application,
    String newStatus,
  ) async {
    final userId = application['user_id'].toString();

    final note = await askAdminNote(
      application['admin_note']?.toString() ?? '',
    );

    if (note == null || !mounted) return;

    setState(() => saving = true);

    try {
      final adminId = supabase.auth.currentUser!.id;

      if (newStatus == 'approved') {
        // تفعيل صلاحية المدرّس يتم من حساب المدير فقط.
        await supabase
            .from('profiles')
            .update({'role': 'instructor'})
            .eq('id', userId);
      }

      if (newStatus == 'rejected') {
        await supabase
            .from('profiles')
            .update({'role': 'student'})
            .eq('id', userId);
      }

      await supabase
          .from('instructor_applications')
          .update({
            'status': newStatus,
            'admin_note': note,
            'reviewed_by': adminId,
            'reviewed_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', application['id'].toString());

      if (!mounted) return;

      showMessage(context, 'تم تحديث حالة الطلب');
      await loadApplications();
    } on PostgrestException catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر تحديث الطلب: ${e.message}');
      }
    } catch (_) {
      if (mounted) showMessage(context, 'حدث خطأ أثناء مراجعة الطلب');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String statusLabel(String status) {
    return switch (status) {
      'approved' => 'مقبول',
      'rejected' => 'مرفوض',
      'needs_more_info' => 'يحتاج استكمال',
      _ => 'قيد المراجعة',
    };
  }

  Color statusColor(String status) {
    return switch (status) {
      'approved' => Colors.green,
      'rejected' => Colors.red,
      'needs_more_info' => Colors.orange,
      _ => LamhahApp.blue,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('طلبات المدرّسين'),
          actions: [
            IconButton(
              onPressed: loading ? null : loadApplications,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: loadApplications,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [LamhahApp.blue, LamhahApp.navy],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'إدارة طلبات الانضمام',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'إجمالي الطلبات: ${applications.length}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          Text(
                            'قيد المراجعة: ${applications.where((a) => a['status'] == 'pending').length}',
                            style: const TextStyle(color: LamhahApp.gold),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (applications.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(
                          child: Text('لا توجد طلبات انضمام حتى الآن'),
                        ),
                      ),
                    ...applications.map((application) {
                      final userId = application['user_id'].toString();
                      final profile = profiles[userId] ?? {};
                      final status =
                          application['status']?.toString() ?? 'pending';
                      final expertise = application['expertise'];

                      return Card(
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 15),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const CircleAvatar(
                                    backgroundColor: Color(0xFFEAF1FA),
                                    child: Icon(
                                      Icons.person,
                                      color: LamhahApp.navy,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      profile['full_name']?.toString() ??
                                          'مستخدم',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor(status).withOpacity(.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      statusLabel(status),
                                      style: TextStyle(
                                        color: statusColor(status),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 25),
                              _detail('الهاتف', application['phone']),
                              _detail(
                                'التخصص',
                                expertise is List
                                    ? expertise.join('، ')
                                    : expertise?.toString(),
                              ),
                              _detail(
                                'المؤهلات',
                                application['qualifications'],
                              ),
                              _detail(
                                'سنوات الخبرة',
                                application['experience_years']?.toString(),
                              ),
                              _detail('النبذة', application['bio']),
                              _detail(
                                'معرض الأعمال',
                                application['portfolio_url'],
                              ),
                              _detail(
                                'LinkedIn',
                                application['linkedin_url'],
                              ),
                              _detail(
                                'نموذج الأعمال',
                                application['sample_work_url'],
                              ),
                              if ((application['admin_note'] ?? '')
                                  .toString()
                                  .isNotEmpty)
                                _detail(
                                  'ملاحظة سابقة',
                                  application['admin_note'],
                                ),
                              if (status != 'approved') ...[
                                const Divider(height: 25),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: saving
                                          ? null
                                          : () => review(
                                                application,
                                                'approved',
                                              ),
                                      icon: const Icon(Icons.check),
                                      label: const Text('قبول'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Colors.green,
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: saving
                                          ? null
                                          : () => review(
                                                application,
                                                'needs_more_info',
                                              ),
                                      icon: const Icon(Icons.edit_note),
                                      label: const Text('طلب استكمال'),
                                    ),
                                    TextButton.icon(
                                      onPressed: saving
                                          ? null
                                          : () => review(
                                                application,
                                                'rejected',
                                              ),
                                      icon: const Icon(
                                        Icons.close,
                                        color: Colors.red,
                                      ),
                                      label: const Text(
                                        'رفض',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _detail(String label, dynamic value) {
    final text = value?.toString() ?? '';
    if (text.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: LamhahApp.navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          SelectableText(text),
        ],
      ),
    );
  }
}

// ======================================================
// CATEGORIES MANAGEMENT
// ======================================================

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  List<Map<String, dynamic>> categories = [];

  bool loading = true;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  Future<void> loadCategories() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final result = await supabase
          .from('categories')
          .select('id, name, slug, description, is_active, sort_order')
          .order('sort_order')
          .order('name');

      if (!mounted) return;

      setState(() {
        categories = List<Map<String, dynamic>>.from(result);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'تعذر تحميل التصنيفات. تحقق من الاتصال والصلاحيات.';
      });
    }
  }

  Future<Map<String, dynamic>?> showCategoryForm({
    Map<String, dynamic>? category,
  }) async {
    final isEdit = category != null;

    final nameController = TextEditingController(
      text: category?['name']?.toString() ?? '',
    );
    final slugController = TextEditingController(
      text: category?['slug']?.toString() ?? '',
    );
    final descriptionController = TextEditingController(
      text: category?['description']?.toString() ?? '',
    );
    final orderController = TextEditingController(
      text: (category?['sort_order'] ?? 0).toString(),
    );

    bool active = category?['is_active'] ?? true;
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, refreshDialog) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                title: Text(
                  isEdit ? 'تعديل التصنيف' : 'إضافة تصنيف جديد',
                  style: const TextStyle(
                    color: LamhahApp.navy,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'اسم التصنيف',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'أدخل اسم التصنيف';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: slugController,
                          decoration: const InputDecoration(
                            labelText: 'الرابط المختصر',
                            hintText: 'medical-science',
                            prefixIcon: Icon(Icons.link),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'أدخل رابطاً مختصراً';
                            }
                            if (!RegExp(r'^[a-z0-9-]+$')
                                .hasMatch(value.trim())) {
                              return 'استخدم أحرفاً إنجليزية صغيرة وأرقاماً وشرطة فقط';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: descriptionController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'وصف التصنيف',
                            prefixIcon: Icon(Icons.description_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: orderController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'ترتيب العرض',
                            prefixIcon: Icon(Icons.sort),
                          ),
                          validator: (value) {
                            if (int.tryParse(value ?? '') == null) {
                              return 'أدخل رقماً صحيحاً';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('تصنيف نشط'),
                          value: active,
                          activeColor: LamhahApp.blue,
                          onChanged: (value) {
                            refreshDialog(() => active = value);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('إلغاء'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: LamhahApp.navy,
                    ),
                    onPressed: () {
                      if (!formKey.currentState!.validate()) return;
                      Navigator.pop(
                        dialogContext,
                        {
                          'name': nameController.text.trim(),
                          'slug': slugController.text.trim(),
                          'description': descriptionController.text.trim(),
                          'sort_order':
                              int.parse(orderController.text.trim()),
                          'is_active': active,
                        },
                      );
                    },
                    child: const Text('حفظ'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    slugController.dispose();
    descriptionController.dispose();
    orderController.dispose();

    return result;
  }

  Future<void> addCategory() async {
    final data = await showCategoryForm();
    if (data == null || !mounted) return;
    await saveCategory(data);
  }

  Future<void> editCategory(Map<String, dynamic> category) async {
    final data = await showCategoryForm(category: category);
    if (data == null || !mounted) return;
    await saveCategory(data, id: category['id'].toString());
  }

  Future<void> saveCategory(
    Map<String, dynamic> data, {
    String? id,
  }) async {
    setState(() => saving = true);

    try {
      if (id == null) {
        await supabase.from('categories').insert(data);
      } else {
        await supabase.from('categories').update(data).eq('id', id);
      }

      if (!mounted) return;

      showMessage(
        context,
        id == null ? 'تمت إضافة التصنيف بنجاح' : 'تم تحديث التصنيف بنجاح',
      );

      await loadCategories();
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'تعذر حفظ التصنيف. تحقق من البيانات أو الرابط المختصر.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> toggleCategory(Map<String, dynamic> category) async {
    try {
      final newStatus = !(category['is_active'] as bool);

      await supabase
          .from('categories')
          .update({'is_active': newStatus})
          .eq('id', category['id'].toString());

      if (!mounted) return;

      showMessage(
        context,
        newStatus ? 'تم تفعيل التصنيف' : 'تم إيقاف التصنيف',
      );

      await loadCategories();
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر تغيير حالة التصنيف');
    }
  }

  Future<void> deleteCategory(Map<String, dynamic> category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('حذف التصنيف'),
          content: Text(
            'هل أنت متأكد من حذف تصنيف "${category['name']}"؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('حذف'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await supabase
          .from('categories')
          .delete()
          .eq('id', category['id'].toString());

      if (!mounted) return;

      showMessage(context, 'تم حذف التصنيف');
      await loadCategories();
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'تعذر الحذف. ربما توجد دورات مرتبطة بهذا التصنيف.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'إدارة التصنيفات',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              onPressed: loading ? null : loadCategories,
              icon: const Icon(Icons.refresh),
              tooltip: 'تحديث',
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: saving ? null : addCategory,
          backgroundColor: LamhahApp.navy,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('إضافة تصنيف'),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 45,
                        ),
                        const SizedBox(height: 12),
                        Text(error!),
                        const SizedBox(height: 15),
                        FilledButton(
                          onPressed: loadCategories,
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: loadCategories,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [LamhahApp.blue, LamhahApp.navy],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'التصنيفات التعليمية',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'إجمالي التصنيفات: ${categories.length}',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'النشطة: ${categories.where((c) => c['is_active'] == true).length}',
                                style: const TextStyle(
                                  color: LamhahApp.gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (categories.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(30),
                            child: Center(
                              child: Text('لا توجد تصنيفات حتى الآن'),
                            ),
                          ),
                        ...categories.map((category) {
                          final active = category['is_active'] == true;

                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                children: [
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const CircleAvatar(
                                      backgroundColor: Color(0xFFEAF1FA),
                                      child: Icon(
                                        Icons.category,
                                        color: LamhahApp.navy,
                                      ),
                                    ),
                                    title: Text(
                                      category['name'].toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 5),
                                        Text(
                                          category['description']?.toString() ??
                                              '',
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          'الرابط: ${category['slug']}',
                                          style: const TextStyle(
                                            color: Colors.black45,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'ترتيب العرض: ${category['sort_order']}',
                                          style: const TextStyle(
                                            color: Colors.black45,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Divider(),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Icon(
                                              active
                                                  ? Icons.check_circle
                                                  : Icons.pause_circle,
                                              color: active
                                                  ? Colors.green
                                                  : Colors.orange,
                                              size: 19,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(active ? 'نشط' : 'متوقف'),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'تعديل',
                                        onPressed: saving
                                            ? null
                                            : () => editCategory(category),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: LamhahApp.blue,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: active ? 'إيقاف' : 'تفعيل',
                                        onPressed: saving
                                            ? null
                                            : () => toggleCategory(category),
                                        icon: Icon(
                                          active
                                              ? Icons.toggle_on
                                              : Icons.toggle_off,
                                          color: active
                                              ? Colors.green
                                              : Colors.grey,
                                          size: 29,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'حذف',
                                        onPressed: saving
                                            ? null
                                            : () => deleteCategory(category),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
      ),
    );
  }
}

// ======================================================
// CONFIGURATION ERROR PAGE
// ======================================================

class ErrorPage extends StatelessWidget {
  const ErrorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(25),
            child: Text(
              'تعذر تهيئة الاتصال بقاعدة البيانات.\n'
              'يرجى مراجعة إعدادات Supabase في Netlify.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18),
            ),
          ),
        ),
      ),
    );
  }
}
