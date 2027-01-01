import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_core.dart';

Future<void> openAdminWhatsAppForAltSystem({required String reason}) async {
  final email = supabase.auth.currentUser?.email ?? 'غير مسجل';
  final msg =
      'السلام عليكم ورحمة الله وبركاته 🌿\n'
      'إدارة *أكاديمية لمحة الطبية* الكرام،\n\n'
      'أرجو منكم التكرم بمساعدتي بخصوص حسابي في المنصة:\n'
      '• *البريد الإلكتروني:* $email\n'
      '• *الحالة:* $reason\n\n'
      'شاكر ومقدّر لكم حسن تعاونكم وسرعة استجابتكم 🌹';
  final uri = Uri.parse(
    'https://wa.me/967773178684?text=${Uri.encodeComponent(msg)}',
  );
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

class AltAccessResult {
  final String status;
  final String message;
  final int remainingMinutes;
  final String planTitle;
  final DateTime? trialEndsAt;
  final bool includesCourses;
  final bool includesInteractiveCourses;
  final bool includesDrugGuide;
  final bool includesSimulations;

  const AltAccessResult({
    this.status = 'disabled',
    this.message = '',
    this.remainingMinutes = 0,
    this.planTitle = '',
    this.trialEndsAt,
    this.includesCourses = true,
    this.includesInteractiveCourses = true,
    this.includesDrugGuide = true,
    this.includesSimulations = true,
  });

  bool get grantsFullAccess =>
      status == 'admin_bypass' || status == 'trial_active' || status == 'active_sub';
}

class AltSystemService {
  static const _kDeviceKey = 'lamhah_alt_secure_device_id_v1';
  static AltAccessResult? lastResult;

  // Performance: short-lived result cache + in-flight deduplication.
  // The dashboard and FeatureAccessService both call checkAccess() on every
  // open (and every timer tick). Without this, each call fires a fresh
  // external IP lookup + RPC — doubling network traffic for the same answer.
  // A 60-second cache keeps access decisions fresh enough for trial/lock
  // enforcement while eliminating the duplicate requests.
  static AltAccessResult? _cachedResult;
  static DateTime? _cachedAt;
  static Future<AltAccessResult>? _inFlight;
  static const Duration _cacheTtl = Duration(seconds: 60);

  static Future<String> getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_kDeviceKey);
    if (id == null || id.isEmpty) {
      final rnd = Random.secure();
      final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
      id = 'dev_${base64UrlEncode(bytes).replaceAll('=', '')}';
      await prefs.setString(_kDeviceKey, id);
    }
    return id;
  }

  static Future<String> _fetchPublicIp() async {
    try {
      final res = await http
          .get(Uri.parse('https://api.ipify.org?format=json'))
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return (data['ip'] ?? '').toString();
      }
    } catch (_) {}
    return '';
  }

  /// Public entry point with 60s caching and in-flight deduplication.
  /// Concurrent callers share a single network request; callers within the
  /// TTL get the cached result instantly (no IP lookup, no RPC).
  static Future<AltAccessResult> checkAccess() async {
    final now = DateTime.now();
    final cached = _cachedResult;
    final cachedAt = _cachedAt;
    if (cached != null &&
        cachedAt != null &&
        now.difference(cachedAt) < _cacheTtl) {
      return cached;
    }
    final inFlight = _inFlight;
    if (inFlight != null) return inFlight;
    final future = _checkAccessFresh();
    _inFlight = future;
    try {
      final result = await future;
      // Only cache successful (non-error) results so transient failures
      // retry on the next call instead of sticking for the full TTL.
      if (result.status != 'disabled') {
        _cachedResult = result;
        _cachedAt = DateTime.now();
      }
      return result;
    } finally {
      _inFlight = null;
    }
  }

  static Future<AltAccessResult> _checkAccessFresh() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return const AltAccessResult(status: 'guest');
      final devId = await getOrCreateDeviceId();
      final ip = await _fetchPublicIp();
      final raw = await supabase.rpc('rpc_alt_check_access', params: {
        'p_device_id': devId,
        'p_ip': ip,
      });
      if (raw is Map) {
        final status = (raw['status'] ?? 'disabled').toString();
        final endRaw = raw['trial_ends_at']?.toString();
        bool incCourses = true;
        bool incInteractive = true;
        bool incDrug = true;
        bool incSim = true;
        if (status == 'active_sub') {
          try {
            final subRes = await supabase
                .from('alt_user_subscriptions')
                .select('plan_id')
                .eq('user_id', user.id)
                .eq('status', 'active')
                .gt('expires_at', DateTime.now().toUtc().toIso8601String())
                .order('expires_at', ascending: false)
                .limit(1);
            final subs = (subRes as List);
            if (subs.isNotEmpty && subs.first['plan_id'] != null) {
              final plan = await supabase
                  .from('alt_subscription_plans')
                  .select('includes_courses, includes_interactive_courses, includes_drug_guide, includes_simulations')
                  .eq('id', subs.first['plan_id'])
                  .maybeSingle();
              if (plan != null) {
                incCourses = plan['includes_courses'] != false;
                incInteractive = plan['includes_interactive_courses'] != false;
                incDrug = plan['includes_drug_guide'] != false;
                incSim = plan['includes_simulations'] != false;
              }
            }
          } catch (_) {}
        }
        final res = AltAccessResult(
          status: status,
          message: (raw['message'] ?? '').toString(),
          remainingMinutes: (raw['remaining_minutes'] as num?)?.toInt() ?? 0,
          planTitle: (raw['plan_title'] ?? '').toString(),
          trialEndsAt: endRaw != null ? DateTime.tryParse(endRaw)?.toLocal() : null,
          includesCourses: incCourses,
          includesInteractiveCourses: incInteractive,
          includesDrugGuide: incDrug,
          includesSimulations: incSim,
        );
        lastResult = res;
        return res;
      }
    } catch (_) {}
    return const AltAccessResult(status: 'disabled');
  }
}

/// Student All-Access Paywall & Subscription Plans for "النظام الآخر"
class AltSubscriptionPaywallPage extends StatefulWidget {
  final bool isBlocking;
  const AltSubscriptionPaywallPage({super.key, this.isBlocking = true});

  @override
  State<AltSubscriptionPaywallPage> createState() => _AltSubscriptionPaywallPageState();
}

class _AltSubscriptionPaywallPageState extends State<AltSubscriptionPaywallPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _plans = [];
  List<Map<String, dynamic>> _paymentMethods = [];
  List<Map<String, dynamic>> _myRequests = [];
  Map<String, dynamic>? _activeSub;
  double _sarRate = 3.75;
  double _yerRate = 530.0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    List<Map<String, dynamic>> plans = [];
    List<Map<String, dynamic>> methods = [];
    double sar = 3.75;
    double yer = 530.0;
    try {
      final pRes = await supabase
          .from('alt_subscription_plans')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);
      plans = (pRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

      final mRes = await supabase
          .from('payment_methods')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);
      methods = (mRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

      final cRes = await supabase.from('supported_currencies').select('code, exchange_rate');
      for (final row in (cRes as List)) {
        final m = Map<String, dynamic>.from(row as Map);
        final code = (m['code'] ?? '').toString().toUpperCase();
        final rate = double.tryParse((m['exchange_rate'] ?? '').toString());
        if (code == 'SAR' && rate != null && rate > 0) sar = rate;
        if (code == 'YER' && rate != null && rate > 0) yer = rate;
      }
      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        final rRes = await supabase
            .from('alt_subscription_requests')
            .select('id, status, plan_id, plan_title')
            .eq('user_id', uid)
            .order('created_at', ascending: false)
            .limit(10);
        _myRequests = (rRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

        final subRes = await supabase
            .from('alt_user_subscriptions')
            .select('id, plan_id, plan_title, expires_at, status')
            .eq('user_id', uid)
            .eq('status', 'active')
            .gt('expires_at', DateTime.now().toUtc().toIso8601String())
            .order('expires_at', ascending: false)
            .limit(1);
        final subList = (subRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _activeSub = subList.isNotEmpty ? subList.first : null;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _plans = plans;
      _paymentMethods = methods;
      _sarRate = sar;
      _yerRate = yer;
      _loading = false;
    });
  }

  Widget _vipFeatureChip(String label, bool dark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withOpacity(0.10) : LamhahColors.navy.withOpacity(0.07),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: dark ? const Color(0xFF22D3EE).withOpacity(0.35) : LamhahColors.navy.withOpacity(0.15),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_rounded,
            size: 13,
            color: dark ? const Color(0xFF34D399) : const Color(0xFF059669),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: dark ? Colors.white : LamhahColors.navy,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) return '$minutes دقيقة';
    if (minutes < 1440) return '${(minutes / 60).round()} ساعة';
    return '${(minutes / 1440).round()} يوماً';
  }

  Future<void> _openPaymentSheet(Map<String, dynamic> plan) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final usd = double.tryParse((plan['price_usd'] ?? '0').toString()) ?? 0;
    final sarAmount = (usd * _sarRate).toStringAsFixed(1);
    final yerAmount = (usd * _yerRate).round();
    final mins = (plan['duration_minutes'] as int?) ?? 43200;

    String selectedMethod = _paymentMethods.isNotEmpty
        ? '${_paymentMethods.first['name']} — ${_paymentMethods.first['account_details']}'
        : 'تحويل بنكي / محفظة';
    final refCtrl = TextEditingController();
    Uint8List? receiptBytes;
    String? receiptName;
    bool submitting = false;

    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.90),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              18,
              16,
              18,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [LamhahColors.navy, Color(0xFF1D3557)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (plan['title'] ?? '').toString(),
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text('المدة: ${_formatDuration(mins)}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _chip('\$${usd.toStringAsFixed(0)} USD', LamhahColors.gold, LamhahColors.navy),
                          _chip('$sarAmount ر.س (SAR)', Colors.white.withOpacity(0.16), Colors.white),
                          _chip('$yerAmount ر.ي (YER)', Colors.white.withOpacity(0.16), Colors.white),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text('1. اختر طريقة الدفع وانسخ رقم الحساب:', style: TextStyle(fontWeight: FontWeight.w800, color: LamhahColors.navy)),
                const SizedBox(height: 8),
                ..._paymentMethods.map((m) {
                  final acc = (m['account_details'] ?? '').toString();
                  final label = '${m['name']} — $acc';
                  final isSel = selectedMethod == label;
                  return InkWell(
                    onTap: () => setDlg(() => selectedMethod = label),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSel ? LamhahColors.navy.withOpacity(0.05) : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: isSel ? LamhahColors.navy : Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          Icon(isSel ? Icons.radio_button_checked : Icons.radio_button_off, color: LamhahColors.navy),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${m['name']} (${m['currency'] ?? ''})', style: const TextStyle(fontWeight: FontWeight.w800)),
                                Text('الحساب: $acc', style: const TextStyle(fontWeight: FontWeight.w700, color: LamhahColors.navy)),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(ClipboardData(text: acc));
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('تم نسخ الرقم: $acc ✓')));
                              }
                            },
                            icon: const Icon(Icons.copy, size: 15),
                            label: const Text('نسخ'),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 10),
                InkWell(
                  onTap: submitting
                      ? null
                      : () async {
                          final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
                          if (picked != null && picked.files.single.bytes != null) {
                            setDlg(() {
                              receiptBytes = picked.files.single.bytes;
                              receiptName = picked.files.single.name;
                            });
                          }
                        },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: receiptBytes != null ? Colors.green.shade50 : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: receiptBytes != null ? Colors.green : Colors.grey.shade300),
                    ),
                    child: Column(
                      children: [
                        if (receiptBytes != null) ...[
                          Image.memory(receiptBytes!, height: 120, fit: BoxFit.cover),
                          const SizedBox(height: 6),
                          Text('تم اختيار الإيصال ($receiptName) ✓', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w700)),
                        ] else ...[
                          const Icon(Icons.cloud_upload_outlined, size: 32, color: LamhahColors.navy),
                          const SizedBox(height: 4),
                          const Text('اضغط لإرفاق صورة إيصال التحويل *', style: TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: refCtrl,
                  decoration: InputDecoration(
                    labelText: 'رقم الحوالة أو اسم المحوّل (اختياري)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (receiptBytes == null) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(content: Text('يرجى إرفاق صورة إيصال التحويل أولاً')),
                              );
                              return;
                            }
                            setDlg(() => submitting = true);
                            try {
                              final ext = (receiptName ?? 'jpg').split('.').last.toLowerCase();
                              final path = '${user.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';
                              await supabase.storage.from('receipts').uploadBinary(
                                    path,
                                    receiptBytes!,
                                    fileOptions: const FileOptions(upsert: true),
                                  );

                              String fullName = '';
                              try {
                                final prof = await supabase.from('profiles').select('full_name').eq('id', user.id).maybeSingle();
                                fullName = (prof?['full_name'] ?? '').toString();
                              } catch (_) {}

                              await supabase.from('alt_subscription_requests').insert({
                                'user_id': user.id,
                                'user_name': fullName.isNotEmpty ? fullName : (user.email ?? 'طالب'),
                                'user_email': user.email ?? '',
                                'plan_id': plan['id'],
                                'plan_title': (plan['title'] ?? '').toString(),
                                'duration_minutes': mins,
                                'price_usd': plan['price_usd'] ?? 0,
                                'payment_method': selectedMethod,
                                'reference_note': refCtrl.text.trim(),
                                'receipt_url': path,
                                'status': 'pending',
                              });
                              if (ctx.mounted) Navigator.pop(ctx, true);
                            } catch (e) {
                              setDlg(() => submitting = false);
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('تعذر الإرسال: $e')));
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
                    icon: const Icon(Icons.send_rounded, color: LamhahColors.gold),
                    label: Text(submitting ? 'جاري الإرسال...' : 'إرسال طلب الاشتراك الشامل'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال طلب الاشتراك الشامل ✓ سيتم التفعيل فور موافقة الإدارة!')),
      );
      await _load();
    }
  }

  Widget _chip(String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isBlocking,
        title: const Text('الباقات الشاملة — أكاديمية لمحة'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        actions: [
          if (widget.isBlocking)
            TextButton.icon(
              onPressed: () async {
                await supabase.auth.signOut();
              },
              icon: const Icon(Icons.logout_rounded, color: LamhahColors.gold, size: 20),
              label: const Text('خروج', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.isBlocking)
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: LamhahColors.gold),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.timer_off_outlined, color: LamhahColors.navy, size: 28),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'انتهت فترة التجربة المجانية الشاملة! اختر الباقة المناسبة للاستمرار بالوصول الكامل لجميع الدورات والأدوات.',
                            style: TextStyle(fontWeight: FontWeight.w700, color: LamhahColors.navy),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_activeSub != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF064E3B), Color(0xFF047857)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF34D399), width: 1.5),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_rounded, color: Color(0xFF6EE7B7), size: 30),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'باقتك الشاملة المفعّلة حالياً ✅',
                                style: TextStyle(color: Color(0xFFA7F3D0), fontSize: 12, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                (_activeSub!['plan_title'] ?? 'الباقة الشاملة').toString().split(' — ').first,
                                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                              ),
                              if (_activeSub!['expires_at'] != null) ...[
                                const SizedBox(height: 2),
                                Builder(builder: (_) {
                                  final exp = DateTime.tryParse(_activeSub!['expires_at'].toString());
                                  final days = exp != null ? exp.difference(DateTime.now().toUtc()).inDays.clamp(0, 9999) : 0;
                                  return Text(
                                    'متبقي $days يوماً — يمكنك الترقية لأي باقة أعلى أدناه',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                                  );
                                }),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ..._plans.map((p) {
                  final usd = double.tryParse((p['price_usd'] ?? '0').toString()) ?? 0;
                  final origUsd = double.tryParse((p['original_price_usd'] ?? '0').toString()) ?? 0;
                  final discountLabel = (p['discount_label'] ?? '').toString().trim();
                  final isPopular = p['is_most_popular'] == true;
                  final incCourses = p['includes_courses'] != false;
                  final incInteractive = p['includes_interactive_courses'] != false;
                  final incDrug = p['includes_drug_guide'] != false;
                  final incSim = p['includes_simulations'] != false;
                  final mins = (p['duration_minutes'] as int?) ?? 43200;
                  final yer = (usd * _yerRate).round();
                  final pendingReq = _myRequests.cast<Map<String, dynamic>?>().firstWhere(
                    (r) => (r?['status'] ?? '').toString() == 'pending',
                    orElse: () => null,
                  );
                  final hasPending = pendingReq != null;
                  final isThisPlanPending = hasPending &&
                      pendingReq['plan_id']?.toString() == p['id']?.toString();
                  final activePlanId = _activeSub?['plan_id']?.toString();
                  final isCurrentActivePlan = activePlanId != null && activePlanId == p['id']?.toString();
                  final activePlanObj = activePlanId == null
                      ? null
                      : _plans.cast<Map<String, dynamic>?>().firstWhere(
                            (x) => x?['id']?.toString() == activePlanId,
                            orElse: () => null,
                          );
                  final activeUsd = double.tryParse((activePlanObj?['price_usd'] ?? '0').toString()) ?? 0;
                  final activeMins = (activePlanObj?['duration_minutes'] as int?) ?? 0;
                  final isUpgradeOption = _activeSub != null &&
                      !isCurrentActivePlan &&
                      (usd > activeUsd || mins > activeMins);
                  final isLowerIncluded = _activeSub != null && !isCurrentActivePlan && !isUpgradeOption;
                  final isButtonDisabled = hasPending || isCurrentActivePlan || isLowerIncluded;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: isPopular
                          ? const LinearGradient(
                              colors: [Color(0xFF07162B), Color(0xFF0F2A43), Color(0xFF172554)],
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            )
                          : null,
                      color: isPopular ? null : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isPopular ? const Color(0xFF22D3EE) : LamhahColors.gold.withOpacity(0.65),
                        width: isPopular ? 2.0 : 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (isPopular ? const Color(0xFF22D3EE) : LamhahColors.navy).withOpacity(0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isPopular || discountLabel.isNotEmpty) ...[
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (isPopular)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: LamhahColors.gold,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: const Text(
                                    '⭐ الأكثر طلباً',
                                    style: TextStyle(color: Color(0xFF07162B), fontWeight: FontWeight.w900, fontSize: 11),
                                  ),
                                ),
                              if (discountLabel.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF10B981),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    discountLabel,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                (p['title'] ?? '').toString(),
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: isPopular ? Colors.white : LamhahColors.navy,
                                ),
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (origUsd > usd)
                                  Text(
                                    '\$${origUsd.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      color: isPopular ? Colors.white54 : Colors.black45,
                                      decoration: TextDecoration.lineThrough,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: isPopular ? const Color(0xFF22D3EE) : LamhahColors.navy,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '\$${usd.toStringAsFixed(0)} / ${_formatDuration(mins)}',
                                    style: TextStyle(
                                      color: isPopular ? const Color(0xFF07162B) : LamhahColors.gold,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '≈ $yer ريال يمني',
                                  style: TextStyle(
                                    color: isPopular ? Colors.white70 : Colors.black54,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          (p['description'] ?? '').toString(),
                          style: TextStyle(color: isPopular ? Colors.white70 : Colors.black87, height: 1.4),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (incCourses) _vipFeatureChip('الدورات العادية', isPopular),
                            if (incInteractive) _vipFeatureChip('الدورات التفاعلية', isPopular),
                            if (incDrug) _vipFeatureChip('دليل الأدوية + PDF', isPopular),
                            if (incSim) _vipFeatureChip('المحاكيات الطبية', isPopular),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: isButtonDisabled ? null : () => _openPaymentSheet(p),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isCurrentActivePlan
                                  ? const Color(0xFF065F46)
                                  : isThisPlanPending
                                      ? const Color(0xFF92400E)
                                      : (hasPending || isLowerIncluded)
                                          ? const Color(0xFF475569)
                                          : isPopular
                                              ? const Color(0xFF22D3EE)
                                              : LamhahColors.navy,
                              disabledBackgroundColor: isCurrentActivePlan
                                  ? const Color(0xFF065F46)
                                  : isThisPlanPending
                                      ? const Color(0xFF92400E)
                                      : const Color(0xFF475569),
                              foregroundColor: isPopular ? const Color(0xFF07162B) : Colors.white,
                              disabledForegroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: Icon(
                              isCurrentActivePlan
                                  ? Icons.verified_rounded
                                  : isThisPlanPending
                                      ? Icons.hourglass_top_rounded
                                      : (hasPending || isLowerIncluded)
                                          ? Icons.lock_clock_rounded
                                          : isUpgradeOption
                                              ? Icons.upgrade_rounded
                                              : Icons.workspace_premium,
                              color: isCurrentActivePlan
                                  ? const Color(0xFF6EE7B7)
                                  : isThisPlanPending
                                      ? LamhahColors.gold
                                      : (hasPending || isLowerIncluded)
                                          ? Colors.white70
                                          : isPopular
                                              ? const Color(0xFF07162B)
                                              : LamhahColors.gold,
                            ),
                            label: Text(
                              isCurrentActivePlan
                                  ? 'باقتك الحالية المفعّلة ✅'
                                  : isThisPlanPending
                                      ? 'طلبك لهذه الباقة قيد المراجعة — بانتظار موافقة الإدارة ⏳'
                                      : hasPending
                                          ? 'لديك طلب قيد المراجعة لباقة أخرى'
                                          : isLowerIncluded
                                              ? 'مشمولة ضمن باقتك الحالية ✓'
                                              : isUpgradeOption
                                                  ? 'ترقية إلى هذه الباقة ⬆️'
                                                  : 'اشترك الآن في هذه الباقة',
                              style: const TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

/// Admin Control Center for "النظام الآخر"
class AdminAltSystemPage extends StatefulWidget {
  const AdminAltSystemPage({super.key});

  @override
  State<AdminAltSystemPage> createState() => _AdminAltSystemPageState();
}

class _AdminAltSystemPageState extends State<AdminAltSystemPage> {
  bool _loading = true;
  bool _isEnabled = false;
  int _trialMinutes = 1440;
  bool _blockMultiAccounts = true;
  bool _singleDeviceLock = true;

  List<Map<String, dynamic>> _plans = [];
  List<Map<String, dynamic>> _pendingReqs = [];
  List<Map<String, dynamic>> _devices = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final cfg = await supabase.from('alt_system_settings').select().eq('id', 'global').maybeSingle();
      if (cfg != null) {
        _isEnabled = cfg['is_enabled'] == true;
        _trialMinutes = (cfg['trial_minutes'] as int?) ?? 1440;
        _blockMultiAccounts = cfg['block_multi_accounts'] != false;
        _singleDeviceLock = cfg['single_device_lock'] != false;
      }
      final pRes = await supabase.from('alt_subscription_plans').select().order('sort_order', ascending: true);
      _plans = (pRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

      final rRes = await supabase
          .from('alt_subscription_requests')
          .select()
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .limit(50);
      _pendingReqs = (rRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

      final dRes = await supabase
          .from('alt_device_registry')
          .select()
          .order('last_seen_at', ascending: false)
          .limit(60);
      _devices = (dRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _saveSettings() async {
    await supabase.from('alt_system_settings').upsert({
      'id': 'global',
      'is_enabled': _isEnabled,
      'trial_minutes': _trialMinutes,
      'block_multi_accounts': _blockMultiAccounts,
      'single_device_lock': _singleDeviceLock,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ إعدادات «النظام الآخر» فوراً ✓')),
    );
  }

  Future<void> _viewReceipt(String path) async {
    try {
      final signed = await supabase.storage.from('receipts').createSignedUrl(path, 600);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('صورة إيصال التحويل'),
          content: SizedBox(width: 420, child: Image.network(signed, fit: BoxFit.contain)),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))],
        ),
      );
    } catch (_) {}
  }

  Future<void> _approveReq(Map<String, dynamic> r) async {
    final mins = (r['duration_minutes'] as int?) ?? 43200;
    final exp = DateTime.now().toUtc().add(Duration(minutes: mins)).toIso8601String();
    await supabase.from('alt_user_subscriptions').insert({
      'user_id': r['user_id'],
      'plan_id': r['plan_id'],
      'plan_title': '${r['plan_title']} — ${r['user_name']}',
      'status': 'active',
      'expires_at': exp,
      'notes': r['user_email'] ?? '',
    });
    await supabase.from('alt_subscription_requests').update({'status': 'approved'}).eq('id', r['id']);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت الموافقة وتفعيل الاشتراك الشامل فوراً ✓')));
    _loadAll();
  }

  Future<void> _editPlanDialog([Map<String, dynamic>? existing]) async {
    final titleCtrl = TextEditingController(text: (existing?['title'] ?? '').toString());
    final descCtrl = TextEditingController(text: (existing?['description'] ?? '').toString());
    final priceCtrl = TextEditingController(text: (existing?['price_usd'] ?? '10').toString());
    final minsCtrl = TextEditingController(text: (existing?['duration_minutes'] ?? '43200').toString());

    final origPriceCtrl = TextEditingController(
      text: (existing?['original_price_usd'] ?? '').toString() == '0'
          ? ''
          : (existing?['original_price_usd'] ?? '').toString(),
    );
    final discountCtrl = TextEditingController(
      text: (existing?['discount_label'] ?? '').toString(),
    );
    bool isPopular = existing?['is_most_popular'] == true;
    bool incCourses = existing?['includes_courses'] != false;
    bool incInteractive = existing?['includes_interactive_courses'] != false;
    bool incDrug = existing?['includes_drug_guide'] != false;
    bool incSim = existing?['includes_simulations'] != false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'إضافة باقة شاملة VIP جديدة' : 'تعديل الباقة الشاملة VIP'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'اسم الباقة')),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'الوصف')),
                TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر الحالي بالدولار (USD)')),
                TextField(controller: origPriceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر قبل الخصم (USD) — اختياري')),
                TextField(controller: discountCtrl, decoration: const InputDecoration(labelText: 'شارة الخصم (مثال: وفّر 35% أو عرض خاص)')),
                TextField(
                  controller: minsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'المدة بالدقائق (مثال: 5 للتجربة، 1440 ليوم، 43200 لشهر)',
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تمييز كـ "الأكثر طلباً ⭐"'),
                  value: isPopular,
                  onChanged: (v) => setDlg(() => isPopular = v),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تشمل الدورات العادية'),
                  value: incCourses,
                  onChanged: (v) => setDlg(() => incCourses = v),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تشمل الدورات التفاعلية'),
                  value: incInteractive,
                  onChanged: (v) => setDlg(() => incInteractive = v),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تشمل دليل الأدوية + PDF'),
                  value: incDrug,
                  onChanged: (v) => setDlg(() => incDrug = v),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تشمل المحاكيات الطبية'),
                  value: incSim,
                  onChanged: (v) => setDlg(() => incSim = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ الباقة')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final payload = {
      'title': titleCtrl.text.trim(),
      'description': descCtrl.text.trim(),
      'price_usd': double.tryParse(priceCtrl.text.trim()) ?? 10,
      'original_price_usd': double.tryParse(origPriceCtrl.text.trim()) ?? 0,
      'discount_label': discountCtrl.text.trim(),
      'is_most_popular': isPopular,
      'includes_courses': incCourses,
      'includes_interactive_courses': incInteractive,
      'includes_drug_guide': incDrug,
      'includes_simulations': incSim,
      'duration_minutes': int.tryParse(minsCtrl.text.trim()) ?? 43200,
      'is_active': true,
    };
    if (existing == null) {
      await supabase.from('alt_subscription_plans').insert(payload);
    } else {
      await supabase.from('alt_subscription_plans').update(payload).eq('id', existing['id']);
    }
    _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('النظام الآخر (الوصول الشامل والحماية)'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Master Control Card
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'التحكم الفوري بـ «النظام الآخر» (حساب الإدارة مستثنى دائماً ✓)',
                          style: TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy),
                        ),
                        SwitchListTile(
                          title: const Text('تفعيل النظام الآخر (التجربة المجانية + الباقات الشاملة)'),
                          subtitle: const Text('عند الإيقاف يعود الموقع لنظامه الطبيعي فوراً'),
                          value: _isEnabled,
                          onChanged: (v) {
                            setState(() => _isEnabled = v);
                            _saveSettings();
                          },
                        ),
                        const Divider(),
                        Text('مدة التجربة المجانية الحالية: $_trialMinutes دقيقة', style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final opt in [
                              const MapEntry('5 دقائق (تجربة)', 5),
                              const MapEntry('1 ساعة', 60),
                              const MapEntry('24 ساعة', 1440),
                              const MapEntry('72 ساعة', 4320),
                            ])
                              ChoiceChip(
                                label: Text(opt.key),
                                selected: _trialMinutes == opt.value,
                                onSelected: (_) {
                                  setState(() => _trialMinutes = opt.value);
                                  _saveSettings();
                                },
                              ),
                          ],
                        ),
                        const Divider(),
                        SwitchListTile(
                          title: const Text('منع فتح حساب ثانٍ ببريد آخر من نفس الهاتف (حظر فوري)'),
                          value: _blockMultiAccounts,
                          onChanged: (v) {
                            setState(() => _blockMultiAccounts = v);
                            _saveSettings();
                          },
                        ),
                        SwitchListTile(
                          title: const Text('قفل الحساب على هاتف واحد (لا يُفتح من جهاز آخر إلا بتصريح)'),
                          value: _singleDeviceLock,
                          onChanged: (v) {
                            setState(() => _singleDeviceLock = v);
                            _saveSettings();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Pending Requests
                if (_pendingReqs.isNotEmpty) ...[
                  Text('طلبات الاشتراك الشامل المعلّقة (${_pendingReqs.length})',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.deepOrange)),
                  const SizedBox(height: 8),
                  ..._pendingReqs.map((r) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${r['user_name']} (${r['user_email']})', style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text('${r['plan_title']} • \$${r['price_usd']} • ${r['duration_minutes']} دقيقة'),
                              Text('طريقة الدفع: ${r['payment_method']}', style: const TextStyle(fontSize: 12.5)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: [
                                  if ((r['receipt_url'] ?? '').toString().isNotEmpty)
                                    OutlinedButton.icon(
                                      onPressed: () => _viewReceipt(r['receipt_url'].toString()),
                                      icon: const Icon(Icons.image_outlined, size: 18),
                                      label: const Text('عرض الإيصال'),
                                    ),
                                  ElevatedButton.icon(
                                    onPressed: () => _approveReq(r),
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                    icon: const Icon(Icons.check, size: 18),
                                    label: const Text('موافقة وتفعيل فوري'),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      await supabase.from('alt_subscription_requests').update({'status': 'rejected'}).eq('id', r['id']);
                                      _loadAll();
                                    },
                                    child: const Text('رفض', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )),
                  const SizedBox(height: 16),
                ],

                // Plans Management
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('الباقات الشاملة للنظام الآخر', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: LamhahColors.navy)),
                    ElevatedButton.icon(
                      onPressed: () => _editPlanDialog(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('باقة جديدة'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ..._plans.map((p) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text('${p['title']} — \$${p['price_usd']}'),
                        subtitle: Text('المدة: ${p['duration_minutes']} دقيقة • ${p['description']}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.edit), onPressed: () => _editPlanDialog(p)),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () async {
                                await supabase.from('alt_subscription_plans').delete().eq('id', p['id']);
                                _loadAll();
                              },
                            ),
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: 16),

                // Devices & Transfer Permissions
                Text('سجل الأجهزة والحظر والتصاريح (${_devices.length})',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: LamhahColors.navy)),
                const SizedBox(height: 8),
                ..._devices.map((d) {
                  final blocked = d['is_blocked'] == true;
                  final allowNew = d['allow_new_device'] == true;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${d['user_email']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('IP: ${d['ip_address']} • Device: ${d['device_id']}', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () async {
                                  await supabase.from('alt_device_registry').update({'allow_new_device': !allowNew}).eq('id', d['id']);
                                  _loadAll();
                                },
                                icon: Icon(allowNew ? Icons.check_circle : Icons.phonelink_setup, size: 16),
                                label: Text(allowNew ? 'تم التصريح بجهاز جديد ✓' : 'تصريح نقل لجهاز جديد'),
                              ),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  await supabase.from('alt_device_registry').update({'is_blocked': !blocked}).eq('id', d['id']);
                                  _loadAll();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: blocked ? Colors.green : Colors.red,
                                  foregroundColor: Colors.white,
                                ),
                                icon: Icon(blocked ? Icons.lock_open : Icons.block, size: 16),
                                label: Text(blocked ? 'فك الحظر' : 'حظر'),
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
    );
  }
}

/// Live digital countdown banner (HH:MM:SS) shown at the top of the home dashboard
/// when the student is inside the "النظام الآخر" free full-access trial window.
class AltTrialCountdownBanner extends StatefulWidget {
  final DateTime? trialEndsAt;
  final int fallbackMinutes;
  final VoidCallback? onExpired;

  const AltTrialCountdownBanner({
    super.key,
    required this.trialEndsAt,
    required this.fallbackMinutes,
    this.onExpired,
  });

  @override
  State<AltTrialCountdownBanner> createState() => _AltTrialCountdownBannerState();
}

class _AltTrialCountdownBannerState extends State<AltTrialCountdownBanner> {
  Timer? _ticker;
  late DateTime _endTime;
  Duration _remaining = Duration.zero;
  bool _expiredFired = false;

  @override
  void initState() {
    super.initState();
    _endTime = widget.trialEndsAt ?? DateTime.now().add(Duration(minutes: widget.fallbackMinutes));
    _tick();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void didUpdateWidget(covariant AltTrialCountdownBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trialEndsAt != null && widget.trialEndsAt != oldWidget.trialEndsAt) {
      _endTime = widget.trialEndsAt!;
      _expiredFired = false;
      _tick();
    }
  }

  void _tick() {
    final diff = _endTime.difference(DateTime.now());
    if (diff.isNegative || diff.inSeconds <= 0) {
      if (mounted) setState(() => _remaining = Duration.zero);
      if (!_expiredFired) {
        _expiredFired = true;
        widget.onExpired?.call();
      }
      return;
    }
    if (mounted) setState(() => _remaining = diff);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final h = _remaining.inHours;
    final m = _remaining.inMinutes.remainder(60);
    final s = _remaining.inSeconds.remainder(60);
    final clock = '${_two(h)}:${_two(m)}:${_two(s)}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [LamhahColors.navy, Color(0xFF1E3A5F)],
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
        ),
        border: Border(bottom: BorderSide(color: LamhahColors.gold, width: 1.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_rounded, color: LamhahColors.gold, size: 22),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'التجربة المجانية الشاملة مفتوحة 100% — المتبقي:',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: LamhahColors.gold,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              clock,
              style: const TextStyle(
                color: LamhahColors.navy,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AltSubscriptionPaywallPage(isBlocking: false)),
            ),
            style: TextButton.styleFrom(
              foregroundColor: LamhahColors.gold,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('الباقات', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
          ),
        ],
      ),
    );
  }
}
