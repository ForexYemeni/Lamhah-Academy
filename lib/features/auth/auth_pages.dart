import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../../core/app_updater.dart';
import '../../core/web_entry.dart';
import '../dashboard/user_dashboard_page.dart';
import '../courses/courses_hub_page.dart';
import '../guest_mode/guest_mode_service_and_ui.dart';
import '../instructor_application/instructor_application_page.dart';
import '../certificates/verify_certificate_page.dart';
import 'password_recovery.dart';
import 'password_recovery_page.dart';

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
  width: 126, height: 126,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    border: Border.all(color: LamhahColors.gold, width: 3),
    boxShadow: [
      BoxShadow(color: LamhahColors.gold.withValues(alpha: 0.45), blurRadius: 32, spreadRadius: 2),
      BoxShadow(color: LamhahColors.blue.withValues(alpha: 0.35), blurRadius: 48, offset: const Offset(0, 10)),
    ],
  ),
  child: ClipOval(
    child: Image.asset(
      'assets/images/lamhah_logo.jpg',
      fit: BoxFit.cover,
      width: 126,
      height: 126,
      errorBuilder: (_, __, ___) => Image.network(
        '/lamhah_logo.jpg',
        fit: BoxFit.cover,
        width: 126,
        height: 126,
        errorBuilder: (_, __, ___) => Container(
          width: 126,
          height: 126,
          color: const Color(0xFF0A1D37),
          alignment: Alignment.center,
          child: const Icon(
            Icons.local_hospital_rounded,
            color: Color(0xFFD4AF37),
            size: 54,
          ),
        ),
      ),
    ),
  ),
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
  final PasswordRecoveryLink initialRecoveryLink;
  const AuthGate({super.key, this.initialRecoveryLink = const PasswordRecoveryLink.none()});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<AuthState>? _authSubscription;
  Timer? _recoveryTimeout;
  late PasswordRecoveryGateState _recovery;
  Session? _session;

  @override
  void initState() {
    super.initState();
    _recovery = PasswordRecoveryGateState.fromLink(widget.initialRecoveryLink);
    _session = supabase.auth.currentSession;
    _authSubscription = supabase.auth.onAuthStateChange.listen(
      _handleAuthEvent,
      onError: (Object _, StackTrace __) {
        if (!mounted) return;
        final next = _recovery.failed();
        if (next != _recovery) {
          _recoveryTimeout?.cancel();
          setState(() => _recovery = next);
        }
      },
    );
    if (_recovery.status == PasswordRecoveryStatus.checking) {
      // Supabase handles the initial URI before runApp and replays its latest
      // auth state. A failed exchange is not replayed, so the captured URI is
      // needed to show an actionable error instead of silently opening login.
      _recoveryTimeout = Timer(const Duration(seconds: 2), () {
        if (!mounted) return;
        final next = _recovery.failed();
        if (next != _recovery) setState(() => _recovery = next);
      });
    }
    // Run update check non-blocking in background so AuthGate renders immediately.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_recovery.isRecovery) AppUpdater.guardStartup(context);
    });
  }

  void _handleAuthEvent(AuthState data) {
    if (!mounted) return;
    final current = supabase.auth.currentSession;
    final hasSession = data.session != null && current != null &&
        data.session!.user.id == current.user.id;
    final next = _recovery.onAuthEvent(data.event,
        hasSession: hasSession, fromBroadcast: data.fromBroadcast);
    if (next.status != PasswordRecoveryStatus.checking) _recoveryTimeout?.cancel();
    setState(() {
      _recovery = next;
      _session = current;
    });
  }

  Future<void> _leaveRecovery() async {
    final hadRecoverySession = _recovery.status == PasswordRecoveryStatus.ready;
    _recoveryTimeout?.cancel();
    clearPasswordRecoveryWebUrl();
    if (!mounted) return;
    setState(() => _recovery = _recovery.exit());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppUpdater.guardStartup(context);
    });
    if (hadRecoverySession) {
      try {
        await supabase.auth.signOut();
      } catch (_) {
        // The SDK removes a local session before making the network request.
      }
    }
  }

  void _completeRecovery() {
    _recoveryTimeout?.cancel();
    setState(() => _recovery = _recovery.complete());
    clearPasswordRecoveryWebUrl();
    // The recovery session must not silently grant dashboard access after a
    // password change. The success screen stays visible while the session ends.
    unawaited(supabase.auth.signOut().catchError((Object _) {}));
  }

  @override
  void dispose() {
    _recoveryTimeout?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_recovery.isRecovery) {
      return PasswordRecoveryPage(
        key: const ValueKey('password-recovery'),
        status: _recovery.status,
        onBack: _leaveRecovery,
        onCompleted: _completeRecovery,
        onRequestNewLink: () => showDialog<void>(
          context: context,
          builder: (_) => const ForgotPasswordDialog(initialEmail: ''),
        ),
      );
    }
    final session = _session;
    if (session != null) {
      unawaited(GuestModeService.instance.markConvertedIfNeeded());
      return UserDashboard(key: ValueKey(session.user.id));
    }
    return const _GuestOrLoginRouter();
  }
}

class _GuestOrLoginRouter extends StatefulWidget {
  const _GuestOrLoginRouter();

  @override
  State<_GuestOrLoginRouter> createState() => _GuestOrLoginRouterState();
}

class _GuestOrLoginRouterState extends State<_GuestOrLoginRouter> {
  bool _loading = true;
  bool _guestEnabled = true;
  bool _showLogin = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final enabled = await GuestModeService.instance.fetchConfig();
    if (enabled) {
      unawaited(GuestModeService.instance.trackUniqueVisit());
    }
    if (!mounted) return;
    setState(() {
      _guestEnabled = enabled;
      _loading = false;
    });
    if (enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        GuestModeService.instance.maybeShowLuxuryNudge(
          context,
          onOpenAuth: () {
            if (mounted) setState(() => _showLogin = true);
          },
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A1931),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFD4AF37)),
        ),
      );
    }
    if (!_guestEnabled || _showLogin) {
      return const LoginPage();
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0A1931), Color(0xFF163A6B)],
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                  ),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFD4AF37), width: 1.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.explore_rounded,
                        color: Color(0xFFFDE68A), size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'تصفح حر كزائر — أكاديمية لمحة الطبية',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(() => _showLogin = true),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF6D365), Color(0xFFD4AF37)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'دخول / حساب جديد',
                          style: TextStyle(
                            color: Color(0xFF0A1931),
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Expanded(child: UserDashboard()),
          ],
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
    if (s.contains('banned')) return 'banned';
    if (s.contains('pending')) return 'pending';
    if (s.contains('email') || s.contains('verif')) return 'unverified';
    return 'suspended';
  }

  String get _title {
    switch (_status) {
      case 'banned': return 'تم حظر حسابك';
      case 'pending': return 'الحساب قيد المراجعة';
      case 'unverified': return 'يرجى تأكيد بريدك الإلكتروني';
      default: return 'الحساب موقوف مؤقتاً';
    }
  }

  String get _msg {
    final custom = settings['banned_message']?.toString() ?? '';
    if (custom.isNotEmpty) return custom;
    switch (_status) {
      case 'banned': return 'تم حظر حسابك بشكل دائم من قِبل الإدارة. يرجى التواصل مع الدعم الفني للاستفسار.';
      case 'pending': return 'حسابك قيد المراجعة من قِبل الإدارة. سيتم تفعيله قريباً.';
      case 'unverified': return 'يرجى تفقد بريدك الإلكتروني والضغط على رابط التأكيد لتفعيل الحساب.';
      default: return 'حسابك موقوف مؤقتاً. يرجى التواصل مع الدعم الفني.';
    }
  }

  IconData get _icon {
    switch (_status) {
      case 'banned': return Icons.block_rounded;
      case 'pending': return Icons.hourglass_empty_rounded;
      case 'unverified': return Icons.mark_email_unread_rounded;
      default: return Icons.warning_amber_rounded;
    }
  }

  Color get _color {
    switch (_status) {
      case 'banned': return Colors.redAccent;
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
                _appTitle('كل معرفة تبدأ بـــ لمحة'),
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
                  const SizedBox(height: 10),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () async {
                        final enabled = await GuestModeService.instance.fetchConfig(force: true);
                        if (!mounted) return;
                        if (!enabled) {
                          await showDialog<void>(
                            context: context,
                            builder: (ctx) => Directionality(
                              textDirection: TextDirection.rtl,
                              child: Dialog(
                                backgroundColor: Colors.transparent,
                                child: Container(
                                  padding: const EdgeInsets.all(22),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF0A1931), Color(0xFF173B6C)],
                                      begin: Alignment.topRight,
                                      end: Alignment.bottomLeft,
                                    ),
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(color: const Color(0xFFD4AF37), width: 1.5),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.lock_clock_rounded, color: Color(0xFFFDE68A), size: 42),
                                      const SizedBox(height: 12),
                                      const Text(
                                        'نظام الدخول كزائر مغلق حالياً',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'تم إغلاق التصفح كزائر مؤقتاً من قِبل إدارة أكاديمية لمحة. يرجى تسجيل الدخول أو إنشاء حساب مجاني للاستمتاع بجميع الدورات والمحاكيات.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 13, height: 1.55),
                                      ),
                                      const SizedBox(height: 18),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFD4AF37),
                                            foregroundColor: const Color(0xFF0A1931),
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                          onPressed: () => Navigator.pop(ctx),
                                          child: const Text('حسناً', style: TextStyle(fontWeight: FontWeight.w900)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                          return;
                        }
                        unawaited(GuestModeService.instance.trackUniqueVisit());
                        if (!mounted) return;
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const _GuestOrLoginRouter()),
                        );
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Ink(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0F2544), Color(0xFF1D4E89)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFD4AF37), width: 1.3),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.explore_rounded, color: Color(0xFFFDE68A), size: 20),
                            SizedBox(width: 8),
                            Text(
                              'الدخول كزائر (تصفح الأكاديمية مجاناً)',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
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
      await sendPasswordRecoveryEmail(email, projectUrl: supabaseUrl, publicKey: supabaseKey,
          currentUri: webCurrentUri());
      if (!mounted) return;
      Navigator.pop(context);
      showMessage(context, 'تم إرسال رابط الاستعادة إلى بريدك الإلكتروني. افتح الرابط لتغيير كلمة المرور.');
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
        emailRedirectTo: 'https://forexyemeni.github.io/Lamhah-Academy/',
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
