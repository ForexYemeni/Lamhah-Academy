// ======================================================
// USER MANAGEMENT — Smart Delete / Archive / Transfer
// Safe admin UI for managing instructors & students.
// Uses SECURITY DEFINER RPCs:
//   - admin_list_users                 list users with counts
//   - admin_get_user_dependencies      inspect blockers + recommended action
//   - admin_set_user_status            suspend/ban (status changes)
//   - admin_archive_user               (legacy alias - use admin_anonymize_user)
//   - admin_anonymize_user             archive + wipe PII, keep records
//   - admin_reactivate_user            undo suspend/ban/archive
//   - admin_transfer_instructor_courses move courses to another instructor
//   - admin_unassign_instructor_content  set instructor_id=NULL (no replacement)
//   - admin_hard_delete_user           delete when safe (p_confirm=true required)
// ======================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_core.dart';

class _ReactivateInfo {
  final String password;
  final String reason;
  _ReactivateInfo({required this.password, required this.reason});
}

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  final _supabase = Supabase.instance.client;
  bool _loading = true;
  bool _error = false;
  String _errorMsg = '';
  List<Map<String, dynamic>> _users = [];
  String _filterRole = 'all';
  String _filterStatus = 'all';
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() { _loading = true; _error = false; });
    try {
      final rows = await _supabase.rpc('admin_list_users');
      if (rows is List) {
        _users = rows
            .whereType<Map>()
            .map((r) => Map<String, dynamic>.from(r))
            .toList();
      } else {
        _users = [];
      }
    } catch (e) {
      _error = true;
      _errorMsg = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredUsers {
    return _users.where((u) {
      if (_filterRole != 'all' && '${u['role']}' != _filterRole) return false;
      if (_filterStatus != 'all' && '${u['account_status']}' != _filterStatus) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final name = '${u['full_name'] ?? ''}'.toLowerCase();
        final email = '${u['email'] ?? ''}'.toLowerCase();
        final phone = '${u['phone'] ?? ''}'.toLowerCase();
        if (!name.contains(q) && !email.contains(q) && !phone.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openUserActions(Map<String, dynamic> user) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _UserActionSheet(
        user: user,
        onAction: (action) => Navigator.pop(ctx, action),
        onUsersChanged: _loadUsers,
      ),
    );
    if (result != null) await _loadUsers();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      _buildToolbar(),
      Expanded(child: _buildBody()),
    ]);
  }

  Widget _buildToolbar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        TextField(
          controller: _searchCtrl,
          decoration: InputDecoration(
            hintText: 'ابحث بالاسم أو البريد أو الهاتف...',
            prefixIcon: const Icon(Icons.search_rounded),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(icon: const Icon(Icons.clear_rounded), onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  })
                : null,
            isDense: true,
          ),
          onChanged: (v) => setState(() => _searchQuery = v.trim()),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _filterChip('الكل', 'all', _filterRole, (v) => setState(() => _filterRole = v)),
            const SizedBox(width: 6),
            _filterChip('الطلاب', 'student', _filterRole, (v) => setState(() => _filterRole = v)),
            const SizedBox(width: 6),
            _filterChip('المدربون', 'instructor', _filterRole, (v) => setState(() => _filterRole = v)),
            const SizedBox(width: 14),
            Container(width: 1, height: 24, color: Colors.grey.shade300),
            const SizedBox(width: 14),
            _filterChip('جميع الحالات', 'all', _filterStatus, (v) => setState(() => _filterStatus = v), small: true),
            const SizedBox(width: 6),
            _filterChip('نشط', 'active', _filterStatus, (v) => setState(() => _filterStatus = v), small: true),
            const SizedBox(width: 6),
            _filterChip('موقوف', 'suspended', _filterStatus, (v) => setState(() => _filterStatus = v), small: true),
            const SizedBox(width: 6),
            _filterChip('محظور', 'banned', _filterStatus, (v) => setState(() => _filterStatus = v), small: true),
            const SizedBox(width: 6),
            _filterChip('مؤرشف', 'archived', _filterStatus, (v) => setState(() => _filterStatus = v), small: true),
          ]),
        ),
      ]),
    );
  }

  Widget _filterChip(String label, String value, String current, void Function(String) onSelect, {bool small = false}) {
    final sel = current == value;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: small ? 11 : 12)),
      selected: sel,
      onSelected: (_) => onSelect(value),
      selectedColor: LamhahColors.softBlue,
      checkmarkColor: LamhahColors.navy,
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.error_outline_rounded, color: Colors.red, size: 48),
        const SizedBox(height: 12),
        Text('تعذر تحميل قائمة المستخدمين', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Text(_errorMsg, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.black54))),
        const SizedBox(height: 16),
        FilledButton.icon(onPressed: _loadUsers, icon: const Icon(Icons.refresh_rounded), label: const Text('إعادة المحاولة')),
      ]));
    }
    final list = _filteredUsers;
    if (list.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.people_outline_rounded, size: 64, color: Colors.grey.shade400),
        const SizedBox(height: 12),
        const Text('لا يوجد مستخدمون مطابقون', style: TextStyle(color: Colors.black54)),
      ]));
    }
    return RefreshIndicator(
      onRefresh: _loadUsers,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (ctx, i) => _UserCard(user: list[i], onTap: () => _openUserActions(list[i])),
      ),
    );
  }
}

// ======================= User Card =======================

class _UserCard extends StatelessWidget {
  final Map<String, dynamic> user;
  final VoidCallback onTap;
  const _UserCard({required this.user, required this.onTap});

  Color _statusColor(String s) {
    switch (s) {
      case 'active': return Colors.green;
      case 'suspended': return Colors.orange;
      case 'banned': return Colors.red;
      case 'archived': return Colors.grey;
      case 'pending': return Colors.blue;
      default: return Colors.grey;
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'active': return 'نشط';
      case 'suspended': return 'موقوف';
      case 'banned': return 'محظور';
      case 'archived': return 'مؤرشف';
      case 'pending': return 'قيد المراجعة';
      default: return s;
    }
  }

  String _roleLabel(String r) {
    switch (r) {
      case 'student': return 'طالب';
      case 'instructor': return 'مدرب';
      case 'staff': return 'موظف';
      default: return r;
    }
  }

  IconData _roleIcon(String r) {
    switch (r) {
      case 'instructor': return Icons.co_present_rounded;
      case 'staff': return Icons.admin_panel_settings_rounded;
      default: return Icons.school_rounded;
    }
  }

  int _asInt(Object? v) => (v is num) ? v.toInt() : 0;

  @override
  Widget build(BuildContext context) {
    final name = (user['full_name'] ?? 'بدون اسم').toString();
    final email = (user['email'] ?? '').toString();
    final role = (user['role'] ?? 'student').toString();
    final status = (user['account_status'] ?? 'active').toString();
    final courses = _asInt(user['courses_count']);
    final enrollments = _asInt(user['enrollments_count']);
    final createdAt = DateTime.tryParse('${user['created_at'] ?? ''}')?.toLocal();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.grey.shade200)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: status == 'archived' ? Colors.grey.shade200 : LamhahColors.softBlue,
              child: Icon(_roleIcon(role), color: status == 'archived' ? Colors.grey : LamhahColors.navy, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(
                  name,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5,
                    color: status == 'archived' ? Colors.grey : Colors.black87,
                    decoration: status == 'archived' ? TextDecoration.lineThrough : null),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                )),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _statusColor(status).withValues(alpha:0.12), borderRadius: BorderRadius.circular(8)),
                  child: Text(_statusLabel(status), style: TextStyle(color: _statusColor(status), fontSize: 10.5, fontWeight: FontWeight.bold)),
                ),
              ]),
              const SizedBox(height: 3),
              Text(email.isEmpty ? '(بدون بريد)' : email, style: const TextStyle(fontSize: 12, color: Colors.black54), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Wrap(spacing: 10, runSpacing: 4, children: [
                _metaChip(_roleLabel(role), _roleIcon(role), LamhahColors.navy),
                if (role == 'instructor' && courses > 0) _metaChip('$courses دورة', Icons.menu_book_rounded, Colors.deepPurple),
                if (role == 'student' && enrollments > 0) _metaChip('$enrollments اشتراك', Icons.fact_check_rounded, Colors.teal),
                if (createdAt != null) _metaChip('${createdAt.year}/${createdAt.month}/${createdAt.day}', Icons.calendar_today_rounded, Colors.grey),
              ]),
            ])),
            const Icon(Icons.chevron_left_rounded, color: Colors.black38),
          ]),
        ),
      ),
    );
  }

  Widget _metaChip(String label, IconData icon, Color color) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: color),
      const SizedBox(width: 3),
      Text(label, style: TextStyle(fontSize: 10.5, color: color, fontWeight: FontWeight.w600)),
    ]);
  }
}

// ======================= User Action Sheet =======================

class _UserActionSheet extends StatefulWidget {
  final Map<String, dynamic> user;
  final void Function(String action)? onAction;
  final Future<void> Function() onUsersChanged;
  const _UserActionSheet({required this.user, this.onAction, required this.onUsersChanged});

  @override
  State<_UserActionSheet> createState() => _UserActionSheetState();
}

class _UserActionSheetState extends State<_UserActionSheet> {
  final _supabase = Supabase.instance.client;
  bool _busy = false;
  Map<String, dynamic>? _deps;
  String? _depsError;

  @override
  void initState() {
    super.initState();
    _loadDeps();
  }

  Future<void> _loadDeps() async {
    try {
      final res = await _supabase.rpc('admin_get_user_dependencies', params: {'p_user_id': widget.user['id']});
      if (mounted) {
        if (res is Map) {
          setState(() => _deps = Map<String, dynamic>.from(res));
        }
      }
    } catch (e) {
      if (mounted) setState(() => _depsError = e.toString());
    }
  }

  T? _get<T>(Map<String, dynamic>? m, String key) {
    if (m == null) return null;
    final v = m[key];
    return v is T ? v : null;
  }

  int _asInt(Object? v) => (v is num) ? v.toInt() : 0;

  Map<String, dynamic>? get _blockingCritical => _get<Map<String, dynamic>>(_deps, 'blocking_critical');
  String get _recommendedAction => _get<String>(_deps, 'recommended_action') ?? 'pending';

  bool get _isStaff => _deps?['staff_member'] == true;

  int get _courses => _asInt(_blockingCritical?['courses']);
  int get _liveSessions => _asInt(_blockingCritical?['live_sessions_as_instructor']);
  int get _certificates => _asInt(_blockingCritical?['certificates']);
  int get _payments => _asInt(_blockingCritical?['payment_orders']);
  int get _payouts => _asInt(_blockingCritical?['payout_requests']);
  int get _walletTx => _asInt(_blockingCritical?['wallet_transactions']);
  int get _library => _asInt(_blockingCritical?['library_purchases']);
  bool get _hasWallet => _blockingCritical?['has_instructor_wallet'] == true;
  num get _walletBalance => (_blockingCritical?['wallet_balance'] is num) ? (_blockingCritical!['wallet_balance'] as num) : 0;
  int get _pendingPayouts => _asInt(_blockingCritical?['pending_payouts']);

  bool get _hasFinancialRecords => _payments > 0 || _payouts > 0 || _walletTx > 0 || _library > 0 || _walletBalance > 0 || _pendingPayouts > 0;
  bool get _hasCertificateRecords => _certificates > 0;
  bool get _hasCourseRecords => _courses > 0 || _liveSessions > 0;
  bool get _canHardDelete => _recommendedAction == 'hard_delete';

  Future<void> _run(String actionName, Future<Object?> Function() fn) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await fn();
      if (!mounted) return;
      widget.onAction?.call(actionName);
      await widget.onUsersChanged();
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      showMessage(context, _friendlyError(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(Object e) {
    final s = e.toString();
    if (s.contains('blocked_by_relations:')) {
      final idx = s.indexOf('blocked_by_relations:');
      final tail = s.substring(idx + 'blocked_by_relations:'.length).trim();
      final cleaned = tail.replaceAll(RegExp(r'\(Code:.*|message:|details:|hint:'), '').trim();
      return 'لا يمكن إتمام الحذف النهائي بسبب:\n\n$cleaned\n\nاستخدم خيار الأرشفة أو نقل/إلغاء إسناد الدورات أولاً.';
    }
    if (s.contains('wallet_has_balance:')) return s.split('wallet_has_balance:').last.trim();
    if (s.contains('pending_payouts:')) return s.split('pending_payouts:').last.trim();
    if (s.contains('insufficient_permissions')) return 'ليست لديك الصلاحيات اللازمة.';
    if (s.contains('cannot_delete_self')) return 'لا يمكنك حذف حسابك الخاص.';
    if (s.contains('cannot_modify_self')) return 'لا يمكنك تعديل حسابك الخاص.';
    if (s.contains('admin_only')) return 'هذه العملية تتطلب صلاحيات مدير.';
    if (s.contains('user_not_found')) return 'المستخدم غير موجود.';
    if (s.contains('source_user_not_instructor')) return 'المستخدم المصدر ليس مدرباً.';
    if (s.contains('target_user_not_found')) return 'المدرب المستهدف غير موجود.';
    if (s.contains('target_user_not_instructor')) return 'المستخدم المستهدف ليس مدرباً.';
    if (s.contains('target_instructor_not_active')) return 'المدرب المستهدف غير نشط.';
    if (s.contains('source_and_target_same')) return 'لا يمكن نقل الدورات إلى نفس المدرب.';
    if (s.contains('confirmation_required')) return 'يجب تأكيد الحذف.';
    return 'حدث خطأ: ${s.length > 300 ? s.substring(0, 300) + '...' : s}';
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final role = '${user['role'] ?? 'student'}';
    final status = '${user['account_status'] ?? 'active'}';
    final name = '${user['full_name'] ?? ''}';

    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 12, top: 8, left: 16, right: 16),
      child: _busy
          ? const SizedBox(height: 200, child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(), SizedBox(height: 12), Text('جاري التنفيذ...')])))
          : SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              Row(children: [
                CircleAvatar(radius: 24, backgroundColor: LamhahColors.softBlue, child: Icon(role == 'instructor' ? Icons.co_present_rounded : Icons.school_rounded, color: LamhahColors.navy)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('${user['email'] ?? ''} • ${role == 'instructor' ? 'مدرب' : 'طالب'}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ])),
              ]),
              const SizedBox(height: 16),
              const Divider(),

              if (_depsError != null)
                Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('تعذر فحص البيانات المرتبطة: $_depsError', style: const TextStyle(color: Colors.red, fontSize: 12)))
              else if (_deps == null)
                const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Center(child: CircularProgressIndicator()))
              else ...[
                _buildDependenciesReport(),
                const SizedBox(height: 8),
              ],

              _actionButton(
                icon: Icons.refresh_rounded,
                label: 'تحديث البيانات',
                onPressed: () async { await _loadDeps(); if (mounted) showMessage(context, 'تم تحديث البيانات'); },
                textColor: Colors.blue,
              ),
              if (status != 'active')
                _actionButton(
                  icon: Icons.verified_user_rounded,
                  label: 'إعادة التفعيل',
                  sublabel: 'إلغاء الأرشفة/الحظر وتعيين كلمة مرور مؤقتة للسماح بتسجيل الدخول',
                  onPressed: () => _run('reactivate', () async {
                    final info = await _askReactivateInfo();
                    if (info == null) return null;
                    await _supabase.rpc('admin_reactivate_user', params: {
                      'p_user_id': user['id'],
                      'p_temporary_password': info.password,
                      'p_reason': info.reason.isEmpty ? null : info.reason,
                    });
                    if (mounted) {
                      showMessage(context, 'تم إعادة التفعيل. كلمة المرور المؤقتة: ${info.password}\nأعطِها للمستخدم ليقوم بتغييرها بعد تسجيل الدخول.', isError: false);
                    }
                    return null;
                  }),
                  color: Colors.green,
                ),
              if (status != 'suspended' && status != 'archived')
                _actionButton(
                  icon: Icons.pause_circle_outline_rounded,
                  label: 'تعطيل الحساب (مؤقت)',
                  sublabel: 'يمنع تسجيل الدخول مؤقتاً دون حذف أي بيانات',
                  onPressed: () => _run('suspend', () async {
                    final reason = await _askReason('سبب التعطيل (اختياري)');
                    if (reason == null) return null;
                    await _supabase.rpc('admin_set_user_status', params: {'p_user_id': user['id'], 'p_status': 'suspended', 'p_reason': reason.isEmpty ? null : reason});
                    return null;
                  }),
                  color: Colors.orange,
                ),
              if (status != 'banned')
                _actionButton(
                  icon: Icons.block_rounded,
                  label: 'حظر الحساب نهائياً',
                  sublabel: 'يمنع تسجيل الدخول نهائياً دون حذف البيانات',
                  onPressed: () => _run('ban', () async {
                    final ok = await confirmDeleteDialog(context, 'تأكيد حظر الحساب', 'سيتم منع "$name" من تسجيل الدخول نهائياً. البيانات ستبقى محفوظة.');
                    if (!ok) return null;
                    final reason = await _askReason('سبب الحظر (اختياري)');
                    if (reason == null) return null;
                    await _supabase.rpc('admin_set_user_status', params: {'p_user_id': user['id'], 'p_status': 'banned', 'p_reason': reason.isEmpty ? null : reason});
                    return null;
                  }),
                  color: Colors.red,
                ),

              // Archive is always available (except already archived)
              if (status != 'archived')
                _actionButton(
                  icon: Icons.inventory_2_rounded,
                  label: 'أرشفة الحساب (إخفاء الهوية مع الاحتفاظ بالسجلات)',
                  sublabel: _archiveSublabel(),
                  onPressed: () => _run('archive', () async {
                    final ok = await confirmDeleteDialog(context, 'تأكيد أرشفة الحساب',
                      'سيتم تعطيل الحساب وإخفاء بيانات الهوية (الاسم، الهاتف، البريد) مع الاحتفاظ بجميع السجلات المالية والتعليمية والشهادات والدورات.\n\nسيتم حذف المحادثات الذكية والسجلات الشخصية غير المرتبطة بمعاملات مالية.\n\nلن يتم حذف الدورات أو الشهادات أو المدفوعات.');
                    if (!ok) return null;
                    final reason = await _askReason('سبب الأرشفة (اختياري)');
                    if (reason == null) return null;
                    await _supabase.rpc('admin_anonymize_user', params: {'p_user_id': user['id'], 'p_reason': reason.isEmpty ? null : reason});
                    return null;
                  }),
                  color: Colors.blueGrey,
                ),

              // Instructor-specific: transfer or unassign courses
              if (role == 'instructor' && _courses > 0) ...[
                _actionButton(
                  icon: Icons.swap_horiz_rounded,
                  label: 'نقل الدورات إلى مدرب آخر',
                  sublabel: 'اختيار مدرب نشط لاستلام ${_courses} دورة',
                  onPressed: () => _run('transfer', () => _transferCoursesFlow(user)),
                  color: Colors.deepPurple,
                ),
                _actionButton(
                  icon: Icons.remove_circle_outline_rounded,
                  label: 'إلغاء إسناد الدورات للإدارة',
                  sublabel: 'تبقى الدورات ومحتواها بدون مدرب مسند (يمكن إسنادها لاحقاً)',
                  onPressed: () => _run('unassign', () async {
                    final ok = await confirmDeleteDialog(context, 'تأكيد إلغاء إسناد الدورات',
                      'سيتم إبقاء ${_courses} دورة/دورات و${_liveSessions} جلسة مباشرة بدون مدرب مسند. محتوى الدورات والطلاب المسجلين لن يتأثروا.\n\nيمكنك بعد ذلك أرشفة أو حذف حساب المدرب.');
                    if (!ok) return null;
                    await _supabase.rpc('admin_unassign_instructor_content', params: {'p_instructor_id': user['id']});
                    return null;
                  }),
                  color: Colors.indigo,
                ),
              ],

              const Divider(height: 24),

              // Hard delete: available only when safe
              _actionButton(
                icon: Icons.delete_forever_rounded,
                label: _canHardDelete ? 'حذف نهائي' : 'حذف نهائي (غير متاح حالياً)',
                sublabel: _canHardDelete
                    ? 'حذف الحساب وجميع بياناته الشخصية (لا يمكن التراجع)'
                    : '⚠️ استخدم الأرشفة أو نقل/إلغاء إسناد الدورات أولاً',
                onPressed: _canHardDelete ? () => _run('hard_delete', () async {
                    final ok = await confirmDeleteDialog(context, 'تحذير — حذف نهائي',
                      'أنت على وشك حذف الحساب "$name" نهائياً.\n\nسيتم حذف الرسائل والإشعارات والتقدم والمفضلات وسجل الدردشة الذكي.\n\nالسجلات المالية والشهادات والدورات غير موجودة لهذا الحساب (تم التحقق).\n\nلا يمكن التراجع عن هذه العملية.');
                    if (!ok) return null;
                    final confirm2 = await confirmDeleteDialog(context, 'تأكيد نهائي', 'اكتب تأكيداً نهائياً بأنك تريد حذف هذا الحساب بشكل دائم.');
                    if (!confirm2) return null;
                    await _supabase.rpc('admin_hard_delete_user', params: {'p_user_id': user['id'], 'p_confirm': true});
                    return null;
                  }) : null,
                color: Colors.red,
                isDanger: true,
              ),
              const SizedBox(height: 16),
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إغلاق')),
            ])),
    );
  }

  String _archiveSublabel() {
    final parts = <String>[];
    if (_hasFinancialRecords) parts.add('يُبقي السجلات المالية');
    if (_hasCertificateRecords) parts.add('يبقي الشهادات');
    if (_hasCourseRecords) parts.add('الدورات بحاجة نقل/إلغاء إسناد أولاً');
    if (parts.isEmpty) return 'يُبقي السجلات، يُخفي هوية المستخدم';
    return parts.join('، ');
  }

  Widget _buildDependenciesReport() {
    final role = '${widget.user['role'] ?? 'student'}';
    final blockers = <Widget>[];
    final warnings = <Widget>[];

    void addBlocker(String label, int count, IconData icon) {
      blockers.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Icon(Icons.circle, size: 6, color: Colors.orange.shade800),
          const SizedBox(width: 8),
          Icon(icon, size: 14, color: Colors.orange.shade800),
          const SizedBox(width: 6),
          Expanded(child: Text('$count $label', style: TextStyle(fontSize: 12.5, color: Colors.orange.shade900))),
        ]),
      ));
    }

    if (_courses > 0) addBlocker('دورة/دورات بحاجة نقل أو إلغاء إسناد', _courses, Icons.menu_book_rounded);
    if (_liveSessions > 0) addBlocker('جلسة مباشرة', _liveSessions, Icons.live_tv_rounded);
    if (_certificates > 0) addBlocker('شهادة إتمام — ستُحفظ', _certificates, Icons.workspace_premium_rounded);
    if (_payments > 0) addBlocker('أمر دفع/اشتراك — سيُحفظ', _payments, Icons.payment_rounded);
    if (_library > 0) addBlocker('شراء محتوى — سيُحفظ', _library, Icons.library_books_rounded);
    if (_payouts > 0) addBlocker('طلب سحب أرباح — سيُحفظ', _payouts, Icons.account_balance_wallet_rounded);
    if (_walletTx > 0) addBlocker('معاملة مالية في المحفظة', _walletTx, Icons.receipt_long_rounded);
    if (_pendingPayouts > 0) addBlocker('طلب سحب قيد المعالجة — يجب تسويته', _pendingPayouts, Icons.hourglass_empty_rounded);
    if (_walletBalance > 0) blockers.add(Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Icon(Icons.circle, size: 6, color: Colors.red.shade800),
        const SizedBox(width: 8),
        Icon(Icons.account_balance_wallet_rounded, size: 14, color: Colors.red.shade800),
        const SizedBox(width: 6),
        Expanded(child: Text('رصيد محفظة $_walletBalance — يجب تسويته أولاً', style: TextStyle(fontSize: 12.5, color: Colors.red.shade900, fontWeight: FontWeight.bold))),
      ]),
    ));
    if (_isStaff) addBlocker('عضو في فريق العمل — أزل صلاحياته أولاً', 1, Icons.admin_panel_settings_rounded);

    // Personal data (CASCADE — safe to delete)
    final cascade = _deps?['personal_data_cascade'];
    if (cascade is Map) {
      final personalTotal = [
        'enrollments','quiz_attempts','lesson_progress','assignment_submissions',
        'live_attendance','course_reviews','course_favorites','community_posts',
        'community_comments','notifications','ai_chat_messages',
      ].fold<int>(0, (sum, k) => sum + _asInt(cascade[k]));
      if (personalTotal > 0 && role == 'student' && !_canHardDelete) {
        warnings.add(Text(
          'سيتم حذف $personalTotal سجل شخصي (تقدم، دردشة، إشعارات) تلقائياً عند الأرشفة.',
          style: TextStyle(fontSize: 11.5, color: Colors.blueGrey.shade700, fontStyle: FontStyle.italic),
        ));
      }
    }

    if (blockers.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.orange.shade200)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800, size: 20),
            const SizedBox(width: 8),
            Text('بيانات مرتبطة بهذا الحساب', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange.shade900)),
          ]),
          const SizedBox(height: 8),
          ...blockers,
          if (warnings.isNotEmpty) ...[
            const SizedBox(height: 6),
            ...warnings,
          ],
          const SizedBox(height: 6),
          Text('لن يتم حذف أي سجلات مالية أو شهادات أو دورات.', style: TextStyle(fontSize: 11, color: Colors.orange.shade800, fontStyle: FontStyle.italic)),
        ]),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.green.shade200)),
        child: Row(children: [
          Icon(Icons.check_circle_rounded, color: Colors.green.shade700, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(
            role == 'instructor'
                ? 'لا توجد بيانات حرجة — يمكن الحذف النهائي بأمان.'
                : 'لا توجد بيانات حرجة — يمكن الحذف النهائي بأمان.',
            style: TextStyle(fontSize: 12, color: Colors.green.shade800),
          )),
        ]),
      );
    }
  }

  Future<Map<String, dynamic>?> _transferCoursesFlow(Map<String, dynamic> user) async {
    List<Map<String, dynamic>> instructors = [];
    try {
      final rows = await _supabase.rpc('admin_list_users');
      if (rows is List) {
        instructors = rows
            .whereType<Map>()
            .map((r) => Map<String, dynamic>.from(r))
            .where((m) => m['role'] == 'instructor' && m['account_status'] == 'active' && m['id'] != user['id'])
            .toList();
      }
    } catch (_) { instructors = []; }

    if (!mounted) return null;
    if (instructors.isEmpty) {
      showMessage(context, 'لا يوجد مدربون نشطون آخرون. استخدم "إلغاء إسناد الدورات للإدارة".', isError: true);
      return null;
    }

    final target = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('اختر المدرب المستلم'),
        children: instructors.map<Widget>((i) => SimpleDialogOption(
          onPressed: () => Navigator.pop(ctx, i),
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('${i['full_name']} (${i['email'] ?? ''})')),
        )).toList(),
      ),
    );
    if (target == null) return null;

    final count = _courses;
    final ok = await confirmDeleteDialog(context, 'تأكيد نقل الدورات',
      'سيتم نقل $count دورة/دورات من "${user['full_name']}" إلى "${target['full_name']}".');
    if (!ok) return null;

    final reason = await _askReason('سبب النقل (اختياري)');
    if (reason == null) return null;

    await _supabase.rpc('admin_transfer_instructor_courses', params: {
      'p_from_instructor': user['id'],
      'p_to_instructor': target['id'],
      'p_reason': reason.isEmpty ? null : reason,
    });
    await _loadDeps();
    showMessage(context, '✅ تم نقل $count دورة إلى "${target['full_name']}" بنجاح.');
    return null;
  }

  Future<String?> _askReason(String title) async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: ctrl, maxLines: 3, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'اختياري')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('متابعة')),
        ],
      ),
    );
    ctrl.dispose();
    return res;
  }

  Future<_ReactivateInfo?> _askReactivateInfo() async {
    final reasonCtrl = TextEditingController();
    final pwdCtrl = TextEditingController();
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة تفعيل الحساب'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: pwdCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'كلمة المرور المؤقتة (6 أحرف على الأقل)',
              hintText: 'ستعطى للمستخدم لتسجيل الدخول',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: reasonCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'السبب (اختياري)',
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () {
            if (pwdCtrl.text.trim().length < 6) {
              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('كلمة المرور يجب أن تكون 6 أحرف على الأقل')));
              return;
            }
            Navigator.pop(ctx, true);
          }, child: const Text('إعادة التفعيل')),
        ],
      ),
    );
    if (res != true) {
      reasonCtrl.dispose();
      pwdCtrl.dispose();
      return null;
    }
    final info = _ReactivateInfo(password: pwdCtrl.text.trim(), reason: reasonCtrl.text.trim());
    reasonCtrl.dispose();
    pwdCtrl.dispose();
    return info;
  }

  Widget _actionButton({required IconData icon, required String label, String? sublabel, required VoidCallback? onPressed, Color color = Colors.black87, bool isDanger = false, Color? textColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: isDanger ? Colors.red.shade50 : (onPressed == null ? Colors.grey.shade100 : color.withValues(alpha:0.06)),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Icon(icon, color: onPressed == null ? Colors.grey : color, size: 22),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: onPressed == null ? Colors.grey : (isDanger ? Colors.red.shade800 : Colors.black87))),
                if (sublabel != null) ...[
                  const SizedBox(height: 2),
                  Text(sublabel, style: TextStyle(fontSize: 11, color: onPressed == null ? Colors.grey : Colors.black54, height: 1.3)),
                ],
              ])),
              if (onPressed != null) Icon(Icons.chevron_left_rounded, color: color.withValues(alpha:0.6), size: 20),
            ]),
          ),
        ),
      ),
    );
  }
}
