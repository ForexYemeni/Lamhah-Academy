import 'package:flutter/material.dart';
import '../../core/app_core.dart';

class TelegramChannelsAdminPage extends StatefulWidget {
  const TelegramChannelsAdminPage({super.key});

  @override
  State<TelegramChannelsAdminPage> createState() =>
      _TelegramChannelsAdminPageState();
}

class _TelegramChannelsAdminPageState extends State<TelegramChannelsAdminPage> {
  static const int maxChannels = 100;
  bool loading = true;
  List<Map<String, dynamic>> channels = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final rows = await supabase
          .from('telegram_storage_channels')
          .select('*')
          .order('created_at', ascending: true);
      if (!mounted) return;
      setState(() {
        channels = List<Map<String, dynamic>>.from(rows as List);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل القنوات: $e', isError: true);
    }
  }

  String _fmtBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  Future<bool> _verifyAdminPassword(String actionTitle) async {
    final pwdCtrl = TextEditingController();
    final email = supabase.auth.currentUser?.email ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(actionTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'لأمان ملفات الأكاديمية، أدخل كلمة مرور حساب الإدارة للتأكيد:',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pwdCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'كلمة مرور الإدارة',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: () async {
                final pwd = pwdCtrl.text.trim();
                if (pwd.isEmpty || email.isEmpty) return;
                try {
                  await supabase.auth.signInWithPassword(
                    email: email,
                    password: pwd,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (_) {
                  if (ctx.mounted) {
                    showMessage(ctx, 'كلمة المرور غير صحيحة', isError: true);
                  }
                }
              },
              child: const Text('تأكيد'),
            ),
          ],
        ),
      ),
    );
    return ok == true;
  }

  Future<void> _addChannel() async {
    if (channels.length >= maxChannels) {
      showMessage(
        context,
        'وصلت إلى الحد الأقصى ($maxChannels قناة وبوت).',
        isError: true,
      );
      return;
    }

    final labelCtrl = TextEditingController(
      text: 'قناة التخزين #${channels.length + 1}',
    );
    final channelIdCtrl = TextEditingController();
    final tokenCtrl = TextEditingController();
    bool activateNow = true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('إضافة قناة وبوت تيليجرام جديد'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: labelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم القناة (للتعريف)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: channelIdCtrl,
                    decoration: const InputDecoration(
                      labelText: 'معرّف القناة (Channel ID)',
                      hintText: 'مثال: -1005863609628',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: tokenCtrl,
                    decoration: const InputDecoration(
                      labelText: 'توكن البوت (Bot Token)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: activateNow,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'تفعيلها فوراً للرفع الجديد (مع إبقاء القنوات السابقة محفوظة)',
                      style: TextStyle(fontSize: 12),
                    ),
                    onChanged: (v) => setS(() => activateNow = v == true),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                onPressed: () async {
                  final lbl = labelCtrl.text.trim();
                  final cid = channelIdCtrl.text.trim();
                  final tok = tokenCtrl.text.trim();
                  if (lbl.isEmpty || cid.isEmpty || tok.isEmpty) {
                    showMessage(ctx, 'يرجى تعبئة جميع الحقول', isError: true);
                    return;
                  }
                  try {
                    if (activateNow) {
                      await supabase
                          .from('telegram_storage_channels')
                          .update({'is_active': false})
                          .eq('is_active', true);
                    }
                    await supabase.from('telegram_storage_channels').insert({
                      'label': lbl,
                      'channel_id': cid,
                      'bot_token': tok,
                      'is_active': activateNow,
                      'is_locked': false,
                      'created_by': supabase.auth.currentUser?.id,
                    });
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } catch (e) {
                    if (ctx.mounted) {
                      showMessage(ctx, 'تعذر الإضافة: $e', isError: true);
                    }
                  }
                },
                child: const Text('حفظ القناة'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true) {
      showMessage(context, 'تمت إضافة القناة بنجاح!');
      await _load();
    }
  }

  Future<void> _activateChannel(Map<String, dynamic> ch) async {
    if (ch['is_locked'] == true) {
      showMessage(
        context,
        'هذه القناة مقفلة لحماية ملفاتها. قم بإضافة قناة جديدة أو فك القفل أولاً.',
        isError: true,
      );
      return;
    }
    try {
      await supabase
          .from('telegram_storage_channels')
          .update({'is_active': false})
          .eq('is_active', true);
      await supabase
          .from('telegram_storage_channels')
          .update({'is_active': true})
          .eq('id', ch['id'].toString());
      showMessage(context, 'تم تفعيل «${ch['label']}» للرفع الجديد');
      await _load();
    } catch (e) {
      showMessage(context, 'تعذر التفعيل: $e', isError: true);
    }
  }

  Future<void> _toggleLock(Map<String, dynamic> ch) async {
    final currentlyLocked = ch['is_locked'] == true;
    final nextLocked = !currentlyLocked;
    try {
      await supabase.from('telegram_storage_channels').update({
        'is_locked': nextLocked,
        if (nextLocked) 'is_active': false,
      }).eq('id', ch['id'].toString());
      showMessage(
        context,
        nextLocked
            ? 'تم قفل «${ch['label']}» — جميع ملفاتها محفوظة وتعمل 100% دون فقدان!'
            : 'تم فتح القفل عن «${ch['label']}»',
      );
      await _load();
    } catch (e) {
      showMessage(context, 'تعذر تحديث الحالة: $e', isError: true);
    }
  }

  Future<void> _deleteChannel(Map<String, dynamic> ch) async {
    final confirmed = await _verifyAdminPassword(
      'حذف نهائي للقناة «${ch['label']}»',
    );
    if (!confirmed) return;
    try {
      await supabase
          .from('telegram_storage_channels')
          .delete()
          .eq('id', ch['id'].toString());
      showMessage(context, 'تم حذف القناة نهائياً');
      await _load();
    } catch (e) {
      showMessage(context, 'تعذر الحذف: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('سحابة قنوات وبوتات تيليجرام'),
          actions: [
            IconButton(
              tooltip: 'تحديث',
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
          onPressed: _addChannel,
          icon: const Icon(Icons.add_rounded),
          label: Text('إضافة قناة وبوت (${channels.length}/$maxChannels)'),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F4FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: LamhahColors.navy.withOpacity(0.18),
                      ),
                    ),
                    child: const Text(
                      'يمكنك إضافة حتى 100 قناة وبوت تيليجرام. عند قفل أي قناة يتوقف الرفع الجديد عليها تلقائياً وتبقى جميع الملفات المرفوعة فيها سابقاً تعمل للطلاب 100% دون أي فقدان.',
                      style: TextStyle(fontSize: 12.5, height: 1.5),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...channels.map((ch) {
                    final isActive = ch['is_active'] == true;
                    final isLocked = ch['is_locked'] == true;
                    final filesCount = (ch['files_count'] as num?)?.toInt() ?? 0;
                    final totalBytes = (ch['total_bytes'] as num?)?.toInt() ?? 0;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: isActive
                              ? Colors.green.shade600
                              : isLocked
                                  ? Colors.orange.shade400
                                  : Colors.black12,
                          width: isActive ? 1.8 : 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isLocked
                                      ? Icons.lock_rounded
                                      : isActive
                                          ? Icons.cloud_done_rounded
                                          : Icons.cloud_queue_rounded,
                                  color: isLocked
                                      ? Colors.orange.shade700
                                      : isActive
                                          ? Colors.green.shade700
                                          : LamhahColors.navy,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    ch['label'].toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isLocked
                                        ? Colors.orange.shade100
                                        : isActive
                                            ? Colors.green.shade100
                                            : Colors.grey.shade200,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    isLocked
                                        ? 'مقفلة (محفوظة)'
                                        : isActive
                                            ? 'نشطة للرفع'
                                            : 'احتياطية',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: isLocked
                                          ? Colors.orange.shade900
                                          : isActive
                                              ? Colors.green.shade900
                                              : Colors.black87,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'معرّف القناة: ${ch['channel_id']}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                            Text(
                              'الملفات: $filesCount ملف  •  الحجم: ${_fmtBytes(totalBytes)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black87,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (!isActive && !isLocked)
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.green.shade700,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                    ),
                                    onPressed: () => _activateChannel(ch),
                                    icon: const Icon(Icons.check_circle_outline, size: 16),
                                    label: const Text('تفعيل للرفع', style: TextStyle(fontSize: 12)),
                                  ),
                                OutlinedButton.icon(
                                  onPressed: () => _toggleLock(ch),
                                  icon: Icon(
                                    isLocked ? Icons.lock_open_rounded : Icons.lock_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    isLocked ? 'فتح القفل' : 'قفل القناة (حفظ الملفات)',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.red.shade700,
                                  ),
                                  onPressed: () => _deleteChannel(ch),
                                  icon: const Icon(Icons.delete_forever_rounded, size: 18),
                                  label: const Text('حذف نهائي', style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }
}
