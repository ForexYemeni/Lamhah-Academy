import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  bool loading = true;
  List<Map<String, dynamic>> notifications = [];

  @override
  void initState() {
    super.initState();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      final rows = await supabase
          .from('notifications')
          .select('*')
          .eq('recipient_id', uid)
          .order('created_at', ascending: false)
          .limit(60);

      if (!mounted) return;
      setState(() {
        notifications = List<Map<String, dynamic>>.from(rows);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل الإشعارات', isError: true);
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
      await loadNotifications();
    } catch (_) {}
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
            TextButton.icon(
              onPressed: markAllRead,
              icon: const Icon(Icons.done_all, size: 18),
              label: const Text('تحديد الكل كمقروء'),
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
                            onTap: () => markOneRead(item),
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
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (body.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(body),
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
