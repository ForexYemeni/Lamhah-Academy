// ======================================================
// USER MANAGEMENT — SMART DELETE / ARCHIVE / TRANSFER
// Safe admin UI for managing instructors & students.
// Uses SECURITY DEFINER RPCs that enforce admin-only access
// server-side and block destructive operations when
// critical related data exists.
// ======================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_core.dart';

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
  String _filterRole = 'all'; // all, student, instructor
  String _filterStatus = 'all'; // all, active, suspended, banned, archived, pending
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
      _users = (rows as List).map((r) => Map<String, dynamic>.from(r as Map)).toList();
    } catch (e) {
      _error = true;
      _errorMsg = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredUsers {
    return _users.where((u) {
      if (_filterRole != 'all' && (u['role'] ?? '') != _filterRole) return false;
      if (_filterStatus != 'all' && (u['account_status'] ?? '') != _filterStatus) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final name = (u['full_name'] ?? '').toString().toLowerCase();
        final email = (u['email'] ?? '').toString().toLowerCase();
        final phone = (u['phone'] ?? '').toString().toLowerCase();
        if (!name.contains(q) && !email.contains(q) && !phone.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  // ----- Actions -----

  Future<void> _openUserActions(Map<String, dynamic> user) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _UserActionSheet(user: user, onAction: (action) => Navigator.pop(ctx, action)),
    );
    if (result == null) return;
    // Refresh after any action
    await _loadUsers();
  }

  // ----- UI -----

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

  @override
  Widget build(BuildContext context) {
    final name = (user['full_name'] ?? 'بدون اسم').toString();
    final email = (user['email'] ?? '').toString();
    final role = (user['role'] ?? 'student').toString();
    final status = (user['account_status'] ?? 'active').toString();
    final courses = (user['courses_count'] is num) ? (user['courses_count'] as num).toInt() : 0;
    final enrollments = (user['enrollments_count'] is num) ? (user['enrollments_count'] as num).toInt() : 0;
    final createdAt = DateTime.tryParse(user['created_at']?.toString() ?? '')?.toLocal();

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
  const _UserActionSheet({required this.user, this.onAction});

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
      if (mounted && res != null) {
        setState(() => _deps = Map<String, dynamic>.from(Map<String, dynamic>.from(res as Map)));
      }
    } catch (e) {
      if (mounted) setState(() => _depsError = e.toString());
    }
  }

  Future<void> _run(String actionName, Future<Object?> Function() fn) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final raw = await fn();
      // null return means user cancelled an intermediate dialog — don't proceed
      if (raw == null) return;
      final result = (raw is Map<String, dynamic>) ? raw : null;
      if (!mounted) return;
      widget.onAction?.call(actionName);
      showMessage(context, _successMessage(actionName, result), isError: false);
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      final msg = _friendlyError(e);
      showMessage(context, msg, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(Object e) {
    final s = e.toString();
    if (s.contains('blocked_by_relations:')) {
      final idx = s.indexOf('blocked_by_relations:');
      final tail = s.substring(idx + 'blocked_by_relations:'.length).trim();
      // Extract the Postgrest details if present
      final cleaned = tail.replaceAll(RegExp(r'\(Code:.*|message:|details:|hint:'), '').trim();
      return 'لا يمكن إكمال العملية بسبب بيانات مرتبطة:\n\n$cleaned\n\nلم يتم حذف أي بيانات.';
    }
    if (s.contains('insufficient_permissions')) return 'ليست لديك الصلاحيات اللازمة.';
    if (s.contains('cannot_delete_self')) return 'لا يمكنك حذف حسابك الخاص.';
    if (s.contains('cannot_modify_self')) return 'لا يمكنك تعديل حسابك الخاص.';
    if (s.contains('admin_only')) return 'هذه العملية تتطلب صلاحيات مدير.';
    if (s.contains('user_not_found')) return 'المستخدم غير موجود.';
    if (s.contains('source_user_not_instructor')) return 'المستخدم المصدر ليس مدرباً.';
    if (s.contains('target_user_not_found')) return 'المدرب المستهدف غير موجود.';
    if (s.contains('target_user_not_instructor')) return 'المستخدم المستهدف ليس مدرباً.';
    if (s.contains('target_instructor_not_active')) return 'المدرب المستهدف غير نشط. اختر مدرباً نشطاً.';
    if (s.contains('source_and_target_same')) return 'لا يمكن نقل الدورات إلى نفس المدرب.';
    if (s.contains('confirmation_required')) return 'يجب فحص البيانات المرتبطة أولاً وتأكيد الحذف.';
    if (s.contains('invalid_status')) return 'حالة الحساب غير صالحة.';
    return 'حدث خطأ: ${s.length > 300 ? s.substring(0, 300) + '...' : s}';
  }

  String _successMessage(String action, Map<String, dynamic>? res) {
    switch (action) {
      case 'activate': return '✅ تم تفعيل الحساب بنجاح.';
      case 'suspend': return '⏸️ تم تعطيل الحساب مؤقتاً.';
      case 'ban': return '🚫 تم حظر الحساب نهائياً.';
      case 'archive': return '📦 تمت أرشفة الحساب بنجاح. تم الاحتفاظ بجميع السجلات.';
      case 'reactivate': return '✅ تمت إعادة تفعيل الحساب.';
      case 'transfer':
        final n = res?['courses_transferred'] ?? 0;
        return '🔄 تم نقل $n دورة إلى المدرب الجديد بنجاح.';
      case 'hard_delete': return '🗑️ تم حذف الحساب نهائياً.';
      default: return '✅ تمت العملية بنجاح.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final role = (user['role'] ?? 'student').toString();
    final status = (user['account_status'] ?? 'active').toString();
    final name = (user['full_name'] ?? '').toString();

    final blocking = _deps == null ? null : Map<String, dynamic>.from(_deps!['blocking_critical'] as Map);
    // final personal = _deps?['personal_data'] as Map<String, dynamic>?; // reserved for future use
    bool hasBlockers = false;
    int blockingCourseCount = 0;
    if (blocking != null) {
      for (final entry in blocking.entries) {
        final v = entry.value;
        if (entry.key == 'has_instructor_wallet') {
          if (v == true) { hasBlockers = true; }
        } else if (v is num && v.toInt() > 0) {
          hasBlockers = true;
          if (entry.key == 'courses') blockingCourseCount = v.toInt();
        }
      }
    }
    final blockingList = <String>[];
    if (blocking != null) {
      const labels = {
        'courses': 'دورة/دورات',
        'certificates': 'شهادة',
        'payment_orders': 'أمر دفع/اشتراك',
        'payout_requests': 'طلب سحب أرباح',
        'wallet_transactions': 'معاملة مالية',
        'library_purchases': 'شراء محتوى',
        'live_sessions_as_instructor': 'جلسة مباشرة',
      };
      blocking.forEach((k, v) {
        if (k == 'has_instructor_wallet' && v == true) {
          blockingList.add('محفظة أرباح');
        } else if (v is num && v.toInt() > 0 && labels.containsKey(k)) {
          blockingList.add('${v.toInt()} ${labels[k]}');
        }
      });
    }

    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 12, top: 8, left: 16, right: 16),
      child: _busy
          ? const SizedBox(height: 200, child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(), SizedBox(height: 12), Text('جاري التنفيذ...')])))
          : SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // Handle
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              Row(children: [
                CircleAvatar(radius: 24, backgroundColor: LamhahColors.softBlue, child: Icon(role == 'instructor' ? Icons.co_present_rounded : Icons.school_rounded, color: LamhahColors.navy)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('${(user['email'] ?? '').toString()} • ${role == 'instructor' ? 'مدرب' : 'طالب'}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ])),
              ]),
              const SizedBox(height: 16),
              const Divider(),

              // Dependencies report
              if (_depsError != null)
                Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('تعذر فحص البيانات المرتبطة: $_depsError', style: const TextStyle(color: Colors.red, fontSize: 12)))
              else if (_deps == null)
                const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Center(child: CircularProgressIndicator()))
              else ...[
                if (blockingList.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.orange.shade200)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800, size: 20),
                        const SizedBox(width: 8),
                        Text('بيانات مرتبطة بهذا الحساب', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange.shade900)),
                      ]),
                      const SizedBox(height: 8),
                      ...blockingList.map((b) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(children: [
                          Icon(Icons.circle, size: 6, color: Colors.orange.shade800),
                          const SizedBox(width: 8),
                          Expanded(child: Text(b, style: TextStyle(fontSize: 12.5, color: Colors.orange.shade900))),
                        ]),
                      )),
                      const SizedBox(height: 6),
                      Text('لا يمكن الحذف النهائي لهذا الحساب حالياً. استخدم الأرشفة أو نقل الملكية.', style: TextStyle(fontSize: 11, color: Colors.orange.shade800, fontStyle: FontStyle.italic)),
                    ]),
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.green.shade200)),
                    child: Row(children: [
                      Icon(Icons.check_circle_rounded, color: Colors.green.shade700, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(
                        role == 'instructor'
                            ? 'لا توجد بيانات حرجة تمنع الحذف النهائي (لا دورات، لا مدفوعات).'
                            : 'لا توجد بيانات حرجة تمنع الحذف النهائي (لا شهادات، لا مدفوعات).',
                        style: TextStyle(fontSize: 12, color: Colors.green.shade800),
                      )),
                    ]),
                  ),
                  const SizedBox(height: 12),
                ],
              ],

              // Actions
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
                  sublabel: 'إلغاء الإيقاف/الحظر/الأرشفة والسماح بتسجيل الدخول',
                  onPressed: () => _run('reactivate', () async {
                    final reasonCtrl = await _askReason('سبب إعادة التفعيل (اختياري)');
                    if (reasonCtrl == null) return null;
                    await _supabase.rpc('admin_reactivate_user', params: {'p_user_id': user['id'], 'p_reason': reasonCtrl.isEmpty ? null : reasonCtrl});
                    return {'success': true};
                  }),
                  color: Colors.green,
                ),
              if (status != 'suspended')
                _actionButton(
                  icon: Icons.pause_circle_outline_rounded,
                  label: 'تعطيل الحساب (مؤقت)',
                  sublabel: 'يمنع تسجيل الدخول مؤقتاً دون حذف أي بيانات',
                  onPressed: () => _run('suspend', () async {
                    final reason = await _askReason('سبب التعطيل (اختياري)');
                    if (reason == null) return null;
                    await _supabase.rpc('admin_set_user_status', params: {'p_user_id': user['id'], 'p_status': 'suspended', 'p_reason': reason.isEmpty ? null : reason});
                    return {'success': true};
                  }),
                  color: Colors.orange,
                ),
              if (status != 'banned')
                _actionButton(
                  icon: Icons.block_rounded,
                  label: 'حظر الحساب نهائياً',
                  sublabel: 'يمنع تسجيل الدخول نهائياً',
                  onPressed: () => _run('ban', () async {
                    final ok = await confirmDeleteDialog(context, 'تأكيد حظر الحساب', 'سيتم منع "$name" من تسجيل الدخول نهائياً. البيانات ستبقى محفوظة.');
                    if (!ok) return null;
                    final reason = await _askReason('سبب الحظر (اختياري)');
                    if (reason == null) return null;
                    await _supabase.rpc('admin_set_user_status', params: {'p_user_id': user['id'], 'p_status': 'banned', 'p_reason': reason.isEmpty ? null : reason});
                    return {'success': true};
                  }),
                  color: Colors.red,
                ),
              if (status != 'archived')
                _actionButton(
                  icon: Icons.inventory_2_rounded,
                  label: 'أرشفة الحساب',
                  sublabel: role == 'instructor'
                      ? 'يُبقي الدورات والسجلات، يُخفي الهوية ويمنع تسجيل الدخول'
                      : 'يُبقي الشهادات والمدفوعات والسجلات، يُخفي الهوية',
                  onPressed: () => _run('archive', () async {
                    final ok = await confirmDeleteDialog(context, 'تأكيد أرشفة الحساب',
                      'سيتم تعطيل الحساب وإخفاء بيانات الهوية (الاسم، الهاتف، الصورة) مع الإبقاء على جميع الدورات والسجلات التعليمية والمالية.\n\nلن يتم حذف أي بيانات.');
                    if (!ok) return null;
                    final reason = await _askReason('سبب الأرشفة (اختياري)');
                    if (reason == null) return null;
                    await _supabase.rpc('admin_archive_user', params: {'p_user_id': user['id'], 'p_reason': reason.isEmpty ? null : reason});
                    return {'success': true};
                  }),
                  color: Colors.blueGrey,
                ),
              if (role == 'instructor' && blockingCourseCount > 0)
                _actionButton(
                  icon: Icons.swap_horiz_rounded,
                  label: 'نقل الدورات إلى مدرب آخر',
                  sublabel: 'يجب نقل الدورات أو أرشفة الحساب قبل الحذف النهائي',
                  onPressed: () => _run('transfer', () => _transferCoursesFlow(user)),
                  color: Colors.deepPurple,
                ),
              const Divider(height: 24),
              _actionButton(
                icon: Icons.delete_forever_rounded,
                label: 'حذف نهائي',
                sublabel: hasBlockers
                    ? '⚠️ غير متاح حالياً — راجع البيانات المرتبطة أعلاه'
                    : 'حذف الحساب وجميع بياناته الشخصية (لا يمكن التراجع)',
                onPressed: hasBlockers ? null : () => _run('hard_delete', () async {
                    final ok = await confirmDeleteDialog(context, 'تحذير — حذف نهائي',
                      'أنت على وشك حذف الحساب "$name" نهائياً.\n\nسيتم حذف: الرسائل، الإشعارات، التقدم، المفضلات، سجل الدردشة الذكي.\n\nلن يتم حذف الدورات أو الشهادات أو المدفوعات (تم التحقق من خلو الحساب منها).\n\nلا يمكن التراجع عن هذه العملية.');
                    if (!ok) return null;
                    // Double confirm
                    final confirm2 = await confirmDeleteDialog(context, 'تأكيد نهائي', 'اكتب تأكيداً نهائياً بأنك تريد حذف هذا الحساب بشكل دائم.');
                    if (!confirm2) return null;
                    await _supabase.rpc('admin_hard_delete_user', params: {'p_user_id': user['id'], 'p_confirm': true});
                    return {'success': true};
                  }),
                color: Colors.red,
                isDanger: true,
              ),
              const SizedBox(height: 16),
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إغلاق')),
            ])),
    );
  }

  Future<Map<String, dynamic>?> _transferCoursesFlow(Map<String, dynamic> user) async {
    // Pick target instructor
    List<Map<String, dynamic>> instructors = [];
    try {
      final rows = await _supabase.rpc('admin_list_users');
      instructors = List<Map<String, dynamic>>.from(
        (rows as List).where((r) {
          final m = Map<String, dynamic>.from(r as Map);
          return m['role'] == 'instructor' && m['account_status'] == 'active' && m['id'] != user['id'];
        }).map((r) => Map<String, dynamic>.from(r as Map)),
      );
    } catch (_) {
      instructors = [];
    }

    if (!mounted) return null;
    if (instructors.isEmpty) {
      showMessage(context, 'لا يوجد مدربون نشطون آخرون لنقل الدورات إليهم.', isError: true);
      return null;
    }

    final target = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('اختر المدرب المستلم'),
        children: instructors.map<Widget>((i) => SimpleDialogOption(
          onPressed: () => Navigator.pop(ctx, Map<String, dynamic>.from(i)),
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('${i['full_name']} (${i['email'] ?? ''})')),
        )).toList(),
      ),
    );
    if (target == null) return null;

    int count = 0;
    final deps = _deps;
    if (deps != null) {
      final bc = deps['blocking_critical'];
      if (bc is Map) {
        final c = bc['courses'];
        if (c is num) count = c.toInt();
      }
    }
    final ok = await confirmDeleteDialog(context, 'تأكيد نقل الدورات',
      'سيتم نقل $count دورة/دورات من "${user['full_name']}" إلى "${target['full_name']}".\n\nبعد النقل يمكنك أرشفة أو حذف حساب المدرب الأصلي.');
    if (!ok) return null;

    final reason = await _askReason('سبب النقل (اختياري)');
    if (reason == null) return null;

    await _supabase.rpc('admin_transfer_instructor_courses', params: {
      'p_from_instructor': user['id'],
      'p_to_instructor': target['id'],
      'p_reason': reason.isEmpty ? null : reason,
    });
    await _loadDeps(); // refresh dependency counts after transfer
    return {'success': true, 'courses_transferred': count};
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

  Widget _actionButton({required IconData icon, required String label, String? sublabel, required VoidCallback? onPressed, Color color = Colors.black87, bool isDanger = false}) {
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
