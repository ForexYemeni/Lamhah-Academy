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
    try {
      final res = await supabase
          .from('subscription_plans')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);
      plans = (res as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _access = access;
      _plans = plans;
      _loading = false;
    });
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
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text('تفعيل ${p['title']}'),
                                    content: Text(
                                      'قيمة الباقة: \$$price لمدة $days يوماً.\n\nلتفعيل اشتراكك فوراً، يرجى التواصل مع إدارة أكاديمية لمحة وتزويدها ببريدك الإلكتروني المسجل وسيتم التفعيل خلال دقائق.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text('حسناً'),
                                      ),
                                    ],
                                  ),
                                );
                              },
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
