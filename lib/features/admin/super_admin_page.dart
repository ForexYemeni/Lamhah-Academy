import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../ai/ai_pages.dart';
import '../community/community_page.dart';
import '../library/library_page.dart';
import '../live/live_sessions_page.dart';
import '../medical/medical_atlas_page.dart';
import '../medical/medical_cases_page.dart';
import '../staff/staff_pages.dart' show StaffAdminPage;

// ======================================================
// LAMHAH SUPER ADMIN — CENTRAL CONTROL CENTER
// Overview stats (real data) + system toggles + general
// settings + audit log. Additive only; never touches the
// existing academy systems.
// ======================================================

class SuperAdminPage extends StatefulWidget {
  const SuperAdminPage({super.key});

  @override
  State<SuperAdminPage> createState() => _SuperAdminPageState();
}

class _SuperAdminPageState extends State<SuperAdminPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  Map<String, dynamic> stats = {};
  bool loadingStats = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 8, vsync: this);
    _tabController.addListener(() {
      // Refresh stats when returning to overview
      if (_tabController.index == 0 && !_tabController.indexIsChanging) loadStats();
    });
    loadStats();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> loadStats() async {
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة الإدارة'),
        actions: const [CurrencySelectorAction()],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard_rounded), text: 'نظرة عامة'),
            Tab(icon: Icon(Icons.people_alt_rounded), text: 'الموظفون'),
            Tab(icon: Icon(Icons.smart_toy_rounded), text: 'الذكاء الاصطناعي'),
            Tab(icon: Icon(Icons.app_registration_rounded), text: 'الأنظمة'),
            Tab(icon: Icon(Icons.tune_rounded), text: 'مفاتيح التشغيل'),
            Tab(icon: Icon(Icons.settings_rounded), text: 'الإعدادات العامة'),
            Tab(icon: Icon(Icons.fact_check_rounded), text: 'سجل التدقيق'),
            Tab(icon: Icon(Icons.web_rounded), text: 'إدارة الموقع'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverview(),
          const _EmbeddedStaffAdmin(),
          const _EmbeddedAiAdmin(),
          const _SystemContentHub(),
          const _SystemTogglesTab(),
          const _GeneralSettingsTab(),
          const _AuditLogTab(),
          const _SiteManagementTab(),
        ],
      ),
    );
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
        ],
      ),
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
// FULL ACADEMY CONTROL — SYSTEM TOGGLES
// ======================================================

class _SystemTogglesTab extends StatefulWidget {
  const _SystemTogglesTab();

  @override
  State<_SystemTogglesTab> createState() => _SystemTogglesTabState();
}

class _SystemTogglesTabState extends State<_SystemTogglesTab> {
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

class _GeneralSettingsTab extends StatefulWidget {
  const _GeneralSettingsTab();

  @override
  State<_GeneralSettingsTab> createState() => _GeneralSettingsTabState();
}

class _GeneralSettingsTabState extends State<_GeneralSettingsTab> {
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

class _AuditLogTab extends StatefulWidget {
  const _AuditLogTab();

  @override
  State<_AuditLogTab> createState() => _AuditLogTabState();
}

class _AuditLogTabState extends State<_AuditLogTab> {
  bool loading = true;
  List<Map<String, dynamic>> logs = [];
  List<Map<String, dynamic>> _filtered = [];
  Map<String, String> actorNames = {};
  final _searchCtrl = TextEditingController();
  String _filterAction = '';
  DateTime? _fromDate;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_applyFilter);
    loadLogs();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> loadLogs() async {
    setState(() => loading = true);
    try {
      final rows = await supabase.from('audit_logs').select('*').order('created_at', ascending: false).limit(200);
      final list = List<Map<String, dynamic>>.from(rows);
      final ids = list.map((l) => l['actor_id']?.toString()).where((e) => e != null).toSet().toList();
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
      if (!mounted) return;
      setState(() {
        logs = list;
        actorNames = names;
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
        if (_filterAction.isNotEmpty && (l['action']?.toString() ?? '') != _filterAction) return false;
        if (_fromDate != null) {
          try {
            final dt = DateTime.parse(l['created_at'].toString());
            if (dt.isBefore(_fromDate!)) return false;
          } catch (_) {}
        }
        if (q.isEmpty) return true;
        return (l['action']?.toString().toLowerCase().contains(q) == true)
            || (l['entity_table']?.toString().toLowerCase().contains(q) == true)
            || (actorNames[l['actor_id']?.toString()]?.toLowerCase().contains(q) == true);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    final actions = logs.map((l) => l['action']?.toString() ?? '').toSet().toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 6), child: Column(children: [
        TextField(controller: _searchCtrl, decoration: InputDecoration(
          hintText: 'بحث...',
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          border: const OutlineInputBorder(),
          isDense: true,
          suffixIcon: _searchCtrl.text.isEmpty ? null : IconButton(icon: const Icon(Icons.clear_rounded, size: 18),
            onPressed: () { _searchCtrl.clear(); _applyFilter(); }),
        )),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(
            value: _filterAction.isEmpty ? null : _filterAction,
            decoration: const InputDecoration(labelText: 'نوع الإجراء', border: OutlineInputBorder(), isDense: true),
            items: [
              const DropdownMenuItem(value: '', child: Text('الكل')),
              for (final a in actions..sort()) DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) { _filterAction = v ?? ''; _applyFilter(); },
          )),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.date_range_rounded, size: 18),
            label: Text(_fromDate == null ? 'من تاريخ' : _fromDate.toString().substring(0,10)),
            onPressed: () async {
              final d = await showDatePicker(context: context, firstDate: DateTime(2024), lastDate: DateTime.now(), initialDate: _fromDate ?? DateTime.now());
              if (d != null) { _fromDate = d; _applyFilter(); }
            },
          ),
          if (_fromDate != null) IconButton(icon: const Icon(Icons.clear_rounded, size: 18), onPressed: () { _fromDate = null; _applyFilter(); }),
        ]),
      ])),
      Expanded(child: RefreshIndicator(
        onRefresh: loadLogs,
        child: _filtered.isEmpty
          ? const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('لا توجد نتائج مطابقة.', style: TextStyle(color: Colors.black54))))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 32),
              itemCount: _filtered.length,
              itemBuilder: (context, i) {
                final l = _filtered[i];
                final actor = actorNames[l['actor_id']?.toString()] ?? 'إدارة';
                final detRaw = l['details'];
                final details = (detRaw is Map && detRaw.isNotEmpty)
                    ? detRaw.entries.take(3).map((e) => '${e.key}: ${e.value}').join(' • ')
                    : (detRaw is String && detRaw.isNotEmpty ? detRaw : '');
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Container(padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(color: LamhahColors.softBlue, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.fact_check_rounded, color: LamhahColors.navy, size: 20)),
                    title: Text(l['action'].toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('بواسطة: $actor • ${formatDateAr(l['created_at'])}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      if (details.isNotEmpty) Text(details, style: const TextStyle(fontSize: 11, color: Colors.black38), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ]),
                    isThreeLine: details.isNotEmpty,
                  ),
                );
              },
            ),
      )),
    ]);
  }
}

// ======================================================
// Embedded Staff Admin (no outer Scaffold so it fits in tab)
// ======================================================

class _EmbeddedStaffAdmin extends StatelessWidget {
  const _EmbeddedStaffAdmin();
  @override
  Widget build(BuildContext context) {
    return const StaffAdminPage(embedded: true);
  }
}

class _EmbeddedAiAdmin extends StatelessWidget {
  const _EmbeddedAiAdmin();
  @override
  Widget build(BuildContext context) {
    return const AiAdminPage(embedded: true);
  }
}

// ======================================================
// Content systems hub — quick links to each system's
// dedicated admin/moderation page.
// ======================================================

class _SystemContentHub extends StatelessWidget {
  const _SystemContentHub();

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

class _SiteManagementTab extends StatefulWidget {
  const _SiteManagementTab();
  @override
  State<_SiteManagementTab> createState() => _SiteManagementTabState();
}

class _SiteManagementTabState extends State<_SiteManagementTab> with SingleTickerProviderStateMixin {
  late final TabController _tc;
  @override
  void initState() {
    super.initState();
    _tc = TabController(length: 4, vsync: this);
  }
  @override
  void dispose() { _tc.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TabBar(
        controller: _tc,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelColor: LamhahColors.navy,
        tabs: const [
          Tab(icon: Icon(Icons.home_rounded), text: 'الواجهة'),
          Tab(icon: Icon(Icons.campaign_rounded), text: 'الإعلانات'),
          Tab(icon: Icon(Icons.article_rounded), text: 'الصفحات'),
          Tab(icon: Icon(Icons.tune_rounded), text: 'الإظهار'),
        ],
      ),
      Expanded(child: TabBarView(controller: _tc, children: const [
        _HeroEditorTab(),
        _AnnouncementsTab(),
        _StaticPagesTab(),
        _VisibilityTogglesTab(),
      ])),
    ]);
  }
}

class _HeroEditorTab extends StatefulWidget {
  const _HeroEditorTab();
  @override
  State<_HeroEditorTab> createState() => _HeroEditorTabState();
}

class _HeroEditorTabState extends State<_HeroEditorTab> {
  bool loading = true;
  bool saving = false;
  final _titleCtrl = TextEditingController();
  final _subCtrl = TextEditingController();
  final _ctaCtrl = TextEditingController();
  final _imgCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final row = await supabase.from('platform_settings').select('hero_title,hero_subtitle,hero_cta_text,hero_image_url').eq('id', 1).maybeSingle();
      if (!mounted) return;
      _titleCtrl.text = row?['hero_title']?.toString() ?? '';
      _subCtrl.text = row?['hero_subtitle']?.toString() ?? '';
      _ctaCtrl.text = row?['hero_cta_text']?.toString() ?? '';
      _imgCtrl.text = row?['hero_image_url']?.toString() ?? '';
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _save() async {
    setState(() => saving = true);
    try {
      await supabase.from('platform_settings').update({
        'hero_title': _titleCtrl.text.trim(),
        'hero_subtitle': _subCtrl.text.trim(),
        'hero_cta_text': _ctaCtrl.text.trim(),
        'hero_image_url': _imgCtrl.text.trim(),
      }).eq('id', 1);
      if (mounted) showMessage(context, 'تم حفظ إعدادات الواجهة');
    } catch (e) {
      if (mounted) showMessage(context, 'فشل الحفظ: $e', isError: true);
    }
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(padding: const EdgeInsets.all(16), children: [
      _field(_titleCtrl, 'عنوان الواجهة الرئيسية', Icons.title_rounded, max: 2),
      const SizedBox(height: 12),
      _field(_subCtrl, 'العنوان الفرعي / الوصف', Icons.subtitles_rounded, max: 4),
      const SizedBox(height: 12),
      _field(_ctaCtrl, 'نص زر البدء', Icons.touch_app_rounded),
      const SizedBox(height: 12),
      _field(_imgCtrl, 'رابط صورة الخلفية (اختياري)', Icons.image_rounded),
      const SizedBox(height: 20),
      SizedBox(width: double.infinity, child: FilledButton.icon(
        icon: saving ? const SizedBox(width:16,height:16,child: CircularProgressIndicator(strokeWidth:2,color: Colors.white)) : const Icon(Icons.save_rounded),
        label: Text(saving ? 'جاري الحفظ...' : 'حفظ التغييرات'),
        style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy, padding: const EdgeInsets.symmetric(vertical: 14)),
        onPressed: saving ? null : _save,
      )),
    ]);
  }
}

class _AnnouncementsTab extends StatefulWidget {
  const _AnnouncementsTab();
  @override
  State<_AnnouncementsTab> createState() => _AnnouncementsTabState();
}

class _AnnouncementsTabState extends State<_AnnouncementsTab> {
  bool loading = true;
  List<Map<String,dynamic>> items = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final rows = await supabase.from('announcements').select().order('created_at', ascending: false);
      if (!mounted) return;
      items = List<Map<String,dynamic>>.from(rows);
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _add() async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    String audience = 'all';
    final ok = await showDialog<bool>(context: context, builder: (c) => StatefulBuilder(builder: (ctx, setS) => AlertDialog(
      title: const Text('إعلان جديد'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'العنوان', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: bodyCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'نص الإعلان', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: audience,
          decoration: const InputDecoration(labelText: 'الفئة المستهدفة', border: OutlineInputBorder()),
          items: const [
            DropdownMenuItem(value: 'all', child: Text('الجميع')),
            DropdownMenuItem(value: 'students', child: Text('الطلاب')),
            DropdownMenuItem(value: 'instructors', child: Text('المدربون')),
            DropdownMenuItem(value: 'staff', child: Text('الموظفون')),
            DropdownMenuItem(value: 'admins', child: Text('المدراء')),
          ],
          onChanged: (v) => setS(() => audience = v ?? 'all'),
        ),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('نشر'))],
    )));
    if (ok != true) return;
    try {
      await supabase.from('announcements').insert({'title': titleCtrl.text.trim(), 'body': bodyCtrl.text.trim(), 'audience': audience, 'is_published': true, 'is_active': true});
      if (mounted) showMessage(context, 'تم نشر الإعلان');
      _load();
    } catch (e) {
      if (mounted) showMessage(context, 'فشل: $e', isError: true);
    }
  }

  Future<void> _toggle(Map<String,dynamic> a) async {
    try { await supabase.from('announcements').update({'is_published': !(a['is_published'] == true)}).eq('id', a['id']); _load(); } catch (_) {}
  }

  Future<void> _delete(Map<String,dynamic> a) async {
    final ok = await confirmDeleteDialog(context, 'حذف الإعلان', 'هل أنت متأكد من حذف هذا الإعلان؟');
    if (!ok) return;
    try { await supabase.from('announcements').delete().eq('id', a['id']); _load(); } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: SizedBox(width: double.infinity, child: FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
        icon: const Icon(Icons.add_rounded), label: const Text('إعلان جديد'), onPressed: _add,
      ))),
      Expanded(child: items.isEmpty
        ? const Center(child: Text('لا توجد إعلانات بعد', style: TextStyle(color: Colors.black54)))
        : ListView.builder(padding: const EdgeInsets.fromLTRB(12,0,12,12), itemCount: items.length, itemBuilder: (c,i) {
            final a = items[i];
            final active = a['is_published'] == true;
            return Card(child: ListTile(
              leading: CircleAvatar(backgroundColor: active ? Colors.green.shade50 : Colors.grey.shade200, child: Icon(Icons.campaign_rounded, color: active ? Colors.green : Colors.grey)),
              title: Text(a['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${a['audience']} • ${formatDateAr(a['created_at'])}', style: const TextStyle(fontSize: 12)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: Icon(active ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20), onPressed: () => _toggle(a)),
                IconButton(icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20), onPressed: () => _delete(a)),
              ]),
            ));
          })),
    ]);
  }
}

class _StaticPagesTab extends StatefulWidget {
  const _StaticPagesTab();
  @override
  State<_StaticPagesTab> createState() => _StaticPagesTabState();
}

class _StaticPagesTabState extends State<_StaticPagesTab> {
  bool loading = true;
  bool saving = false;
  final _aboutCtrl = TextEditingController();
  final _privacyCtrl = TextEditingController();
  final _termsCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final row = await supabase.from('platform_settings').select('about_text,privacy_policy,terms_of_service').eq('id', 1).maybeSingle();
      _aboutCtrl.text = row?['about_text']?.toString() ?? '';
      _privacyCtrl.text = row?['privacy_policy']?.toString() ?? '';
      _termsCtrl.text = row?['terms_of_service']?.toString() ?? '';
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _save() async {
    setState(() => saving = true);
    try {
      await supabase.from('platform_settings').update({
        'about_text': _aboutCtrl.text,
        'privacy_policy': _privacyCtrl.text,
        'terms_of_service': _termsCtrl.text,
      }).eq('id', 1);
      if (mounted) showMessage(context, 'تم حفظ الصفحات');
    } catch (e) {
      if (mounted) showMessage(context, 'فشل الحفظ', isError: true);
    }
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('من نحن', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      const SizedBox(height: 8),
      TextField(controller: _aboutCtrl, maxLines: 6, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'نص تعريفي عن المنصة...')),
      const SizedBox(height: 18),
      const Text('سياسة الخصوصية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      const SizedBox(height: 8),
      TextField(controller: _privacyCtrl, maxLines: 8, decoration: const InputDecoration(border: OutlineInputBorder())),
      const SizedBox(height: 18),
      const Text('شروط الاستخدام', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      const SizedBox(height: 8),
      TextField(controller: _termsCtrl, maxLines: 8, decoration: const InputDecoration(border: OutlineInputBorder())),
      const SizedBox(height: 20),
      SizedBox(width: double.infinity, child: FilledButton.icon(
        icon: saving ? const SizedBox(width:16,height:16,child: CircularProgressIndicator(strokeWidth:2,color:Colors.white)) : const Icon(Icons.save_rounded),
        label: Text(saving ? 'جاري الحفظ...' : 'حفظ الصفحات'),
        style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy, padding: const EdgeInsets.symmetric(vertical: 14)),
        onPressed: saving ? null : _save,
      )),
    ]);
  }
}

class _VisibilityTogglesTab extends StatefulWidget {
  const _VisibilityTogglesTab();
  @override
  State<_VisibilityTogglesTab> createState() => _VisibilityTogglesTabState();
}

class _VisibilityTogglesTabState extends State<_VisibilityTogglesTab> {
  bool loading = true;
  bool saving = false;
  Map<String, bool> toggles = {
    'show_hero': true, 'show_stats': true, 'show_categories': true,
    'show_banners': true, 'show_live': true, 'show_library': true, 'show_community': true,
  };

  static const _labels = {
    'show_hero': 'قسم الواجهة الرئيسية',
    'show_stats': 'إحصائيات المنصة',
    'show_categories': 'التصنيفات الطبية',
    'show_banners': 'الإعلانات/البنرات',
    'show_live': 'الجلسات المباشرة',
    'show_library': 'المكتبة المعرفية',
    'show_community': 'المجتمع',
  };

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final row = await supabase.from('platform_settings').select('display_toggles').eq('id', 1).maybeSingle();
      final raw = row?['display_toggles'];
      if (raw is Map) {
        for (final k in toggles.keys) {
          if (raw[k] != null) toggles[k] = raw[k] == true;
        }
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _save() async {
    setState(() => saving = true);
    try {
      await supabase.from('platform_settings').update({'display_toggles': toggles}).eq('id', 1);
      if (mounted) showMessage(context, 'تم حفظ الإعدادات');
    } catch (e) {
      if (mounted) showMessage(context, 'فشل الحفظ', isError: true);
    }
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(padding: const EdgeInsets.all(16), children: [
      for (final k in toggles.keys)
        SwitchListTile(
          title: Text(_labels[k] ?? k),
          value: toggles[k] ?? true,
          activeColor: LamhahColors.emerald,
          onChanged: (v) => setState(() => toggles[k] = v),
        ),
      const SizedBox(height: 20),
      SizedBox(width: double.infinity, child: FilledButton.icon(
        icon: saving ? const SizedBox(width:16,height:16,child: CircularProgressIndicator(strokeWidth:2,color:Colors.white)) : const Icon(Icons.save_rounded),
        label: Text(saving ? 'جاري الحفظ...' : 'حفظ'),
        style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy, padding: const EdgeInsets.symmetric(vertical: 14)),
        onPressed: saving ? null : _save,
      )),
    ]);
  }
}

Widget _field(TextEditingController c, String label, IconData ic, {int max = 1}) {
  return TextField(
    controller: c,
    maxLines: max,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(ic, size: 20),
      border: const OutlineInputBorder(),
    ),
  );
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
          // Hard-delete user (profile + auth.users) via SECURITY DEFINER RPC
          await supabase.rpc('admin_hard_delete_user', params: {'p_user_id': id});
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
