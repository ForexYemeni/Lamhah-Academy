import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

/// Safe getter so Supabase.instance.client is never evaluated before Supabase.initialize()
SupabaseClient get supabase => Supabase.instance.client;

class LamhahColors {
  static const navy = Color(0xFF123B70);
  static const blue = Color(0xFF2475B9);
  static const gold = Color(0xFFE7C77A);
  static const scaffoldBg = Color(0xFFF5F7FB);
  static const inputFill = Color(0xFFF7F9FC);
  static const softBlue = Color(0xFFEAF1FA);
}

ThemeData buildLamhahTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: LamhahColors.navy),
    scaffoldBackgroundColor: LamhahColors.scaffoldBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: LamhahColors.navy,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 1,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
    ),
  );
}

InputDecoration appInput(String label, IconData icon, {String? hint}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(icon, color: LamhahColors.blue),
    filled: true,
    fillColor: LamhahColors.inputFill,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFE3EAF4)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: LamhahColors.blue, width: 1.5),
    ),
  );
}

void showMessage(BuildContext context, String text, {bool isError = false}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Colors.red.shade700 : LamhahColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

Widget pageLoading({String? label}) {
  return Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: LamhahColors.navy),
          if (label != null) ...[
            const SizedBox(height: 14),
            Text(label, style: const TextStyle(color: Colors.black54)),
          ],
        ],
      ),
    ),
  );
}

String localizeAuthError(String raw) {
  final msg = raw.toLowerCase();
  if (msg.contains('invalid login credentials')) {
    return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
  }
  if (msg.contains('email not confirmed')) {
    return 'يرجى تأكيد بريدك الإلكتروني أولاً عبر الرابط المرسل إليك.';
  }
  if (msg.contains('user already registered') || msg.contains('already been registered')) {
    return 'هذا البريد الإلكتروني مسجّل مسبقاً.';
  }
  if (msg.contains('password should be at least')) {
    return 'كلمة المرور قصيرة جداً (6 أحرف على الأقل).';
  }
  if (msg.contains('email rate limit') ||
      msg.contains('over_email_send_rate_limit') ||
      msg.contains('rate limit') ||
      msg.contains('too many requests')) {
    return 'تم استهلاك الحد المؤقت لإرسال رسائل البريد في الخادم المجاني (رسالتان في الساعة). لتجاوز هذا القيد نهائياً لاستعادة كلمة المرور، اربط خدمة بريد مخصصة (Custom SMTP) في إعدادات Supabase.';
  }
  return raw;
}

String formatDateAr(dynamic isoString) {
  if (isoString == null) return '';
  final dt = DateTime.tryParse(isoString.toString())?.toLocal();
  if (dt == null) return isoString.toString();
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String levelLabelAr(String? level) {
  return switch (level) {
    'beginner' => 'مبتدئ',
    'intermediate' => 'متوسط',
    'advanced' => 'متقدم',
    'all' => 'جميع المستويات',
    _ => 'مبتدئ',
  };
}

String courseStatusLabelAr(String? status) {
  return switch (status) {
    'published' => 'منشورة',
    'pending_review' => 'قيد المراجعة',
    'rejected' => 'مرفوضة',
    'archived' => 'مؤرشفة',
    _ => 'مسودة',
  };
}

Color courseStatusColor(String? status) {
  return switch (status) {
    'published' => Colors.green,
    'pending_review' => Colors.orange,
    'rejected' => Colors.red,
    'archived' => Colors.blueGrey,
    _ => LamhahColors.blue,
  };
}

Future<void> openExternalLink(BuildContext context, String urlString) async {
  final trimmed = urlString.trim();
  if (trimmed.isEmpty) return;
  final uri = Uri.tryParse(trimmed);
  if (uri == null) {
    showMessage(context, 'الرابط غير صالح', isError: true);
    return;
  }
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    showMessage(context, 'تعذر فتح الرابط الخارجي', isError: true);
  }
}

String? publicStorageUrl(String bucket, String? path) {
  if (path == null || path.trim().isEmpty) return null;
  if (path.startsWith('http://') || path.startsWith('https://')) {
    return path;
  }
  return supabase.storage.from(bucket).getPublicUrl(path);
}

Widget buildGradientBanner({
  required String title,
  required String subtitle,
  String? badge,
  Widget? trailing,
}) {
  return Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [LamhahColors.blue, LamhahColors.navy],
      ),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              if (badge != null) ...[
                const SizedBox(height: 10),
                Text(
                  badge,
                  style: const TextStyle(
                    color: LamhahColors.gold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    ),
  );
}
