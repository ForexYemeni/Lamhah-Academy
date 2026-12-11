import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../../core/app_updater.dart';
import '../dashboard/user_dashboard_page.dart';
import '../instructor_application/instructor_application_page.dart';
import '../certificates/verify_certificate_page.dart';

// ───── Medical theme constants ─────
const _kTeal = Color(0xFF2DD4BF);
const _kPulseRed = Color(0xFFEF4444);
const _kLifeGreen = Color(0xFF10B981);
const _kBgTop = Color(0xFF061528);
const _kBgMid = Color(0xFF0A2A4A);
const _kBgBot = Color(0xFF031224);
const _kPi = 3.141592653589793;

double _ecgSin(double v) => v - v*v*v/6 + v*v*v*v*v/120;

class _AuthEcgPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;
  _AuthEcgPainter({required this.progress, required this.color, this.strokeWidth = 1.8});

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
    final w = size.width, h = size.height, mid = h * 0.65;
    final segLen = w * 0.18;
    path.moveTo(0, mid);
    for (double x = 0; x <= w; x += 1.5) {
      final rel = ((x - w * progress) % segLen + segLen) % segLen;
      double y = mid;
      if (rel < 2) { y = mid - 6 * _ecgSin(rel / 2 * _kPi); }
      else if (rel >= 10 && rel < 13) { y = mid + 6 * ((rel - 10) / 3); }
      else if (rel >= 13 && rel < 17) { y = mid - (h * 0.55) * _ecgSin((rel - 13) / 4 * _kPi); }
      else if (rel >= 17 && rel < 21) { y = mid + 18 * _ecgSin((rel - 17) / 4 * _kPi); }
      else if (rel >= 28 && rel < 42) { y = mid - 14 * _ecgSin((rel - 28) / 14 * _kPi); }
      path.lineTo(x, y);
    }
    canvas.drawPath(path, glow);
    canvas.drawPath(path, paint);
    final cx = (w * progress) % w;
    canvas.drawCircle(Offset(cx, mid), 3, Paint()..color = color);
  }
  @override
  bool shouldRepaint(covariant _AuthEcgPainter old) => old.progress != progress;
}

class _MedicalAuthBackground extends StatelessWidget {
  final AnimationController heartbeat;
  final AnimationController ecg;
  final Widget child;
  const _MedicalAuthBackground({required this.heartbeat, required this.ecg, required this.child});

  double _beatAt(double t, double off) {
    final p = ((t - off) % 1.0);
    if (p < 0.08) return 1.0;
    if (p < 0.12) return 0.0;
    if (p < 0.18) return 1.0;
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [_kBgTop, _kBgMid, _kBgBot]))),
        Positioned(top: -80, right: -60,
          child: Icon(Icons.add_rounded, size: 320, color: _kTeal.withValues(alpha:0.04))),
        Positioned(bottom: -100, left: -80,
          child: Icon(Icons.favorite_rounded, size: 280, color: _kPulseRed.withValues(alpha:0.05))),
        Positioned(top: 140, left: 0, right: 0,
          child: SizedBox(height: 90, child: AnimatedBuilder(animation: ecg,
            builder: (_, __) => CustomPaint(painter: _AuthEcgPainter(progress: ecg.value, color: _kTeal.withValues(alpha:0.45)))))),
        Positioned(top: 320, left: 0, right: 0,
          child: SizedBox(height: 70, child: AnimatedBuilder(animation: ecg,
            builder: (_, __) => CustomPaint(painter: _AuthEcgPainter(progress: (ecg.value + 0.4) % 1.0, color: _kPulseRed.withValues(alpha:0.28), strokeWidth: 1.3))))),
        Positioned(top: 520, left: 0, right: 0,
          child: SizedBox(height: 70, child: AnimatedBuilder(animation: ecg,
            builder: (_, __) => CustomPaint(painter: _AuthEcgPainter(progress: (ecg.value + 0.75) % 1.0, color: _kLifeGreen.withValues(alpha:0.25), strokeWidth: 1.2))))),
        SafeArea(child: child),
        // Bottom-left ECG pulse badge
        Positioned(left: 16, bottom: 16,
          child: AnimatedBuilder(animation: heartbeat, builder: (_, __) {
            final t = heartbeat.value;
            final s = 1.0 + 0.2 * (_beatAt(t, 0.0) + _beatAt(t, 0.18));
            return Transform.scale(scale: s, child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.favorite_rounded, color: _kPulseRed.withValues(alpha:0.6), size: 12),
              const SizedBox(width: 4),
              Text('ECG • LIVE', style: TextStyle(color: _kTeal.withValues(alpha:0.6), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
            ]));
          })),
      ],
    );
  }
}

Widget _medicalLogo(AnimationController ctrl) {
  double beatAt(double t, double off) {
    final p = ((t - off) % 1.0);
    if (p < 0.08) return 1.0;
    if (p < 0.12) return 0.0;
    if (p < 0.18) return 1.0;
    return 0.0;
  }
  return AnimatedBuilder(animation: ctrl, builder: (_, __) {
    final t = ctrl.value;
    final beat = 1.0 + 0.10 * (beatAt(t, 0.0) + beatAt(t, 0.18));
    return Transform.scale(scale: beat, child: Container(
      width: 100, height: 100,
      decoration: BoxDecoration(shape: BoxShape.circle,
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [_kTeal, _kLifeGreen, Color(0xFF0D9488)]),
        boxShadow: [
          BoxShadow(color: _kTeal.withValues(alpha:0.4), blurRadius: 40, offset: const Offset(0,14)),
          BoxShadow(color: _kPulseRed.withValues(alpha:0.2), blurRadius: 50, offset: const Offset(0,6)),
        ]),
      child: Stack(alignment: Alignment.center, children: [
        Container(width: 84, height: 84, decoration: BoxDecoration(shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha:0.25), width: 1.5))),
        const Icon(Icons.medical_services_rounded, color: Colors.white, size: 46),
        const Positioned(bottom: 8, right: 10,
          child: Icon(Icons.favorite_rounded, color: _kPulseRed, size: 18)),
      ]),
    ));
  });
}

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

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool loading = false;
  bool hidePassword = true;

  late final AnimationController _heartbeatCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  late final AnimationController _ecgCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();

  @override
  void dispose() {
    _heartbeatCtrl.dispose();
    _ecgCtrl.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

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
      backgroundColor: Colors.transparent,
      body: _MedicalAuthBackground(heartbeat: _heartbeatCtrl, ecg: _ecgCtrl, child:
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  _medicalLogo(_heartbeatCtrl),
                  const SizedBox(height: 22),
                  const Text(
                    'أكاديمية لمحة',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.3),
                  ),
                  const SizedBox(height: 6),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 24, height: 2, color: _kTeal.withValues(alpha:0.6)),
                    const SizedBox(width: 10),
                    const Text('تعلّم الطب… واصنع مستقبلاً صحياً', style: TextStyle(fontSize: 14, color: Colors.white70, fontWeight: FontWeight.w500)),
                    const SizedBox(width: 10),
                    Container(width: 24, height: 2, color: _kTeal.withValues(alpha:0.6)),
                  ]),
                const SizedBox(height: 28),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha:0.08),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: _kTeal.withValues(alpha:0.25)),
                    boxShadow: [BoxShadow(color: _kTeal.withValues(alpha:0.15), blurRadius: 30, offset: const Offset(0,10))],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: _kTeal.withValues(alpha:0.2), borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.login_rounded, color: _kTeal, size: 22)),
                          const SizedBox(width: 10),
                          const Text('تسجيل الدخول', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                        ]),
                        const SizedBox(height: 6),
                        const Text('أدخل بيانات حسابك للمتابعة', style: TextStyle(color: Colors.white60)),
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
                              backgroundColor: _kTeal,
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
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.favorite_rounded, color: _kPulseRed.withValues(alpha:0.7), size: 12),
                  const SizedBox(width: 6),
                  const Text('أكاديمية لمحة الطبية  •  منصة تعليمية تصنع مستقبلاً صحياً', style: TextStyle(color: Colors.white60, fontSize: 11)),
                ]),
              ],
            ),
          ),
        ),
      ),
    ));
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

class _RegisterPageState extends State<RegisterPage> with TickerProviderStateMixin {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  bool loading = false;
  bool hidePassword = true;

  late final AnimationController _heartbeatCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  late final AnimationController _ecgCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();

  @override
  void dispose() {
    _heartbeatCtrl.dispose();
    _ecgCtrl.dispose();
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('إنشاء حساب جديد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _MedicalAuthBackground(heartbeat: _heartbeatCtrl, ecg: _ecgCtrl, child:
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(children: [
                _medicalLogo(_heartbeatCtrl),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha:0.08),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: _kTeal.withValues(alpha:0.25)),
                    boxShadow: [BoxShadow(color: _kTeal.withValues(alpha:0.15), blurRadius: 30, offset: const Offset(0,10))],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: _kLifeGreen.withValues(alpha:0.2), borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.person_add_rounded, color: _kLifeGreen, size: 22)),
                          const SizedBox(width: 10),
                          Expanded(child: Text(
                            widget.wantInstructorAfterSignup
                                ? 'أنشئ حسابك أولاً للتقديم كمدرّس'
                                : 'إنشاء حساب جديد',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                          )),
                        ]),
                        const SizedBox(height: 6),
                        const Text('مرحباً بك في أكاديمية لمحة الطبية', style: TextStyle(color: Colors.white60, fontSize: 12)),
                        const SizedBox(height: 20),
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
                          backgroundColor: _kTeal,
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
                            : const Text('إنشاء الحساب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.wantInstructorAfterSignup
                          ? 'بعد تفعيل الحساب والدخول يمكنك تعبئة نموذج الانضمام كمدرّس مباشرة.'
                          : 'سيتم إنشاء الحساب بصلاحية طالب تلقائياً.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.favorite_rounded, color: _kPulseRed.withValues(alpha:0.7), size: 12),
                  const SizedBox(width: 6),
                  const Text('أكاديمية لمحة الطبية', style: TextStyle(color: Colors.white60, fontSize: 11)),
                ]),
              ],
            ),
          ),
        ),
      ),
    ));
  }
}
