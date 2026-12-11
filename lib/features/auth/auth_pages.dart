import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../../core/app_updater.dart';
import '../dashboard/user_dashboard_page.dart';
import '../instructor_application/instructor_application_page.dart';
import '../certificates/verify_certificate_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdate());
  }

  Future<void> _checkUpdate() async {
    await AppUpdater.guardStartup(context);
    if (mounted) setState(() => _checked = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _AuthGateInner();
  }
}

class _AuthGateInner extends StatelessWidget {
  const _AuthGateInner();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = supabase.auth.currentSession;
        if (session == null) {
          return const LoginPage();
        }
        return FutureBuilder<Map<String, dynamic>?>(
          future: _checkProfile(session.user.id),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return pageLoading(label: 'جاري التحقق من الحساب...');
            }
            final profile = snap.data;
            if (profile == null) {
              supabase.auth.signOut();
              return const LoginPage();
            }
            final status = (profile['account_status'] ?? 'active').toString();
            if (status != 'active') {
              return BannedAccountPage(profile: profile);
            }
            return UserDashboard(key: ValueKey(session.user.id));
          },
        );
      },
    );
  }

  Future<Map<String, dynamic>?> _checkProfile(String uid) async {
    try {
      // Best-effort refresh of platform config (don't block login if it fails)
      try {
        await PlatformConfig.instance.refresh();
      } catch (_) {}
      final row = await supabase
          .from('profiles')
          .select('id, full_name, role, account_status, suspension_reason')
          .eq('id', uid)
          .maybeSingle();
      return row;
    } catch (e) {
      // On transient errors, don't sign the user out - let them in
      return {
        'id': uid,
        'full_name': '',
        'role': 'student',
        'account_status': 'active',
        'suspension_reason': '',
      };
    }
  }
}

class BannedAccountPage extends StatelessWidget {
  final Map<String, dynamic> profile;
  const BannedAccountPage({super.key, required this.profile});

  Future<void> _signOut(BuildContext context) async {
    await supabase.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = PlatformConfig.instance;
    final reason = (profile['suspension_reason'] ?? '').toString();
    final name = (profile['full_name'] ?? '').toString();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1a1a2e), Color(0xFF16213e), Color(0xFF0f3460)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Card(
                  elevation: 12,
                  shadowColor: Colors.black54,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.red.shade200, width: 2),
                          ),
                          child: Icon(Icons.block_rounded, size: 56, color: Colors.red.shade700),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'تم تعليق حسابك',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: LamhahColors.navy),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        if (name.isNotEmpty)
                          Text('مرحباً $name', style: const TextStyle(fontSize: 14, color: Colors.black54)),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.red.shade100),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded, color: Colors.red.shade700, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  reason.isNotEmpty
                                      ? reason
                                      : 'تم تعليق حسابك من قبل إدارة الأكاديمية لمخالفة شروط الاستخدام أو لحين مراجعة البيانات.',
                                  style: TextStyle(fontSize: 13, color: Colors.red.shade900, height: 1.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'للاستفسار أو طلب إعادة تفعيل الحساب، يرجى التواصل مع إدارة الأكاديمية عبر الوسائل التالية:',
                          style: TextStyle(fontSize: 13, color: Colors.black54, height: 1.6),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        _contactTile(context, Icons.email_rounded, 'البريد الإلكتروني', cfg.contactEmail, 'mailto:${cfg.contactEmail}'),
                        if (cfg.contactPhone.isNotEmpty)
                          _contactTile(context, Icons.phone_rounded, 'الهاتف', cfg.contactPhone, 'tel:${cfg.contactPhone}'),
                        if (cfg.supportWhatsapp.isNotEmpty)
                          _contactTile(context, Icons.chat_rounded, 'واتساب للدعم', cfg.supportWhatsapp, 'https://wa.me/${cfg.supportWhatsapp.replaceAll(RegExp(r"[^0-9]"), "")}'),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              foregroundColor: LamhahColors.navy,
                            ),
                            onPressed: () => _signOut(context),
                            icon: const Icon(Icons.logout_rounded),
                            label: const Text('تسجيل الخروج', style: TextStyle(fontWeight: FontWeight.bold)),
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
      ),
    );
  }

  Widget _contactTile(BuildContext context, IconData icon, String label, String value, String url) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: LamhahColors.softBlue,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => openExternalLink(context, url),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              Icon(icon, size: 18, color: LamhahColors.navy),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
              ])),
              const Icon(Icons.open_in_new_rounded, size: 16, color: Colors.black45),
            ]),
          ),
        ),
      ),
    );
  }
}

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
      showMessage(context, 'أدخل البريد الإلكتروني وكلمة المرور', isError: true);
      return;
    }

    setState(() => loading = true);

    try {
      await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } on AuthException catch (e) {
      if (mounted) {
        showMessage(context, localizeAuthError(e.message), isError: true);
      }
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'تعذر تسجيل الدخول. تحقق من اتصالك بالإنترنت.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> openForgotPassword() async {
    await showDialog<void>(
      context: context,
      builder: (_) => ForgotPasswordDialog(
        initialEmail: emailController.text.trim(),
      ),
    );
  }

  Future<void> handleInstructorJoinTap() async {
    final shouldRegister = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'الانضمام إلى مدرّسي لمحة',
          style: TextStyle(
            color: LamhahColors.navy,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'لتقديم طلب الانضمام كمدرّس وحفظ حالة طلبك وملاحظات المراجعة، '
          'يرجى تسجيل الدخول إلى حسابك أولاً أو إنشاء حساب جديد ثم التقديم من لوحة التحكم.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لدي حساب (تسجيل الدخول)'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إنشاء حساب جديد'),
          ),
        ],
      ),
    );

    if (shouldRegister == true && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const RegisterPage(wantInstructorAfterSignup: true),
        ),
      );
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
    return Scaffold(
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
                      colors: [LamhahColors.blue, LamhahColors.navy],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: LamhahColors.navy.withValues(alpha: 0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_stories_rounded,
                    size: 48,
                    color: LamhahColors.gold,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'أكاديمية لمحة',
                  style: TextStyle(
                    fontSize: 29,
                    fontWeight: FontWeight.bold,
                    color: LamhahColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'تعلّم اليوم… واصنع مستقبلك',
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                ),
                const SizedBox(height: 32),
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
                            color: LamhahColors.navy,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'أدخل بيانات حسابك للمتابعة',
                          style: TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 22),
                        TextField(
                          controller: emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: appInput(
                            'البريد الإلكتروني',
                            Icons.email_outlined,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: passwordController,
                          obscureText: hidePassword,
                          autofillHints: const [AutofillHints.password],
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
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: openForgotPassword,
                            child: const Text('نسيت كلمة المرور؟'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 54,
                          child: FilledButton(
                            onPressed: loading ? null : login,
                            style: FilledButton.styleFrom(
                              backgroundColor: LamhahColors.navy,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: loading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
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
                        const SizedBox(height: 16),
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
                        const SizedBox(height: 6),
                        TextButton.icon(
                          onPressed: handleInstructorJoinTap,
                          icon: const Icon(Icons.workspace_premium_outlined),
                          label: const Text('أريد الانضمام كمدرّس'),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const VerifyCertificatePage(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.verified_outlined),
                          label: const Text('التحقق من صحة شهادة'),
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
    );
  }
}

class ForgotPasswordDialog extends StatefulWidget {
  final String initialEmail;

  const ForgotPasswordDialog({super.key, required this.initialEmail});

  @override
  State<ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<ForgotPasswordDialog> {
  late final TextEditingController emailCtrl;
  bool sending = false;

  @override
  void initState() {
    super.initState();
    emailCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    emailCtrl.dispose();
    super.dispose();
  }

  Future<void> sendReset() async {
    final email = emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      showMessage(context, 'أدخل بريداً إلكترونياً صحيحاً', isError: true);
      return;
    }

    setState(() => sending = true);
    try {
      await supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: 'https://forexyemeni.github.io/Lamhah-Academy/',
      );
      if (!mounted) return;
      Navigator.pop(context);
      showMessage(
        context,
        'تم إرسال رابط استعادة كلمة المرور إلى بريدك الإلكتروني.',
      );
    } on AuthException catch (e) {
      if (mounted) {
        showMessage(context, localizeAuthError(e.message), isError: true);
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'تعذر إرسال رابط الاستعادة حالياً.', isError: true);
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'استعادة كلمة المرور',
        style: TextStyle(
          color: LamhahColors.navy,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'أدخل بريدك الإلكتروني المسجّل وسنرسل إليك رابطاً لإعادة تعيين كلمة المرور.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: appInput('البريد الإلكتروني', Icons.email_outlined),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: sending ? null : () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
          onPressed: sending ? null : sendReset,
          child: sending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text('إرسال الرابط'),
        ),
      ],
    );
  }
}

class RegisterPage extends StatefulWidget {
  final bool wantInstructorAfterSignup;

  const RegisterPage({super.key, this.wantInstructorAfterSignup = false});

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
      showMessage(context, 'يرجى تعبئة الاسم والبريد وكلمة المرور', isError: true);
      return;
    }

    if (!email.contains('@')) {
      showMessage(context, 'يرجى إدخال بريد إلكتروني صحيح', isError: true);
      return;
    }

    if (password.length < 6) {
      showMessage(context, 'يجب ألا تقل كلمة المرور عن 6 أحرف', isError: true);
      return;
    }

    if (password != confirm) {
      showMessage(context, 'كلمتا المرور غير متطابقتين', isError: true);
      return;
    }

    setState(() => loading = true);

    try {
      final result = await supabase.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: 'https://forexyemeni.github.io/Lamhah-Academy/',
        data: {
          'full_name': name,
          'phone': phone,
        },
      );

      if (!mounted) return;

      // Supabase returns an obfuscated user with empty identities when
      // email confirmation is enabled and the email is already registered!
      final identities = result.user?.identities;
      if (identities != null && identities.isEmpty) {
        showMessage(
          context,
          'هذا البريد الإلكتروني مسجّل بالفعل! يرجى تسجيل الدخول أو استخدام "نسيت كلمة المرور؟".',
          isError: true,
        );
        return;
      }

      if (result.session != null) {
        showMessage(context, 'تم إنشاء الحساب بنجاح');
        if (widget.wantInstructorAfterSignup) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const InstructorApplicationPage(),
            ),
          );
        } else {
          Navigator.pop(context);
        }
      } else {
        showMessage(
          context,
          'تم إنشاء الحساب! يرجى فتح بريدك الإلكتروني وتأكيد الحساب ثم تسجيل الدخول.',
        );
        Navigator.pop(context);
      }
    } on AuthException catch (e) {
      if (mounted) {
        showMessage(context, localizeAuthError(e.message), isError: true);
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'تعذر إنشاء الحساب. حاول مرة أخرى.', isError: true);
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
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب جديد')),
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
                      color: LamhahColors.blue,
                    ),
                    const SizedBox(height: 15),
                    Text(
                      widget.wantInstructorAfterSignup
                          ? 'أنشئ حسابك أولاً للتقديم كمدرّس'
                          : 'مرحباً بك في أكاديمية لمحة',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: LamhahColors.navy,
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
                      decoration: appInput('البريد الإلكتروني', Icons.email),
                    ),
                    const SizedBox(height: 13),
                    TextField(
                      controller: passwordController,
                      obscureText: hidePassword,
                      decoration: appInput('كلمة المرور', Icons.lock).copyWith(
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
                      obscureText: hidePassword,
                      onSubmitted: (_) => register(),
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
                          backgroundColor: LamhahColors.navy,
                        ),
                        child: loading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text('إنشاء الحساب'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.wantInstructorAfterSignup
                          ? 'بعد تفعيل الحساب والدخول يمكنك تعبئة نموذج الانضمام كمدرّس مباشرة.'
                          : 'سيتم إنشاء الحساب بصلاحية طالب تلقائياً.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.black54),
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
