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
  Map<String, String> actorNames = {};

  @override
  void initState() {
    super.initState();
    loadLogs();
  }

  Future<void> loadLogs() async {
    setState(() => loading = true);
    try {
      final rows = await supabase
          .from('audit_logs')
          .select('*')
          .order('created_at', ascending: false)
          .limit(100);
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
      if (!mounted) return;
      setState(() {
        logs = list;
        actorNames = names;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (logs.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('لا توجد إجراءات مسجلة في سجل التدقيق بعد.', style: TextStyle(color: Colors.black54)),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: loadLogs,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: logs.length,
        itemBuilder: (context, i) {
          final l = logs[i];
          final actor = actorNames[l['actor_id']?.toString()] ?? 'إدارة';
          return Card(
            margin: const EdgeInsets.only(bottom: 9),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: LamhahColors.softBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.fact_check_rounded, color: LamhahColors.navy, size: 20),
              ),
              title: Text(
                l['action'].toString(),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              subtitle: Text(
                'بواسطة: $actor • ${formatDateAr(l['created_at'])}',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
          );
        },
      ),
    );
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
  late final TabController _tabs;
  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }
  @override
  void dispose() { _tabs.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TabBar(
        controller: _tabs,
        isScrollable: true,
        labelColor: LamhahColors.navy,
        unselectedLabelColor: Colors.black54,
        tabs: const [
          Tab(icon: Icon(Icons.campaign_rounded), text: 'الإعلانات'),
          Tab(icon: Icon(Icons.home_rounded), text: 'الواجهة الرئيسية'),
          Tab(icon: Icon(Icons.contact_page_rounded), text: 'التواصل والصفحات'),
          Tab(icon: Icon(Icons.settings_applications_rounded), text: 'إعدادات العرض'),
        ],
      ),
      Expanded(child: TabBarView(
        controller: _tabs,
        children: const [
          _AnnouncementsAdmin(),
          _HomepageEditor(),
          _ContactPagesEditor(),
          _DisplaySettings(),
        ],
      )),
    ]);
  }
}

// -------- Announcements (stored in platform_settings JSON) --------
class _AnnouncementsAdmin extends StatefulWidget {
  const _AnnouncementsAdmin();
  @override
  State<_AnnouncementsAdmin> createState() => _AnnouncementsAdminState();
}
class _AnnouncementsAdminState extends State<_AnnouncementsAdmin> {
  bool loading = true;
  List<dynamic> announcements = [];
  final titleCtrl = TextEditingController();
  final bodyCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final row = await supabase.from('platform_settings').select('announcements').eq('id', 1).maybeSingle();
      final list = (row?['announcements'] as List?) ?? [];
      setState(() => announcements = List<dynamic>.from(list));
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }
  Future<void> _save() async {
    await supabase.from('platform_settings').update({'announcements': announcements}).eq('id', 1);
    try { await supabase.rpc('write_audit', params: {'p_action': 'announcements_updated', 'p_entity_table': 'platform_settings'}); } catch(_) {}
    if (mounted) showMessage(context, 'تم حفظ الإعلانات ✓');
  }
  void _add() {
    if (titleCtrl.text.trim().isEmpty) return;
    setState(() {
      announcements.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'title': titleCtrl.text.trim(),
        'body': bodyCtrl.text.trim(),
        'active': true,
        'created_at': DateTime.now().toIso8601String(),
      });
      titleCtrl.clear(); bodyCtrl.clear();
    });
    _save();
  }
  void _toggle(int i) {
    setState(() {
      final item = Map<String, dynamic>.from(announcements[i] as Map);
      item['active'] = !(item['active'] == true);
      announcements[i] = item;
    });
    _save();
  }
  void _remove(int i) { setState(() => announcements.removeAt(i)); _save(); }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('إضافة إعلان جديد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 10),
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'عنوان الإعلان', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            TextField(controller: bodyCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'نص الإعلان', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                icon: const Icon(Icons.add_rounded),
                label: const Text('نشر الإعلان'),
                onPressed: _add,
              ),
            ),
          ]),
        )),
        const SizedBox(height: 12),
        if (announcements.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد إعلانات', style: TextStyle(color: Colors.black54))))
        else ...announcements.asMap().entries.map((e) {
          final i = e.key; final a = Map<String, dynamic>.from(e.value as Map);
          a['id'] ??= i.toString();
          a['active'] ??= true;
          return Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
            leading: Icon(a['active'] == true ? Icons.campaign_rounded : Icons.visibility_off_rounded,
                         color: a['active'] == true ? LamhahColors.emerald : Colors.grey),
            title: Text(a['title'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text((a['body']?.toString() ?? ''), maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: Icon(a['active'] == true ? Icons.visibility_off : Icons.visibility),
                        tooltip: a['active'] == true ? 'إخفاء' : 'إظهار',
                        onPressed: () => _toggle(i)),
              IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _remove(i)),
            ]),
          ));
        }),
      ],
    );
  }
}

// -------- Homepage editor (hero title/description) --------
class _HomepageEditor extends StatefulWidget {
  const _HomepageEditor();
  @override
  State<_HomepageEditor> createState() => _HomepageEditorState();
}
class _HomepageEditorState extends State<_HomepageEditor> {
  bool loading = true;
  final titleCtrl = TextEditingController();
  final subtitleCtrl = TextEditingController();
  final ctaCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final row = await supabase.from('platform_settings').select('home_title, home_subtitle, home_cta').eq('id',1).maybeSingle();
      titleCtrl.text = row?['home_title']?.toString() ?? 'أكاديمية لمحة';
      subtitleCtrl.text = row?['home_subtitle']?.toString() ?? 'منصة تعليمية طبية يمنية';
      ctaCtrl.text = row?['home_cta']?.toString() ?? 'ابدأ التعلم الآن';
    } catch(_) {}
    if (mounted) setState(() => loading = false);
  }
  Future<void> _save() async {
    await supabase.from('platform_settings').update({
      'home_title': titleCtrl.text.trim(),
      'home_subtitle': subtitleCtrl.text.trim(),
      'home_cta': ctaCtrl.text.trim(),
    }).eq('id', 1);
    try { await supabase.rpc('write_audit', params: {'p_action': 'homepage_updated', 'p_entity_table': 'platform_settings'}); } catch(_) {}
    if (mounted) showMessage(context, 'تم حفظ محتوى الواجهة الرئيسية ✓');
  }
  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('الواجهة الرئيسية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'العنوان الرئيسي', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: subtitleCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'العنوان الفرعي / الوصف', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: ctaCtrl, decoration: const InputDecoration(labelText: 'زر الدعوة للعمل', border: OutlineInputBorder())),
        const SizedBox(height: 14),
        Align(alignment: Alignment.centerRight, child: FilledButton.icon(
          icon: const Icon(Icons.save_rounded), label: const Text('حفظ'), onPressed: _save)),
      ]))),
    ]);
  }
}

// -------- Contact pages editor --------
class _ContactPagesEditor extends StatefulWidget {
  const _ContactPagesEditor();
  @override
  State<_ContactPagesEditor> createState() => _ContactPagesEditorState();
}
class _ContactPagesEditorState extends State<_ContactPagesEditor> {
  bool loading = true;
  final whatsappCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final bannedMsgCtrl = TextEditingController();
  final privacyCtrl = TextEditingController();
  final termsCtrl = TextEditingController();
  final aboutCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final row = await supabase.from('platform_settings').select('support_whatsapp,support_email,banned_message,privacy_policy,terms_of_service,about_text').eq('id',1).maybeSingle();
      whatsappCtrl.text = row?['support_whatsapp']?.toString() ?? '';
      emailCtrl.text = row?['support_email']?.toString() ?? '';
      bannedMsgCtrl.text = row?['banned_message']?.toString() ?? '';
      privacyCtrl.text = row?['privacy_policy']?.toString() ?? '';
      termsCtrl.text = row?['terms_of_service']?.toString() ?? '';
      aboutCtrl.text = row?['about_text']?.toString() ?? '';
    } catch(_) {}
    if (mounted) setState(() => loading = false);
  }
  Future<void> _save() async {
    await supabase.from('platform_settings').update({
      'support_whatsapp': whatsappCtrl.text.trim(),
      'support_email': emailCtrl.text.trim(),
      'banned_message': bannedMsgCtrl.text.trim(),
      'privacy_policy': privacyCtrl.text.trim(),
      'terms_of_service': termsCtrl.text.trim(),
      'about_text': aboutCtrl.text.trim(),
    }).eq('id', 1);
    try { await supabase.rpc('write_audit', params: {'p_action': 'contact_pages_updated', 'p_entity_table': 'platform_settings'}); } catch(_) {}
    if (mounted) showMessage(context, 'تم حفظ معلومات التواصل ✓');
  }
  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(padding: const EdgeInsets.all(16), children: [
      _field(whatsappCtrl, 'رقم واتساب الدعم', Icons.phone_rounded),
      _field(emailCtrl, 'البريد الإلكتروني للدعم', Icons.email_outlined),
      _field(bannedMsgCtrl, 'رسالة إيقاف الحساب الافتراضية', Icons.block_rounded, lines: 3),
      _field(aboutCtrl, 'نص "عن الأكاديمية"', Icons.info_outline_rounded, lines: 4),
      _field(privacyCtrl, 'سياسة الخصوصية', Icons.privacy_tip_outlined, lines: 5),
      _field(termsCtrl, 'شروط الاستخدام', Icons.article_outlined, lines: 5),
      const SizedBox(height: 10),
      Align(alignment: Alignment.centerRight, child: FilledButton.icon(
        icon: const Icon(Icons.save_rounded), label: const Text('حفظ الكل'), onPressed: _save)),
      const SizedBox(height: 24),
    ]);
  }
  Widget _field(TextEditingController c, String label, IconData i, {int lines=1}) {
    return Padding(padding: const EdgeInsets.only(bottom: 12),
      child: TextField(controller: c, maxLines: lines, decoration: InputDecoration(
        labelText: label, prefixIcon: Icon(i), border: const OutlineInputBorder())));
  }
}

// -------- Display settings (show/hide sections) --------
class _DisplaySettings extends StatefulWidget {
  const _DisplaySettings();
  @override
  State<_DisplaySettings> createState() => _DisplaySettingsState();
}
class _DisplaySettingsState extends State<_DisplaySettings> {
  bool loading = true;
  Map<String, bool> toggles = {
    'show_community': true,
    'show_live': true,
    'show_library': true,
    'show_atlas': true,
    'show_ai': true,
  };

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final row = await supabase.from('platform_settings').select('display_toggles').eq('id',1).maybeSingle();
      final dt = (row?['display_toggles'] as Map?) ?? {};
      setState(() {
        for (final k in toggles.keys) {
          if (dt[k] != null) toggles[k] = dt[k] == true;
        }
      });
    } catch(_) {}
    if (mounted) setState(() => loading = false);
  }
  Future<void> _save() async {
    await supabase.from('platform_settings').update({'display_toggles': toggles}).eq('id', 1);
    if (mounted) showMessage(context, 'تم حفظ إعدادات العرض ✓');
  }
  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('التحكم في ظهور الأقسام في الواجهة الرئيسية', style: TextStyle(fontSize: 14, color: Colors.black54)))),
      const SizedBox(height: 8),
      ...toggles.entries.map((e) => SwitchListTile(
        title: Text(_label(e.key)),
        value: e.value,
        onChanged: (v) => setState(() => toggles[e.key] = v),
      )),
      const SizedBox(height: 10),
      Align(alignment: Alignment.centerRight, child: FilledButton.icon(
        icon: const Icon(Icons.save_rounded), label: const Text('حفظ'), onPressed: _save)),
    ]);
  }
  String _label(String k) {
    switch (k) {
      case 'show_community': return 'إظهار قسم المجتمع';
      case 'show_live': return 'إظهار الجلسات المباشرة';
      case 'show_library': return 'إظهار مكتبة المعرفة';
      case 'show_atlas': return 'إظهار الأطلس الطبي';
      case 'show_ai': return 'إظهار المساعد الذكي';
      default: return k;
    }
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
