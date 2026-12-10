import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

// ======================================================
// LAMHAH STAFF — Supervisors & Employees RBAC System
// Admin: roles + members + salaries/payments management
// Staff: personal dashboard (tasks, stats, entitlements)
// ======================================================

const _permissionLabels = <String, String>{
  'view_community': 'عرض المجتمع',
  'moderate_community': 'إشراف المجتمع',
  'delete_posts': 'حذف المنشورات',
  'hide_comments': 'إخفاء التعليقات',
  'review_reports': 'مراجعة البلاغات',
  'warn_users': 'تحذير المستخدمين',
  'restrict_posting': 'تقييد النشر',
  'view_reports': 'عرض التقارير',
  'view_courses': 'عرض الدورات',
  'review_courses': 'مراجعة الدورات',
  'approve_courses': 'اعتماد الدورات',
  'manage_courses': 'إدارة الدورات',
  'view_lessons': 'عرض الدروس',
  'manage_lessons': 'إدارة الدروس',
  'view_library': 'عرض المكتبة',
  'manage_library': 'إدارة المكتبة',
  'view_library_sales': 'عرض مبيعات المكتبة',
  'view_live': 'عرض الجلسات',
  'approve_live': 'اعتماد الجلسات',
  'cancel_live': 'إلغاء الجلسات',
  'view_attendance': 'عرض الحضور',
  'view_medical_cases': 'عرض الحالات الطبية',
  'review_medical_cases': 'مراجعة الحالات الطبية',
  'publish_medical_cases': 'نشر الحالات الطبية',
  'manage_medical_cases': 'إدارة الحالات الطبية',
  'view_atlas': 'عرض الأطلس',
  'manage_atlas': 'إدارة الأطلس',
  'view_users': 'عرض المستخدمين',
  'view_enrollments': 'عرض الاشتراكات',
  'view_progress': 'عرض التقدم',
  'view_instructors': 'عرض المدربين',
  'view_applications': 'عرض طلبات المدربين',
  'view_instructor_courses': 'عرض دورات المدربين',
  'view_payments': 'عرض المدفوعات',
  'review_payments': 'مراجعة المدفوعات',
  'view_payouts': 'عرض السحوبات',
  'view_staff': 'عرض الموظفين',
};

// ======================================================
// ADMIN: STAFF MANAGEMENT
// ======================================================

class StaffAdminPage extends StatefulWidget {
  final bool embedded;
  const StaffAdminPage({super.key, this.embedded = false});

  @override
  State<StaffAdminPage> createState() => _StaffAdminPageState();
}

class _StaffAdminPageState extends State<StaffAdminPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = const [
      Tab(icon: Icon(Icons.groups_rounded), text: 'الموظفون'),
      Tab(icon: Icon(Icons.badge_rounded), text: 'الأدوار والصلاحيات'),
      Tab(icon: Icon(Icons.wallet_rounded), text: 'الرواتب والمستحقات'),
    ];
    final body = Column(children: [
      Material(
        color: Theme.of(context).appBarTheme.backgroundColor ?? LamhahColors.navy,
        child: TabBar(controller: _tabController, tabs: tabs),
      ),
      Expanded(child: TabBarView(
        controller: _tabController,
        children: const [
          _StaffMembersTab(),
          _StaffRolesTab(),
          _StaffPaymentsTab(),
        ],
      )),
    ]);
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('المشرفون والموظفون'), bottom: TabBar(controller: _tabController, tabs: tabs)),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _StaffMembersTab(),
          _StaffRolesTab(),
          _StaffPaymentsTab(),
        ],
      ),
    );
  }
}

// ---------------- Members Tab ----------------

class _StaffMembersTab extends StatefulWidget {
  const _StaffMembersTab();

  @override
  State<_StaffMembersTab> createState() => _StaffMembersTabState();
}

class _StaffMembersTabState extends State<_StaffMembersTab> {
  bool loading = true;
  List<Map<String, dynamic>> members = [];
  List<Map<String, dynamic>> roles = [];
  Map<String, String> userNames = {};

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      final mRows = await supabase
          .from('staff_members')
          .select('*, staff_roles(name)')
          .order('created_at', ascending: false);
      final rRows = await supabase.from('staff_roles').select('id, name').order('name');
      final list = List<Map<String, dynamic>>.from(mRows);
      final ids = list.map((m) => m['user_id'].toString()).toSet().toList();
      final names = <String, String>{};
      if (ids.isNotEmpty) {
        try {
          final pRows = await supabase.rpc('get_public_profiles', params: {'p_ids': ids});
          if (pRows is List) {
            for (final p in pRows) {
              names[p['id'].toString()] = (p['full_name'] ?? 'مستخدم').toString();
            }
          }
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        members = list;
        roles = List<Map<String, dynamic>>.from(rRows);
        userNames = names;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل الموظفين', isError: true);
    }
  }

  Future<void> openMemberEditor({Map<String, dynamic>? member}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _StaffMemberEditorPage(member: member, roles: roles),
      ),
    );
    if (saved == true) loadData();
  }

  Future<void> toggleActive(Map<String, dynamic> m) async {
    final active = m['is_active'] == true;
    await supabase.from('staff_members').update({'is_active': !active}).eq('id', m['id'].toString());
    if (!mounted) return;
    showMessage(context, active ? 'تم إيقاف عضوية الموظف' : 'تم تفعيل عضوية الموظف');
    loadData();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
              onPressed: () => openMemberEditor(),
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('تعيين موظف جديد'),
            ),
          ),
          const SizedBox(height: 14),
          if (members.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: Text('لا يوجد موظفون معينون بعد.')),
              ),
            ),
          ...members.map((m) {
            final active = m['is_active'] == true;
            final roleName = ((m['staff_roles'] as Map?)?['name'] ?? 'بدون دور').toString();
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: active ? LamhahColors.softBlue : Colors.grey.shade200,
                  child: Text(
                    (userNames[m['user_id'].toString()] ?? 'م').characters.first,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: LamhahColors.navy),
                  ),
                ),
                title: Text(
                  userNames[m['user_id'].toString()] ?? 'مستخدم',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '$roleName • ${m['job_title']}\nالراتب: ${m['monthly_salary']} \$ • الحالة: ${active ? 'نشط' : 'موقوف'}',
                  style: const TextStyle(fontSize: 12.5),
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: active ? 'إيقاف العضوية' : 'تفعيل العضوية',
                      onPressed: () => toggleActive(m),
                      icon: Icon(
                        active ? Icons.block_rounded : Icons.check_circle_rounded,
                        color: active ? Colors.red : Colors.green,
                      ),
                    ),
                    IconButton(
                      tooltip: 'تعديل',
                      onPressed: () => openMemberEditor(member: m),
                      icon: const Icon(Icons.edit_outlined, color: LamhahColors.blue),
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

class _StaffMemberEditorPage extends StatefulWidget {
  final Map<String, dynamic>? member;
  final List<Map<String, dynamic>> roles;

  const _StaffMemberEditorPage({this.member, required this.roles});

  @override
  State<_StaffMemberEditorPage> createState() => _StaffMemberEditorPageState();
}

class _StaffMemberEditorPageState extends State<_StaffMemberEditorPage> {
  final userIdCtrl = TextEditingController();
  final jobTitleCtrl = TextEditingController();
  final salaryCtrl = TextEditingController();
  final bonusCtrl = TextEditingController();
  final commissionCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  String? roleId;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final m = widget.member;
    if (m != null) {
      userIdCtrl.text = m['user_id'].toString();
      jobTitleCtrl.text = (m['job_title'] ?? '').toString();
      salaryCtrl.text = (m['monthly_salary'] ?? 0).toString();
      bonusCtrl.text = (m['bonus'] ?? 0).toString();
      commissionCtrl.text = (m['commission_rate'] ?? 0).toString();
      notesCtrl.text = (m['notes'] ?? '').toString();
      roleId = m['role_id']?.toString();
    }
  }

  @override
  void dispose() {
    userIdCtrl.dispose();
    jobTitleCtrl.dispose();
    salaryCtrl.dispose();
    bonusCtrl.dispose();
    commissionCtrl.dispose();
    notesCtrl.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (widget.member == null && userIdCtrl.text.trim().isEmpty) {
      showMessage(context, 'أدخل معرف المستخدم (User ID) للتعيين', isError: true);
      return;
    }
    setState(() => saving = true);
    try {
      final payload = {
        'role_id': roleId,
        'job_title': jobTitleCtrl.text.trim(),
        'monthly_salary': num.tryParse(salaryCtrl.text.trim()) ?? 0,
        'bonus': num.tryParse(bonusCtrl.text.trim()) ?? 0,
        'commission_rate': num.tryParse(commissionCtrl.text.trim()) ?? 0,
        'notes': notesCtrl.text.trim(),
      };
      if (widget.member == null) {
        await supabase.from('staff_members').insert({
          ...payload,
          'user_id': userIdCtrl.text.trim(),
        });
      } else {
        await supabase.from('staff_members').update(payload).eq('id', widget.member!['id'].toString());
      }
      if (!mounted) return;
      showMessage(context, 'تم حفظ بيانات الموظف ✓');
      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.member == null ? 'تعيين موظف' : 'تعديل موظف')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.member == null) ...[
                      TextField(
                        controller: userIdCtrl,
                        decoration: appInput('معرف المستخدم User ID *', Icons.badge_outlined).copyWith(
                          suffixIcon: SizedBox(
                            width: 96,
                            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                              IconButton(
                                tooltip: 'لصق من الحافظة',
                                icon: const Icon(Icons.content_paste_rounded, size: 20),
                                onPressed: () async {
                                  final d = await Clipboard.getData(Clipboard.kTextPlain);
                                  final t = (d?.text ?? '').trim();
                                  if (t.isNotEmpty) {
                                    userIdCtrl.text = t;
                                    if (mounted) showMessage(context, '✅ تم اللصق بنجاح');
                                  } else {
                                    if (mounted) showMessage(context, 'الحافظة فارغة', isError: true);
                                  }
                                },
                              ),
                              IconButton(
                                tooltip: 'مسح',
                                icon: const Icon(Icons.clear_rounded, size: 20),
                                onPressed: () => userIdCtrl.clear(),
                              ),
                            ]),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(children: [
                        Icon(Icons.info_outline_rounded, size: 13, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        const Expanded(
                          child: Text(
                            'انسخ المعرف من صفحة المستخدمين (زر النسخ بجانب كل مستخدم) ثم الصقه هنا.',
                            style: TextStyle(fontSize: 11.5, color: Colors.black54),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 12),
                    ],
                    if (widget.roles.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: roleId,
                        decoration: appInput('الدور الوظيفي', Icons.admin_panel_settings_outlined),
                        items: widget.roles
                            .map((r) => DropdownMenuItem(value: r['id'].toString(), child: Text(r['name'].toString())))
                            .toList(),
                        onChanged: (v) => setState(() => roleId = v),
                      ),
                    const SizedBox(height: 12),
                    TextField(controller: jobTitleCtrl, decoration: appInput('المسمى الوظيفي', Icons.work_outline_rounded)),
                    const SizedBox(height: 12),
                    TextField(controller: salaryCtrl, keyboardType: TextInputType.number, decoration: appInput('الراتب الشهري بالدولار', Icons.attach_money)),
                    const SizedBox(height: 12),
                    TextField(controller: bonusCtrl, keyboardType: TextInputType.number, decoration: appInput('المكافأة بالدولار', Icons.card_giftcard_rounded)),
                    const SizedBox(height: 12),
                    TextField(controller: commissionCtrl, keyboardType: TextInputType.number, decoration: appInput('العمولة % (إن وجدت)', Icons.percent_rounded)),
                    const SizedBox(height: 12),
                    TextField(controller: notesCtrl, maxLines: 3, decoration: appInput('ملاحظات الإدارة', Icons.note_outlined)),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                        onPressed: saving ? null : save,
                        child: Text(saving ? 'جاري الحفظ...' : 'حفظ'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Roles Tab ----------------

class _StaffRolesTab extends StatefulWidget {
  const _StaffRolesTab();

  @override
  State<_StaffRolesTab> createState() => _StaffRolesTabState();
}

class _StaffRolesTabState extends State<_StaffRolesTab> {
  bool loading = true;
  List<Map<String, dynamic>> roles = [];

  @override
  void initState() {
    super.initState();
    loadRoles();
  }

  Future<void> loadRoles() async {
    setState(() => loading = true);
    try {
      final rows = await supabase.from('staff_roles').select('*').order('name');
      if (!mounted) return;
      setState(() {
        roles = List<Map<String, dynamic>>.from(rows);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> openRoleEditor({Map<String, dynamic>? role}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _StaffRoleEditorPage(role: role)),
    );
    if (saved == true) loadRoles();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: loadRoles,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
              onPressed: () => openRoleEditor(),
              icon: const Icon(Icons.add),
              label: const Text('إنشاء دور جديد'),
            ),
          ),
          const SizedBox(height: 14),
          ...roles.map((r) {
            final perms = (r['permissions'] as Map?) ?? {};
            final count = perms.values.where((v) => v == true).length;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: LamhahColors.softBlue, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.badge_rounded, color: LamhahColors.navy),
                ),
                title: Text(r['name'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  '${r['description']}\n$count صلاحية مفعلة',
                  style: const TextStyle(fontSize: 12.5),
                ),
                isThreeLine: true,
                trailing: IconButton(
                  tooltip: 'تعديل الصلاحيات',
                  onPressed: () => openRoleEditor(role: r),
                  icon: const Icon(Icons.edit_outlined, color: LamhahColors.blue),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _StaffRoleEditorPage extends StatefulWidget {
  final Map<String, dynamic>? role;
  const _StaffRoleEditorPage({this.role});

  @override
  State<_StaffRoleEditorPage> createState() => _StaffRoleEditorPageState();
}

class _StaffRoleEditorPageState extends State<_StaffRoleEditorPage> {
  final nameCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  Map<String, bool> perms = {};
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.role;
    nameCtrl.text = (r?['name'] ?? '').toString();
    descCtrl.text = (r?['description'] ?? '').toString();
    final existing = (r?['permissions'] as Map?) ?? {};
    for (final k in _permissionLabels.keys) {
      perms[k] = existing[k] == true;
    }
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (nameCtrl.text.trim().isEmpty) {
      showMessage(context, 'أدخل اسم الدور', isError: true);
      return;
    }
    setState(() => saving = true);
    try {
      final payload = {
        'name': nameCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'permissions': perms,
      };
      if (widget.role == null) {
        await supabase.from('staff_roles').insert(payload);
      } else {
        await supabase.from('staff_roles').update(payload).eq('id', widget.role!['id'].toString());
      }
      if (!mounted) return;
      showMessage(context, 'تم حفظ الدور والصلاحيات ✓');
      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.role == null ? 'دور جديد' : 'تعديل دور')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(controller: nameCtrl, decoration: appInput('اسم الدور *', Icons.badge_outlined)),
                    const SizedBox(height: 12),
                    TextField(controller: descCtrl, decoration: appInput('وصف الدور', Icons.description_outlined)),
                    const SizedBox(height: 16),
                    const Text(
                      'الصلاحيات الممنوحة لهذا الدور:',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: LamhahColors.navy),
                    ),
                    const SizedBox(height: 8),
                    ..._permissionLabels.entries.map((e) => SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(e.value, style: const TextStyle(fontSize: 13.5)),
                          value: perms[e.key] ?? false,
                          onChanged: (v) => setState(() => perms[e.key] = v),
                        )),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                        onPressed: saving ? null : save,
                        child: Text(saving ? 'جاري الحفظ...' : 'حفظ الدور'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Payments Tab ----------------

class _StaffPaymentsTab extends StatefulWidget {
  const _StaffPaymentsTab();

  @override
  State<_StaffPaymentsTab> createState() => _StaffPaymentsTabState();
}

class _StaffPaymentsTabState extends State<_StaffPaymentsTab> {
  bool loading = true;
  List<Map<String, dynamic>> payments = [];
  List<Map<String, dynamic>> members = [];
  Map<String, String> memberNames = {};

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      final pRows = await supabase.from('staff_payments').select('*').order('created_at', ascending: false).limit(100);
      final mRows = await supabase.from('staff_members').select('id, user_id');
      final mList = List<Map<String, dynamic>>.from(mRows);
      final ids = mList.map((m) => m['user_id'].toString()).toSet().toList();
      final names = <String, String>{};
      if (ids.isNotEmpty) {
        try {
          final pr = await supabase.rpc('get_public_profiles', params: {'p_ids': ids});
          if (pr is List) {
            for (final p in pr) {
              names[p['id'].toString()] = (p['full_name'] ?? 'موظف').toString();
            }
          }
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        payments = List<Map<String, dynamic>>.from(pRows);
        members = mList;
        memberNames = names;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> addPayment() async {
    if (members.isEmpty) {
      showMessage(context, 'عيّن موظفاً أولاً قبل تسجيل مستحقات', isError: true);
      return;
    }
    String? staffId = members.first['id'].toString();
    final amountCtrl = TextEditingController();
    String type = 'salary';
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تسجيل مستحق جديد'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: staffId,
                decoration: appInput('الموظف', Icons.person_outline_rounded),
                items: members
                    .map((m) => DropdownMenuItem(
                          value: m['id'].toString(),
                          child: Text(memberNames[m['user_id'].toString()] ?? 'موظف'),
                        ))
                    .toList(),
                onChanged: (v) => staffId = v,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: type,
                decoration: appInput('نوع المستحق', Icons.category_outlined),
                items: const [
                  DropdownMenuItem(value: 'salary', child: Text('راتب')),
                  DropdownMenuItem(value: 'bonus', child: Text('مكافأة')),
                  DropdownMenuItem(value: 'commission', child: Text('عمولة')),
                  DropdownMenuItem(value: 'allowance', child: Text('بدل')),
                ],
                onChanged: (v) => type = v ?? 'salary',
              ),
              const SizedBox(height: 10),
              TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: appInput('المبلغ بالدولار', Icons.attach_money)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
            onPressed: () {
              final amt = num.tryParse(amountCtrl.text.trim()) ?? 0;
              if (amt <= 0) return;
              Navigator.pop(ctx, {'staff_id': staffId, 'amount': amt, 'payment_type': type});
            },
            child: const Text('تسجيل'),
          ),
        ],
      ),
    );
    if (result == null) return;
    try {
      await supabase.from('staff_payments').insert({
        ...result,
        'status': 'pending',
        'due_date': DateTime.now().toUtc().toIso8601String().substring(0, 10),
      });
      if (!mounted) return;
      showMessage(context, 'تم تسجيل المستحق (بانتظار الاعتماد) ✓');
      loadData();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  Future<void> markPaid(Map<String, dynamic> p) async {
    await supabase.from('staff_payments').update({
      'status': 'paid',
      'paid_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', p['id'].toString());
    if (!mounted) return;
    showMessage(context, 'تم توثيق دفع المستحق ✓');
    loadData();
  }

  String _typeLabel(String? t) => switch (t) {
        'bonus' => 'مكافأة',
        'commission' => 'عمولة',
        'allowance' => 'بدل',
        _ => 'راتب',
      };

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
              onPressed: addPayment,
              icon: const Icon(Icons.add),
              label: const Text('تسجيل مستحق جديد'),
            ),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'نظام محاسبي: لا يتم تحويل أموال تلقائياً، ويُوثّق الدفع فقط بعد إثباته فعلياً.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
          if (payments.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: Text('لا توجد مستحقات مسجلة بعد.')),
              ),
            ),
          ...payments.map((p) {
            final staff = members.where((m) => m['id'].toString() == p['staff_id'].toString()).toList();
            final name = staff.isNotEmpty ? (memberNames[staff.first['user_id'].toString()] ?? 'موظف') : 'موظف';
            final status = p['status'].toString();
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: status == 'paid' ? Colors.green.withValues(alpha: 0.12) : Colors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    status == 'paid' ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
                    color: status == 'paid' ? Colors.green : Colors.orange,
                  ),
                ),
                title: Text('$name • ${_typeLabel(p['payment_type']?.toString())}'),
                subtitle: Text(
                  'المبلغ: ${p['amount']} \$ • الحالة: ${status == 'paid' ? 'مدفوع' : status == 'cancelled' ? 'ملغي' : 'معلق'} • ${formatDateAr(p['created_at'])}',
                  style: const TextStyle(fontSize: 12.5),
                ),
                trailing: status == 'pending'
                    ? FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
                        onPressed: () => markPaid(p),
                        child: const Text('توثيق الدفع'),
                      )
                    : null,
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ======================================================
// STAFF: PERSONAL DASHBOARD
// ======================================================

class StaffDashboardPage extends StatefulWidget {
  const StaffDashboardPage({super.key});

  @override
  State<StaffDashboardPage> createState() => _StaffDashboardPageState();
}

class _StaffDashboardPageState extends State<StaffDashboardPage> {
  bool loading = true;
  Map<String, dynamic>? member;
  String roleName = '';
  List<String> myPermissions = [];
  List<Map<String, dynamic>> myPayments = [];
  List<Map<String, dynamic>> myLog = [];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      final m = await supabase
          .from('staff_members')
          .select('*, staff_roles(name, permissions)')
          .eq('user_id', uid)
          .maybeSingle();
      if (m == null) {
        if (!mounted) return;
        setState(() => loading = false);
        return;
      }
      final role = (m['staff_roles'] as Map?);
      final perms = (role?['permissions'] as Map?) ?? {};
      final pays = await supabase
          .from('staff_payments')
          .select('*')
          .eq('staff_id', m['id'].toString())
          .order('created_at', ascending: false)
          .limit(20);
      final logs = await supabase
          .from('staff_activity_log')
          .select('*')
          .eq('staff_id', m['id'].toString())
          .order('created_at', ascending: false)
          .limit(20);
      if (!mounted) return;
      setState(() {
        member = Map<String, dynamic>.from(m);
        roleName = (role?['name'] ?? 'مشرف').toString();
        myPermissions = perms.entries.where((e) => e.value == true).map((e) => (_permissionLabels[e.key] ?? e.key).toString()).toList();
        myPayments = List<Map<String, dynamic>>.from(pays);
        myLog = List<Map<String, dynamic>>.from(logs);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading(label: 'جاري تجهيز لوحة المشرف...');
    if (member == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('لوحة المشرف')),
        body: const Center(child: Text('لا توجد عضوية مشرف مرتبطة بحسابك.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('لوحة المشرف')),
      body: RefreshIndicator(
        onRefresh: loadData,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: LamhahColors.gold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.5)),
                    ),
                    child: Text(roleName, style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.bold, fontSize: 12.5)),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    member!['job_title'].toString().isEmpty ? 'مشرف أكاديمية لمحة' : member!['job_title'].toString(),
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الراتب الشهري: ${member!['monthly_salary']} \$ • المكافأة: ${member!['bonus']} \$',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('المهام والصلاحيات المسموحة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
            const SizedBox(height: 10),
            if (myPermissions.isEmpty)
              const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('لا توجد صلاحيات مفعلة حالياً.'))),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: myPermissions
                  .map((p) => Chip(
                        label: Text(p, style: const TextStyle(fontSize: 12)),
                        backgroundColor: LamhahColors.softBlue,
                        side: BorderSide.none,
                      ))
                  .toList(),
            ),
            const SizedBox(height: 20),
            const Text('مستحقاتي المالية', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
            const SizedBox(height: 10),
            if (myPayments.isEmpty)
              const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('لا توجد مستحقات مسجلة.'))),
            ...myPayments.map((p) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text('${p['amount']} \$ • ${p['payment_type']}'),
                    subtitle: Text('الحالة: ${p['status']} • ${formatDateAr(p['created_at'])}'),
                  ),
                )),
            const SizedBox(height: 20),
            const Text('سجل إنجازاتي', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
            const SizedBox(height: 10),
            if (myLog.isEmpty)
              const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('لا توجد إنجازات مسجلة بعد.'))),
            ...myLog.map((l) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.task_alt_rounded, color: LamhahColors.emerald),
                    title: Text(l['action'].toString()),
                    subtitle: Text('${l['details']} • ${formatDateAr(l['created_at'])}'),
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
