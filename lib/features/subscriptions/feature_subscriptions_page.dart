import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import 'alt_system_page.dart';

class FeatureAccessState {
  final bool drugGuideEnabled;
  final bool drugGuidePaid;
  final int drugGuideFreeViews;
  final bool pdfExportEnabled;
  final bool pdfExportPaid;
  final bool calculatorsEnabled;
  final bool calculatorsPaid;
  final bool interactiveCoursesEnabled;
  final bool interactiveCoursesPaid;
  final bool hasActiveDrugSub;
  final bool hasActivePdfSub;
  final bool isAdmin;

  const FeatureAccessState({
    this.drugGuideEnabled = true,
    this.drugGuidePaid = false,
    this.drugGuideFreeViews = 3,
    this.pdfExportEnabled = true,
    this.pdfExportPaid = false,
    this.calculatorsEnabled = true,
    this.calculatorsPaid = false,
    this.interactiveCoursesEnabled = true,
    this.interactiveCoursesPaid = false,
    this.hasActiveDrugSub = false,
    this.hasActivePdfSub = false,
    this.isAdmin = false,
  });

  bool get canUseDrugGuideFull =>
      isAdmin || !drugGuidePaid || hasActiveDrugSub;

  bool get canUsePdfExport =>
      pdfExportEnabled && (isAdmin || !pdfExportPaid || hasActivePdfSub);

  bool get canUseCalculators =>
      calculatorsEnabled && (isAdmin || !calculatorsPaid || hasActiveDrugSub);

  bool get canUseInteractiveCourses =>
      interactiveCoursesEnabled &&
      (isAdmin || !interactiveCoursesPaid || hasActiveDrugSub);
}

class FeatureAccessService {
  static Future<FeatureAccessState> load() async {
    bool drugEnabled = true;
    bool drugPaid = false;
    int freeViews = 3;
    bool pdfEnabled = true;
    bool pdfPaid = false;
    bool calcEnabled = true;
    bool calcPaid = false;
    bool interactiveEnabled = true;
    bool interactivePaid = false;
    bool hasDrugSub = false;
    bool hasPdfSub = false;
    bool isAdmin = false;

    // Perf: ALT access check, global feature controls and per-user lookups
    // used to run sequentially (3+ round trips). Fire them in parallel.
    final altF = () async {
      try {
        final alt = await AltSystemService.checkAccess();
        if (alt.grantsFullAccess && alt.includesDrugGuide) {
          hasDrugSub = true;
          hasPdfSub = true;
        }
      } catch (_) {}
    }();

    final mainF = () async {
      try {
      final ctrl = await supabase
          .from('academy_feature_controls')
          .select()
          .eq('id', 'global')
          .maybeSingle();
      if (ctrl != null) {
        drugEnabled = ctrl['drug_guide_enabled'] != false;
        drugPaid = ctrl['drug_guide_paid'] == true;
        freeViews = (ctrl['drug_guide_free_views'] as int?) ?? 3;
        pdfEnabled = ctrl['pdf_export_enabled'] != false;
        pdfPaid = ctrl['pdf_export_paid'] == true;
        calcEnabled = ctrl['calculators_enabled'] != false;
        calcPaid = ctrl['calculators_paid'] == true;
        interactiveEnabled = ctrl['interactive_courses_enabled'] != false;
        interactivePaid = ctrl['interactive_courses_paid'] == true;
      }

      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        final now = DateTime.now().toUtc();
        final nowIso = now.toIso8601String();
        final results = await Future.wait<dynamic>([
          supabase
              .from('profiles')
              .select('role')
              .eq('id', uid)
              .maybeSingle()
              .catchError((_) => null),
          supabase
              .from('user_feature_subscriptions')
              .select()
              .eq('user_id', uid)
              .eq('status', 'active')
              .gt('expires_at', nowIso)
              .catchError((_) => <dynamic>[]),
          supabase
              .from('subscription_requests')
              .select('id, status, plan_title, duration_days, includes_drug_guide, includes_pdf_export, created_at')
              .eq('user_id', uid)
              .eq('status', 'approved')
              .order('created_at', ascending: false)
              .limit(10)
              .catchError((_) => <dynamic>[]),
        ]);

        final prof = results[0] as Map<String, dynamic>?;
        final role = (prof?['role'] ?? '').toString().toLowerCase();
        isAdmin = role == 'admin' || role == 'super_admin' || role == 'superadmin';

        for (final s in (results[1] as List)) {
          if (s['includes_drug_guide'] == true) hasDrugSub = true;
          if (s['includes_pdf_export'] == true) hasPdfSub = true;
        }

        // Fallback & guarantee: any approved subscription_requests row within its plan duration unlocks Drug Guide + PDF
        if (!hasDrugSub || !hasPdfSub) {
          for (final r in (results[2] as List)) {
            final title = (r['plan_title'] ?? '').toString();
            int days = int.tryParse('${r['duration_days'] ?? ''}') ?? 0;
            if (days <= 0) {
              if (title.contains('السنوية') || title.contains('365') || title.contains('VIP')) {
                days = 365;
              } else if (title.contains('الفصلية') || title.contains('90') || title.contains('3 أشهر')) {
                days = 90;
              } else {
                days = 30;
              }
            }
            final baseStr = (r['created_at'] ?? '').toString();
            final baseDt = DateTime.tryParse(baseStr)?.toUtc();
            if (baseDt == null || now.isBefore(baseDt.add(Duration(days: days)))) {
              if (r['includes_drug_guide'] != false) hasDrugSub = true;
              if (r['includes_pdf_export'] != false) hasPdfSub = true;
              if (hasDrugSub && hasPdfSub) break;
            }
          }
        }
      }
    } catch (_) {}
    }();

    await Future.wait<void>([altF, mainF]);

    return FeatureAccessState(
      drugGuideEnabled: drugEnabled,
      drugGuidePaid: drugPaid,
      drugGuideFreeViews: freeViews,
      pdfExportEnabled: pdfEnabled,
      pdfExportPaid: pdfPaid,
      calculatorsEnabled: calcEnabled,
      calculatorsPaid: calcPaid,
      interactiveCoursesEnabled: interactiveEnabled,
      interactiveCoursesPaid: interactivePaid,
      hasActiveDrugSub: hasDrugSub,
      hasActivePdfSub: hasPdfSub,
      isAdmin: isAdmin,
    );
  }
}

/// Student-facing VIP Subscription Plans page.
class SubscriptionPlansPage extends StatefulWidget {
  const SubscriptionPlansPage({super.key});

  @override
  State<SubscriptionPlansPage> createState() => _SubscriptionPlansPageState();
}

class _SubscriptionPlansPageState extends State<SubscriptionPlansPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _plans = [];
  List<Map<String, dynamic>> _paymentMethods = [];
  List<Map<String, dynamic>> _myRequests = [];
  double _sarRate = 3.75;
  double _yerRate = 530.0;
  FeatureAccessState _access = const FeatureAccessState();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final access = await FeatureAccessService.load();
    List<Map<String, dynamic>> plans = [];
    List<Map<String, dynamic>> methods = [];
    List<Map<String, dynamic>> reqs = [];
    double sar = 3.75;
    double yer = 530.0;
    try {
      final res = await supabase
          .from('subscription_plans')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);
      plans = (res as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

      final mRes = await supabase
          .from('payment_methods')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);
      methods = (mRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

      try {
        final cRes = await supabase.from('supported_currencies').select('code, exchange_rate');
        for (final row in (cRes as List)) {
          final m = Map<String, dynamic>.from(row as Map);
          final code = (m['code'] ?? '').toString().toUpperCase();
          final rate = double.tryParse((m['exchange_rate'] ?? '').toString());
          if (code == 'SAR' && rate != null && rate > 0) sar = rate;
          if (code == 'YER' && rate != null && rate > 0) yer = rate;
        }
      } catch (_) {}

      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        final rRes = await supabase
            .from('subscription_requests')
            .select()
            .eq('user_id', uid)
            .order('created_at', ascending: false)
            .limit(10);
        reqs = (rRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _access = access;
      _plans = plans;
      _paymentMethods = methods;
      _myRequests = reqs;
      _sarRate = sar;
      _yerRate = yer;
      _loading = false;
    });
  }

  Future<void> _openSubscribeDialog(Map<String, dynamic> plan) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تسجيل الدخول أولاً للاشتراك في الباقة.')),
      );
      return;
    }

    final usd = double.tryParse((plan['price_usd'] ?? '0').toString()) ?? 0;
    final sarAmount = (usd * _sarRate).toStringAsFixed(1);
    final yerAmount = (usd * _yerRate).round();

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    14,
                    18,
                    MediaQuery.of(ctx).viewInsets.bottom + 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header summary card with multi-currency pricing
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [LamhahColors.navy, Color(0xFF1D3557)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.workspace_premium, color: LamhahColors.gold, size: 24),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    (plan['title'] ?? '').toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'مدة الاشتراك: ${plan['duration_days']} يوماً',
                              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _priceChip('\$${usd.toStringAsFixed(0)} USD', LamhahColors.gold, LamhahColors.navy),
                                _priceChip('$sarAmount ر.س (SAR)', Colors.white.withOpacity(0.16), Colors.white),
                                _priceChip('$yerAmount ر.ي (YER)', Colors.white.withOpacity(0.16), Colors.white),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        '1. اختر طريقة الدفع وانسخ رقم الحساب:',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: LamhahColors.navy),
                      ),
                      const SizedBox(height: 8),
                      if (_paymentMethods.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text('يرجى التحويل لحساب الإدارة وإرفاق صورة الإيصال.'),
                        )
                      else
                        ..._paymentMethods.map((m) {
                          final acc = (m['account_details'] ?? '').toString();
                          final label = '${m['name']} — $acc';
                          final isSelected = selectedMethod == label;
                          return InkWell(
                            onTap: () => setDlg(() => selectedMethod = label),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSelected ? LamhahColors.navy.withOpacity(0.05) : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected ? LamhahColors.navy : Colors.grey.shade300,
                                  width: isSelected ? 1.6 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                                    color: isSelected ? LamhahColors.navy : Colors.grey,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${m['name']} (${m['currency'] ?? ''})',
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'رقم الحساب: $acc',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: LamhahColors.navy,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        if ((m['instructions'] ?? '').toString().isNotEmpty)
                                          Text(
                                            (m['instructions'] ?? '').toString(),
                                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () async {
                                      await Clipboard.setData(ClipboardData(text: acc));
                                      if (ctx.mounted) {
                                        ScaffoldMessenger.of(ctx).showSnackBar(
                                          SnackBar(content: Text('تم نسخ رقم الحساب: $acc ✓')),
                                        );
                                      }
                                    },
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      side: const BorderSide(color: LamhahColors.navy),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                    icon: const Icon(Icons.copy, size: 15, color: LamhahColors.navy),
                                    label: const Text('نسخ', style: TextStyle(fontSize: 12, color: LamhahColors.navy)),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 12),
                      const Text(
                        '2. أرفق صورة إيصال التحويل:',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: LamhahColors.navy),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: submitting
                            ? null
                            : () async {
                                final picked = await FilePicker.platform.pickFiles(
                                  type: FileType.image,
                                  withData: true,
                                );
                                if (picked != null && picked.files.single.bytes != null) {
                                  setDlg(() {
                                    receiptBytes = picked.files.single.bytes;
                                    receiptName = picked.files.single.name;
                                  });
                                }
                              },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: receiptBytes != null ? Colors.green.shade50 : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: receiptBytes != null ? Colors.green : Colors.grey.shade300,
                              width: 1.3,
                            ),
                          ),
                          child: Column(
                            children: [
                              if (receiptBytes != null) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.memory(receiptBytes!, height: 130, fit: BoxFit.cover),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.check_circle, color: Colors.green, size: 18),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'تم اختيار الإيصال ($receiptName) — اضغط للتغيير',
                                        style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w700, fontSize: 12.5),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ] else ...[
                                const Icon(Icons.cloud_upload_outlined, size: 34, color: LamhahColors.navy),
                                const SizedBox(height: 6),
                                const Text(
                                  'اضغط هنا لاختيار صورة إيصال التحويل *',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: LamhahColors.navy),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: refCtrl,
                        decoration: InputDecoration(
                          labelText: 'رقم الحوالة أو اسم المحوّل (اختياري)',
                          prefixIcon: const Icon(Icons.receipt_long_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 18),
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
                                      final prof = await supabase
                                          .from('profiles')
                                          .select('full_name')
                                          .eq('id', user.id)
                                          .maybeSingle();
                                      fullName = (prof?['full_name'] ?? '').toString();
                                    } catch (_) {}

                                    await supabase.from('subscription_requests').insert({
                                      'user_id': user.id,
                                      'user_name': fullName.isNotEmpty ? fullName : (user.email ?? 'طالب'),
                                      'user_email': user.email ?? '',
                                      'plan_id': plan['id'],
                                      'plan_title': (plan['title'] ?? '').toString(),
                                      'duration_days': (plan['duration_days'] as int?) ?? 30,
                                      'price_usd': plan['price_usd'] ?? 0,
                                      'includes_drug_guide': plan['includes_drug_guide'] != false,
                                      'includes_pdf_export': plan['includes_pdf_export'] != false,
                                      'payment_method': selectedMethod,
                                      'reference_note': refCtrl.text.trim(),
                                      'receipt_url': path,
                                      'status': 'pending',
                                    });
                                    if (ctx.mounted) Navigator.pop(ctx, true);
                                  } catch (e) {
                                    setDlg(() => submitting = false);
                                    if (ctx.mounted) {
                                      ScaffoldMessenger.of(ctx).showSnackBar(
                                        SnackBar(content: Text('تعذر إرسال الطلب: $e')),
                                      );
                                    }
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: LamhahColors.navy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: submitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.send_rounded, color: LamhahColors.gold),
                          label: Text(
                            submitting ? 'جاري إرسال الإيصال...' : 'إرسال طلب الاشتراك والتفعيل',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (sent == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال إيصال الاشتراك بنجاح ✓ سيتم التفعيل فور موافقة الإدارة!')),
      );
      _load();
    }
  }

  Widget _priceChip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('باقات العضوية المميزة — أكاديمية لمحة'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_access.hasActiveDrugSub || _access.hasActivePdfSub)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.verified, color: Colors.green),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'اشتراكك المميز مفعّل حالياً! يمكنك الاستفادة من جميع المزايا المشمولة في باقتك.',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                const Text(
                  'اختر الباقة المناسبة لك للحصول على وصول كامل لموسوعة أكاديمية لمحة الدوائية وميزة طباعة وحفظ البطاقات PDF:',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: LamhahColors.navy,
                  ),
                ),
                const SizedBox(height: 14),
                ..._plans.map((p) {
                  final price = p['price_usd']?.toString() ?? '0';
                  final days = p['duration_days']?.toString() ?? '30';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: LamhahColors.gold, width: 1.2),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  (p['title'] ?? '').toString(),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: LamhahColors.navy,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: LamhahColors.navy,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  '\$$price / $days يوم',
                                  style: const TextStyle(
                                    color: LamhahColors.gold,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            (p['description'] ?? '').toString(),
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.blueGrey.shade700,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Builder(builder: (_) {
                            final isSubscribed = (_access?.hasActiveDrugSub ?? false) ||
                                (_access?.hasActivePdfSub ?? false);
                            final hasPending = _myRequests.any((r) => (r['status'] ?? '').toString() == 'pending');
                            return SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: (isSubscribed || hasPending)
                                    ? null
                                    : () => _openSubscribeDialog(p),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isSubscribed
                                      ? const Color(0xFF065F46)
                                      : hasPending
                                          ? const Color(0xFF92400E)
                                          : LamhahColors.navy,
                                  disabledBackgroundColor: isSubscribed
                                      ? const Color(0xFF065F46)
                                      : const Color(0xFF92400E),
                                  foregroundColor: Colors.white,
                                  disabledForegroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: Icon(
                                  isSubscribed
                                      ? Icons.verified_rounded
                                      : hasPending
                                          ? Icons.hourglass_top_rounded
                                          : Icons.workspace_premium,
                                  color: isSubscribed
                                      ? const Color(0xFF34D399)
                                      : LamhahColors.gold,
                                ),
                                label: Text(
                                  isSubscribed
                                      ? 'عضويتك المميزة مفعّلة حالياً ✅'
                                      : hasPending
                                          ? 'طلبك قيد المراجعة — بانتظار موافقة الإدارة ⏳'
                                          : 'اشترك الآن في هذه الباقة',
                                ),
                              ),
                            );
                          }),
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

/// Admin control center for Drug Guide, PDF Export, Subscription Plans & Active Subscribers.
class AdminFeatureControlPage extends StatefulWidget {
  const AdminFeatureControlPage({super.key});

  @override
  State<AdminFeatureControlPage> createState() => _AdminFeatureControlPageState();
}

class _AdminFeatureControlPageState extends State<AdminFeatureControlPage> {
  bool _loading = true;
  bool _drugEnabled = true;
  bool _drugPaid = false;
  int _freeViews = 3;
  bool _pdfEnabled = true;
  bool _pdfPaid = false;
  bool _calcEnabled = true;
  bool _calcPaid = false;

  List<Map<String, dynamic>> _plans = [];
  List<Map<String, dynamic>> _subs = [];
  List<Map<String, dynamic>> _pendingRequests = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final ctrl = await supabase
          .from('academy_feature_controls')
          .select()
          .eq('id', 'global')
          .maybeSingle();
      if (ctrl != null) {
        _drugEnabled = ctrl['drug_guide_enabled'] != false;
        _drugPaid = ctrl['drug_guide_paid'] == true;
        _freeViews = (ctrl['drug_guide_free_views'] as int?) ?? 3;
        _pdfEnabled = ctrl['pdf_export_enabled'] != false;
        _pdfPaid = ctrl['pdf_export_paid'] == true;
        _calcEnabled = ctrl['calculators_enabled'] != false;
        _calcPaid = ctrl['calculators_paid'] == true;
      }
      final pRes = await supabase
          .from('subscription_plans')
          .select()
          .order('sort_order', ascending: true);
      _plans = (pRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

      final sRes = await supabase
          .from('user_feature_subscriptions')
          .select()
          .order('created_at', ascending: false)
          .limit(50);
      _subs = (sRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

      final rRes = await supabase
          .from('subscription_requests')
          .select()
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .limit(50);
      _pendingRequests = (rRes as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _saveControls() async {
    try {
      await supabase.from('academy_feature_controls').upsert({
        'id': 'global',
        'drug_guide_enabled': _drugEnabled,
        'drug_guide_paid': _drugPaid,
        'drug_guide_free_views': _freeViews,
      'pdf_export_enabled': _pdfEnabled,
      'pdf_export_paid': _pdfPaid,
      'calculators_enabled': _calcEnabled,
      'calculators_paid': _calcPaid,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ إعدادات التحكم بنجاح ✓')),
      );
    } catch (_) {}
  }

  Future<void> _activateStudentDialog() async {
    final emailCtrl = TextEditingController();
    final daysCtrl = TextEditingController(text: '30');
    bool drug = true;
    bool pdf = true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('تفعيل اشتراك لطالب'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني للطالب *',
                ),
              ),
              TextField(
                controller: daysCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'مدة الاشتراك بالأيام (مثل 30 أو 90 أو 365)',
                ),
              ),
              CheckboxListTile(
                title: const Text('يشمل دليل الأدوية السريري'),
                value: drug,
                onChanged: (v) => setDlg(() => drug = v ?? true),
              ),
              CheckboxListTile(
                title: const Text('يشمل الطباعة وحفظ PDF'),
                value: pdf,
                onChanged: (v) => setDlg(() => pdf = v ?? true),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                final email = emailCtrl.text.trim().toLowerCase();
                final days = int.tryParse(daysCtrl.text.trim()) ?? 30;
                if (email.isEmpty) return;
                try {
                  final prof = await supabase
                      .from('profiles')
                      .select('id, full_name')
                      .ilike('email', email)
                      .maybeSingle();
                  if (prof == null) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('لم يتم العثور على طالب بهذا البريد الإلكتروني')),
                      );
                    }
                    return;
                  }
                  final exp = DateTime.now().toUtc().add(Duration(days: days)).toIso8601String();
                  await supabase.from('user_feature_subscriptions').insert({
                    'user_id': prof['id'],
                    'plan_title': 'تفعيل إداري ($days يوم) — ${prof['full_name'] ?? email}',
                    'includes_drug_guide': drug,
                    'includes_pdf_export': pdf,
                    'status': 'active',
                    'expires_at': exp,
                    'notes': email,
                  });
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (_) {}
              },
              style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
              child: const Text('تفعيل الآن'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) _loadAll();
  }

  Future<void> _editPlanDialog(Map<String, dynamic> plan) async {
    final titleCtrl = TextEditingController(text: (plan['title'] ?? '').toString());
    final priceCtrl = TextEditingController(text: (plan['price_usd'] ?? '5').toString());
    final daysCtrl = TextEditingController(text: (plan['duration_days'] ?? '30').toString());
    bool active = plan['is_active'] != false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('تعديل الباقة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'اسم الباقة')),
              TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر بالدولار (USD)')),
              TextField(controller: daysCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المدة بالأيام')),
              SwitchListTile(
                title: const Text('الباقة مفعّلة'),
                value: active,
                onChanged: (v) => setDlg(() => active = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                try {
                  await supabase.from('subscription_plans').update({
                    'title': titleCtrl.text.trim(),
                    'price_usd': double.tryParse(priceCtrl.text.trim()) ?? 5.0,
                    'duration_days': int.tryParse(daysCtrl.text.trim()) ?? 30,
                    'is_active': active,
                  }).eq('id', plan['id']);
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (_) {}
              },
              style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) _loadAll();
  }

  Future<void> _viewReceipt(String path) async {
    try {
      final signed = await supabase.storage.from('receipts').createSignedUrl(path, 600);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('صورة إيصال التحويل'),
          content: SizedBox(
            width: 420,
            child: Image.network(signed, fit: BoxFit.contain),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
          ],
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح صورة الإيصال.')),
      );
    }
  }

  Future<void> _approveRequest(Map<String, dynamic> req) async {
    try {
      final days = (req['duration_days'] as int?) ?? 30;
      final exp = DateTime.now().toUtc().add(Duration(days: days)).toIso8601String();
      await supabase.from('user_feature_subscriptions').insert({
        'user_id': req['user_id'],
        'plan_id': req['plan_id'],
        'plan_title': '${req['plan_title']} — ${req['user_name']}',
        'includes_drug_guide': req['includes_drug_guide'] != false,
        'includes_pdf_export': req['includes_pdf_export'] != false,
        'status': 'active',
        'expires_at': exp,
        'notes': req['user_email'] ?? '',
      });
      await supabase
          .from('subscription_requests')
          .update({'status': 'approved'})
          .eq('id', req['id']);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تمت الموافقة وتفعيل اشتراك الطالب فوراً ✓')),
      );
      _loadAll();
    } catch (_) {}
  }

  Future<void> _rejectRequest(Map<String, dynamic> req) async {
    try {
      await supabase
          .from('subscription_requests')
          .update({'status': 'rejected'})
          .eq('id', req['id']);
      _loadAll();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('إدارة الميزات والباقات والاشتراكات'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_pendingRequests.isNotEmpty) ...[
                  Text(
                    'طلبات الاشتراك بانتظار الموافقة (${_pendingRequests.length})',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.deepOrange),
                  ),
                  const SizedBox(height: 8),
                  ..._pendingRequests.map((r) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: Colors.orange.shade300),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${r['user_name']} (${r['user_email']})',
                                style: const TextStyle(fontWeight: FontWeight.w800, color: LamhahColors.navy),
                              ),
                              const SizedBox(height: 4),
                              Text('${r['plan_title']} • \$${r['price_usd']} • ${r['duration_days']} يوم'),
                              Text('طريقة الدفع: ${r['payment_method']}', style: const TextStyle(fontSize: 12.5)),
                              if ((r['reference_note'] ?? '').toString().isNotEmpty)
                                Text('ملاحظة/حوالة: ${r['reference_note']}', style: const TextStyle(fontSize: 12.5)),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if ((r['receipt_url'] ?? '').toString().isNotEmpty)
                                    OutlinedButton.icon(
                                      onPressed: () => _viewReceipt(r['receipt_url'].toString()),
                                      icon: const Icon(Icons.image_outlined, size: 18),
                                      label: const Text('عرض الإيصال'),
                                    ),
                                  ElevatedButton.icon(
                                    onPressed: () => _approveRequest(r),
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                    icon: const Icon(Icons.check, size: 18),
                                    label: const Text('موافقة وتفعيل فوري'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _rejectRequest(r),
                                    icon: const Icon(Icons.close, color: Colors.red, size: 18),
                                    label: const Text('رفض', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )),
                  const SizedBox(height: 14),
                ],
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: Column(
                    children: [
                      const ListTile(
                        title: Text(
                          'مفاتيح التحكم الفورية',
                          style: TextStyle(fontWeight: FontWeight.w800, color: LamhahColors.navy),
                        ),
                      ),
                      SwitchListTile(
                        title: const Text('تفعيل دليل الأدوية السريري'),
                        subtitle: const Text('تشغيل أو إيقاف قسم الأدوية للطلاب والزوار'),
                        value: _drugEnabled,
                        onChanged: (v) {
                          setState(() => _drugEnabled = v);
                          _saveControls();
                        },
                      ),
                      SwitchListTile(
                        title: const Text('جعل دليل الأدوية مدفوعاً باشتراك'),
                        subtitle: const Text('عند التفعيل يُقفل الدليل للمشتركين فقط'),
                        value: _drugPaid,
                        onChanged: (v) {
                          setState(() => _drugPaid = v);
                          _saveControls();
                        },
                      ),
                      const Divider(),
                      SwitchListTile(
                        title: const Text('تفعيل ميزة الطباعة وحفظ PDF'),
                        subtitle: const Text('طباعة وحفظ بطاقات الأدوية والدروس بصيغة PDF'),
                        value: _pdfEnabled,
                        onChanged: (v) {
                          setState(() => _pdfEnabled = v);
                          _saveControls();
                        },
                      ),
                      SwitchListTile(
                        title: const Text('جعل الطباعة وحفظ PDF للمشتركين فقط'),
                        subtitle: const Text('يتطلب اشتراكاً فعالاً للطباعة وحفظ PDF'),
                        value: _pdfPaid,
                        onChanged: (v) {
                          setState(() => _pdfPaid = v);
                          _saveControls();
                        },
                      ),
                      const Divider(),
                      SwitchListTile(
                        title: const Text('تفعيل الحاسبات الطبية السريرية'),
                        subtitle: const Text('جرعة الأطفال، التنقيط الوريدي IV، الكلى CrCl، وBMI/BSA'),
                        value: _calcEnabled,
                        onChanged: (v) {
                          setState(() => _calcEnabled = v);
                          _saveControls();
                        },
                      ),
                      SwitchListTile(
                        title: const Text('جعل الحاسبات الطبية للمشتركين فقط'),
                        subtitle: const Text('يتطلب اشتراكاً فعالاً لاستخدام الحاسبات الطبية'),
                        value: _calcPaid,
                        onChanged: (v) {
                          setState(() => _calcPaid = v);
                          _saveControls();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'باقات الاشتراك',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: LamhahColors.navy),
                    ),
                    ElevatedButton.icon(
                      onPressed: _activateStudentDialog,
                      style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
                      icon: const Icon(Icons.person_add, size: 18),
                      label: const Text('تفعيل اشتراك لطالب'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ..._plans.map((p) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text((p['title'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('\$${p['price_usd']} • ${p['duration_days']} يوم • ${p['is_active'] == true ? "مفعّلة" : "متوقفة"}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit_outlined, color: LamhahColors.navy),
                          onPressed: () => _editPlanDialog(p),
                        ),
                      ),
                    )),
                const SizedBox(height: 16),
                Text(
                  'الاشتراكات المفعّلة (${_subs.length})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: LamhahColors.navy),
                ),
                const SizedBox(height: 8),
                ..._subs.map((s) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text((s['plan_title'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: Text('الحالة: ${s['status']} • ينتهي: ${(s['expires_at'] ?? '').toString().substring(0, 10)}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                          onPressed: () async {
                            await supabase.from('user_feature_subscriptions').update({'status': 'cancelled'}).eq('id', s['id']);
                            _loadAll();
                          },
                        ),
                      ),
                    )),
              ],
            ),
    );
  }
}
