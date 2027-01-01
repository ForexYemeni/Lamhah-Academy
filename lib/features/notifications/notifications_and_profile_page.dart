import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../../core/translation_and_settings_service.dart';
import '../certificates/admin_certificate_settings_page.dart';
import '../certificates/digital_signature_pad_card.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static final Map<String, List<Map<String, dynamic>>> _notifCache = {};

  bool loading = true;
  List<Map<String, dynamic>> notifications = [];

  @override
  void initState() {
    super.initState();
    final uid = supabase.auth.currentUser?.id;
    final cached = uid != null ? _notifCache[uid] : null;
    if (cached != null) {
      notifications = List<Map<String, dynamic>>.from(cached);
      loading = false;
    }
    loadNotifications(silent: cached != null);
  }

  Future<void> loadNotifications({bool silent = false}) async {
    if (!silent && mounted) setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      final rows = await supabase
          .from('notifications')
          .select('*')
          .eq('recipient_id', uid)
          .order('created_at', ascending: false)
          .limit(60);

      final list = List<Map<String, dynamic>>.from(rows);
      _notifCache[uid] = list;
      if (!mounted) return;
      setState(() {
        notifications = list;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      if (!silent) {
        showMessage(context, 'تعذر تحميل الإشعارات', isError: true);
      }
    }
  }

  Future<void> markAllRead() async {
    try {
      final uid = supabase.auth.currentUser!.id;
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('recipient_id', uid)
          .eq('is_read', false);
      await loadNotifications();
    } catch (_) {}
  }

  Future<void> markOneRead(Map<String, dynamic> item) async {
    if (item['is_read'] == true) return;
    try {
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', item['id'].toString());
      if (mounted) {
        setState(() {
          item['is_read'] = true;
        });
      }
    } catch (_) {}
  }

  Future<void> deleteOne(Map<String, dynamic> item) async {
    final id = item['id']?.toString();
    if (id == null || id.isEmpty) return;
    try {
      await supabase.from('notifications').delete().eq('id', id);
      if (!mounted) return;
      setState(() {
        notifications.removeWhere((n) => n['id']?.toString() == id);
      });
      showMessage(context, 'تم حذف الإشعار');
    } catch (_) {
      if (!mounted) return;
      showMessage(context, 'تعذر حذف الإشعار', isError: true);
    }
  }

  Future<void> deleteAll() async {
    if (notifications.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف جميع الإشعارات'),
          content: const Text('هل أنت متأكد من حذف جميع الإشعارات نهائياً؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف الكل'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    try {
      final uid = supabase.auth.currentUser!.id;
      await supabase.from('notifications').delete().eq('recipient_id', uid);
      if (!mounted) return;
      setState(() => notifications.clear());
      showMessage(context, 'تم حذف جميع الإشعارات بنجاح');
    } catch (_) {
      if (!mounted) return;
      showMessage(context, 'تعذر حذف الإشعارات', isError: true);
    }
  }

  Future<void> _openNotificationDetail(Map<String, dynamic> item) async {
    await markOneRead(item);
    if (!mounted) return;
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationDetailPage(
          notification: Map<String, dynamic>.from(item),
          onDelete: () async {
            await supabase
                .from('notifications')
                .delete()
                .eq('id', item['id'].toString());
          },
        ),
      ),
    );
    if (deleted == true && mounted) {
      setState(() {
        notifications.removeWhere(
            (n) => n['id']?.toString() == item['id']?.toString());
      });
      showMessage(context, 'تم حذف الإشعار');
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount =
        notifications.where((n) => n['is_read'] != true).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          if (unreadCount > 0)
            IconButton(
              tooltip: 'تحديد الكل كمقروء',
              onPressed: markAllRead,
              icon: const Icon(Icons.done_all_rounded),
            ),
          if (notifications.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: TextButton.icon(
                onPressed: deleteAll,
                style: TextButton.styleFrom(
                  backgroundColor: Colors.red.shade600.withOpacity(0.9),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                icon: const Icon(Icons.delete_sweep_rounded, size: 18),
                label: const Text(
                  'حذف الكل',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadNotifications,
              child: notifications.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 120),
                        Icon(
                          Icons.notifications_none_rounded,
                          size: 60,
                          color: Colors.black26,
                        ),
                        SizedBox(height: 12),
                        Center(child: Text('لا توجد إشعارات حتى الآن')),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: notifications.length,
                      itemBuilder: (context, index) {
                        final item = notifications[index];
                        final isRead = item['is_read'] == true;
                        final body = (item['body'] ?? '').toString();

                        return Card(
                          color: isRead
                              ? Colors.white
                              : const Color(0xFFF0F6FF),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            onTap: () => _openNotificationDetail(item),
                            leading: CircleAvatar(
                              backgroundColor: isRead
                                  ? LamhahColors.softBlue
                                  : LamhahColors.navy,
                              child: Icon(
                                Icons.notifications,
                                color: isRead ? LamhahColors.navy : Colors.white,
                              ),
                            ),
                            title: Text(
                              item['title'].toString(),
                              style: TextStyle(
                                fontWeight: isRead
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'حذف الإشعار',
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.red.shade400,
                                size: 22,
                              ),
                              onPressed: () => deleteOne(item),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (body.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  formatDateAr(item['created_at']),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.black45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}

class NotificationDetailPage extends StatefulWidget {
  final Map<String, dynamic> notification;
  final Future<void> Function() onDelete;

  const NotificationDetailPage({
    super.key,
    required this.notification,
    required this.onDelete,
  });

  @override
  State<NotificationDetailPage> createState() => _NotificationDetailPageState();
}

class _NotificationDetailPageState extends State<NotificationDetailPage> {
  bool _deleting = false;

  Future<void> _handleDelete() async {
    if (_deleting) return;
    setState(() => _deleting = true);
    try {
      await widget.onDelete();
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      showMessage(context, 'تعذر حذف الإشعار', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.notification['title'] ?? 'إشعار').toString();
    final body = (widget.notification['body'] ?? '').toString();
    final createdAt = formatDateAr(widget.notification['created_at']);
    final type = (widget.notification['type'] ?? 'general').toString();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          title: const Text('تفاصيل الإشعار'),
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              tooltip: 'حذف الإشعار',
              onPressed: _deleting ? null : _handleDelete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [LamhahColors.navy, Color(0xFF1D4F8C)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: LamhahColors.gold.withValues(alpha: 0.6),
                  width: 1.3,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_active_rounded,
                          color: LamhahColors.gold,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              createdAt,
                              style: const TextStyle(
                                color: Color(0xFFCFE2FF),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE3EAF4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'نص الإشعار',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.black45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    body.isNotEmpty ? body : title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      height: 1.7,
                      color: LamhahColors.navy,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.label_outline_rounded,
                          size: 17, color: Colors.black45),
                      const SizedBox(width: 6),
                      Text(
                        'التصنيف: $type',
                        style: const TextStyle(
                            fontSize: 12.5, color: Colors.black54),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      side: BorderSide(color: Colors.red.shade300),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _deleting ? null : _handleDelete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(_deleting ? 'جاري الحذف...' : 'حذف الإشعار'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: LamhahColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context, false),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('العودة للإشعارات'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileSettingsPage extends StatefulWidget {
  final Map<String, dynamic> initialProfile;

  const ProfileSettingsPage({super.key, required this.initialProfile});

  @override
  State<ProfileSettingsPage> createState() => _ProfileSettingsPageState();
}

class _ProfileSettingsPageState extends State<ProfileSettingsPage> {
  late final TextEditingController nameController;
  late final TextEditingController phoneController;
  final newPasswordController = TextEditingController();
  bool saving = false;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(
      text: (widget.initialProfile['full_name'] ?? '').toString(),
    );
    phoneController = TextEditingController(
      text: (widget.initialProfile['phone'] ?? '').toString(),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    newPasswordController.dispose();
    super.dispose();
  }

  Future<void> saveProfile() async {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      showMessage(context, 'الاسم الكامل مطلوب', isError: true);
      return;
    }

    setState(() => saving = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      await supabase.from('profiles').update({
        'full_name': name,
        'phone': phoneController.text.trim().isEmpty
            ? null
            : phoneController.text.trim(),
      }).eq('id', uid);

      final newPass = newPasswordController.text;
      if (newPass.isNotEmpty) {
        if (newPass.length < 6) {
          throw Exception('كلمة المرور الجديدة يجب ألا تقل عن 6 أحرف');
        }
        await supabase.auth.updateUser(
          UserAttributes(password: newPass),
        );
        newPasswordController.clear();
      }

      if (!mounted) return;
      showMessage(context, 'تم حفظ بيانات الحساب بنجاح');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        showMessage(
          context,
          e.toString().replaceFirst('Exception: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = supabase.auth.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('إعدادات الحساب')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CircleAvatar(
                      radius: 34,
                      backgroundColor: LamhahColors.softBlue,
                      child: Icon(
                        Icons.person,
                        size: 38,
                        color: LamhahColors.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      email,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 22),
                    TextField(
                      controller: nameController,
                      decoration: appInput('الاسم الكامل', Icons.person_outline),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: appInput('رقم الهاتف', Icons.phone_outlined),
                    ),
                    const Divider(height: 30),
                    TextField(
                      controller: newPasswordController,
                      obscureText: true,
                      decoration: appInput(
                        'كلمة مرور جديدة (اختياري)',
                        Icons.lock_reset,
                        hint: 'اتركه فارغاً إذا لا تريد تغييرها',
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: LamhahColors.navy,
                        ),
                        onPressed: saving ? null : saveProfile,
                        child: Text(saving ? 'جاري الحفظ...' : 'حفظ التغييرات'),
                      ),
                    ),
                    if (['admin', 'super_admin', 'instructor']
                        .contains((widget.initialProfile['role'] ?? '').toString())) ...[
                      const SizedBox(height: 22),
                      DigitalSignaturePadCard(
                        initialSignatureUrl:
                            widget.initialProfile['signature_url']?.toString(),
                        roleLabel: (widget.initialProfile['role'] ?? '') == 'instructor'
                            ? 'المسؤول التدريبي • Course Instructor'
                            : 'مدير الأكاديمية • Academy Director',
                      ),
                    ],
                    if (['admin', 'super_admin']
                        .contains((widget.initialProfile['role'] ?? '').toString())) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 54,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF6E0D19),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AdminCertificateSettingsPage(),
                            ),
                          ),
                          icon: const Icon(Icons.workspace_premium_rounded,
                              color: Color(0xFFF3D58D)),
                          label: const Text(
                            'إدارة الشهادات وتفعيل نظام الترجمة (عربي / EN)',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                          ),
                        ),
                      ),
                    ],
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
