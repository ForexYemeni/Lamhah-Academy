import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import 'password_recovery.dart';

class PasswordRecoveryPage extends StatefulWidget {
  final PasswordRecoveryStatus status;
  final Future<void> Function(String password)? updatePassword;
  final VoidCallback? onCompleted;
  final VoidCallback? onBack;
  final VoidCallback? onRequestNewLink;

  const PasswordRecoveryPage({
    super.key,
    required this.status,
    this.updatePassword,
    this.onCompleted,
    this.onBack,
    this.onRequestNewLink,
  });

  @override
  State<PasswordRecoveryPage> createState() => _PasswordRecoveryPageState();
}

class _PasswordRecoveryPageState extends State<PasswordRecoveryPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmation = true;
  bool _saving = false;
  bool _completed = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final validation = validateRecoveryPassword(_password.text, _confirmation.text);
    if (validation != null) {
      setState(() => _error = validation);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final password = _password.text;
      if (widget.updatePassword != null) {
        await widget.updatePassword!(password);
      } else {
        await supabase.auth.updateUser(UserAttributes(password: password));
      }
      if (!mounted) return;
      setState(() => _completed = true);
      _password.clear();
      _confirmation.clear();
      widget.onCompleted?.call();
    } catch (error) {
      if (mounted) setState(() => _error = passwordRecoveryUpdateError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _completed ? PasswordRecoveryStatus.completed : widget.status;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF061528),
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF061528), Color(0xFF0A2A4A), Color(0xFF031224)],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock_reset_rounded, size: 58, color: LamhahColors.gold),
                      const SizedBox(height: 16),
                      const Text('أكاديمية لمحة',
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white)),
                      const SizedBox(height: 22),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FBFF),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(color: LamhahColors.blue.withValues(alpha: 0.25), blurRadius: 30, offset: const Offset(0, 10)),
                          ],
                        ),
                        child: switch (status) {
                          PasswordRecoveryStatus.checking => _checking(),
                          PasswordRecoveryStatus.unavailable => _unavailable(),
                          PasswordRecoveryStatus.ready => _form(),
                          PasswordRecoveryStatus.completed => _success(),
                          PasswordRecoveryStatus.normal => const SizedBox.shrink(),
                        },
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

  Widget _checking() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: SizedBox(width: 32, height: 32, child: CircularProgressIndicator(strokeWidth: 3))),
          const SizedBox(height: 20),
          const Text('جارٍ التحقق من رابط استعادة كلمة المرور…',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
          const SizedBox(height: 8),
          const Text('يرجى الانتظار قليلاً.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
        ],
      );

  Widget _unavailable() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.link_off_rounded, color: LamhahColors.goldDeep, size: 42),
          const SizedBox(height: 14),
          const Text('رابط الاستعادة غير صالح أو منتهي',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
          const SizedBox(height: 10),
          const Text('افتح أحدث رابط استعادة من بريدك الإلكتروني، أو اطلب رابطاً جديداً من الموقع الرسمي.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, height: 1.6)),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: widget.onRequestNewLink,
            style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy, padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.email_outlined),
            label: const Text('طلب رابط جديد'),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: widget.onBack, child: const Text('العودة لتسجيل الدخول')),
        ],
      );

  Widget _form() => Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('تغيير كلمة المرور', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
            const SizedBox(height: 8),
            const Text('أدخل كلمة مرور جديدة لحسابك، ثم أكدها لتتمكن من تسجيل الدخول.',
                style: TextStyle(color: Colors.black54, height: 1.6)),
            const SizedBox(height: 22),
            TextField(
              key: const ValueKey('recovery-password'),
              controller: _password,
              obscureText: _hidePassword,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.next,
              decoration: appInput('كلمة المرور الجديدة', Icons.lock_outline).copyWith(
                suffixIcon: IconButton(
                  tooltip: _hidePassword ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                  onPressed: () => setState(() => _hidePassword = !_hidePassword),
                  icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              key: const ValueKey('recovery-confirmation'),
              controller: _confirmation,
              obscureText: _hideConfirmation,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: appInput('تأكيد كلمة المرور', Icons.lock_reset_rounded).copyWith(
                suffixIcon: IconButton(
                  tooltip: _hideConfirmation ? 'إظهار تأكيد كلمة المرور' : 'إخفاء تأكيد كلمة المرور',
                  onPressed: () => setState(() => _hideConfirmation = !_hideConfirmation),
                  icon: Icon(_hideConfirmation ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13, height: 1.4)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy, padding: const EdgeInsets.symmetric(vertical: 15)),
              child: _saving
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : const Text('حفظ كلمة المرور الجديدة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: _saving ? null : widget.onBack, child: const Text('العودة لتسجيل الدخول')),
          ],
        ),
      );

  Widget _success() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.check_circle_rounded, color: LamhahColors.emerald, size: 48),
          const SizedBox(height: 14),
          const Text('تم تغيير كلمة المرور بنجاح',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
          const SizedBox(height: 10),
          const Text('يمكنك الآن تسجيل الدخول بكلمة المرور الجديدة.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, height: 1.6)),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: widget.onBack,
            style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy, padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.login_rounded),
            label: const Text('العودة لتسجيل الدخول'),
          ),
        ],
      );
}
