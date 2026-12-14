import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../../core/app_updater.dart';
import '../dashboard/user_dashboard_page.dart';
import '../instructor_application/instructor_application_page.dart';
import '../certificates/verify_certificate_page.dart';

// ───── Medical ECG decorations ─────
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
    final paint = Paint()..color = color..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final glow = Paint()..color = color.withValues(alpha:0.18)..strokeWidth = strokeWidth + 4
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final path = Path();
    final w = size.width, h = size.height, mid = h * 0.65;
    final segLen = w * 0.18;
    path.moveTo(0, mid);
    for (double x = 0; x <= w; x += 1.5) {
      final rel = ((x - w * progress) % segLen + segLen) % segLen;
      double y = mid;
      if (rel < 2) y = mid - 6 * _ecgSin(rel / 2 * _kPi);
      else if (rel >= 10 && rel < 13) y = mid + 6 * ((rel - 10) / 3);
      else if (rel >= 13 && rel < 17) y = mid - (h * 0.55) * _ecgSin((rel - 13) / 4 * _kPi);
      else if (rel >= 17 && rel < 21) y = mid + 18 * _ecgSin((rel - 17) / 4 * _kPi);
      else if (rel >= 28 && rel < 42) y = mid - 14 * _ecgSin((rel - 28) / 14 * _kPi);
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

Widget _ecgBg(Widget child, AnimationController ecg) {
  return Stack(children: [
    Container(decoration: const BoxDecoration(gradient: LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_kBgTop, _kBgMid, _kBgBot]))),
    Positioned(top: -80, right: -60, child: Icon(Icons.add_rounded, size: 320, color: _kTeal.withValues(alpha:0.04))),
    Positioned(bottom: -100, left: -80, child: Icon(Icons.favorite_rounded, size: 280, color: _kPulseRed.withValues(alpha:0.05))),
    Positioned(top: 140, left: 0, right: 0, child: SizedBox(height: 90, child: AnimatedBuilder(animation: ecg,
      builder: (_, __) => CustomPaint(painter: _AuthEcgPainter(progress: ecg.value, color: _kTeal.withValues(alpha:0.45)))))),
    Positioned(top: 320, left: 0, right: 0, child: SizedBox(height: 70, child: AnimatedBuilder(animation: ecg,
      builder: (_, __) => CustomPaint(painter: _AuthEcgPainter(progress: (ecg.value + 0.4) % 1.0, color: _kPulseRed.withValues(alpha:0.28), strokeWidth: 1.3))))),
    Positioned(top: 520, left: 0, right: 0, child: SizedBox(height: 70, child: AnimatedBuilder(animation: ecg,
      builder: (_, __) => CustomPaint(painter: _AuthEcgPainter(progress: (ecg.value + 0.75) % 1.0, color: _kLifeGreen.withValues(alpha:0.22), strokeWidth: 1.2))))),
    Positioned(left: 12, bottom: 12, child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.favorite_rounded, color: _kPulseRed.withValues(alpha:0.55), size: 10),
      const SizedBox(width: 4),
      Text('ECG • LIVE', style: TextStyle(color: _kTeal.withValues(alpha:0.55), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
    ])),
    SafeArea(child: child),
  ]);
}

Widget _medicalLogo() => Container(
  width: 100, height: 100,
  decoration: BoxDecoration(shape: BoxShape.circle,
    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_kTeal, _kLifeGreen, Color(0xFF0D9488)]),
    boxShadow: [
      BoxShadow(color: _kTeal.withValues(alpha:0.4), blurRadius: 40, offset: const Offset(0,14)),
      BoxShadow(color: _kPulseRed.withValues(alpha:0.2), blurRadius: 50, offset: const Offset(0,6)),
    ]),
  child: Stack(alignment: Alignment.center, children: [
    Container(width: 84, height: 84, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha:0.25), width: 1.5))),
    const Icon(Icons.medical_services_rounded, color: Colors.white, size: 46),
    const Positioned(bottom: 8, right: 10, child: Icon(Icons.favorite_rounded, color: _kPulseRed, size: 18)),
  ]),
);

Widget _glassCard({required List<Widget> children}) => Container(
  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha:0.93),
    borderRadius: BorderRadius.circular(24),
    boxShadow: [BoxShadow(color: _kTeal.withValues(alpha:0.2), blurRadius: 30, offset: const Offset(0,10))],
  ),
  child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)),
);

Widget _medicalFooter() => Padding(padding: const EdgeInsets.only(top: 18),
  child: Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.favorite_rounded, color: _kPulseRed.withValues(alpha:0.7), size: 12),
    const SizedBox(width: 6),
    const Text('أكاديمية لمحة الطبية', style: TextStyle(color: Colors.white60, fontSize: 11)),
  ]));

// App title below logo
Widget _appTitle(String subtitle) => Column(children: [
  const Text('أكاديمية لمحة', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.3)),
  const SizedBox(height: 6),
  Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 24, height: 2, color: _kTeal.withValues(alpha:0.6)),
    const SizedBox(width: 10),
    Text(subtitle, style: const TextStyle(fontSize: 14, color: Colors.white70, fontWeight: FontWeight.w500)),
    const SizedBox(width: 10),
    Container(width: 24, height: 2, color: _kTeal.withValues(alpha:0.6)),
  ]),
]);

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _checked = false;
  bool _isRecovery = false;
  bool _dismissedRecovery = false;

  @override
  void initState() {
    super.initState();
    // NOTE: We do NOT call isRecoveryUrl() or access Uri.base here.
    // Recovery detection relies SOLELY on the onAuthStateChange stream event
    // (AuthChangeEvent.passwordRecovery), which Supabase fires after processing
    // recovery tokens. This avoids any risk of false positives or navigation
    // side effects from early URL access.
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdate());
  }

  Future<void> _checkUpdate() async {
    await AppUpdater.guardStartup(context);
    if (mounted) setState(() => _checked = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked) {
      return pageLoading();
    }
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final authState = snapshot.data;
        final session = supabase.auth.currentSession;
        final event = authState?.event;

        // Detect password recovery flow (user clicked reset link in email).
        // Supabase Flutter automatically reads #access_token=...&type=recovery
        // from the URL hash, establishes a recovery session, and fires the
        // passwordRecovery event exactly ONCE per link click.
        final isRecoveryEvent = event == AuthChangeEvent.passwordRecovery;

        // Lock in recovery mode when the event fires — once dismissed (after
        // successful password change) we never return to recovery UI even if
        // the stream fires a stale event. The flag is set synchronously via
        // setState so there is NO flash of UserDashboard.
        if (isRecoveryEvent && session != null && !_isRecovery && !_dismissedRecovery) {
          // Schedule setState after this frame completes (we cannot call
          // setState during build). The local `showRecovery` below already
          // returns the recovery page on THIS frame, so the UI is correct
          // immediately; setState just persists the flag for future builds.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _isRecovery = true);
          });
        }

        // Compute what to show RIGHT NOW, without waiting for setState:
        // - If recovery was previously locked in (_isRecovery) → recovery page
        // - If the recovery event just fired and session exists → recovery page
        //   (avoids flash of UserDashboard before _isRecovery is persisted)
        // - If user explicitly dismissed recovery (_dismissedRecovery) → normal flow
        final showRecovery = session != null &&
            !_dismissedRecovery &&
            (_isRecovery || isRecoveryEvent);

        if (showRecovery) {
          return _PasswordRecoveryPage(
            onDone: () {
              // Password changed successfully (or user cancelled).
              // Dismiss recovery and return to normal auth flow.
              if (mounted) {
                setState(() {
                  _isRecovery = false;
                  _dismissedRecovery = true;
                });
              }
            },
          );
        }

        if (session != null) {
          return UserDashboard(key: ValueKey(session.user.id));
        }

        // Logged out — reset dismissed flag for next login cycle
        if (_isRecovery || _dismissedRecovery) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _isRecovery = false;
                _dismissedRecovery = false;
              });
            }
          });
        }
        return const LoginPage();
      },
    );
  }
}

/// Page shown when user clicks a password-reset link from their email.
/// Supabase establishes a recovery session automatically from the URL hash;
/// this page lets them set a new password.
class _PasswordRecoveryPage extends StatefulWidget {
  final VoidCallback onDone;
  const _PasswordRecoveryPage({required this.onDone});

  @override
  State<_PasswordRecoveryPage> createState() => _PasswordRecoveryPageState();
}

class _PasswordRecoveryPageState extends State<_PasswordRecoveryPage> {
  final _newPassCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _saving = false;
  bool _obscure = true;

  @override
  void dispose() {
    _newPassCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _setNewPassword() async {
    final newPass = _newPassCtrl.text;
    final confirm = _confirmCtrl.text;
    if (newPass.length < 6) {
      showMessage(context, 'كلمة المرور الجديدة يجب ألا تقل عن 6 أحرف', isError: true);
      return;
    }
    if (newPass != confirm) {
      showMessage(context, 'كلمتا المرور غير متطابقتين', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await supabase.auth.updateUser(UserAttributes(password: newPass));
      if (!mounted) return;
      showMessage(context, 'تم تغيير كلمة المرور بنجاح! يمكنك الآن استخدام كلمة المرور الجديدة.');
      widget.onDone();
    } on AuthException catch (e) {
      if (mounted) showMessage(context, localizeAuthError(e.message), isError: true);
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر تغيير كلمة المرور: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [_kBgTop, _kBgMid, _kBgBot],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.lock_reset_rounded, size: 64, color: _kTeal),
                          const SizedBox(height: 16),
                          const Text(
                            'تعيين كلمة مرور جديدة',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _kBgTop),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'أدخل كلمة المرور الجديدة ثم اضغط حفظ.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.black54, fontSize: 14),
                          ),
                          const SizedBox(height: 24),
                          TextField(
                            controller: _newPassCtrl,
                            obscureText: _obscure,
                            decoration: InputDecoration(
                              labelText: 'كلمة المرور الجديدة',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                                onPressed: () => setState(() => _obscure = !_obscure),
                              ),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _confirmCtrl,
                            obscureText: _obscure,
                            decoration: const InputDecoration(
                              labelText: 'تأكيد كلمة المرور',
                              prefixIcon: Icon(Icons.lock_outline),
                              border: OutlineInputBorder(),
                            ),
                            onSubmitted: (_) => _setNewPassword(),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: _kTeal,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: _saving ? null : _setNewPassword,
                              icon: _saving
                                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.check_circle_outline),
                              label: Text(_saving ? 'جاري الحفظ...' : 'حفظ كلمة المرور الجديدة',
                                  style: const TextStyle(fontSize: 16)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () {
                                    // Dismiss recovery UI first (prevents Dashboard flash)
                                    // then sign out — stream will fire signedOut and
                                    // AuthGate will reset to LoginPage.
                                    widget.onDone();
                                    supabase.auth.signOut();
                                  },
                            child: const Text('إلغاء والعودة لتسجيل الدخول'),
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
      ),
    );
  }
}

class BannedAccountPage extends StatefulWidget {
  final String? status;
  final String? reason;
  const BannedAccountPage({super.key, this.status, this.reason});

  @override
  State<BannedAccountPage> createState() => _BannedAccountPageState();
}

class _BannedAccountPageState extends State<BannedAccountPage> {
  bool checking = false;
  Map<String, dynamic> settings = {};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final rows = await supabase.from('platform_settings').select('id').limit(1);
      if (!mounted) return;
      if (rows is List && rows.isNotEmpty) {
        setState(() => settings = Map<String, dynamic>.from(rows.first as Map));
      }
    } catch (_) {}
    // Load new columns one at a time so missing columns don't break the page
    try {
      final r2 = await supabase.from('platform_settings').select('support_whatsapp,support_email,banned_message,contact_phone,academy_name').limit(1);
      if (r2 is List && r2.isNotEmpty && mounted) {
        final m = Map<String, dynamic>.from(r2.first as Map);
        setState(() {
          settings['support_whatsapp'] = m['support_whatsapp'];
          settings['support_email'] = m['support_email'];
          settings['banned_message'] = m['banned_message'];
          settings['contact_phone'] = m['contact_phone'];
          settings['academy_name'] = m['academy_name'];
        });
      }
    } catch (_) {}
  }

  Future<void> _retry() async {
    setState(() => checking = true);
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) {
        if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AuthGate()));
        return;
      }
      final p = await supabase.from('profiles').select('account_status').eq('id', uid).maybeSingle();
      final st = (p?['account_status'] ?? 'active').toString();
      if (st == 'active' && mounted) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => UserDashboard(key: ValueKey(uid))));
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => checking = false);
  }

  String get _status {
    final s = (widget.status ?? 'suspended').toLowerCase();
    if (s.contains('archived') || s.contains('deleted')) return 'archived';
    if (s.contains('banned')) return 'banned';
    if (s.contains('pending')) return 'pending';
    if (s.contains('email') || s.contains('verif')) return 'unverified';
    return 'suspended';
  }

  String get _title {
    switch (_status) {
      case 'banned': return 'تم حظر حسابك';
      case 'archived': return 'تمت أرشفة الحساب';
      case 'pending': return 'الحساب قيد المراجعة';
      case 'unverified': return 'يرجى تأكيد بريدك الإلكتروني';
      default: return 'الحساب موقوف مؤقتاً';
    }
  }

  String get _msg {
    final custom = settings['banned_message']?.toString() ?? '';
    if (custom.isNotEmpty && _status == 'banned') return custom;
    switch (_status) {
      case 'banned': return 'تم حظر حسابك بشكل دائم من قِبل الإدارة. يرجى التواصل مع الدعم الفني للاستفسار.';
      case 'archived': return 'تمت أرشفة هذا الحساب من قِبل الإدارة. البيانات محفوظة لكن لا يمكن تسجيل الدخول. يرجى التواصل مع الدعم الفني إذا كنت تعتقد أن هذا خطأ.';
      case 'pending': return 'حسابك قيد المراجعة من قِبل الإدارة. سيتم تفعيله قريباً.';
      case 'unverified': return 'يرجى تفقد بريدك الإلكتروني والضغط على رابط التأكيد لتفعيل الحساب.';
      default: return 'حسابك موقوف مؤقتاً. يرجى التواصل مع الدعم الفني.';
    }
  }

  IconData get _icon {
    switch (_status) {
      case 'banned': return Icons.block_rounded;
      case 'archived': return Icons.inventory_2_rounded;
      case 'pending': return Icons.hourglass_empty_rounded;
      case 'unverified': return Icons.mark_email_unread_rounded;
      default: return Icons.warning_amber_rounded;
    }
  }

  Color get _color {
    switch (_status) {
      case 'banned': return Colors.redAccent;
      case 'archived': return Colors.blueGrey;
      case 'pending': return Colors.orangeAccent;
      case 'unverified': return Colors.amber;
      default: return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final whatsapp = settings['support_whatsapp']?.toString() ?? '';
    final email = settings['support_email']?.toString() ?? '';
    final phone = settings['contact_phone']?.toString() ?? '';
    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A2332), Color(0xFF0F1923), Color(0xFF0B1120)],
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72, height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFD4AF37), Color(0xFFB8941F)]),
                    boxShadow: [BoxShadow(color: const Color(0xFFD4AF37).withValues(alpha:0.3), blurRadius: 30, spreadRadius: 2)],
                  ),
                  child: const Icon(Icons.local_hospital_rounded, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 10),
                Text(settings['academy_name']?.toString() ?? 'أكاديمية لمحة',
                    style: TextStyle(color: Colors.white.withValues(alpha:0.85), fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.4)),
                const SizedBox(height: 28),
                Container(
                  width: 90, height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _color.withValues(alpha: 0.12),
                    border: Border.all(color: _color, width: 2),
                  ),
                  child: Icon(_icon, color: _color, size: 48),
                ),
                const SizedBox(height: 24),
                Text(_title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 12),
                Text(_msg, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 14, height: 1.7), textAlign: TextAlign.center),
                if (widget.reason != null && widget.reason!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _color.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _color.withValues(alpha:0.25)),
                    ),
                    child: Text('السبب: ${widget.reason}', style: TextStyle(color: Colors.white.withValues(alpha:0.8), fontSize: 13)),
                  ),
                ],
                const SizedBox(height: 28),
                if (whatsapp.isNotEmpty || email.isNotEmpty || phone.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: Column(children: [
                      const Text('للتواصل مع الإدارة:', style: TextStyle(color: Color(0xFF2DD4BF), fontSize: 13, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      if (whatsapp.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(children: [
                            const Icon(Icons.chat_rounded, color: Color(0xFF25D366), size: 18),
                            const SizedBox(width: 10),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text('واتساب', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                              Text(whatsapp, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                            ])),
                          ]),
                        ),
                      if (phone.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(children: [
                            const Icon(Icons.call_rounded, color: Color(0xFF2DD4BF), size: 18),
                            const SizedBox(width: 10),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text('الهاتف', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                              Text(phone, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                            ])),
                          ]),
                        ),
                      if (email.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(children: [
                            const Icon(Icons.email_outlined, color: Color(0xFF2DD4BF), size: 18),
                            const SizedBox(width: 10),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text('البريد الإلكتروني', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                              Text(email, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                            ])),
                          ]),
                        ),
                    ]),
                  ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2DD4BF),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: checking ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                         : const Icon(Icons.refresh_rounded),
                    label: Text(checking ? 'جارٍ التحقق...' : 'إعادة المحاولة'),
                    onPressed: checking ? null : _retry,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('تسجيل الخروج'),
                    onPressed: () => supabase.auth.signOut(),
                  ),
                ),
              ],
            ),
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
  late final AnimationController _ecgCtrl = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 3200),
  )..repeat();

  @override
  void dispose() {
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
      await supabase.auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (e) {
      if (mounted) showMessage(context, localizeAuthError(e.message), isError: true);
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر تسجيل الدخول. تحقق من اتصالك بالإنترنت.', isError: true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> openForgotPassword() async {
    await showDialog<void>(context: context, builder: (_) => ForgotPasswordDialog(initialEmail: emailController.text.trim()));
  }

  Future<void> handleInstructorJoinTap() async {
    final shouldRegister = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('الانضمام إلى مدربي لمحة', style: TextStyle(color: LamhahColors.navy, fontWeight: FontWeight.bold)),
      content: const Text('لتقديم طلب الانضمام كمدرب، يرجى تسجيل الدخول أو إنشاء حساب جديد ثم التقديم من لوحة التحكم.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لدي حساب (تسجيل الدخول)')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy), onPressed: () => Navigator.pop(ctx, true), child: const Text('إنشاء حساب جديد')),
      ],
    ));
    if (shouldRegister == true && mounted) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterPage(wantInstructorAfterSignup: true)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _ecgBg(
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(children: [
                _medicalLogo(),
                const SizedBox(height: 22),
                _appTitle('تعلّم الطب… واصنع مستقبلاً صحياً'),
                const SizedBox(height: 28),
                _glassCard(children: [
                  Row(children: [
                    Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: _kTeal.withValues(alpha:0.2), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.login_rounded, color: _kTeal, size: 22)),
                    const SizedBox(width: 10),
                    const Text('تسجيل الدخول', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                  ]),
                  const SizedBox(height: 4),
                  const Text('أدخل بيانات حسابك للمتابعة', style: TextStyle(color: Colors.black54, fontSize: 12)),
                  const SizedBox(height: 22),
                  TextField(controller: emailController, keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: appInput('البريد الإلكتروني', Icons.email_outlined)),
                  const SizedBox(height: 16),
                  TextField(controller: passwordController, obscureText: hidePassword,
                    autofillHints: const [AutofillHints.password], onSubmitted: (_) => login(),
                    decoration: appInput('كلمة المرور', Icons.lock_outline).copyWith(
                      suffixIcon: IconButton(onPressed: () => setState(() => hidePassword = !hidePassword),
                        icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
                  Align(alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(onPressed: openForgotPassword, child: const Text('نسيت كلمة المرور؟'))),
                  const SizedBox(height: 8),
                  SizedBox(height: 54, child: FilledButton(
                    onPressed: loading ? null : login,
                    style: FilledButton.styleFrom(backgroundColor: _kTeal, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: loading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Text('دخول إلى الأكاديمية', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  )),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterPage())),
                    icon: const Icon(Icons.person_add_alt_1), label: const Text('إنشاء حساب طالب جديد')),
                  const SizedBox(height: 6),
                  TextButton.icon(onPressed: handleInstructorJoinTap, icon: const Icon(Icons.workspace_premium_outlined), label: const Text('أريد الانضمام كمدرب')),
                  TextButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VerifyCertificatePage())),
                    icon: const Icon(Icons.verified_outlined), label: const Text('التحقق من صحة شهادة')),
                ]),
                _medicalFooter(),
              ]),
            ),
          ),
        ),
        _ecgCtrl,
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
      await supabase.auth.resetPasswordForEmail(email, redirectTo: appWebBaseUrl());
      if (!mounted) return;
      Navigator.pop(context);
      showMessage(context, 'تم إرسال رابط استعادة كلمة المرور إلى بريدك الإلكتروني.');
    } on AuthException catch (e) {
      if (mounted) showMessage(context, localizeAuthError(e.message), isError: true);
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر إرسال رابط الاستعادة حالياً.', isError: true);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('استعادة كلمة المرور', style: TextStyle(color: LamhahColors.navy, fontWeight: FontWeight.bold)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('أدخل بريدك الإلكتروني المسجّل وسنرسل إليك رابطاً لإعادة تعيين كلمة المرور.'),
        const SizedBox(height: 16),
        TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: appInput('البريد الإلكتروني', Icons.email_outlined)),
      ]),
      actions: [
        TextButton(onPressed: sending ? null : () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy), onPressed: sending ? null : sendReset,
          child: sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('إرسال الرابط')),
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
  late final AnimationController _ecgCtrl = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 3200),
  )..repeat();

  @override
  void dispose() {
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
      showMessage(context, 'يرجى تعبئة الاسم والبريد وكلمة المرور', isError: true); return;
    }
    if (!email.contains('@')) { showMessage(context, 'يرجى إدخال بريد إلكتروني صحيح', isError: true); return; }
    if (password.length < 6) { showMessage(context, 'يجب ألا تقل كلمة المرور عن 6 أحرف', isError: true); return; }
    if (password != confirm) { showMessage(context, 'كلمتا المرور غير متطابقتين', isError: true); return; }
    setState(() => loading = true);
    try {
      final result = await supabase.auth.signUp(email: email, password: password,
        emailRedirectTo: appWebBaseUrl(),
        data: {'full_name': name, 'phone': phone});
      if (!mounted) return;
      final identities = result.user?.identities;
      if (identities != null && identities.isEmpty) {
        showMessage(context, 'هذا البريد الإلكتروني مسجّل بالفعل! يرجى تسجيل الدخول أو استخدام "نسيت كلمة المرور؟".', isError: true);
        return;
      }
      if (result.session != null) {
        showMessage(context, 'تم إنشاء الحساب بنجاح');
        if (widget.wantInstructorAfterSignup) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const InstructorApplicationPage()));
        } else { Navigator.pop(context); }
      } else {
        showMessage(context, 'تم إنشاء الحساب! يرجى فتح بريدك الإلكتروني وتأكيد الحساب ثم تسجيل الدخول.');
        Navigator.pop(context);
      }
    } on AuthException catch (e) {
      if (mounted) showMessage(context, localizeAuthError(e.message), isError: true);
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر إنشاء الحساب. حاول مرة أخرى.', isError: true);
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
        backgroundColor: Colors.transparent, elevation: 0, iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _ecgBg(
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(children: [
                _medicalLogo(),
                const SizedBox(height: 20),
                _glassCard(children: [
                  Row(children: [
                    Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: _kLifeGreen.withValues(alpha:0.2), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.person_add_rounded, color: _kLifeGreen, size: 22)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(
                      widget.wantInstructorAfterSignup ? 'التقديم كمدرب' : 'إنشاء حساب جديد',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: LamhahColors.navy))),
                  ]),
                  const SizedBox(height: 4),
                  const Text('مرحباً بك في أكاديمية لمحة الطبية', style: TextStyle(color: Colors.black54, fontSize: 12)),
                  const SizedBox(height: 20),
                  TextField(controller: nameController, decoration: appInput('الاسم الكامل', Icons.person)),
                  const SizedBox(height: 13),
                  TextField(controller: phoneController, keyboardType: TextInputType.phone, decoration: appInput('رقم الهاتف', Icons.phone)),
                  const SizedBox(height: 13),
                  TextField(controller: emailController, keyboardType: TextInputType.emailAddress, decoration: appInput('البريد الإلكتروني', Icons.email)),
                  const SizedBox(height: 13),
                  TextField(controller: passwordController, obscureText: hidePassword,
                    decoration: appInput('كلمة المرور', Icons.lock).copyWith(
                      suffixIcon: IconButton(onPressed: () => setState(() => hidePassword = !hidePassword),
                        icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off)))),
                  const SizedBox(height: 13),
                  TextField(controller: confirmController, obscureText: hidePassword, onSubmitted: (_) => register(),
                    decoration: appInput('تأكيد كلمة المرور', Icons.lock_outline)),
                  const SizedBox(height: 22),
                  SizedBox(height: 52, child: FilledButton(
                    onPressed: loading ? null : register,
                    style: FilledButton.styleFrom(backgroundColor: _kTeal),
                    child: loading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Text('إنشاء الحساب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  )),
                  const SizedBox(height: 12),
                  Text(
                    widget.wantInstructorAfterSignup ? 'بعد تفعيل الحساب والدخول يمكنك تعبئة نموذج الانضمام كمدرب مباشرة.' : 'سيتم إنشاء الحساب بصلاحية طالب تلقائياً.',
                    textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                ]),
                _medicalFooter(),
              ]),
            ),
          ),
        ),
        _ecgCtrl,
      ),
    );
  }
}
