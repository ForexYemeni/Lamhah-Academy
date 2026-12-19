import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../community/community_page.dart';
import '../library/library_page.dart';
import '../live/live_sessions_page.dart';
import '../medical/medical_atlas_page.dart';
import '../medical/medical_cases_page.dart';

// ======================================================
// SHARED ADMIN SECTIONS (reused by the main admin surface — user_dashboard_page)
// ── Overview stats + quick actions
// ── System toggles, general settings, audit log, content
//    hub and site management.
// Additive only; never touches the existing academy systems.
// ======================================================

class AdminOverviewTab extends StatefulWidget {
  /// Set true while this section is on screen; triggers a fresh loadStats.
  final bool isActive;
  const AdminOverviewTab({super.key, this.isActive = true});

  @override
  State<AdminOverviewTab> createState() => _AdminOverviewTabState();
}

class _AdminOverviewTabState extends State<AdminOverviewTab> {
  Map<String, dynamic> stats = {};
  bool loadingStats = true;

  @override
  void initState() {
    super.initState();
    loadStats();
  }

  @override
  void didUpdateWidget(covariant AdminOverviewTab old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !old.isActive) loadStats();
  }

  Future<void> loadStats() async {
    if (!mounted) return;
    setState(() => loadingStats = true);
    try {
      final res = await supabase.rpc('get_dashboard_stats');
      if (res is Map && mounted) {
        setState(() {
          stats = Map<String, dynamic>.from(res);
          loadingStats = false;
        });
      } else if (mounted) {
        setState(() => loadingStats = false);
      }
    } catch (_) {
      if (mounted) setState(() => loadingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildOverview();
  }

  Widget _buildOverview() {
    if (loadingStats) {
      return const Center(child: CircularProgressIndicator());
    }
    final items = <_StatItem>[
      _StatItem('إجمالي المستخدمين', '${stats['total_users'] ?? 0}', Icons.groups_rounded),
      _StatItem('الطلاب', '${(stats['total_users'] ?? 0) - (stats['total_instructors'] ?? 0)}', Icons.school_rounded),
      _StatItem('المدربين', '${stats['total_instructors'] ?? 0}', Icons.co_present_rounded),
      _StatItem('المشرفين والموظفين', '${stats['staff_count'] ?? 0}', Icons.badge_rounded),
      _StatItem('الدورات المنشورة', '${stats['published_courses'] ?? 0}', Icons.ondemand_video_rounded),
      _StatItem('دورات قيد المراجعة', '${stats['pending_courses'] ?? 0}', Icons.hourglass_top_rounded, isPending: true),
      _StatItem('طلبات مدربين', '${stats['pending_applications'] ?? 0}', Icons.person_add_rounded, isPending: true),
      _StatItem('إيرادات المنصة', '\$${stats['total_revenue'] ?? 0}', Icons.trending_up_rounded),
      _StatItem('مدفوعات للمراجعة', '${stats['pending_payments'] ?? 0}', Icons.receipt_long_rounded, isPending: true),
      _StatItem('طلبات سحب', '${stats['pending_payouts'] ?? 0}', Icons.payments_rounded, isPending: true),
      _StatItem('رواتب معلقة', '${stats['pending_salaries'] ?? 0}', Icons.wallet_rounded, isPending: true),
      _StatItem('منشورات المجتمع', '${stats['community_posts'] ?? 0}', Icons.forum_rounded),
      _StatItem('بلاغات معلقة', '${stats['community_reports'] ?? 0}', Icons.flag_rounded, isPending: true),
      _StatItem('جلسات مباشرة', '${stats['live_sessions'] ?? 0}', Icons.live_tv_rounded),
      _StatItem('مواد المكتبة', '${stats['library_items'] ?? 0}', Icons.menu_book_rounded),
      _StatItem('مشتريات المكتبة', '${stats['library_purchases'] ?? 0}', Icons.shopping_bag_rounded),
      _StatItem('حالات طبية منشورة', '${stats['medical_cases'] ?? 0}', Icons.medical_services_rounded),
      _StatItem('أعضاء الأطلس', '${stats['atlas_organs'] ?? 0}', Icons.personal_injury_rounded),
      _StatItem('رسائل ذكاء اصطناعي اليوم', '${stats['ai_messages_today'] ?? 0}', Icons.smart_toy_rounded),
      _StatItem('اشتراكات ذكاء اصطناعي', '${stats['ai_subscriptions'] ?? 0}', Icons.subscriptions_rounded),
    ];

    return RefreshIndicator(
      onRefresh: loadStats,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [LamhahColors.royalDark, LamhahColors.navy, LamhahColors.blue],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: LamhahColors.gold.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.admin_panel_settings_rounded, color: LamhahColors.gold, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'مركز القيادة المركزي',
                        style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'جميع الأرقام من البيانات الحقيقية • آخر تحديث: ${formatDateAr(DateTime.now().toUtc().toIso8601String())}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 210,
              mainAxisExtent: 104,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final s = items[i];
              final numVal = int.tryParse(s.value.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
              final isPending = s.isPending && numVal > 0;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isPending ? const Color(0xFFFFF7ED) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: isPending ? Colors.orange.shade300 : LamhahColors.navy.withValues(alpha: 0.08)),
                      boxShadow: [
                        BoxShadow(
                          color: (isPending ? Colors.orange : LamhahColors.navy).withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Icon(s.icon, color: isPending ? Colors.orange.shade800 : LamhahColors.navy, size: 20),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                s.value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: isPending ? Colors.orange.shade900 : LamhahColors.navy),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          s.label,
                          style: TextStyle(fontSize: 12.5, color: isPending ? Colors.orange.shade900 : Colors.black54, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  if (isPending)
                    Positioned(top: -6, left: -6, child: Container(
                      padding: const EdgeInsets.symmetric(horizontal:8, vertical:4),
                      decoration: BoxDecoration(color: Colors.red.shade600, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black26, blurRadius:4, offset: const Offset(0,1))]),
                      child: Text('$numVal', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                    )),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          _quickActionsCard(),
        ],
      ),
    );
  }

  Widget _quickActionsCard() {
    Future<void> openUserStatus() async {
      final ctrl = TextEditingController();
      String search = '';
      List<Map<String,dynamic>> results = [];
      Map<String,dynamic>? picked;
      String status = 'suspended';
      final reasonCtrl = TextEditingController();

      await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(builder: (sctx, setS) {
        Future<void> doSearch() async {
          if (search.trim().length < 2) { setS(() => results = []); return; }
          try {
            // حصر الاسم على محارف آمنة داخل صيغة PostgREST .or(...)
            final safe = search.trim().toLowerCase().replaceAll(RegExp(r'[%,()\\"]'), '');
            if (safe.isEmpty) { setS(() => results = []); return; }
            final r = await supabase.from('profiles')
              .select('id, full_name, email, phone, role, account_status')
              .or('full_name.ilike.%$safe%,email.ilike.%$safe%,phone.ilike.%$safe%')
              .limit(20);
            setS(() => results = List<Map<String,dynamic>>.from(r));
          } catch (_) { setS(() => results = []); }
        }
        return AlertDialog(
          title: const Text('إيقاف/تفعيل حساب مستخدم'),
          content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: ctrl, decoration: const InputDecoration(
              labelText: 'ابحث بالاسم أو البريد أو الهاتف', border: OutlineInputBorder(), prefixIcon: Icon(Icons.search),
            ), onChanged: (v) { search = v; doSearch(); }),
            const SizedBox(height: 10),
            if (results.isEmpty && search.length >= 2) const Text('لا نتائج', style: TextStyle(color: Colors.black54)),
            if (results.isNotEmpty)
              Container(constraints: const BoxConstraints(maxHeight: 220), child: ListView(shrinkWrap: true, children: results.map((u) {
                final sel = picked?['id'] == u['id'];
                return ListTile(
                  selected: sel, selectedTileColor: LamhahColors.softBlue,
                  title: Text((u['full_name'] ?? 'بدون اسم').toString()),
                  subtitle: Text('${u['email'] ?? ''} • ${u['role']} • ${u['account_status']}'),
                  onTap: () => setS(() => picked = u),
                );
              }).toList())),
            if (picked != null) ...[
              const Divider(),
              Text('المستخدم: ${picked!['full_name']} (${picked!['account_status']})'),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  border: Border.all(color: Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(children: [
                  Icon(Icons.fingerprint_rounded, size: 15, color: LamhahColors.navy),
                  const SizedBox(width: 6),
                  Expanded(child: Text('${picked!['id'] ?? ''}',
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Colors.black54),
                    maxLines: 1, overflow: TextOverflow.ellipsis)),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => copyTextWithFeedback(ctx, '${picked!['id'] ?? ''}', label: 'معرف المستخدم'),
                    child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.copy_rounded, size: 17, color: LamhahColors.navy)),
                  ),
                ]),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(value: status, decoration: const InputDecoration(labelText: 'الحالة الجديدة', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'active', child: Text('نشط')),
                  DropdownMenuItem(value: 'suspended', child: Text('موقوف مؤقتاً')),
                  DropdownMenuItem(value: 'banned', child: Text('محظور نهائياً')),
                ], onChanged: (v) => setS(() => status = v ?? 'suspended')),
              const SizedBox(height: 8),
              TextField(controller: reasonCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'السبب', border: OutlineInputBorder())),
            ],
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: picked == null ? null : () async {
                try {
                  await supabase.rpc('admin_set_user_status', params: {
                    'p_user_id': picked!['id'], 'p_status': status, 'p_reason': reasonCtrl.text.trim().isEmpty ? null : reasonCtrl.text.trim(),
                  });
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تحديث حالة الحساب إلى ${status == 'active' ? 'نشط' : status == 'banned' ? 'محظور' : 'موقوف'}')));
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل: $e'), backgroundColor: Colors.red));
                }
              }, child: const Text('تطبيق')),
          ],
        );
      }));
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: LamhahColors.navy.withValues(alpha:0.08))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('إجراءات سريعة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          ActionChip(avatar: const Icon(Icons.person_off_rounded, size: 18), label: const Text('إيقاف/تفعيل حساب'), onPressed: openUserStatus),
          ActionChip(avatar: const Icon(Icons.refresh_rounded, size: 18), label: const Text('تحديث الإحصائيات'), onPressed: loadStats),
        ]),
      ]),
    );
  }
}

class _StatItem {
  final String label;
  final String value;
  final IconData icon;
  final bool isPending;
  const _StatItem(this.label, this.value, this.icon, {this.isPending = false});
}

// ======================================================
// SYSTEM TOGGLES — التحكم الكامل بالأكاديمية
// ======================================================

class SystemTogglesTab extends StatefulWidget {
  const SystemTogglesTab();

  @override
  State<SystemTogglesTab> createState() => _SystemTogglesTabState();
}

class _SystemTogglesTabState extends State<SystemTogglesTab> {
  bool loading = true;
  List<Map<String, dynamic>> toggles = [];

  @override
  void initState() {
    super.initState();
    loadToggles();
  }

  Future<void> loadToggles() async {
    setState(() => loading = true);
    try {
      final rows = await supabase
          .from('system_toggles')
          .select('*')
          .order('key');
      if (!mounted) return;
      setState(() {
        toggles = List<Map<String, dynamic>>.from(rows);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل مفاتيح الأنظمة', isError: true);
    }
  }

  Future<void> setToggle(String key, bool value) async {
    setState(() {
      for (final t in toggles) {
        if (t['key'] == key) t['is_enabled'] = value;
      }
    });
    try {
      await supabase.from('system_toggles').update({
        'is_enabled': value,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('key', key);
      await PlatformConfig.instance.refresh();
      if (!mounted) return;
      showMessage(context, value ? 'تم تفعيل النظام فوراً ✓' : 'تم إيقاف النظام فوراً ✓');
    } on PostgrestException catch (e) {
      if (!mounted) return;
      showMessage(context, e.message, isError: true);
      loadToggles();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: loadToggles,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: LamhahColors.softBlue,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: LamhahColors.navy.withValues(alpha: 0.12)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded, color: LamhahColors.navy),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'التحكم الكامل بالأكاديمية: فعّل أو أوقف أي نظام فوراً دون نشر إصدار جديد. الأنظمة الأساسية (الدورات، الدفع، الشهادات) لا تتأثر أبداً بهذه المفاتيح.',
                    style: TextStyle(fontSize: 13, color: Colors.black54, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...toggles.map((t) {
            final enabled = t['is_enabled'] == true;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Text(
                  t['name_ar'].toString(),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: LamhahColors.navy),
                ),
                subtitle: Text(
                  t['description'].toString(),
                  style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                ),
                value: enabled,
                activeColor: LamhahColors.emerald,
                onChanged: (v) => setToggle(t['key'].toString(), v),
              ),
            );
          }),
          const SizedBox(height: 20),
          Card(
            color: LamhahColors.softBlue,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: const [
                Icon(Icons.info_outline_rounded, color: LamhahColors.navy, size: 20),
                SizedBox(width: 10),
                Expanded(child: Text(
                  'لإدارة محتوى كل نظام (المجتمع، الجلسات، المكتبة، الحالات، الأطلس، الذكاء الاصطناعي) انتقل إلى التبويبات المخصصة في شريط الأعلى.',
                  style: TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.5),
                )),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// GENERAL SETTINGS
// ======================================================

class GeneralSettingsTab extends StatefulWidget {
  const GeneralSettingsTab();

  @override
  State<GeneralSettingsTab> createState() => _GeneralSettingsTabState();
}

class _GeneralSettingsTabState extends State<GeneralSettingsTab> {
  bool loading = true;
  bool saving = false;
  final nameCtrl = TextEditingController();
  final taglineCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final whatsappCtrl = TextEditingController();
  final logoCtrl = TextEditingController();
  final aboutCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    taglineCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    whatsappCtrl.dispose();
    logoCtrl.dispose();
    aboutCtrl.dispose();
    super.dispose();
  }

  Future<void> loadSettings() async {
    setState(() => loading = true);
    try {
      final row = await supabase
          .from('platform_settings')
          .select('*')
          .eq('id', 1)
          .maybeSingle();
      if (!mounted) return;
      if (row != null) {
        nameCtrl.text = (row['academy_name'] ?? '').toString();
        taglineCtrl.text = (row['academy_tagline'] ?? '').toString();
        emailCtrl.text = (row['contact_email'] ?? '').toString();
        phoneCtrl.text = (row['contact_phone'] ?? '').toString();
        whatsappCtrl.text = (row['support_whatsapp'] ?? '').toString();
        logoCtrl.text = (row['logo_url'] ?? '').toString();
        aboutCtrl.text = (row['about_text'] ?? '').toString();
      }
      setState(() => loading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> saveSettings() async {
    setState(() => saving = true);
    try {
      await supabase.from('platform_settings').update({
        'academy_name': nameCtrl.text.trim(),
        'academy_tagline': taglineCtrl.text.trim(),
        'contact_email': emailCtrl.text.trim(),
        'contact_phone': phoneCtrl.text.trim(),
        'support_whatsapp': whatsappCtrl.text.trim(),
        'logo_url': logoCtrl.text.trim(),
        'about_text': aboutCtrl.text.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', 1);
      await PlatformConfig.instance.refresh();
      if (!mounted) return;
      showMessage(context, 'تم حفظ الإعدادات العامة بنجاح ✓');
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(controller: nameCtrl, decoration: appInput('اسم الأكاديمية', Icons.school_rounded)),
                  const SizedBox(height: 12),
                  TextField(controller: taglineCtrl, decoration: appInput('الشعار التسويقي', Icons.celebration_outlined)),
                  const SizedBox(height: 12),
                  TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: appInput('البريد الإلكتروني للتواصل', Icons.mail_outline_rounded)),
                  const SizedBox(height: 12),
                  TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: appInput('رقم الهاتف', Icons.phone_outlined)),
                  const SizedBox(height: 12),
                  TextField(controller: whatsappCtrl, keyboardType: TextInputType.phone, decoration: appInput('رقم واتساب الدعم', Icons.chat_outlined)),
                  const SizedBox(height: 12),
                  TextField(controller: logoCtrl, decoration: appInput('رابط شعار الأكاديمية (URL)', Icons.image_outlined)),
                  const SizedBox(height: 12),
                  TextField(controller: aboutCtrl, maxLines: 4, decoration: appInput('نبذة عن الأكاديمية', Icons.info_outline_rounded)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 50,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                      onPressed: saving ? null : saveSettings,
                      child: Text(saving ? 'جاري الحفظ...' : 'حفظ الإعدادات العامة'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// AUDIT LOG (reuses existing audit_logs table)
// ======================================================

class AuditLogTab extends StatefulWidget {
  const AuditLogTab();

  @override
  State<AuditLogTab> createState() => _AuditLogTabState();
}

class _AuditLogTabState extends State<AuditLogTab> {
  bool loading = true;
  List<Map<String, dynamic>> logs = [];
  List<Map<String, dynamic>> _filtered = [];
  Map<String, String> actorNames = {};
  final _searchCtrl = TextEditingController();
  String? _actionFilter;
  List<String> _allActions = [];

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_applyFilter);
    loadLogs();
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> loadLogs() async {
    setState(() => loading = true);
    try {
      final rows = await supabase
          .from('audit_logs')
          .select('*')
          .order('created_at', ascending: false)
          .limit(300);
      final list = List<Map<String, dynamic>>.from(rows);
      final ids = list
          .map((l) => l['actor_id']?.toString())
          .where((e) => e != null)
          .toSet()
          .toList();
      final names = <String, String>{};
      if (ids.isNotEmpty) {
        try {
          final pRows = await supabase.rpc('get_public_profiles', params: {'p_ids': ids});
          if (pRows is List) {
            for (final p in pRows) {
              names[p['id'].toString()] = (p['full_name'] ?? 'إدارة').toString();
            }
          }
        } catch (_) {}
      }
      final actions = list.map((l) => l['action']?.toString() ?? '').where((s) => s.isNotEmpty).toSet().toList()..sort();
      if (!mounted) return;
      setState(() {
        logs = list;
        actorNames = names;
        _allActions = actions;
        loading = false;
      });
      _applyFilter();
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  void _applyFilter() {
    final q = _searchCtrl.text.trim().toLowerCase();
    setState(() {
      _filtered = logs.where((l) {
        if (_actionFilter != null && l['action']?.toString() != _actionFilter) return false;
        if (q.isEmpty) return true;
        final action = (l['action'] ?? '').toString().toLowerCase();
        final entity = (l['entity'] ?? '').toString().toLowerCase();
        final actor = (actorNames[l['actor_id']?.toString()] ?? '').toLowerCase();
        return action.contains(q) || entity.contains(q) || actor.contains(q);
      }).toList();
    });
  }

  IconData _iconFor(String action) {
    final a = action.toLowerCase();
    if (a.contains('staff_')) return Icons.people_alt_rounded;
    if (a.contains('user_') || a.contains('ban') || a.contains('suspend')) return Icons.person_off_rounded;
    if (a.contains('course')) return Icons.school_rounded;
    if (a.contains('library')) return Icons.menu_book_rounded;
    if (a.contains('community') || a.contains('post')) return Icons.forum_rounded;
    if (a.contains('live_') || a.contains('session')) return Icons.live_tv_rounded;
    if (a.contains('ai_') || a.contains('subscri')) return Icons.smart_toy_rounded;
    if (a.contains('setting') || a.contains('toggle')) return Icons.tune_rounded;
    return Icons.fact_check_rounded;
  }

  Color _colorFor(String action) {
    final a = action.toLowerCase();
    if (a.contains('delete')) return Colors.red;
    if (a.contains('deactiv') || a.contains('ban')) return Colors.orange;
    if (a.contains('activ') || a.contains('add') || a.contains('create')) return Colors.green;
    if (a.contains('update') || a.contains('edit')) return LamhahColors.blue;
    return LamhahColors.navy;
  }

  void _showDetails(Map<String, dynamic> l) {
    final actor = actorNames[l['actor_id']?.toString()] ?? 'غير معروف';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(_iconFor(l['action']?.toString() ?? ''), color: _colorFor(l['action']?.toString() ?? ''), size: 28),
              const SizedBox(width: 12),
              Expanded(child: Text(l['action']?.toString() ?? 'إجراء',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: LamhahColors.navy))),
              IconButton(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close_rounded)),
            ]),
            const Divider(height: 24),
            _detailRow('المستخدم المنفّذ', actor, Icons.person_rounded),
            _detailRow('القسم', (l['entity'] ?? '—').toString(), Icons.category_rounded),
            _detailRow('معرف العنصر', (l['entity_id'] ?? '—').toString(), Icons.tag_rounded),
            _detailRow('التاريخ', formatDateAr(l['created_at']), Icons.schedule_rounded),
            const SizedBox(height: 12),
            if (l['details'] != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: LamhahColors.softBlue, borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('التفاصيل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: LamhahColors.navy)),
                  const SizedBox(height: 6),
                  Text(l['details'].toString(), style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace', color: Colors.black87)),
                ]),
              ),
            const SizedBox(height: 16),
          ]),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String val, IconData i) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(i, size: 18, color: Colors.black54),
      const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black45)),
        const SizedBox(height: 2),
        Text(val, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: LamhahColors.navy)),
      ]),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(children: [
          TextField(
            controller: _searchCtrl,
            decoration: appInput('بحث في السجلات...', Icons.search_rounded).copyWith(
              filled: true, fillColor: Colors.grey.shade100,
              suffixIcon: _searchCtrl.text.isNotEmpty ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: () { _searchCtrl.clear(); _applyFilter(); },
              ) : null,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _chip('الكل', null),
                ..._allActions.map((a) => _chip(a, a)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            child: Row(children: [
              Text('${_filtered.length} سجل', style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text('🔒 السجلات غير قابلة للتعديل أو الحذف', style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
            ]),
          ),
        ]),
      ),
      Expanded(
        child: _filtered.isEmpty
          ? Center(child: Text('لا توجد نتائج مطابقة.', style: TextStyle(color: Colors.grey.shade500)))
          : RefreshIndicator(
              onRefresh: loadLogs,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 32),
                itemCount: _filtered.length,
                itemBuilder: (context, i) {
                  final l = _filtered[i];
                  final actor = actorNames[l['actor_id']?.toString()] ?? 'إدارة';
                  final act = l['action']?.toString() ?? '';
                  final color = _colorFor(act);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      onTap: () => _showDetails(l),
                      leading: Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(color: color.withValues(alpha:0.12), borderRadius: BorderRadius.circular(12)),
                        child: Icon(_iconFor(act), color: color, size: 20),
                      ),
                      title: Text(act, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                      subtitle: Text('${(l['entity'] ?? '').toString().isNotEmpty ? '${l['entity']} • ' : ''}بواسطة $actor • ${formatDateAr(l['created_at'])}',
                          style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.black38),
                    ),
                  );
                },
              ),
            ),
      ),
    ]);
  }

  Widget _chip(String label, String? value) {
    final sel = _actionFilter == value;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: ChoiceChip(
        label: Text(label, style: TextStyle(fontSize: 11.5, color: sel ? Colors.white : Colors.black87)),
        selected: sel,
        onSelected: (_) { setState(() => _actionFilter = value); _applyFilter(); },
        selectedColor: LamhahColors.navy,
        backgroundColor: Colors.grey.shade100,
        checkmarkColor: Colors.white,
      ),
    );
  }
}

// ======================================================
// Embedded Staff Admin (no outer Scaffold so it fits in tab)
// ======================================================

// ======================================================
// Content systems hub — quick links to each system's
// dedicated admin/moderation page.
// ======================================================

class SystemContentHub extends StatelessWidget {
  const SystemContentHub();

  @override
  Widget build(BuildContext context) {
    Widget card(IconData icon, String title, String subtitle, Widget page, Color color) {
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              Container(
                width: 54, height: 54,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.5)),
                ],
              )),
              const Icon(Icons.chevron_left_rounded, color: Colors.black45),
            ]),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text('إدارة محتوى الأنظمة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
        ),
        card(Icons.forum_rounded, 'المجتمع', 'مراجعة البلاغات، إدارة العضويات، تعديل التصنيفات، حذف/إخفاء المحتوى', const CommunityAdminPage(), const Color(0xFF0891B2)),
        card(Icons.live_tv_rounded, 'الجلسات المباشرة', 'اعتماد الجلسات، صلاحيات المدربين، إعدادات مزود البث', const LiveAdminPage(), const Color(0xFFDC2626)),
        card(Icons.menu_book_rounded, 'مكتبة المعرفة', 'إدارة الكتب والتصنيفات، مراجعة المشتريات واعتماد الدفع', const LibraryAdminPage(), const Color(0xFF7C3AED)),
        card(Icons.medical_services_rounded, 'الحالات الطبية اليومية', 'مراجعة الحالات ونشرها، تعيين حالة اليوم، تثبيت الحالات', const MedicalCasesAdminPage(), const Color(0xFF0F766E)),
        card(Icons.personal_injury_rounded, 'الأطلس الطبي', 'معاينة الأطلس وإضافة الأعضاء والاختبارات (من أدوات المطور حالياً)', const MedicalAtlasPage(), const Color(0xFF4F46E5)),
      ],
    );
  }
}

// ======================================================
// Site management tab (placeholder for future site-wide
// tools — banners, pages, menu, announcements).
// ======================================================

class SiteManagementTab extends StatefulWidget {
  /// When false, the announcements card is hidden — the unified panel hosts
  /// announcements in its members section instead (no duplicated feature).
  final bool includeAnnouncements;
  const SiteManagementTab({super.key, this.includeAnnouncements = true});
  @override
  State<SiteManagementTab> createState() => _SiteManagementTabState();
}

class _SiteManagementTabState extends State<SiteManagementTab> {
  bool loading = true;
  Map<String, dynamic> settings = {};
  List<Map<String, dynamic>> announcements = [];

  @override
  void initState() { super.initState(); loadAll(); }

  Future<void> loadAll() async {
    setState(() => loading = true);
    try {
      final s = await supabase.from('platform_settings').select().eq('id', 1).maybeSingle();
      final a = widget.includeAnnouncements
          ? await supabase.from('announcements').select().order('created_at', ascending: false).limit(50)
          : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        settings = s != null ? Map<String, dynamic>.from(s) : {};
        announcements = List<Map<String, dynamic>>.from(a);
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _saveSetting(String key, dynamic value) async {
    try { await supabase.from('platform_settings').update({key: value}).eq('id', 1); settings[key] = value; } catch (_) {}
  }

  Future<void> _addAnnouncement() async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('إعلان جديد'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'العنوان', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: bodyCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'نص الإعلان', border: OutlineInputBorder())),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('نشر')),
      ],
    ));
    if (ok != true || titleCtrl.text.trim().isEmpty) return;
    try {
      await supabase.from('announcements').insert({
        'title': titleCtrl.text.trim(),
        'body': bodyCtrl.text.trim(),
        'is_published': true,
      });
      if (mounted) showMessage(context, 'تم نشر الإعلان ✓');
      loadAll();
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر نشر الإعلان', isError: true);
    }
  }

  Future<void> _toggleAnnouncement(Map<String, dynamic> a) async {
    final newV = !(a['is_published'] == true);
    await supabase.from('announcements').update({'is_published': newV}).eq('id', a['id']);
    loadAll();
  }

  Future<void> _deleteAnnouncement(Map<String, dynamic> a) async {
    final ok = await confirmDeleteDialog(context, 'حذف الإعلان', 'سيتم حذف هذا الإعلان نهائياً.');
    if (!ok) return;
    await supabase.from('announcements').delete().eq('id', a['id']);
    loadAll();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Hero Section
          _sectionCard(Icons.web_rounded, 'الواجهة الرئيسية', [
            _textSetting('academy_name', 'اسم الأكاديمية', Icons.badge_rounded),
            _textSetting('academy_tagline', 'الشعار/الوصف المختصر', Icons.format_quote_rounded, lines: 2),
            _textSetting('about_text', 'نبذة عن الأكاديمية', Icons.info_outline_rounded, lines: 4),
          ]),
          const SizedBox(height: 12),
          // Contact Section
          _sectionCard(Icons.contact_phone_rounded, 'معلومات التواصل', [
            _textSetting('contact_email', 'البريد الإلكتروني', Icons.email_outlined),
            _textSetting('contact_phone', 'رقم الهاتف', Icons.call_rounded),
            _textSetting('support_whatsapp', 'رقم الواتساب', Icons.chat_rounded),
          ]),
          const SizedBox(height: 12),
          // Legal
          _sectionCard(Icons.policy_rounded, 'الصفحات الثابتة', [
            _textSetting('agreement_title', 'عنوان اتفاقية الاستخدام', Icons.title_rounded),
            _textSetting('agreement_terms', 'شروط الاستخدام', Icons.description_rounded, lines: 6),
          ]),
          const SizedBox(height: 12),
          // Android Lite Central Settings — #14 Screenshot Protection, #16 Maintenance, #17 Update Banner (Super Admin Only)
          _sectionCard(Icons.security_rounded, 'إعدادات تطبيق Android Lite', [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                settings['block_screenshots'] == true
                    ? Icons.no_photography_rounded
                    : Icons.photo_camera_outlined,
                color: settings['block_screenshots'] == true ? Colors.red.shade700 : LamhahColors.emerald,
              ),
              title: const Text('منع تصوير الشاشة', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                settings['block_screenshots'] == true
                    ? 'مفعّل — يُمنع تصوير الشاشة وتسجيلها عبر FLAG_SECURE لجميع المستخدمين'
                    : 'معطّل — يُسمح بتصوير الشاشة وتسجيلها بشكل طبيعي',
                style: const TextStyle(fontSize: 12.5),
              ),
              value: settings['block_screenshots'] == true,
              onChanged: (val) async {
                try {
                  await supabase.from('platform_settings').update({'block_screenshots': val}).eq('id', 1);
                  if (!mounted) return;
                  setState(() => settings['block_screenshots'] = val);
                  showMessage(context, val ? 'تم تفعيل «منع تصوير الشاشة» مركزياً ✓' : 'تم تعطيل «منع تصوير الشاشة» ✓');
                } catch (e) {
                  if (mounted) showMessage(context, 'تعذّر حفظ الإعداد: $e', isError: true);
                }
              },
            ),
            const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                settings['lite_maintenance_mode'] == true ? Icons.build_circle_rounded : Icons.check_circle_outline,
                color: settings['lite_maintenance_mode'] == true ? Colors.orange.shade800 : LamhahColors.emerald,
              ),
              title: const Text('وضع الصيانة لتطبيق Lite', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                settings['lite_maintenance_mode'] == true
                    ? 'مفعّل — تظهر شاشة الصيانة الفاخرة لجميع مستخدمي التطبيق'
                    : 'معطّل — التطبيق يعمل بشكل طبيعي',
                style: const TextStyle(fontSize: 12.5),
              ),
              value: settings['lite_maintenance_mode'] == true,
              onChanged: (val) async {
                try {
                  await supabase.from('platform_settings').update({'lite_maintenance_mode': val}).eq('id', 1);
                  if (!mounted) return;
                  setState(() => settings['lite_maintenance_mode'] = val);
                  showMessage(context, val ? 'تم تفعيل وضع الصيانة ✓' : 'تم إيقاف وضع الصيانة ✓');
                } catch (e) {
                  if (mounted) showMessage(context, 'تعذّر حفظ الإعداد: $e', isError: true);
                }
              },
            ),
            _textSetting('lite_maintenance_message', 'رسالة الصيانة المخصصة', Icons.announcement_outlined, lines: 2),
            const Divider(),
            _textSetting('lite_latest_version_code', 'أحدث رقم بناء للتحديث (مثال: 23)', Icons.system_update_rounded),
            _textSetting('lite_update_message', 'رسالة إشعار التحديث الجديد', Icons.new_releases_outlined),
            _textSetting('lite_update_url', 'رابط تحميل التحديث المباشر (APK)', Icons.link_rounded),
          ]),
          const SizedBox(height: 12),
          // Announcements (moved to Members section in the unified panel — hidden here when embedded)
          if (widget.includeAnnouncements)
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: LamhahColors.gold.withValues(alpha:0.15), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.campaign_rounded, color: LamhahColors.goldDeep, size: 22)),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('الإشعارات العامة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: LamhahColors.navy))),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: LamhahColors.goldDeep, visualDensity: VisualDensity.compact),
                    onPressed: _addAnnouncement, icon: const Icon(Icons.add, size: 16), label: const Text('إعلان جديد')),
                ]),
                const SizedBox(height: 12),
                if (announcements.isEmpty)
                  const Padding(padding: EdgeInsets.all(16), child: Center(child: Text('لا توجد إعلانات.', style: TextStyle(color: Colors.black54))))
                else
                  ...announcements.map((a) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: a['is_published'] == true ? LamhahColors.softBlue : Colors.grey.shade100,
                    child: ListTile(
                      leading: Icon(a['is_published'] == true ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
                          color: a['is_published'] == true ? LamhahColors.navy : Colors.grey, size: 22),
                      title: Text(a['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                      subtitle: Text((a['body']?.toString() ?? '').length > 80 ? '${a['body'].toString().substring(0, 80)}...' : (a['body']?.toString() ?? ''),
                          style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'toggle') _toggleAnnouncement(a);
                          if (v == 'delete') _deleteAnnouncement(a);
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'toggle', child: Text(a['is_published'] == true ? 'إخفاء' : 'نشر')),
                          const PopupMenuItem(value: 'delete', child: Text('حذف', style: TextStyle(color: Colors.red))),
                        ],
                      ),
                    ),
                  )),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard(IconData i, String title, List<Widget> children) => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: LamhahColors.softBlue, borderRadius: BorderRadius.circular(12)),
              child: Icon(i, color: LamhahColors.navy, size: 22)),
          const SizedBox(width: 12),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
        ]),
        const SizedBox(height: 12),
        ...children,
      ]),
    ),
  );

  Widget _textSetting(String key, String label, IconData i, {int lines = 1}) {
    final ctrl = TextEditingController(text: settings[key]?.toString() ?? '');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        maxLines: lines,
        decoration: appInput(label, i).copyWith(
          filled: true, fillColor: Colors.grey.shade50,
          suffixIcon: IconButton(
            icon: const Icon(Icons.save_rounded, color: LamhahColors.emerald, size: 18),
            onPressed: () async { await _saveSetting(key, ctrl.text); if (mounted) showMessage(context, 'تم الحفظ ✓'); },
          ),
        ),
        onSubmitted: (v) async { await _saveSetting(key, v); if (mounted) showMessage(context, 'تم الحفظ ✓'); },
      ),
    );
  }
}

// ======================================================
// DANGER ZONE — irreversible deletion with password confirmation
// ======================================================

class _DangerZoneTab extends StatefulWidget {
  const _DangerZoneTab();
  @override
  State<_DangerZoneTab> createState() => _DangerZoneTabState();
}

class _DangerZoneTabState extends State<_DangerZoneTab> {
  bool loading = false;

  Future<void> _deleteSection(String label, String instructions, Future<void> Function() deleteFn) async {
    final ok = await confirmDeleteDialog(context, 'حذف $label',
      '$instructions\n\nسيتم حذف البيانات نهائياً ولا يمكن استرجاعها.');
    if (!ok) return;
    if (!await confirmPasswordForDestructiveAction(context)) return;
    setState(() => loading = true);
    try {
      await deleteFn();
      if (mounted) showMessage(context, '✅ تم الحذف بنجاح');
    } catch (e) {
      if (mounted) showMessage(context, 'خطأ: $e', isError: true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget _dangerTile(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.15), child: Icon(icon, color: color)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.black54, height: 1.5)),
        trailing: const Icon(Icons.delete_outline, color: Colors.red),
        onTap: loading ? null : onTap,
      ),
    );
  }

  Future<void> _pickAndDelete(String entityName, String table, String idColumn, String displayColumn, {String? filterRole, String? filterExtra}) async {
    // Load items
    setState(() => loading = true);
    List<Map<String, dynamic>> items = [];
    try {
      // Apply filters BEFORE order() because PostgrestTransformBuilder doesn't support eq() after order()
      var q = supabase.from(table).select('$idColumn, $displayColumn${filterRole != null ? ', role' : ''}');
      if (filterRole != null) q = q.eq('role', filterRole);
      if (filterExtra != null) {
        final parts = filterExtra.split(':');
        if (parts.length == 2) q = q.eq(parts[0], parts[1]);
      }
      final rows = await q.order(displayColumn);
      items = List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      if (mounted) showMessage(context, 'خطأ في التحميل: $e', isError: true);
      setState(() => loading = false);
      return;
    }
    setState(() => loading = false);
    if (items.isEmpty) {
      if (mounted) showMessage(context, 'لا يوجد $entityName لحذفه');
      return;
    }
    // Show picker
    if (!mounted) return;
    final selected = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('اختر $entityName لحذفه'),
        children: items.map((it) => SimpleDialogOption(
          onPressed: () => Navigator.pop(ctx, it),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              (it[displayColumn]?.toString() ?? '(بدون اسم)') + (filterRole != null ? ' (${it['role']})' : ''),
              style: const TextStyle(fontSize: 14),
            ),
          ),
        )).toList(),
      ),
    );
    if (selected == null) return;
    final id = selected[idColumn].toString();

    await _deleteSection(
      entityName,
      'سيتم حذف "$entityName": ${selected[displayColumn]} (المعرف: ${id.substring(0, 8)}...)',
      () async {
        if ((filterRole == 'student' || filterRole == 'instructor') && table == 'profiles') {
          // Hard-delete user with CASCADE (profile + auth.users + all dependent test data) via SECURITY DEFINER RPC
          await supabase.rpc('admin_hard_delete_user', params: {'p_user_id': id, 'p_confirm': true, 'p_cascade': true});
        } else if (table == 'profiles') {
          await supabase.from('profiles').update({'account_status': 'suspended'}).eq(idColumn, id);
        } else {
          await supabase.from(table).delete().eq(idColumn, id);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: const Row(children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.red, size: 32),
                    SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('منطقة الخطر — الحذف النهائي', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16)),
                        SizedBox(height: 4),
                          Text('جميع العمليات هنا لا يمكن التراجع عنها. ستحتاج إلى تأكيد بكلمة مرور حسابك قبل أي حذف.',
                              style: TextStyle(fontSize: 12.5, color: Colors.red, height: 1.5)),
                      ],
                    )),
                  ]),
                ),
                const SizedBox(height: 16),
                const Text('إدارة المستخدمين', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                const SizedBox(height: 8),
                _dangerTile('حذف طالب', 'حذف حساب طالب نهائياً مع جميع بياناته (الاشتراكات، المحاولات، التقدم).', Icons.school_rounded, Colors.orange,
                  () => _pickAndDelete('طالب', 'profiles', 'id', 'full_name', filterRole: 'student')),
                _dangerTile('حذف مدرب', 'حذف حساب مدرب نهائياً مع دوراته واشتراكات الطلاب فيه.', Icons.co_present_rounded, Colors.deepOrange,
                  () => _pickAndDelete('مدرب', 'profiles', 'id', 'full_name', filterRole: 'instructor')),
                const SizedBox(height: 8),
                const Text('إدارة المحتوى', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                const SizedBox(height: 8),
                _dangerTile('حذف دورة', 'حذف دورة كاملة مع جميع دروسها واشتراكات الطلاب.', Icons.menu_book_rounded, Colors.purple,
                  () => _pickAndDelete('دورة', 'courses', 'id', 'title')),
                _dangerTile('حذف حالة طبية', 'حذف حالة سريرية من الأطلس الطبي نهائياً.', Icons.medical_services_outlined, Colors.teal,
                  () => _pickAndDelete('حالة طبية', 'medical_cases', 'id', 'title')),
                _dangerTile('حذف وسيلة دفع', 'حذف وسيلة دفع محفوظة للطلاب.', Icons.payment_rounded, Colors.indigo,
                  () => _pickAndDelete('وسيلة دفع', 'payment_methods', 'id', 'name')),
                _dangerTile('حذف أمر دفع', 'حذف عملية دفع/اشتراك محددة.', Icons.receipt_long_rounded, Colors.indigo,
                  () => _pickAndDelete('أمر دفع', 'payment_orders', 'id', 'id')),
              ],
            ),
    );
  }
}

// ======================================================
// DEDICATED ANDROID LITE CENTRAL SETTINGS TAB
// ======================================================
class AndroidLiteSettingsTab extends StatefulWidget {
  const AndroidLiteSettingsTab({super.key});
  @override
  State<AndroidLiteSettingsTab> createState() => _AndroidLiteSettingsTabState();
}

class _AndroidLiteSettingsTabState extends State<AndroidLiteSettingsTab> {
  bool loading = true;
  bool saving = false;
  bool blockScreenshots = false;
  bool maintenanceMode = false;
  final maintenanceMsgCtrl = TextEditingController();
  final latestVersionCodeCtrl = TextEditingController();
  final updateUrlCtrl = TextEditingController();
  final updateMsgCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    maintenanceMsgCtrl.dispose();
    latestVersionCodeCtrl.dispose();
    updateUrlCtrl.dispose();
    updateMsgCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final row = await supabase
          .from('platform_settings')
          .select('block_screenshots, lite_maintenance_mode, lite_maintenance_message, lite_latest_version_code, lite_update_url, lite_update_message')
          .eq('id', 1)
          .single();
      if (!mounted) return;
      setState(() {
        blockScreenshots = row['block_screenshots'] == true;
        maintenanceMode = row['lite_maintenance_mode'] == true;
        maintenanceMsgCtrl.text = (row['lite_maintenance_message'] ?? '').toString();
        latestVersionCodeCtrl.text = (row['lite_latest_version_code'] ?? '28').toString();
        updateUrlCtrl.text = (row['lite_update_url'] ?? '').toString();
        updateMsgCtrl.text = (row['lite_update_message'] ?? '').toString();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل إعدادات تطبيق Android Lite', isError: true);
    }
  }

  Future<void> _save() async {
    setState(() => saving = true);
    try {
      final vCode = int.tryParse(latestVersionCodeCtrl.text.trim()) ?? 28;
      await supabase.from('platform_settings').update({
        'block_screenshots': blockScreenshots,
        'lite_maintenance_mode': maintenanceMode,
        'lite_maintenance_message': maintenanceMsgCtrl.text.trim(),
        'lite_latest_version_code': vCode,
        'lite_update_url': updateUrlCtrl.text.trim(),
        'lite_update_message': updateMsgCtrl.text.trim(),
      }).eq('id', 1);
      if (!mounted) return;
      showMessage(context, 'تم حفظ إعدادات تطبيق Android Lite بنجاح');
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'تعذر الحفظ: $e', isError: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.phone_android_rounded, color: LamhahColors.gold),
                    SizedBox(width: 8),
                    Text('التحكم المركزي بتطبيق Android Lite',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                  ],
                ),
                const Divider(height: 24),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(
                    blockScreenshots ? Icons.no_photography_rounded : Icons.screenshot_rounded,
                    color: blockScreenshots ? Colors.red.shade700 : LamhahColors.emerald,
                  ),
                  title: const Text('منع تصوير الشاشة (FLAG_SECURE)', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(blockScreenshots
                      ? 'مفعّل — يُمنع تصوير الشاشة وتسجيلها وتُخفى في التطبيقات المفتوحة'
                      : 'معطّل — يُسمح بتصوير الشاشة داخل التطبيق'),
                  value: blockScreenshots,
                  onChanged: (v) => setState(() => blockScreenshots = v),
                ),
                const Divider(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(
                    maintenanceMode ? Icons.build_circle_rounded : Icons.check_circle_outline,
                    color: maintenanceMode ? Colors.orange.shade800 : LamhahColors.emerald,
                  ),
                  title: const Text('وضع الصيانة المؤقتة', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(maintenanceMode
                      ? 'مفعّل — التطبيق يعرض رسالة الصيانة للطلاب حالياً'
                      : 'معطّل — التطبيق يعمل بشكل طبيعي'),
                  value: maintenanceMode,
                  onChanged: (v) => setState(() => maintenanceMode = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: maintenanceMsgCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'رسالة الصيانة المخصصة',
                    prefixIcon: Icon(Icons.announcement_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: latestVersionCodeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'أحدث رقم بناء (versionCode — مثال: 29)',
                    prefixIcon: Icon(Icons.system_update_rounded),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: updateUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'رابط تنزيل التحديث المباشر (APK URL)',
                    prefixIcon: Icon(Icons.link_rounded),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: updateMsgCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'رسالة التحديث للطلاب',
                    prefixIcon: Icon(Icons.notes_rounded),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: saving ? null : _save,
                    icon: saving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save_rounded),
                    label: Text(saving ? 'جارٍ الحفظ...' : 'حفظ إعدادات تطبيق Android Lite'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: LamhahColors.navy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

