import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

// Use --dart-define in CI builds; fallback to embedded public values so
// the app works on any host (GitHub Pages, Netlify, local dev, APK).
// These are the PUBLIC/anon values — they are safe to embed in client code.
const _defaultUrl = 'https://ebsnhvrdabbvtcmzenqo.supabase.co';
const _defaultAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVic25odnJkYWJidnRjbXplbnFvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY4MjU1NjIsImV4cCI6MjExMjQwMTU2Mn0.sRicYHJzTPWZcpNn-H1YbtQ6jKxBj-mNsovsfFz5yy8';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: _defaultUrl);
const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY', defaultValue: _defaultAnonKey);

/// Safe getter so Supabase.instance.client is never evaluated before Supabase.initialize()
SupabaseClient get supabase => Supabase.instance.client;

/// Invoke a Supabase Edge Function directly via HTTP — bypasses supabase-js
/// URL construction which can produce malformed URLs in some builds.
/// Returns parsed JSON response body. Throws on non-200 with the error message.
Future<Map<String, dynamic>> invokeEdgeFunction(
  String name, {
  Map<String, dynamic>? body,
}) async {
  final client = Supabase.instance.client;
  final session = client.auth.currentSession;
  final token = session?.accessToken ?? '';
  final base = supabaseUrl.replaceAll(RegExp(r'/+$'), '');
  final uri = Uri.parse('$base/functions/v1/$name');
  final resp = await http.post(
    uri,
    headers: {
      'Content-Type': 'application/json',
      'apikey': supabaseKey,
      'Authorization': 'Bearer $token',
      'x-client-info': 'lamhah-academy',
    },
    body: body != null ? jsonEncode(body) : '{}',
  );
  if (resp.statusCode >= 400) {
    String msg = 'HTTP ${resp.statusCode}';
    try {
      final j = jsonDecode(resp.body) as Map<String, dynamic>;
      msg = j['message']?.toString() ?? j['error']?.toString() ?? resp.body.substring(0, 300);
    } catch (_) {
      msg = resp.body.substring(0, 300);
    }
    throw Exception(msg);
  }
  if (resp.body.isEmpty) return {};
  return jsonDecode(resp.body) as Map<String, dynamic>;
}

class LamhahColors {
  static const royalDark = Color(0xFF0A1F3D);
  static const navy = Color(0xFF123B70);
  static const blue = Color(0xFF2475B9);
  static const gold = Color(0xFFE7C77A);
  static const goldDeep = Color(0xFFC9972C);
  static const emerald = Color(0xFF0D9488);
  static const crimson = Color(0xFFE11D48);
  static const scaffoldBg = Color(0xFFF3F6FB);
  static const inputFill = Color(0xFFF7F9FC);
  static const softBlue = Color(0xFFEAF1FA);
}

// =====================================================================
// GLOBAL CURRENCY, EXCHANGE RATE & COMMISSION AGREEMENT CONTROLLER
// =====================================================================

class CurrencyOption {
  final String code;
  final String nameAr;
  final String symbol;
  final double exchangeRate; // 1 USD = exchangeRate units of this currency
  final bool isDefault;
  final bool isActive;
  final int sortOrder;

  const CurrencyOption({
    required this.code,
    required this.nameAr,
    required this.symbol,
    required this.exchangeRate,
    this.isDefault = false,
    this.isActive = true,
    this.sortOrder = 0,
  });

  factory CurrencyOption.fromMap(Map<String, dynamic> map) {
    return CurrencyOption(
      code: (map['code'] ?? 'USD').toString().toUpperCase(),
      nameAr: (map['name_ar'] ?? 'دولار أمريكي').toString(),
      symbol: (map['symbol'] ?? '\$').toString(),
      exchangeRate:
          (num.tryParse((map['exchange_rate'] ?? '1').toString()) ?? 1)
              .toDouble(),
      isDefault: map['is_default'] == true,
      isActive: map['is_active'] != false,
      sortOrder: int.tryParse((map['sort_order'] ?? '0').toString()) ?? 0,
    );
  }
}

class PlatformConfig extends ChangeNotifier {
  PlatformConfig._();
  static final PlatformConfig instance = PlatformConfig._();

  /// Safe column list for client-side SELECT on platform_settings.
  /// NEVER include ai_api_key here — it is admin-only and restricted
  /// at column level (REVOKE).
  static const safeSettingsColumns =
      'id, academy_name, academy_tagline, contact_email, contact_phone, '
      'support_whatsapp, logo_url, about_text, default_academy_commission_rate, '
      'agreement_title, agreement_terms, updated_at, live_provider, live_join_url_template, '
      'ai_provider, ai_model, ai_base_url, ai_temperature, ai_max_tokens, '
      'ai_daily_free_messages, ai_system_prompt, ai_connected, ai_last_test_at, '
      'ai_key_masked, ai_last_error';

  List<CurrencyOption> currencies = const [
    CurrencyOption(
      code: 'USD',
      nameAr: 'دولار أمريكي',
      symbol: '\$',
      exchangeRate: 1,
      isDefault: true,
      sortOrder: 1,
    ),
    CurrencyOption(
      code: 'YER',
      nameAr: 'ريال يمني',
      symbol: 'ر.ي',
      exchangeRate: 530,
      sortOrder: 2,
    ),
    CurrencyOption(
      code: 'SAR',
      nameAr: 'ريال سعودي',
      symbol: 'ر.س',
      exchangeRate: 3.75,
      sortOrder: 3,
    ),
  ];

  String selectedCurrencyCode = 'USD';
  double defaultAcademyCommissionRate = 20;
  String agreementTitle =
      'اتفاقية الشراكة ونسبة الأرباح بين المدرب وإدارة أكاديمية لمحة';
  String agreementTerms =
      '1. يقر المدرب بأن جميع المحتويات والدروس المرفوعة أصلية أو يملك كامل الحقوق القانونية لنشرها وتدريسها عبر أكاديمية لمحة.\n'
      '2. تتولى إدارة أكاديمية لمحة الاستضافة السحابية، الحماية التقنية، التسويق، تحصيل المدفوعات بعملات متعددة، وإصدار الشهادات المعتمدة للطلاب.\n'
      '3. يتم احتساب وتوزيع عوائد مبيعات الدورات المدفوعة آلياً فور اعتماد إيصال الطالب وفق النسبة المعتمدة (حصة المدرب الصافية مقابل عمولة الأكاديمية التشغيلية).\n'
      '4. تُودع حصة المدرب في محفظته الخاصة داخل المنصة فور تفعيل اشتراك الطالب، ويحق للمدرب طلب سحب الرصيد المتاح عبر وسائل الدفع المعتمدة في أي وقت.\n'
      '5. يلتزم المدرب بجودة المادة العلمية ومتابعة تحديثها والإجابة على استفسارات المتدربين والالتزام بسياسات النشر الأكاديمي المعتمدة لدى الإدارة.';

  bool loaded = false;

  // ===== System Toggles (admin-controlled feature switches) =====
  Map<String, bool> systemToggles = const {
    'community_enabled': false,
    'live_enabled': false,
    'library_enabled': false,
    'medical_cases_enabled': true,
    'atlas_enabled': false,
    'ai_enabled': false,
    'ai_subscriptions_enabled': false,
    'staff_system_enabled': true,
    'salaries_enabled': false,
  };

  bool isSystemEnabled(String key) => systemToggles[key] == true;

  // ===== General Academy Settings =====
  String academyName = 'أكاديمية لمحة';
  String academyTagline = 'تعلّم اليوم… واصنع مستقبلك';
  String contactEmail = '';
  String contactPhone = '';
  String supportWhatsapp = '';
  String logoUrl = '';
  String aboutText = '';

  List<CurrencyOption> get activeCurrencies {
    final active = currencies.where((c) => c.isActive).toList();
    return active.isNotEmpty ? active : currencies;
  }

  CurrencyOption get selectedCurrency {
    return activeCurrencies.firstWhere(
      (c) => c.code == selectedCurrencyCode,
      orElse: () => activeCurrencies.first,
    );
  }

  CurrencyOption currencyByCode(String? code) {
    final upper = (code ?? 'USD').toUpperCase();
    return currencies.firstWhere(
      (c) => c.code == upper,
      orElse: () => const CurrencyOption(
        code: 'USD',
        nameAr: 'دولار أمريكي',
        symbol: '\$',
        exchangeRate: 1,
      ),
    );
  }

  double get instructorShareRate =>
      (100 - defaultAcademyCommissionRate).clamp(0, 100);

  void selectCurrency(String code) {
    final upper = code.toUpperCase();
    if (selectedCurrencyCode == upper) return;
    selectedCurrencyCode = upper;
    notifyListeners();
  }

  Future<void> refresh({bool includeInactive = false}) async {
    try {
      // Only select non-sensitive columns. ai_api_key is restricted (admin-only)
      // and never sent to the client; we don't need it here.
      final settingsRow = await supabase
          .from('platform_settings')
          .select(safeSettingsColumns)
          .eq('id', 1)
          .maybeSingle();

      if (settingsRow != null) {
        defaultAcademyCommissionRate = (num.tryParse(
                  (settingsRow['default_academy_commission_rate'] ?? '20')
                      .toString(),
                ) ??
                20)
            .toDouble();
        final t = (settingsRow['agreement_title'] ?? '').toString().trim();
        final terms = (settingsRow['agreement_terms'] ?? '').toString().trim();
        if (t.isNotEmpty) agreementTitle = t;
        if (terms.isNotEmpty) agreementTerms = terms;

        // General academy settings (additive columns)
        final an = (settingsRow['academy_name'] ?? '').toString().trim();
        final at = (settingsRow['academy_tagline'] ?? '').toString().trim();
        if (an.isNotEmpty) academyName = an;
        if (at.isNotEmpty) academyTagline = at;
        contactEmail = (settingsRow['contact_email'] ?? '').toString();
        contactPhone = (settingsRow['contact_phone'] ?? '').toString();
        supportWhatsapp = (settingsRow['support_whatsapp'] ?? '').toString();
        logoUrl = (settingsRow['logo_url'] ?? '').toString();
        aboutText = (settingsRow['about_text'] ?? '').toString();
      }

      // System toggles (feature switches controlled by admin)
      try {
        final toggleRows = await supabase
            .from('system_toggles')
            .select('key, is_enabled');
        final toggles = Map<String, bool>.from(systemToggles);
        for (final r in (toggleRows as List)) {
          toggles[r['key'].toString()] = r['is_enabled'] == true;
        }
        systemToggles = toggles;
      } catch (_) {
        // Keep defaults if table not yet migrated
      }

      final currRows = includeInactive
          ? await supabase
              .from('supported_currencies')
              .select('*')
              .order('sort_order')
          : await supabase
              .from('supported_currencies')
              .select('*')
              .eq('is_active', true)
              .order('sort_order');

      final parsed = (currRows as List)
          .map((r) => CurrencyOption.fromMap(Map<String, dynamic>.from(r)))
          .toList();

      if (parsed.isNotEmpty) {
        currencies = parsed;
        if (!loaded) {
          final defaults =
              parsed.where((c) => c.isDefault && c.isActive).toList();
          if (defaults.isNotEmpty) {
            selectedCurrencyCode = defaults.first.code;
          }
        } else if (!activeCurrencies
            .any((c) => c.code == selectedCurrencyCode)) {
          selectedCurrencyCode = activeCurrencies.first.code;
        }
      }
      loaded = true;
      notifyListeners();
    } catch (_) {
      // Keep fallback defaults if offline or before migration
    }
  }

  double convertFromUsd(num usdAmount, [String? targetCurrencyCode]) {
    final target = targetCurrencyCode != null
        ? currencyByCode(targetCurrencyCode)
        : selectedCurrency;
    return usdAmount.toDouble() * target.exchangeRate;
  }

  String formatNumberSmart(num value) {
    if ((value - value.roundToDouble()).abs() < 0.005) {
      final intStr = value.round().toString();
      return _addThousandsSeparator(intStr);
    }
    final parts = value.toStringAsFixed(2).split('.');
    return '${_addThousandsSeparator(parts[0])}.${parts[1]}';
  }

  String _addThousandsSeparator(String digits) {
    final neg = digits.startsWith('-');
    final clean = neg ? digits.substring(1) : digits;
    final buf = StringBuffer();
    for (int i = 0; i < clean.length; i++) {
      if (i > 0 && (clean.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(clean[i]);
    }
    return neg ? '-${buf.toString()}' : buf.toString();
  }

  /// Formats an amount stored in USD into the currently selected currency (or an explicit currency)
  String formatPriceUsd(num usdAmount, {String? currencyCode}) {
    final target = currencyCode != null
        ? currencyByCode(currencyCode)
        : selectedCurrency;
    final converted = usdAmount.toDouble() * target.exchangeRate;
    final formatted = formatNumberSmart(converted);
    if (target.code == 'USD') {
      return '\$$formatted';
    }
    return '$formatted ${target.symbol}';
  }

  /// Formats an already-converted amount in a given currency code
  String formatDirectAmount(num amount, String currencyCode) {
    final c = currencyByCode(currencyCode);
    final formatted = formatNumberSmart(amount.toDouble());
    if (c.code == 'USD') {
      return '\$$formatted';
    }
    return '$formatted ${c.symbol}';
  }
}

/// Compact Royal Currency Switcher Pill for AppBars & Headers
class CurrencySelectorAction extends StatelessWidget {
  final bool darkBackground;

  const CurrencySelectorAction({super.key, this.darkBackground = false});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PlatformConfig.instance,
      builder: (context, _) {
        final cfg = PlatformConfig.instance;
        final active = cfg.activeCurrencies;
        final current = cfg.selectedCurrency;

        return PopupMenuButton<String>(
          tooltip: 'تغيير عملة العرض وسعر الصرف',
          onSelected: cfg.selectCurrency,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          itemBuilder: (context) => active.map((c) {
            final isSel = c.code == current.code;
            final rateNote = c.code == 'USD'
                ? 'العملة الأساسية'
                : '1\$ = ${cfg.formatNumberSmart(c.exchangeRate)} ${c.symbol}';
            return PopupMenuItem<String>(
              value: c.code,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isSel ? LamhahColors.navy : LamhahColors.softBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      c.code,
                      style: TextStyle(
                        color: isSel ? LamhahColors.gold : LamhahColors.navy,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${c.nameAr} (${c.symbol})',
                          style: TextStyle(
                            fontWeight:
                                isSel ? FontWeight.bold : FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          rateNote,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSel)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: LamhahColors.emerald,
                      size: 18,
                    ),
                ],
              ),
            );
          }).toList(),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: darkBackground
                  ? LamhahColors.gold.withValues(alpha: 0.18)
                  : LamhahColors.softBlue,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: darkBackground
                    ? LamhahColors.gold.withValues(alpha: 0.55)
                    : LamhahColors.navy.withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.currency_exchange_rounded,
                  size: 15,
                  color: darkBackground ? LamhahColors.gold : LamhahColors.navy,
                ),
                const SizedBox(width: 5),
                Text(
                  current.code,
                  style: TextStyle(
                    color: darkBackground ? Colors.white : LamhahColors.navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: darkBackground ? LamhahColors.gold : LamhahColors.navy,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Helper to copy account numbers, references, or payout details with instant toast feedback
Future<void> copyTextWithFeedback(
  BuildContext context,
  String value, {
  String label = 'رقم الحساب',
}) async {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return;
  await Clipboard.setData(ClipboardData(text: trimmed));
  if (context.mounted) {
    showMessage(context, 'تم نسخ $label إلى الحافظة بنجاح ✓');
  }
}

/// Luxury Copyable Account / Reference Box used across Payments & Withdrawals
Widget buildCopyableAccountBox(
  BuildContext context, {
  required String title,
  required String value,
  String? subtitle,
  String copyLabel = 'رقم الحساب',
}) {
  final digitsMatch = RegExp(r'[A-Za-z0-9\-]{5,}').firstMatch(value);
  final extractedNumber = digitsMatch?.group(0);

  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFF8FAFF), Color(0xFFEEF4FC)],
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: LamhahColors.blue.withValues(alpha: 0.25)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.account_balance_rounded,
              size: 18,
              color: LamhahColors.navy,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: LamhahColors.navy,
                foregroundColor: LamhahColors.gold,
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              onPressed: () => copyTextWithFeedback(
                context,
                extractedNumber ?? value,
                label: copyLabel,
              ),
              icon: const Icon(Icons.copy_rounded, size: 15),
              label: Text(
                extractedNumber != null && extractedNumber != value.trim()
                    ? 'نسخ الرقم'
                    : 'نسخ الحساب',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            if (extractedNumber != null && extractedNumber != value.trim()) ...[
              const SizedBox(width: 6),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'نسخ النص الكامل',
                onPressed: () => copyTextWithFeedback(
                  context,
                  value,
                  label: 'تفاصيل الحساب كاملة',
                ),
                icon: const Icon(
                  Icons.copy_all_rounded,
                  size: 19,
                  color: LamhahColors.blue,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        SelectableText(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: LamhahColors.navy,
            height: 1.4,
          ),
        ),
        if (subtitle != null && subtitle.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12.8,
              color: Colors.black54,
              height: 1.4,
            ),
          ),
        ],
      ],
    ),
  );
}

/// Course Discount Helpers
int calculateDiscountPercent(num price, num? originalPrice) {
  if (originalPrice == null || originalPrice <= 0 || originalPrice <= price) {
    return 0;
  }
  return (((originalPrice - price) / originalPrice) * 100).round().clamp(1, 99);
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
  if (msg.contains('user already registered') ||
      msg.contains('already been registered')) {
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
        colors: [LamhahColors.royalDark, LamhahColors.navy, LamhahColors.blue],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: LamhahColors.royalDark.withValues(alpha: 0.18),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ],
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
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
              if (badge != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: LamhahColors.gold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: LamhahColors.gold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      color: LamhahColors.gold,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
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
