import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

// HARDCODED Supabase URL and anon key. These are PUBLIC values — safe to embed
// in client code. We DO NOT use --dart-define because it produces empty strings
// in some build environments leading to malformed URLs like "https://:ref.supabase.co".
const supabaseUrl = 'https://ebsnhvrdabbvtcmzenqo.supabase.co';
const supabaseKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVic25odnJkYWJidnRjbXplbnFvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY4MjU1NjIsImV4cCI6MjExMjQwMTU2Mn0.sRicYHJzTPWZcpNn-H1YbtQ6jKxBj-mNsovsfFz5yy8';

/// Safe getter so Supabase.instance.client is never evaluated before Supabase.initialize()
SupabaseClient get supabase => Supabase.instance.client;

/// Invoke a Supabase Edge Function. Tries the supabase client's native invoke
/// first (which handles auth+CORS properly on Flutter Web); falls back to raw
/// HTTP for native platforms.
Future<Map<String, dynamic>> invokeEdgeFunction(
  String name, {
  Map<String, dynamic>? body,
}) async {
  // Use supabase.functions.invoke — it handles all web/CORS/auth headers correctly.
  try {
    final res = await supabase.functions.invoke(name, body: body ?? {});
    final data = res.data;
    if (data is Map<String, dynamic>) return data;
    if (data == null) return {};
    // Try to decode if string
    if (data is String && data.isNotEmpty) {
      return jsonDecode(data) as Map<String, dynamic>;
    }
    return {'ok': false, 'raw': data.toString()};
  } catch (e) {
    // Re-throw with useful message
    rethrow;
  }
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
      code: 'YER',
      nameAr: 'ريال يمني',
      symbol: 'ر.ي',
      exchangeRate: 530,
      isDefault: true,
      sortOrder: 1,
    ),
    CurrencyOption(
      code: 'USD',
      nameAr: 'دولار أمريكي',
      symbol: '\$',
      exchangeRate: 1,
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

  String selectedCurrencyCode = 'YER';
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
    final upper = (code ?? 'YER').toUpperCase();
    return currencies.firstWhere(
      (c) => c.code == upper,
      orElse: () => const CurrencyOption(
        code: 'YER',
        nameAr: 'ريال يمني',
        symbol: 'ر.ي',
        exchangeRate: 530,
      ),
    );
  }

  double get instructorShareRate =>
      (100 - defaultAcademyCommissionRate).clamp(0, 100);

  void selectCurrency(String code) async {
    final upper = code.toUpperCase();
    if (selectedCurrencyCode == upper) return;
    selectedCurrencyCode = upper;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_currency', upper);
    } catch (_) {}
  }

  Future<void> _loadSavedCurrency() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('selected_currency');
      if (saved != null && saved.isNotEmpty) {
        selectedCurrencyCode = saved.toUpperCase();
      }
    } catch (_) {}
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
          // First load: try saved preference first, then DB default, then YER
          await _loadSavedCurrency();
          final savedValid = parsed.any((c) => c.code == selectedCurrencyCode && c.isActive);
          if (!savedValid) {
            final defaults = parsed.where((c) => c.isDefault && c.isActive).toList();
            selectedCurrencyCode = defaults.isNotEmpty ? defaults.first.code : 'YER';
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
                ? 'العملة المرجعية'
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
  return _LuxuryMedicalSplash(label: label);
}

class _LuxuryMedicalSplash extends StatefulWidget {
  final String? label;
  const _LuxuryMedicalSplash({this.label});
  @override
  State<_LuxuryMedicalSplash> createState() => _LuxuryMedicalSplashState();
}

class _LuxuryMedicalSplashState extends State<_LuxuryMedicalSplash> with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);
  late final AnimationController _float = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 3500),
  )..repeat();

  // Medical icons orbiting
  final List<IconData> _medIcons = const [
    Icons.favorite_rounded,         // قلب
    Icons.medical_services_rounded, // طب
    Icons.masks_rounded,            // أسنان / جراحة
    Icons.medication_rounded,       // صيدلة
    Icons.science_rounded,          // مختبر
    Icons.healing_rounded,          // تمريض
    Icons.radar_rounded,            // أشعة
    Icons.content_cut_rounded,      // جراحة
    Icons.psychology_rounded,       // دماغ/أعصاب
    Icons.accessibility_new_rounded,// تشريح
    Icons.emergency_rounded,        // إسعافات
    Icons.visibility_rounded,       // عيون/فحص
  ];

  @override
  void dispose() { _pulse.dispose(); _float.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060C18),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Deep gradient background
          const DecoratedBox(decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center, radius: 1.2,
              colors: [Color(0xFF0F1C2E), Color(0xFF0A1420), Color(0xFF050A14)],
            ),
          )),
          // Orbiting medical icons
          ...List.generate(_medIcons.length, (i) {
            final angle = (i / _medIcons.length) * 2 * 3.14159;
            return AnimatedBuilder(
              animation: _float,
              builder: (c, _) {
                final t = (_float.value + i / _medIcons.length) % 1.0;
                final radius = 110.0 + 40.0 * _float.value;
                final pulse = 0.7 + 0.3 * (0.5 + 0.5 * (1.0 - (t - 0.5).abs() * 2));
                final rot = angle + _float.value * 2 * math.pi;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..translate(
                      MediaQuery.of(context).size.width / 2 + radius * math.cos(rot),
                      MediaQuery.of(context).size.height * 0.42 + radius * 0.55 * math.sin(rot) - 60 * t,
                    )
                    ..scale(pulse),
                  child: Opacity(
                    opacity: 0.25 + 0.15 * _pulse.value,
                    child: Icon(_medIcons[i],
                      color: i % 3 == 0 ? const Color(0xFFEF4444)
                          : i % 3 == 1 ? const Color(0xFF2DD4BF)
                          : const Color(0xFF60A5FA),
                      size: 20 + (i % 4) * 2.0),
                  ),
                );
              },
            );
          }),
          // Central content
          Center(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pulsing heart logo
              AnimatedBuilder(
                animation: _pulse,
                builder: (c, _) => Transform.scale(
                  scale: 1.0 + _pulse.value * 0.1,
                  child: Container(
                    width: 88, height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2DD4BF), Color(0xFF0D9488)],
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.4 + _pulse.value*0.3),
                          blurRadius: 30 + _pulse.value*20,
                          spreadRadius: _pulse.value*6,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 44),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              const Text('لمحة', style: TextStyle(
                fontSize: 38, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 1.5,
              )),
              const SizedBox(height: 8),
              const Text('LAMHAH ACADEMY', style: TextStyle(
                fontSize: 11, letterSpacing: 5, color: Color(0xFF2DD4BF), fontWeight: FontWeight.w700,
              )),
              const SizedBox(height: 18),
              Text('المعرفة الطبية تبدأ من هنا', style: TextStyle(
                fontSize: 14, color: Colors.white.withValues(alpha: 0.75), fontWeight: FontWeight.w500,
              )),
              const SizedBox(height: 46),
              // ECG-style line
              SizedBox(
                width: 160, height: 28,
                child: CustomPaint(painter: _MiniEcgPainter(_pulse)),
              ),
              const SizedBox(height: 14),
              SizedBox(width: 26, height: 26, child: const CircularProgressIndicator(
                color: Color(0xFF2DD4BF), strokeWidth: 2.2,
              )),
              if (widget.label != null) ...[
                const SizedBox(height: 18),
                Text(widget.label!, style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12)),
              ],
            ],
          )),
        ],
      ),
    );
  }

}

class _MiniEcgPainter extends CustomPainter {
  final Animation<double> anim;
  _MiniEcgPainter(this.anim) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF2DD4BF)..strokeWidth = 1.8..style = PaintingStyle.stroke;
    final glow = Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.5)..strokeWidth = 3..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)..style = PaintingStyle.stroke;
    final path = Path();
    final mid = size.height * 0.55;
    final w = size.width;
    path.moveTo(0, mid);
    final shift = anim.value * w;
    for (double x = 0; x <= w; x += 2) {
      final rel = ((x + shift) % (w * 0.3)) / (w * 0.3);
      double y = mid;
      if (rel > 0.3 && rel <= 0.4) y = mid - 4 + (rel - 0.3)/0.1*4;
      else if (rel > 0.42 && rel <= 0.45) y = mid + 8*(rel - 0.42)/0.03;
      else if (rel > 0.45 && rel <= 0.49) y = mid + 8 - (rel - 0.45)/0.04*24;
      else if (rel > 0.49 && rel <= 0.53) y = mid - 16 + (rel - 0.49)/0.04*24;
      else if (rel > 0.53 && rel <= 0.56) y = mid + 8 - (rel - 0.53)/0.03*8;
      path.lineTo(x, y);
    }
    canvas.drawPath(path, glow);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MiniEcgPainter old) => true;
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

/// Shows a password confirmation dialog and returns true if the password was
/// correct (verified by re-signing-in).
Future<bool> confirmPasswordForDestructiveAction(BuildContext context) async {
  final ctrl = TextEditingController();
  bool obscure = true;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, setDlg) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 48),
      title: const Text('تأكيد بكلمة المرور', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text(
          'هذا الإجراء لا يمكن التراجع عنه. أدخل كلمة مرور حسابك لتأكيد العملية.',
          style: TextStyle(fontSize: 13, color: Colors.black54, height: 1.6),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: ctrl,
          obscureText: obscure,
          decoration: InputDecoration(
            labelText: 'كلمة المرور',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setDlg(() => obscure = !obscure),
            ),
            border: const OutlineInputBorder(),
          ),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('تأكيد'),
        ),
      ],
    )),
  );
  if (result != true) return false;
  final pw = ctrl.text.trim();
  if (pw.isEmpty) {
    if (context.mounted) showMessage(context, 'أدخل كلمة المرور', isError: true);
    return false;
  }
  try {
    final email = supabase.auth.currentUser?.email;
    if (email == null) return false;
    await supabase.auth.signInWithPassword(email: email, password: pw);
    return true;
  } catch (e) {
    if (context.mounted) showMessage(context, 'كلمة المرور غير صحيحة', isError: true);
    return false;
  }
}

/// Shows a confirm-delete dialog. Returns true if user confirms.
Future<bool> confirmDeleteDialog(BuildContext context, String title, String description) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.dangerous_outlined, color: Colors.red, size: 44),
      title: Text(title, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
      content: Text(description, style: const TextStyle(fontSize: 13, color: Colors.black54, height: 1.6)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('حذف نهائي'),
        ),
      ],
    ),
  );
  return ok == true;
}
