import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../community/community_page.dart' show CommunityAdminPage;
import '../library/library_page.dart' show LibraryAdminPage;
import '../live/live_sessions_page.dart' show LiveAdminPage;
import '../medical/medical_atlas_page.dart';
import '../medical/medical_cases_page.dart' show MedicalCasesAdminPage;
import '../payments/payments_and_wallet_page.dart' show AdminUsersAndFinancePage;
import '../courses/courses_pages.dart' show CoursesCatalogPage;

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
  'manage_staff': 'إدارة الموظفين',
  'manage_salaries': 'إدارة الرواتب',
  'manage_finance': 'الإدارة المالية',
  'manage_payments': 'إدارة المدفوعات',
};

// ======================================================
// ADMIN: STAFF MANAGEMENT
// ======================================================

class StaffAdminPage extends StatefulWidget {
  final bool embedded;
  final int initialTab;
  const StaffAdminPage({super.key, this.embedded = false, this.initialTab = 0});

  @override
  State<StaffAdminPage> createState() => _StaffAdminPageState();
}

class _StaffAdminPageState extends State<StaffAdminPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, initialIndex: widget.initialTab.clamp(0, 2), vsync: this);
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
    try { await supabase.rpc('write_audit', params: {
      'p_action': active ? 'staff_deactivated' : 'staff_activated',
      'p_entity_table': 'staff_members',
      'p_entity_id': m['id'].toString(),
      'p_target_user_id': m['user_id'],
    }); } catch (_) {}
    if (!mounted) return;
    showMessage(context, active ? 'تم إيقاف عضوية الموظف' : 'تم تفعيل عضوية الموظف');
    loadData();
  }

  Future<void> deleteMember(Map<String, dynamic> m) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('إنهاء عضوية الموظف'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('سيتم حذف هذا الموظف من قائمة الموظفين (سجلاته ستبقى محفوظة).', style: TextStyle(fontSize: 13)),
        const SizedBox(height: 12),
        TextField(controller: reasonCtrl, maxLines: 2, decoration: const InputDecoration(
          labelText: 'السبب (اختياري)', border: OutlineInputBorder(),
        )),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
        TextButton(style: TextButton.styleFrom(foregroundColor: Colors.red),
          onPressed: () => Navigator.pop(c, true), child: const Text('تأكيد الحذف')),
      ],
    ));
    if (ok != true) return;
    try {
      await supabase.rpc('admin_delete_staff_member', params: {
        'p_staff_id': m['id'], 'p_reason': reasonCtrl.text.trim(),
      });
      if (!mounted) return;
      showMessage(context, 'تم حذف الموظف');
      loadData();
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'تعذر حذف الموظف', isError: true);
    }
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
                    IconButton(
                      tooltip: 'حذف',
                      onPressed: () => deleteMember(m),
                      icon: const Icon(Icons.person_remove_alt_1_rounded, color: Colors.red),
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

  // --- User-ID identity verification ---
  String? _profileName;
  String? _profileEmail;
  String? _profileRole;
  String? _profilePhone;
  String? _profileStatus;
  bool _profileVerified = false;
  String? _profileError;

  void _resetProfile() {
    _profileName = null;
    _profileEmail = null;
    _profileRole = null;
    _profilePhone = null;
    _profileStatus = null;
    _profileVerified = false;
    _profileError = null;
  }

  String _roleLabel(String? r) {
    switch (r) {
      case 'student': return 'طالب';
      case 'instructor': return 'مدرب';
      case 'admin':
      case 'superadmin':
      case 'super_admin': return 'مدير';
      case 'staff': return 'موظف';
      default: return r ?? '—';
    }
  }

  String _statusLabel(String? s) {
    switch (s) {
      case 'active': return 'نشط';
      case 'suspended': return 'موقوف';
      case 'banned': return 'محظور';
      case 'archived': return 'مؤرشف';
      default: return s ?? '—';
    }
  }

  Future<void> _lookupProfile() async {
    _resetProfile();
    final uid = userIdCtrl.text.trim();
    if (!_uuidReg.hasMatch(uid)) {
      _profileError = 'صيغة المعرف غير صالحة — يجب أن يكون بصيغة UUID';
      if (mounted) setState(() {});
      return;
    }
    try {
      final prof = await supabase.from('profiles')
          .select('full_name, role, phone, account_status')
          .eq('id', uid)
          .maybeSingle();
      if (prof == null) {
        _profileError = 'المعرف لا يشير إلى أي مستخدم موجود. تحقق من المعرف أولاً.';
      } else {
        _profileName = prof['full_name']?.toString();
        _profileRole = prof['role']?.toString();
        _profilePhone = prof['phone']?.toString();
        _profileStatus = prof['account_status']?.toString();
        // البريد الإلكتروني مطابق عبر admin_list_users (يتطلب صلاحية عرض المستخدمين)
        try {
          final rows = await supabase.rpc('admin_list_users');
          if (rows is List) {
            for (final r in rows) {
              final m = Map<String, dynamic>.from(r as Map);
              if (m['id']?.toString() == uid) {
                _profileEmail = m['email']?.toString();
                break;
              }
            }
          }
        } catch (_) {}
        _profileVerified = true;
      }
    } catch (e) {
      _profileError = 'تعذر التحقق من المستخدم. أعد المحاولة لاحقاً.';
    }
    if (mounted) setState(() {});
  }

  void _onUserIdChanged() {
    final uid = userIdCtrl.text.trim();
    if (!_uuidReg.hasMatch(uid)) {
      _resetProfile();
      if (mounted) setState(() {});
      return;
    }
    _lookupProfile();
  }

  @override
  void initState() {
    super.initState();
    if (widget.member == null) {
      userIdCtrl.addListener(_onUserIdChanged);
    }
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
    userIdCtrl.removeListener(_onUserIdChanged);
    userIdCtrl.dispose();
    jobTitleCtrl.dispose();
    salaryCtrl.dispose();
    bonusCtrl.dispose();
    commissionCtrl.dispose();
    notesCtrl.dispose();
    super.dispose();
  }

  static final _uuidReg = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$', caseSensitive: false);

  Future<void> save() async {
    if (widget.member == null && userIdCtrl.text.trim().isEmpty) {
      showMessage(context, 'أدخل معرف المستخدم (User ID) للتعيين', isError: true);
      return;
    }
    if (widget.member == null && !_uuidReg.hasMatch(userIdCtrl.text.trim())) {
      showMessage(context, 'صيغة معرف المستخدم غير صالحة — يجب أن يكون بصيغة UUID حقيقية (مثال: 7b3f9b9e-....)', isError: true);
      return;
    }
    if (widget.member == null && !_profileVerified) {
      showMessage(context, 'تحقق من هوية هذا المعرف (انظر بطاقة التأكيد بالأعلى) قبل إتمام التعيين.', isError: true);
      return;
    }
    setState(() => saving = true);
    try {
      if (widget.member == null) {
        // الهوية تستند حصراً إلى معرف المستخدم (User ID) — تحقق من وجوده ثم منع التكرار
        final uid = userIdCtrl.text.trim();
        try {
          final prof = await supabase.from('profiles').select('id, full_name').eq('id', uid).maybeSingle();
          if (prof == null) {
            if (mounted) showMessage(context, 'هذا المعرف لا يشير إلى مستخدم موجود. تحقق من المعرف أولاً.', isError: true);
            if (mounted) setState(() => saving = false);
            return;
          }
        } catch (_) {
          if (mounted) showMessage(context, 'تعذر التحقق من المستخدم، أعد المحاولة لاحقاً', isError: true);
          if (mounted) setState(() => saving = false);
          return;
        }
        final dup = await supabase.from('staff_members').select('id').eq('user_id', uid).eq('is_active', true).maybeSingle();
        if (dup != null) {
          if (mounted) showMessage(context, 'هذا المستخدم مسجّل بالفعل في فريق العمل. لا يمكن إضافته مرتين.', isError: true);
          if (mounted) setState(() => saving = false);
          return;
        }
      }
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
        try { await supabase.rpc('write_audit', params: {
          'p_action': 'staff_member_added',
          'p_entity_table': 'staff_members',
          'p_entity_id': userIdCtrl.text.trim(),
          'p_target_user_id': userIdCtrl.text.trim(),
        }); } catch (_) {}
      } else {
        await supabase.from('staff_members').update(payload).eq('id', widget.member!['id'].toString());
        try { await supabase.rpc('write_audit', params: {
          'p_action': 'staff_member_updated',
          'p_entity_table': 'staff_members',
          'p_entity_id': widget.member!['id'].toString(),
          'p_target_user_id': widget.member!['user_id'],
        }); } catch (_) {}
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

  Widget _buildIdentityCard() {
    final uid = userIdCtrl.text.trim();
    if (_profileVerified && _profileName != null) {
      final detail = [
        if ((_profileEmail ?? '').isNotEmpty) _profileEmail!,
        'الدور: ${_roleLabel(_profileRole)}',
        'الحالة: ${_statusLabel(_profileStatus)}',
        if ((_profilePhone ?? '').isNotEmpty) _profilePhone!,
      ].join(' • ');
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            border: Border.all(color: Colors.green.shade200),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            const Icon(Icons.verified_user_rounded, color: Colors.green, size: 22),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_profileName!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 2),
              Text(detail, style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
              const SizedBox(height: 4),
              Text('المعرف: $uid', style: const TextStyle(fontFamily: 'monospace', fontSize: 9.5, color: Colors.black38), maxLines: 1, overflow: TextOverflow.ellipsis),
            ])),
            Icon(Icons.check_circle_rounded, color: Colors.green.shade600, size: 18),
          ]),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _profileError == null ? Colors.blue.shade50 : Colors.orange.shade50,
          border: Border.all(color: _profileError == null ? Colors.blue.shade200 : Colors.orange.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          Icon(_profileError == null ? Icons.hourglass_top_rounded : Icons.error_outline_rounded, color: _profileError == null ? Colors.blue.shade700 : Colors.orange.shade800, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(
            _profileError ?? 'جارٍ التحقق من هوية المستخدم...',
            style: TextStyle(fontSize: 12, color: _profileError == null ? Colors.blue.shade900 : Colors.orange.shade900),
          )),
        ]),
      ),
    );
  }

  Widget _identityCardWidget() {
    if (userIdCtrl.text.trim().isEmpty) return const SizedBox.shrink();
    return _buildIdentityCard();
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
                                  if (t.isEmpty) {
                                    if (mounted) showMessage(context, 'الحافظة فارغة', isError: true);
                                    return;
                                  }
                                  if (!_uuidReg.hasMatch(t)) {
                                    if (mounted) showMessage(context, 'النص الملصق ليس معرف مستخدم صحيح — يجب أن يكون بصيغة UUID', isError: true);
                                    return;
                                  }
                                  userIdCtrl.text = t;
                                  if (mounted) {
                                    showMessage(context, '✅ تم اللصق بنجاح');
                                    _lookupProfile();
                                  }
                                },
                              ),
                              IconButton(
                                tooltip: 'مسح',
                                icon: const Icon(Icons.clear_rounded, size: 20),
                                onPressed: () { userIdCtrl.clear(); _resetProfile(); setState(() {}); },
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
                            'انسخ المعرف من صفحة إدارة المستخدمين (زر النسخ بجانب كل مستخدم) ثم الصقه هنا.',
                            style: TextStyle(fontSize: 11.5, color: Colors.black54),
                          ),
                        ),
                      ]),
                      _identityCardWidget(),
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
      // Lamhah 2.0: staff-role management is admin-only via RPC; direct
      // table writes are revoked from clients.
      final res = await supabase.rpc('admin_upsert_staff_role', params: {
        'p_id': widget.role?['id']?.toString(),
        'p_name': nameCtrl.text.trim(),
        'p_description': descCtrl.text.trim(),
        'p_permissions': perms,
      });
      if (!mounted) return;
      if (widget.role == null && res is Map && res['id'] != null) {
        debugPrint('staff role created: ${res['id']}');
      }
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

// ---------------- Payments Tab (Requests + Payments) ----------------

class _StaffPaymentsTab extends StatefulWidget {
  const _StaffPaymentsTab();

  @override
  State<_StaffPaymentsTab> createState() => _StaffPaymentsTabState();
}

class _StaffPaymentsTabState extends State<_StaffPaymentsTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  bool loading = true;
  List<Map<String, dynamic>> payments = [];
  List<Map<String, dynamic>> requests = [];
  List<Map<String, dynamic>> members = [];
  Map<String, String> memberNames = {};
  Map<String, Map<String, dynamic>> memberById = {};

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    loadData();
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      final results = await Future.wait([
        supabase.from('staff_payments').select('*').order('created_at', ascending: false).limit(200),
        supabase.from('staff_payout_requests').select('*').order('created_at', ascending: false).limit(200),
        supabase.from('staff_members').select('id, user_id, monthly_salary, job_title'),
      ]);
      final pRows = results[0] as List;
      final rRows = results[1] as List;
      final mRows = results[2] as List;
      final mList = List<Map<String, dynamic>>.from(mRows);
      final names = <String, String>{};
      final byId = <String, Map<String, dynamic>>{};
      final uids = mList.map((m) => m['user_id'].toString()).toSet().toList();
      if (uids.isNotEmpty) {
        try {
          final pr = await supabase.rpc('get_public_profiles', params: {'p_ids': uids});
          if (pr is List) {
            for (final p in pr) {
              names[p['id'].toString()] = (p['full_name'] ?? 'موظف').toString();
            }
          }
        } catch (_) {}
      }
      for (final m in mList) {
        byId[m['id'].toString()] = m;
        names.putIfAbsent(m['user_id'].toString(), () => 'موظف');
      }
      if (!mounted) return;
      setState(() {
        payments = List<Map<String, dynamic>>.from(pRows);
        requests = List<Map<String, dynamic>>.from(rRows);
        members = mList;
        memberNames = names;
        memberById = byId;
        loading = false;
      });
    } catch (e) {
      debugPrint('payments tab load err: $e');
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
    String forMonth = DateTime.now().toIso8601String().substring(0, 7);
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
              TextField(
                controller: TextEditingController(text: forMonth),
                decoration: appInput('الشهر (YYYY-MM)', Icons.calendar_month_rounded),
                onChanged: (v) => forMonth = v.trim(),
              ),
              const SizedBox(height: 10),
              TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: appInput('المبلغ', Icons.attach_money)),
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
              Navigator.pop(ctx, {'staff_id': staffId, 'amount': amt, 'payment_type': type, 'for_month': forMonth, 'currency': 'YER'});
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
        'status': 'paid',
        'due_date': DateTime.now().toUtc().toIso8601String().substring(0, 10),
        'paid_at': DateTime.now().toUtc().toIso8601String(),
        'approved_by': supabase.auth.currentUser?.id,
        'approved_at': DateTime.now().toUtc().toIso8601String(),
      });
      if (!mounted) return;
      showMessage(context, 'تم تسجيل الدفعة كمدفوعة ✓');
      loadData();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  Future<void> _approveRequest(Map<String, dynamic> r) async {
    try {
      // Mark request as approved
      await supabase.from('staff_payout_requests').update({
        'status': 'approved',
        'reviewed_by': supabase.auth.currentUser?.id,
        'reviewed_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', r['id'].toString());
      // Create payment record
      await supabase.from('staff_payments').insert({
        'staff_id': r['staff_id'],
        'amount': r['amount'],
        'payment_type': r['request_type'] ?? 'salary',
        'status': 'approved',
        'for_month': r['for_month'],
        'currency': r['currency'] ?? 'YER',
        'due_date': DateTime.now().toUtc().toIso8601String().substring(0, 10),
        'approved_by': supabase.auth.currentUser?.id,
        'approved_at': DateTime.now().toUtc().toIso8601String(),
        'notes': r['notes']?.toString() ?? '',
      });
      if (!mounted) return;
      showMessage(context, '✅ تم اعتماد الطلب. يمكنك توثيق الدفع عند التحويل الفعلي.');
      loadData();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  Future<void> _rejectRequest(Map<String, dynamic> r) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رفض الطلب'),
        content: TextField(controller: reasonCtrl, decoration: appInput('سبب الرفض', Icons.block_outlined), maxLines: 2),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('رفض')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await supabase.from('staff_payout_requests').update({
        'status': 'rejected',
        'reviewed_by': supabase.auth.currentUser?.id,
        'reviewed_at': DateTime.now().toUtc().toIso8601String(),
        'admin_note': reasonCtrl.text.trim(),
      }).eq('id', r['id'].toString());
      if (!mounted) return;
      showMessage(context, 'تم رفض الطلب');
      loadData();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  Future<void> markPaid(Map<String, dynamic> p) async {
    try {
      await supabase.from('staff_payments').update({
        'status': 'paid',
        'paid_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', p['id'].toString());
      if (!mounted) return;
      showMessage(context, 'تم توثيق دفع المستحق ✓');
      loadData();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  String _typeLabel(String? t) => switch (t) {
        'bonus' => 'مكافأة',
        'commission' => 'عمولة',
        'allowance' => 'بدل',
        _ => 'راتب',
      };

  String _statusLabel(String s) => switch (s) {
        'paid' => 'مدفوع',
        'approved' => 'معتمد',
        'pending' => 'قيد المراجعة',
        'rejected' => 'مرفوض',
        _ => s,
      };

  Color _statusColor(String s) => switch (s) {
        'paid' => Colors.green,
        'approved' => Colors.blue,
        'pending' => Colors.orange,
        'rejected' => Colors.red,
        _ => Colors.black54,
      };

  Widget _requestsTab() {
    final pendingRequests = requests.where((r) => r['status'].toString() == 'pending').toList();
    final otherRequests = requests.where((r) => r['status'].toString() != 'pending').toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        if (pendingRequests.isNotEmpty) ...[
          const Text('طلبات بانتظار الاعتماد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: LamhahColors.navy)),
          const SizedBox(height: 8),
          ...pendingRequests.map((r) => _requestCard(r, actionable: true)),
          const SizedBox(height: 16),
        ],
        if (otherRequests.isNotEmpty) ...[
          const Text('سجل الطلبات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: LamhahColors.navy)),
          const SizedBox(height: 8),
          ...otherRequests.map((r) => _requestCard(r, actionable: false)),
        ],
        if (requests.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(28), child: Center(child: Text('لا توجد طلبات سحب.')))),
      ],
    );
  }

  Widget _requestCard(Map<String, dynamic> r, {required bool actionable}) {
    final m = memberById[r['staff_id'].toString()];
    final name = m != null ? (memberNames[m['user_id'].toString()] ?? 'موظف') : 'موظف';
    final st = r['status'].toString();
    final month = (r['for_month'] ?? '').toString();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(backgroundColor: _statusColor(st).withValues(alpha:0.15), child: Icon(Icons.payment_rounded, color: _statusColor(st), size: 18)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$name • ${_typeLabel(r['request_type']?.toString())}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
              if (month.isNotEmpty) Text('الشهر: $month', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
              Text('المبلغ: ${r['amount']} • ${r['payment_method'] ?? 'حوالة'} • ${formatDateAr(r['created_at'])}', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
            ])),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: _statusColor(st).withValues(alpha:0.15), borderRadius: BorderRadius.circular(8)), child: Text(_statusLabel(st), style: TextStyle(color: _statusColor(st), fontSize: 11, fontWeight: FontWeight.bold))),
          ]),
          if ((r['notes'] ?? '').toString().isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text('ملاحظة: ${r['notes']}', style: const TextStyle(fontSize: 12))),
          if ((r['admin_note'] ?? '').toString().isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 4), child: Text('رد الإدارة: ${r['admin_note']}', style: TextStyle(fontSize: 12, color: Colors.red.shade700))),
          if (actionable) Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: () => _rejectRequest(r),
                icon: const Icon(Icons.close_rounded, size: 16),
                label: const Text('رفض'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: BorderSide(color: Colors.red.shade200)),
              )),
              const SizedBox(width: 10),
              Expanded(child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
                onPressed: () => _approveRequest(r),
                icon: const Icon(Icons.check_rounded, size: 16),
                label: const Text('اعتماد'),
              )),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _paymentsTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        SizedBox(
          height: 48,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
            onPressed: addPayment,
            icon: const Icon(Icons.add),
            label: const Text('تسجيل دفعة جديدة (مدفوعة مباشرة)'),
          ),
        ),
        const SizedBox(height: 6),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'نظام رواتب حقيقي: كل شهر، يطلب الموظف راتبه، تعتمده الإدارة، ثم توثّق الدفع الفعلي بعد التحويل.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ),
        if (payments.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(28), child: Center(child: Text('لا توجد دفعات مسجلة بعد.')))),
        ...payments.map((p) {
          final m = memberById[p['staff_id'].toString()];
          final name = m != null ? (memberNames[m['user_id'].toString()] ?? 'موظف') : 'موظف';
          final status = p['status'].toString();
          final month = (p['for_month'] ?? '').toString();
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _statusColor(status).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  status == 'paid' ? Icons.check_circle_rounded : (status == 'approved' ? Icons.verified_rounded : Icons.hourglass_top_rounded),
                  color: _statusColor(status),
                ),
              ),
              title: Text('$name • ${_typeLabel(p['payment_type']?.toString())}${month.isNotEmpty ? ' • $month' : ''}'),
              subtitle: Text(
                'المبلغ: ${p['amount']} • ${_statusLabel(status)} • ${formatDateAr(p['paid_at'] ?? p['created_at'])}',
                style: const TextStyle(fontSize: 12.5),
              ),
              trailing: status != 'paid'
                  ? FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
                      onPressed: () => markPaid(p),
                      child: Text(status == 'approved' ? 'توثيق الدفع' : 'اعتماد ودفع'),
                    )
                  : null,
            ),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return Column(children: [
      Material(
        color: Theme.of(context).appBarTheme.backgroundColor ?? LamhahColors.navy,
        child: TabBar(
          controller: _tab,
          tabs: const [
            Tab(icon: Icon(Icons.rule_folder_rounded), text: 'طلبات الرواتب'),
            Tab(icon: Icon(Icons.payments_rounded), text: 'سجل الدفعات'),
          ],
        ),
      ),
      Expanded(child: RefreshIndicator(
        onRefresh: loadData,
        child: TabBarView(controller: _tab, children: [_requestsTab(), _paymentsTab()]),
      )),
    ]);
  }
}

// ======================================================
// STAFF: PERSONAL DASHBOARD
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
  Map<String, dynamic> permissions = {};
  List<Map<String, dynamic>> myPayments = [];
  List<Map<String, dynamic>> myPayouts = [];
  List<Map<String, dynamic>> myLog = [];
  final amountCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  String selectedType = 'salary';
  String selectedMethod = 'bank_transfer';
  String selectedMonth = DateTime.now().toIso8601String().substring(0, 7);

  bool get _alreadyRequestedThisMonth {
    for (final r in myPayouts) {
      if (r['request_type']?.toString() == 'salary' &&
          r['for_month']?.toString() == selectedMonth &&
          ['pending','approved','paid'].contains(r['status']?.toString())) {
        return true;
      }
    }
    return false;
  }

  bool get _alreadyPaidThisMonth {
    for (final p in myPayments) {
      if (p['payment_type']?.toString() == 'salary' &&
          p['for_month']?.toString() == selectedMonth &&
          ['approved','paid'].contains(p['status']?.toString())) {
        return true;
      }
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    amountCtrl.dispose();
    notesCtrl.dispose();
    super.dispose();
  }

  num get _totalDue {
    final salary = num.tryParse(member?['monthly_salary']?.toString() ?? '') ?? 0;
    final bonus = num.tryParse(member?['bonus']?.toString() ?? '') ?? 0;
    final commission = num.tryParse(member?['commission_rate']?.toString() ?? '') ?? 0;
    return salary + bonus + commission;
  }

  num get _totalPaid {
    num paid = 0;
    for (final p in myPayments) {
      if ((p['status'] ?? '').toString() == 'paid') {
        paid += (num.tryParse(p['amount']?.toString() ?? '') ?? 0);
      }
    }
    return paid;
  }

  num get _pendingRequests {
    num p = 0;
    for (final r in myPayouts) {
      if ((r['status'] ?? '').toString() == 'pending') {
        p += (num.tryParse(r['amount']?.toString() ?? '') ?? 0);
      }
    }
    return p;
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      // Ensure admin users get a staff record auto-provisioned
      try { await supabase.rpc('staff_get_my_record'); } catch (_) {}
      final m = await supabase
          .from('staff_members')
          .select('*, staff_roles(name, permissions)')
          .eq('user_id', uid)
          .eq('is_active', true)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (m == null) {
        if (!mounted) return;
        setState(() { member = null; loading = false; });
        return;
      }
      final role = (m['staff_roles'] as Map?);
      final perms = ((role?['permissions'] as Map?) ?? {}).cast<String, dynamic>();
      final mid = m['id'].toString();
      // تحميل البيانات بالتوازي لتسريع الصفحة
      final results = await Future.wait([
        supabase.from('staff_payments').select('*').eq('staff_id', mid).order('created_at', ascending: false).limit(20).then((r) => List<Map<String,dynamic>>.from(r)).catchError((e) { debugPrint('staff_payments err: $e'); return <Map<String,dynamic>>[]; }),
        supabase.from('staff_payout_requests').select('*').eq('staff_id', mid).order('created_at', ascending: false).limit(20).then((r) => List<Map<String,dynamic>>.from(r)).catchError((e) { debugPrint('staff_payout_requests err: $e'); return <Map<String,dynamic>>[]; }),
        supabase.from('staff_activity_log').select('*').eq('staff_id', mid).order('created_at', ascending: false).limit(20).then((r) => List<Map<String,dynamic>>.from(r)).catchError((e) { debugPrint('staff_activity_log err: $e'); return <Map<String,dynamic>>[]; }),
      ]);
      final pays = results[0];
      final payouts = results[1];
      final logs = results[2];
      if (!mounted) return;
      setState(() {
        member = Map<String, dynamic>.from(m);
        roleName = (role?['name'] ?? 'مشرف عام').toString();
        permissions = perms;
        myPayments = pays;
        myPayouts = payouts;
        myLog = logs;
        loading = false;
      });
    } catch (e) {
      debugPrint('staff dashboard load err: $e');
      if (!mounted) return;
      setState(() { member = null; loading = false; });
    }
  }

  Future<void> _submitPayoutRequest() async {
    final amount = num.tryParse(amountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      showMessage(context, 'أدخل مبلغاً صحيحاً', isError: true);
      return;
    }
    try {
      await supabase.from('staff_payout_requests').insert({
        'staff_id': member!['id'].toString(),
        'amount': amount,
        'request_type': selectedType,
        'payment_method': selectedMethod,
        'notes': notesCtrl.text.trim(),
        'for_month': selectedMonth,
        'currency': 'YER',
      });
      if (!mounted) return;
      Navigator.pop(context);
      amountCtrl.clear();
      notesCtrl.clear();
      showMessage(context, '✅ تم تقديم الطلب بنجاح. سيتم مراجعته من الإدارة قريباً.');
      await loadData();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, 'خطأ: ${e.message}', isError: true);
    } catch (e) {
      if (mounted) showMessage(context, 'خطأ: $e', isError: true);
    }
  }

  void _showPayoutDialog() {
    // Quick fill for monthly salary
    selectedMonth = DateTime.now().toIso8601String().substring(0, 7);
    if (selectedType == 'salary') {
      final salary = num.tryParse(member?['monthly_salary']?.toString() ?? '') ?? 0;
      amountCtrl.text = salary.toString();
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheetState) {
        final isPaid = _alreadyPaidThisMonth;
        final isRequested = _alreadyRequestedThisMonth;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4)))),
              const Text('طلب مستحقات مالية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  Icon(Icons.account_balance_wallet_rounded, color: Colors.green.shade700, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text('الراتب الشهري: ${member?['monthly_salary']} • المستحق الكلي: ${(_totalDue - _totalPaid - _pendingRequests).toStringAsFixed(0)}',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade800, fontSize: 12))),
                ]),
              ),
              if (isPaid)
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    Icon(Icons.check_circle_rounded, color: Colors.blue.shade700, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text('تم دفع راتب شهر $selectedMonth بالفعل ✓', style: TextStyle(color: Colors.blue.shade800, fontSize: 12, fontWeight: FontWeight.bold))),
                  ]),
                ),
              if (isRequested && !isPaid)
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    Icon(Icons.hourglass_top_rounded, color: Colors.orange.shade700, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text('يوجد طلب قيد المراجعة لشهر $selectedMonth بالفعل', style: TextStyle(color: Colors.orange.shade800, fontSize: 12))),
                  ]),
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedType,
                decoration: appInput('نوع المستحقات', Icons.category_rounded),
                items: const [
                  DropdownMenuItem(value: 'salary', child: Text('راتب شهري')),
                  DropdownMenuItem(value: 'bonus', child: Text('مكافأة')),
                  DropdownMenuItem(value: 'commission', child: Text('عمولة')),
                ],
                onChanged: (v) {
                  setSheetState(() {
                    selectedType = v ?? 'salary';
                    if (selectedType == 'salary') {
                      final salary = num.tryParse(member?['monthly_salary']?.toString() ?? '') ?? 0;
                      amountCtrl.text = salary.toString();
                    } else {
                      amountCtrl.clear();
                    }
                  });
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: TextEditingController(text: selectedMonth),
                decoration: appInput('الشهر (YYYY-MM)', Icons.calendar_month_rounded),
                onChanged: (v) => setSheetState(() => selectedMonth = v.trim()),
              ),
              const SizedBox(height: 6),
              const Text('💡 يمكنك تقديم طلب راتب كل شهر، وسيظهر في لوحة الإدارة للاعتماد والدفع.', style: TextStyle(fontSize: 11, color: Colors.black54)),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: appInput('المبلغ', Icons.attach_money_rounded),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: selectedMethod,
                decoration: appInput('طريقة الاستلام', Icons.payment_rounded),
                items: const [
                  DropdownMenuItem(value: 'bank_transfer', child: Text('حوالة بنكية')),
                  DropdownMenuItem(value: 'usdt', child: Text('USDT (عملة رقمية)')),
                  DropdownMenuItem(value: 'western_union', child: Text('ويسترن يونيون')),
                  DropdownMenuItem(value: 'cash', child: Text('نقداً')),
                ],
                onChanged: (v) => setSheetState(() => selectedMethod = v ?? 'bank_transfer'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 3,
                decoration: appInput('بيانات الاستلام (رقم الحساب/المحفظة/الاسم)', Icons.note_alt_outlined),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: isRequested && selectedType == 'salary' ? Colors.grey : LamhahColors.emerald,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: (isRequested && selectedType == 'salary') ? null : _submitPayoutRequest,
                  icon: const Icon(Icons.send_rounded),
                  label: Text(isRequested && selectedType == 'salary' ? 'تم الطلب مسبقاً' : 'تقديم الطلب', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
              const SizedBox(height: 8),
            ])),
          ),
        );
      }),
    );
  }

  void _navTo(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  bool _hasAny(Set<String> keys) => keys.any((k) => permissions[k] == true);

  Widget _actionGrid() {
    final actions = <_StaffAction>[];
    final p = permissions;
    // مجموعات الصلاحيات الدقيقة لكل قسم — نستخدم قوائم صريحة بدلاً من substring matching
    const coursePerms = {'view_courses','review_courses','approve_courses','manage_courses','view_lessons','manage_lessons'};
    const medicalPerms = {'view_medical_cases','review_medical_cases','publish_medical_cases','manage_medical_cases'};
    const libraryPerms = {'view_library','manage_library','view_library_sales'};
    const atlasPerms = {'view_atlas','manage_atlas'};
    const livePerms = {'view_live','approve_live','cancel_live','view_attendance'};
    const communityPerms = {'view_community','moderate_community','delete_posts','hide_comments','review_reports','warn_users','restrict_posting'};
    const usersPerms = {'view_users','view_enrollments','view_progress'};
    const instructorPerms = {'view_instructors','view_applications','view_instructor_courses'};
    const paymentsPerms = {'view_payments','review_payments','view_payouts','manage_salaries','manage_payments','manage_finance'};
    const staffPerms = {'view_staff','manage_staff','manage_salaries'};

    if (_hasAny(coursePerms)) {
      actions.add(_StaffAction('الدورات', Icons.video_library_rounded, LamhahColors.blue,
        () => _navTo(const CoursesCatalogPage())));
    }
    if (_hasAny(medicalPerms)) {
      actions.add(_StaffAction('الحالات الطبية', Icons.medical_services_rounded, Colors.teal,
        () => _navTo(MedicalCasesAdminPage.staffMode(permissions: p))));
    }
    if (_hasAny(libraryPerms)) {
      actions.add(_StaffAction('المكتبة', Icons.menu_book_rounded, Colors.brown,
        () => _navTo(LibraryAdminPage.staffMode(permissions: p))));
    }
    if (_hasAny(atlasPerms)) {
      actions.add(_StaffAction('الأطلس الطبي', Icons.public_rounded, Colors.indigo,
        () => _navTo(const MedicalAtlasPage())));
    }
    if (_hasAny(livePerms)) {
      actions.add(_StaffAction('الجلسات المباشرة', Icons.live_tv_rounded, Colors.redAccent,
        () => _navTo(LiveAdminPage.staffMode(permissions: p))));
    }
    if (_hasAny(communityPerms)) {
      actions.add(_StaffAction('المجتمع والبلاغات', Icons.forum_rounded, Colors.deepPurple,
        () => _navTo(CommunityAdminPage.staffMode(permissions: p))));
    }
    // المستخدمون (كامل الصلاحيات) — منفصل عن المدربين
    if (_hasAny(usersPerms)) {
      actions.add(_StaffAction('المستخدمون', Icons.people_alt_rounded, LamhahColors.goldBrown,
        () => _navTo(AdminUsersAndFinancePage.staffMode(permissions: p, initialTab: 'users'))));
    }
    // المدربون وطلبات التقديم — صلاحية محدودة لا تفتح لوحة المالية
    if (_hasAny(instructorPerms)) {
      actions.add(_StaffAction('المدربون', Icons.school_rounded, Colors.indigo.shade700,
        () => _navTo(StaffInstructorSupervisorPage(permissions: p))));
    }
    if (_hasAny(paymentsPerms)) {
      actions.add(_StaffAction('المدفوعات', Icons.payments_rounded, Colors.green,
        () => _navTo(AdminUsersAndFinancePage.staffMode(permissions: p, initialTab: 'payments'))));
    }
    if (_hasAny(staffPerms)) {
      actions.add(_StaffAction('فريق العمل', Icons.badge_rounded, Colors.deepOrange,
        () => _navTo(const StaffAdminPage(embedded: true))));
    }
    if (p['view_reports'] == true) {
      actions.add(_StaffAction('التقارير', Icons.insights_rounded, Colors.blueGrey,
        () => _navTo(const StaffAdminPage(embedded: true))));
    }
    if (actions.isEmpty) {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: const Padding(padding: EdgeInsets.all(18), child: Text('لا توجد صلاحيات تشغيلية مفعلة. تواصل مع الإدارة لتفعيل صلاحيات إضافية.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 13))),
      );
    }
    return Column(children: [
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.95,
        children: actions.map((a) => _actionCard(a)).toList(),
      ),
      // عرض الصلاحيات الممنوحة كـ chips لكي يعرف الموظف صلاحياته بوضوح
      const SizedBox(height: 14),
      Align(
        alignment: Alignment.centerRight,
        child: Text('الصلاحيات الممنوحة:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[700])),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6, runSpacing: 6, alignment: WrapAlignment.end,
        children: p.entries
            .where((e) => e.value == true)
            .map((e) => Chip(
                  label: Text(_permissionLabels[e.key] ?? e.key,
                      style: const TextStyle(fontSize: 10, color: Colors.white)),
                  backgroundColor: LamhahColors.navy.withValues(alpha: 0.75),
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ))
            .toList(),
      ),
    ]);
  }

  Widget _actionCard(_StaffAction a) {
    return Material(
      color: a.color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: a.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: a.color.withValues(alpha: 0.2), shape: BoxShape.circle), child: Icon(a.icon, color: a.color, size: 22)),
            const SizedBox(height: 8),
            Text(a.title, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: a.color, height: 1.2)),
          ]),
        ),
      ),
    );
  }

  Color _statusColor(String? s) {
    switch (s) {
      case 'paid': return Colors.green;
      case 'approved': return Colors.blue;
      case 'pending': return Colors.orange;
      case 'rejected': return Colors.red;
      default: return Colors.black54;
    }
  }

  String _statusLabel(String? s) {
    switch (s) {
      case 'paid': return 'مدفوع';
      case 'approved': return 'معتمد';
      case 'pending': return 'قيد المراجعة';
      case 'rejected': return 'مرفوض';
      case 'cancelled': return 'ملغي';
      default: return s ?? '—';
    }
  }

  String _typeLabel(String? t) {
    switch (t) {
      case 'salary': return 'راتب';
      case 'bonus': return 'مكافأة';
      case 'commission': return 'عمولة';
      case 'allowance': return 'بدل';
      default: return t ?? 'راتب';
    }
  }

  String _methodLabel(String? m) {
    switch (m) {
      case 'bank_transfer': return 'حوالة بنكية';
      case 'usdt': return 'USDT';
      case 'western_union': return 'ويسترن يونيون';
      case 'cash': return 'نقداً';
      default: return m ?? '—';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading(label: 'جاري تجهيز لوحة الموظف...');
    if (member == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('لوحة الموظف')),
        body: const Center(child: Padding(padding: EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.no_accounts_rounded, size: 64, color: Colors.grey),
          SizedBox(height: 10),
          Text('لا توجد عضوية موظف نشطة مرتبطة بحسابك.', textAlign: TextAlign.center),
        ]))),
      );
    }
    final due = _totalDue - _totalPaid - _pendingRequests;
    final contractType = (member!['contract_type'] ?? '').toString();
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة الموظف'),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: loadData, tooltip: 'تحديث')],
      ),
      body: RefreshIndicator(
        onRefresh: loadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            // HEADER
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [LamhahColors.royalDark, LamhahColors.navyLight, LamhahColors.navyLighter], begin: Alignment.topRight, end: Alignment.bottomLeft),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: LamhahColors.navy.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6))],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: LamhahColors.gold.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20), border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.6))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.verified_rounded, color: LamhahColors.gold, size: 14),
                      const SizedBox(width: 5),
                      Text(roleName, style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.bold, fontSize: 12)),
                    ]),
                  ),
                  const Spacer(),
                  if (contractType.isNotEmpty)
                    Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)), child: Text(contractType, style: const TextStyle(color: Colors.white70, fontSize: 11))),
                ]),
                const SizedBox(height: 14),
                Text(
                  (member!['job_title'] ?? '').toString().isEmpty ? 'موظف أكاديمية لمحة' : member!['job_title'].toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  _headerStat('الراتب', '\$${member!['monthly_salary']}'),
                  _vDivider(),
                  _headerStat('المكافأة', '\$${member!['bonus']}'),
                  _vDivider(),
                  _headerStat('المستحق', '\$${due.toStringAsFixed(0)}', highlight: due > 0),
                ]),
              ]),
            ),
            const SizedBox(height: 16),

            // REQUEST PAYOUT CTA
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: _showPayoutDialog,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: LinearGradient(colors: [Colors.green.shade600, Colors.teal.shade600])),
                  child: Row(children: [
                    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 28)),
                    const SizedBox(width: 14),
                    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('طلب سحب المستحقات', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 4),
                      Text('راتب، مكافأة، أو عمولة — مع تحديد طريقة الاستلام', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ])),
                    const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // PERMISSIONS
            _sectionHeader('المهام والصلاحيات', Icons.space_dashboard_rounded),
            const SizedBox(height: 10),
            _actionGrid(),
            const SizedBox(height: 22),

            // PAYOUT REQUESTS
            _sectionHeader('طلبات السحب', Icons.receipt_long_rounded),
            const SizedBox(height: 10),
            if (myPayouts.isEmpty) _emptyCard('لا توجد طلبات سحب. اضغط على زر طلب السحب أعلاه لتقديم طلبك الأول.'),
            ...myPayouts.map((r) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: _statusColor(r['status'].toString()).withValues(alpha: 0.15), child: Icon(Icons.send_rounded, color: _statusColor(r['status'].toString()), size: 18)),
                title: Text('\$${r['amount']} • ${_typeLabel(r['request_type']?.toString() ?? 'salary')}${r['for_month'] != null ? ' • ${r['for_month']}' : ''}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                subtitle: Text('${_statusLabel(r['status'].toString())} • ${_methodLabel(r['payment_method']?.toString() ?? '')} • ${formatDateAr(r['created_at'])}', style: TextStyle(color: _statusColor(r['status'].toString()), fontSize: 11)),
                trailing: Icon(Icons.circle, size: 10, color: _statusColor(r['status'].toString())),
              ),
            )),
            const SizedBox(height: 20),

            // PAID HISTORY
            _sectionHeader('سجل الدفعات المستلمة', Icons.history_rounded),
            const SizedBox(height: 10),
            if (myPayments.isEmpty) _emptyCard('لم يتم تسجيل أي دفعات مستلمة بعد.'),
            ...myPayments.map((p) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: _statusColor(p['status'].toString()).withValues(alpha:0.15), child: Icon(Icons.check_circle_rounded, color: _statusColor(p['status'].toString()), size: 20)),
                title: Text('\$${p['amount']} • ${_typeLabel(p['payment_type']?.toString())}${p['for_month'] != null ? ' • ${p['for_month']}' : ''}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                subtitle: Text('${_statusLabel(p['status'].toString())} • ${formatDateAr(p['paid_at'] ?? p['created_at'])}', style: const TextStyle(color: Colors.black54, fontSize: 11)),
              ),
            )),
            const SizedBox(height: 20),

            // ACTIVITY LOG
            _sectionHeader('سجل النشاط والإنجازات', Icons.task_alt_rounded),
            const SizedBox(height: 10),
            if (myLog.isEmpty) _emptyCard('لم يتم تسجيل أنشطة بعد. سيظهر سجل مهامك وإنجازاتك هنا.'),
            ...myLog.map((l) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: LamhahColors.successGreenBg, child: Icon(Icons.task_alt_rounded, color: LamhahColors.successGreen, size: 20)),
                title: Text(l['action']?.toString() ?? 'نشاط', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                subtitle: Text('${l['details'] ?? ''} • ${formatDateAr(l['created_at'])}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
              ),
            )),
            const SizedBox(height: 30),
            Center(child: TextButton.icon(
              onPressed: () => supabase.auth.signOut(),
              icon: const Icon(Icons.logout_rounded, size: 18, color: Colors.redAccent),
              label: const Text('تسجيل الخروج', style: TextStyle(color: Colors.redAccent)),
            )),
          ],
        ),
      ),
    );
  }

  Widget _headerStat(String label, String value, {bool highlight = false}) => Expanded(child: Column(children: [
    Text(value, style: TextStyle(color: highlight ? LamhahColors.gold : Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
    const SizedBox(height: 2),
    Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
  ]));

  Widget _vDivider() => Container(width: 1, height: 28, color: Colors.white24, margin: const EdgeInsets.symmetric(horizontal: 8));

  Widget _sectionHeader(String title, IconData icon) => Row(children: [
    Icon(icon, size: 20, color: LamhahColors.navy),
    const SizedBox(width: 8),
    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
  ]);

  Widget _emptyCard(String msg) => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: Padding(padding: const EdgeInsets.all(18), child: Row(children: [
      const Icon(Icons.inbox_rounded, color: Colors.black38),
      const SizedBox(width: 10),
      Expanded(child: Text(msg, style: const TextStyle(color: Colors.black54, fontSize: 13))),
    ])),
  );
}

class _StaffAction {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  _StaffAction(this.title, this.icon, this.color, this.onTap);
}

// ======================================================
// صفحة مشرف المدربين (للموظفين ذوي صلاحيات محدودة)
// ======================================================
class StaffInstructorSupervisorPage extends StatefulWidget {
  final Map<String, dynamic> permissions;
  const StaffInstructorSupervisorPage({super.key, required this.permissions});

  @override
  State<StaffInstructorSupervisorPage> createState() => _StaffInstructorSupervisorPageState();
}

class _StaffInstructorSupervisorPageState extends State<StaffInstructorSupervisorPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  bool loading = true;
  List<Map<String, dynamic>> instructors = [];
  List<Map<String, dynamic>> applications = [];
  List<Map<String, dynamic>> courses = [];
  String? error;

  bool get _canViewInstructors => widget.permissions['view_instructors'] == true ||
                                 widget.permissions['view_instructor_courses'] == true;
  bool get _canViewApplications => widget.permissions['view_applications'] == true;
  bool get _canViewCourses => widget.permissions['view_instructor_courses'] == true;

  @override
  void initState() {
    super.initState();
    int tabs = (_canViewInstructors ? 1 : 0) + (_canViewApplications ? 1 : 0) + (_canViewCourses ? 1 : 0);
    _tab = TabController(length: tabs, vsync: this);
    _load();
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final futures = <Future>[];
      if (_canViewInstructors) futures.add(supabase.rpc('staff_list_instructors').then((r) => instructors = List<Map<String,dynamic>>.from(r)).catchError((_) => instructors = []));
      if (_canViewApplications) futures.add(supabase.from('instructor_applications').select('*').order('created_at', ascending: false).then((r) => applications = List<Map<String,dynamic>>.from(r)).catchError((_) => applications = []));
      if (_canViewCourses) futures.add(supabase.from('courses').select('id, instructor_id, category_id, title, slug, level, cover_path, price, currency, is_free, status, created_at, instructor:profiles(full_name)').order('created_at', ascending: false).limit(100).then((r) => courses = List<Map<String,dynamic>>.from(r)).catchError((_) => courses = []));
      await Future.wait(futures);
      if (mounted) setState(() => loading = false);
    } catch (e) {
      if (mounted) setState(() { loading = false; error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <Tab>[];
    final views = <Widget>[];
    if (_canViewInstructors) {
      tabs.add(const Tab(icon: Icon(Icons.school_rounded), text: 'المدربون'));
      views.add(_instructorsTab());
    }
    if (_canViewApplications) {
      tabs.add(const Tab(icon: Icon(Icons.assignment_turned_in_rounded), text: 'طلبات التقديم'));
      views.add(_applicationsTab());
    }
    if (_canViewCourses) {
      tabs.add(const Tab(icon: Icon(Icons.video_library_rounded), text: 'دورات المدربين'));
      views.add(_coursesTab());
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('إشراف المدربين'),
        bottom: tabs.isNotEmpty ? TabBar(controller: _tab, tabs: tabs) : null,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('خطأ: $error', textAlign: TextAlign.center)))
              : TabBarView(controller: _tab, children: views),
    );
  }

  Widget _instructorsTab() {
    if (instructors.isEmpty) {
      return const Center(child: Text('لا يوجد مدربون.', style: TextStyle(color: Colors.black54)));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: instructors.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (c, i) {
          final u = instructors[i];
          final statusColor = u['account_status'] == 'active' ? Colors.green : Colors.orange;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: LamhahColors.navy.withValues(alpha:0.1),
              child: Text((u['full_name']?.toString() ?? '?').characters.first, style: const TextStyle(color: LamhahColors.navy, fontWeight: FontWeight.bold)),
            ),
            title: Text(u['full_name']?.toString() ?? '—', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(u['phone']?.toString() ?? ''),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: statusColor.withValues(alpha:0.15), borderRadius: BorderRadius.circular(8)),
              child: Text(u['account_status'] == 'active' ? 'نشط' : (u['account_status']?.toString() ?? '—'), style: TextStyle(color: statusColor, fontSize: 11)),
            ),
          );
        },
      ),
    );
  }

  Widget _applicationsTab() {
    if (applications.isEmpty) {
      return const Center(child: Text('لا توجد طلبات تقديم.', style: TextStyle(color: Colors.black54)));
    }
    final statusLabels = {'pending':'قيد المراجعة','approved':'مقبول','rejected':'مرفوض','needs_more_info':'بحاجة لمزيد من المعلومات'};
    final statusColors = {'pending':Colors.orange,'approved':Colors.green,'rejected':Colors.red,'needs_more_info':Colors.blue};
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: applications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (c, i) {
          final a = applications[i];
          final st = a['status']?.toString() ?? 'pending';
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('طلب مدرب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: LamhahColors.navy))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: (statusColors[st] ?? Colors.grey).withValues(alpha:0.15), borderRadius: BorderRadius.circular(8)),
                    child: Text(statusLabels[st] ?? st, style: TextStyle(color: statusColors[st] ?? Colors.grey, fontSize: 11)),
                  ),
                ]),
                const SizedBox(height: 6),
                Text('الهاتف: ${a['phone'] ?? '—'}'),
                if ((a['qualifications']?.toString() ?? '').isNotEmpty)
                  Padding(padding: const EdgeInsets.only(top:4), child: Text('المؤهلات: ${a['qualifications']}', maxLines: 2, overflow: TextOverflow.ellipsis)),
                if ((a['experience_years'] ?? 0) != null)
                  Text('سنوات الخبرة: ${a['experience_years']}'),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _coursesTab() {
    if (courses.isEmpty) {
      return const Center(child: Text('لا توجد دورات.', style: TextStyle(color: Colors.black54)));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: courses.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (c, i) {
          final co = courses[i];
          final prof = co['instructor'] as Map?;
          return Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.play_circle_fill_rounded)),
              title: Text(co['title']?.toString() ?? 'بدون عنوان', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('المدرب: ${prof?['full_name'] ?? '—'}'),
              trailing: Text(co['status']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: Colors.black54)),
            ),
          );
        },
      ),
    );
  }
}
