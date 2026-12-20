import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/app_core.dart';

class FeatureAccessState {
  final bool drugGuideEnabled;
  final bool drugGuidePaid;
  final int drugGuideFreeViews;
  final bool pdfExportEnabled;
  final bool pdfExportPaid;
  final bool hasActiveDrugSub;
  final bool hasActivePdfSub;
  final bool isAdmin;

  const FeatureAccessState({
    this.drugGuideEnabled = true,
    this.drugGuidePaid = false,
    this.drugGuideFreeViews = 3,
    this.pdfExportEnabled = true,
    this.pdfExportPaid = false,
    this.hasActiveDrugSub = false,
    this.hasActivePdfSub = false,
    this.isAdmin = false,
  });

  bool get canUseDrugGuideFull =>
      isAdmin || !drugGuidePaid || hasActiveDrugSub;

  bool get canUsePdfExport =>
      pdfExportEnabled && (isAdmin || !pdfExportPaid || hasActivePdfSub);
}

class FeatureAccessService {
  static Future<FeatureAccessState> load() async {
    bool drugEnabled = true;
    bool drugPaid = false;
    int freeViews = 3;
    bool pdfEnabled = true;
    bool pdfPaid = false;
    bool hasDrugSub = false;
    bool hasPdfSub = false;
    bool isAdmin = false;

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
      }

      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        final prof = await supabase
            .from('profiles')
            .select('role')
            .eq('id', uid)
            .maybeSingle();
        final role = (prof?['role'] ?? '').toString();
        isAdmin = role == 'admin' || role == 'super_admin';

        final nowIso = DateTime.now().toUtc().toIso8601String();
        final subs = await supabase
            .from('user_feature_subscriptions')
            .select()
            .eq('user_id', uid)
            .eq('status', 'active')
            .gt('expires_at', nowIso);
        for (final s in (subs as List)) {
          if (s['includes_drug_guide'] == true) hasDrugSub = true;
          if (s['includes_pdf_export'] == true) hasPdfSub = true;
        }
      }
    } catch (_) {}

    return FeatureAccessState(
      drugGuideEnabled: drugEnabled,
      drugGuidePaid: drugPaid,
      drugGuideFreeViews: freeViews,
      pdfExportEnabled: pdfEnabled,
      pdfExportPaid: pdfPaid,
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

    String selectedMethod = _paymentMethods.isNotEmpty
        ? '${_paymentMethods.first['name']} — ${_paymentMethods.first['account_details']}'
        : 'تحويل بنكي / محفظة';
    final refCtrl = TextEditingController();
    Uint8List? receiptBytes;
    String? receiptName;
    bool submitting = false;

    final sent = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('الاشتراك في ${plan['title']}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'القيمة: \$${plan['price_usd']} • المدة: ${plan['duration_days']} يوم',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: LamhahColors.navy),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'طرق الدفع المعتمدة لإدارة أكاديمية لمحة:',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  if (_paymentMethods.isEmpty)
                    const Text('يرجى التحويل لحساب الإدارة وإرفاق صورة الإيصال.')
                  else
                    ..._paymentMethods.map((m) {
                      final label = '${m['name']} — ${m['account_details']}';
                      return RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text('${m['name']} (${m['currency'] ?? ''})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                        subtitle: Text('الحساب: ${m['account_details']}\n${m['instructions'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                        value: label,
                        groupValue: selectedMethod,
                        onChanged: (v) {
                          if (v != null) setDlg(() => selectedMethod = v);
                        },
                      );
                    }),
                  const SizedBox(height: 10),
                  TextField(
                    controller: refCtrl,
                    decoration: const InputDecoration(
                      labelText: 'رقم الحوالة أو اسم المحوّل (اختياري)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: submitting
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
                    icon: Icon(
                      receiptBytes != null ? Icons.check_circle : Icons.upload_file,
                      color: receiptBytes != null ? Colors.green : LamhahColors.navy,
                    ),
                    label: Text(
                      receiptBytes != null
                          ? 'تم اختيار الإيصال: $receiptName'
                          : 'إرفاق صورة إيصال التحويل *',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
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
                        final ext = (receiptName ?? 'jpg').split('.').last;
                        final path = 'sub_receipts/${user.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';
                        await supabase.storage.from('receipts').uploadBinary(path, receiptBytes!);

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
                      } catch (_) {
                        setDlg(() => submitting = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('تعذر إرسال الطلب، يرجى المحاولة مرة أخرى.')),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
              child: submitting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('إرسال طلب الاشتراك'),
            ),
          ],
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
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _openSubscribeDialog(p),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: LamhahColors.navy,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.workspace_premium, color: LamhahColors.gold),
                              label: const Text('اشترك الآن في هذه الباقة'),
                            ),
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
