import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../../core/perf_cache.dart';

// ======================================================
// LAMHAH LIVE — الجلسات المباشرة
// Default: OFF (system_toggles.live_enabled).
// No fake streaming: join links come from a real provider
// configured by admin (Jitsi / custom URL template).
// ======================================================

class LiveSessionsPage extends StatefulWidget {
  const LiveSessionsPage({super.key});

  @override
  State<LiveSessionsPage> createState() => _LiveSessionsPageState();
}

class _LiveSessionsPageState extends State<LiveSessionsPage> {
  bool loading = true;
  List<Map<String, dynamic>> sessions = [];
  Set<String> myRegistrations = {};
  Map<String, String> instructorNames = {};
  bool isAdmin = false;

  @override
  void initState() {
    super.initState();
    loadSessions();
  }

  Future<void> loadSessions() async {
    final uid = supabase.auth.currentUser?.id;
    LamhahPerfCache.instance.ensureAuthBound(supabase);
    final cached = LamhahPerfCache.instance.get<Map<String, dynamic>>('live_sessions', uid: uid);
    if (cached != null) {
      setState(() {
        isAdmin = (cached['isAdmin'] as bool?) ?? false;
        sessions = List<Map<String, dynamic>>.from(cached['sessions'] as List);
        instructorNames = Map<String, String>.from(cached['names'] as Map);
        myRegistrations = Set<String>.from(cached['regs'] as Set);
        loading = false;
      });
    } else {
      setState(() => loading = true);
    }

    try {
      bool adminFlag = isAdmin;
      List<Map<String, dynamic>> list = [];
      final regs = <String>{};

      await Future.wait([
        if (uid != null)
          () async {
            try {
              final prof = await supabase.from('profiles').select('role').eq('id', uid).maybeSingle();
              adminFlag = prof?['role'] == 'admin';
            } catch (_) {}
          }(),
        () async {
          final rows = await supabase
              .from('live_sessions')
              .select('*, courses(title)')
              .eq('approval_status', 'approved')
              .neq('status', 'cancelled')
              .order('starts_at');
          list = List<Map<String, dynamic>>.from(rows);
        }(),
        if (uid != null)
          () async {
            try {
              final rRows = await supabase
                  .from('live_registrations')
                  .select('session_id')
                  .eq('student_id', uid)
                  .eq('status', 'registered');
              regs.addAll((rRows as List).map((e) => e['session_id'].toString()));
            } catch (_) {}
          }(),
      ]);

      // Render sessions immediately
      if (!mounted) return;
      setState(() {
        isAdmin = adminFlag;
        sessions = list;
        myRegistrations = regs;
        loading = false;
      });

      final ids = list.where((s) => s['instructor_id'] != null).map((s) => s['instructor_id'].toString()).toSet().toList();
      final names = <String, String>{};
      if (ids.isNotEmpty) {
        try {
          final pRows = await supabase.rpc('get_public_profiles', params: {'p_ids': ids});
          if (pRows is List) {
            for (final p in pRows) {
              names[p['id'].toString()] = (p['full_name'] ?? 'مدرّب').toString();
            }
          }
        } catch (_) {}
      }

      LamhahPerfCache.instance.set(
        'live_sessions',
        {'isAdmin': adminFlag, 'sessions': list, 'names': names, 'regs': regs},
        uid: uid,
      );

      if (!mounted) return;
      setState(() {
        instructorNames = names;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> register(Map<String, dynamic> s) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      showMessage(context, 'سجّل الدخول أولاً', isError: true);
      return;
    }
    try {
      await supabase.from('live_registrations').insert({
        'session_id': s['id'].toString(),
        'student_id': uid,
      });
      if (!mounted) return;
      showMessage(context, 'تم التسجيل المسبق في الجلسة ✓');
      loadSessions();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  Future<void> joinSession(Map<String, dynamic> s) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    // Build the real join URL from the admin-configured provider + template
    var joinUrl = (s['join_url'] ?? '').toString().trim();
    if (joinUrl.isEmpty) {
      try {
        final ps = await supabase
            .from('platform_settings')
            .select('live_provider, live_join_url_template')
            .eq('id', 1)
            .maybeSingle();
        final template = (ps?['live_join_url_template'] ?? '').toString().trim();
        if (template.isNotEmpty) {
          // Normalize: ensure trailing separator before appending session slug
          final sep = template.contains('/') ? (template.endsWith('/') ? '' : '/') : '-';
          final sessionSlug =
              'lamhah-${s['id'].toString().replaceAll('-', '').substring(0, 12)}';
          joinUrl = '$template$sep$sessionSlug';
        }
      } catch (_) {}
    }
    if (joinUrl.isEmpty) {
      if (!mounted) return;
      showMessage(context, 'لم يتم إعداد رابط البث لهذه الجلسة بعد من مزود الخدمة.', isError: true);
      return;
    }
    // Record attendance (server-side, idempotent via PK)
    try {
      await supabase.from('live_attendance').insert({
        'session_id': s['id'].toString(),
        'student_id': uid,
      });
    } catch (_) {}
    await openExternalLink(context, joinUrl);
  }

  Future<void> rateSession(Map<String, dynamic> s) async {
    final uid = supabase.auth.currentUser!.id;
    int rating = 5;
    final commentCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('تقييم الجلسة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    onPressed: () => setDlg(() => rating = star),
                    icon: Icon(
                      star <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                      color: Colors.amber,
                      size: 34,
                    ),
                  );
                }),
              ),
              TextField(controller: commentCtrl, maxLines: 2, decoration: appInput('تعليق (اختياري)', Icons.comment_outlined)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ التقييم'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    try {
      await supabase.from('live_ratings').upsert({
        'session_id': s['id'].toString(),
        'student_id': uid,
        'rating': rating,
        'comment': commentCtrl.text.trim(),
      }, onConflict: 'session_id,student_id');
      if (mounted) showMessage(context, 'شكراً لتقييمك ✓');
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  String _statusLabel(String? st) => switch (st) {
        'live' => 'مباشرة الآن',
        'completed' => 'مكتملة',
        'cancelled' => 'ملغاة',
        _ => 'مجدولة',
      };

  Color _statusColor(String? st) => switch (st) {
        'live' => Colors.red,
        'completed' => Colors.green,
        'cancelled' => Colors.grey,
        _ => LamhahColors.blue,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الجلسات المباشرة'),
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: 'إدارة الجلسات',
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveAdminPage())),
              icon: const Icon(Icons.admin_panel_settings_rounded),
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadSessions,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7F1D1D), Color(0xFFB91C1C), Color(0xFFDC2626)],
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
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.live_tv_rounded, color: Colors.white, size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'لمحة لايف — جلسات تفاعلية مباشرة',
                                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'سجّل مسبقاً، احضر مباشرة، قيّم الجلسة وتابع التسجيل',
                                style: TextStyle(color: Colors.white70, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (sessions.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: Text('لا توجد جلسات مجدولة حالياً.')),
                      ),
                    ),
                  ...sessions.map((s) {
                    final sid = s['id'].toString();
                    final registered = myRegistrations.contains(sid);
                    final status = s['status'].toString();
                    final courseTitle = ((s['courses'] as Map?)?['title'] ?? '').toString();
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    s['title'].toString(),
                                    style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: LamhahColors.navy),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: _statusColor(status).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _statusLabel(status),
                                    style: TextStyle(color: _statusColor(status), fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'مع المدرّب: ${(s['instructor_id'] != null ? instructorNames[s['instructor_id'].toString()] : null) ?? 'مدرّب الأكاديمية'}',
                              style: const TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _metaChip(Icons.calendar_month_rounded, formatDateAr(s['starts_at'])),
                                _metaChip(Icons.schedule_rounded, '${s['duration_minutes']} دقيقة'),
                                _metaChip(Icons.event_seat_rounded, '${s['seats']} مقعد'),
                                if (courseTitle.isNotEmpty) _metaChip(Icons.video_library_rounded, courseTitle),
                                _metaChip(
                                  s['is_paid'] == true ? Icons.payments_rounded : Icons.card_giftcard_rounded,
                                  s['is_paid'] == true ? 'مدفوعة: ${s['price']} \$' : 'مجانية',
                                ),
                              ],
                            ),
                            if ((s['description'] ?? '').toString().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                s['description'].toString(),
                                style: const TextStyle(fontSize: 13.5, color: Colors.black54, height: 1.5),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                if (!registered && status != 'completed')
                                  Expanded(
                                    child: FilledButton.icon(
                                      style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                                      onPressed: () => register(s),
                                      icon: const Icon(Icons.app_registration_rounded),
                                      label: const Text('التسجيل المسبق'),
                                    ),
                                  ),
                                if (registered) ...[
                                  Expanded(
                                    child: FilledButton.icon(
                                      style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
                                      onPressed: status == 'live' || status == 'scheduled' ? () => joinSession(s) : null,
                                      icon: const Icon(Icons.play_circle_fill_rounded),
                                      label: Text(status == 'live' ? 'الانضمام الآن' : 'رابط الدخول'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () => rateSession(s),
                                    icon: const Icon(Icons.star_outline_rounded),
                                    label: const Text('تقييم'),
                                  ),
                                ],
                                if (status == 'completed' && (s['recording_url'] ?? '').toString().isNotEmpty)
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => openExternalLink(context, s['recording_url'].toString()),
                                      icon: const Icon(Icons.play_circle_outline_rounded),
                                      label: const Text('مشاهدة التسجيل'),
                                    ),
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

  Widget _metaChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: LamhahColors.softBlue,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: LamhahColors.navy),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: LamhahColors.navy)),
        ],
      ),
    );
  }
}

// ======================================================
// INSTRUCTOR: CREATE & MANAGE SESSIONS
// ======================================================

class InstructorLivePage extends StatefulWidget {
  const InstructorLivePage({super.key});

  @override
  State<InstructorLivePage> createState() => _InstructorLivePageState();
}

class _InstructorLivePageState extends State<InstructorLivePage> {
  bool loading = true;
  bool canCreate = false;
  List<Map<String, dynamic>> sessions = [];
  List<Map<String, dynamic>> courses = [];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      final perm = await supabase.from('live_permissions').select('can_create').eq('user_id', uid).maybeSingle();
      final sRows = await supabase
          .from('live_sessions')
          .select('*, courses(title)')
          .eq('instructor_id', uid)
          .order('starts_at', ascending: false);
      final cRows = await supabase.from('courses').select('id, title').eq('instructor_id', uid).eq('status', 'published');
      if (!mounted) return;
      setState(() {
        canCreate = perm?['can_create'] == true;
        sessions = List<Map<String, dynamic>>.from(sRows);
        courses = List<Map<String, dynamic>>.from(cRows);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> openSessionEditor({Map<String, dynamic>? session}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _LiveSessionEditorPage(session: session, courses: courses)),
    );
    if (saved == true) loadData();
  }

  Future<void> setStatus(Map<String, dynamic> s, String status) async {
    await supabase.from('live_sessions').update({'status': status}).eq('id', s['id'].toString());
    if (!mounted) return;
    showMessage(context, 'تم تحديث حالة الجلسة ✓');
    loadData();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading(label: 'جاري تجهيز الجلسات...');
    return Scaffold(
      appBar: AppBar(title: const Text('جلساتي المباشرة')),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => openSessionEditor(),
              backgroundColor: LamhahColors.navy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('جلسة جديدة'),
            )
          : null,
      body: !canCreate
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'لم يتم منحك صلاحية إنشاء الجلسات المباشرة بعد.\nتواصل مع إدارة الأكاديمية لتفعيل الصلاحية.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54, fontSize: 15),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  if (sessions.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: Text('لا توجد جلسات منشأة بعد.')),
                      ),
                    ),
                  ...sessions.map((s) {
                    final approval = s['approval_status'].toString();
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: approval == 'approved' ? Colors.green.withValues(alpha: 0.12) : Colors.orange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            approval == 'approved' ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
                            color: approval == 'approved' ? Colors.green : Colors.orange,
                          ),
                        ),
                        title: Text(s['title'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          '${formatDateAr(s['starts_at'])} • الحالة: ${s['status']} • الاعتماد: $approval',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') openSessionEditor(session: s);
                            if (v == 'live') setStatus(s, 'live');
                            if (v == 'complete') setStatus(s, 'completed');
                            if (v == 'cancel') setStatus(s, 'cancelled');
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('تعديل')),
                            PopupMenuItem(value: 'live', child: Text('بدء البث')),
                            PopupMenuItem(value: 'complete', child: Text('إنهاء الجلسة')),
                            PopupMenuItem(value: 'cancel', child: Text('إلغاء الجلسة')),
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

class _LiveSessionEditorPage extends StatefulWidget {
  final Map<String, dynamic>? session;
  final List<Map<String, dynamic>> courses;
  const _LiveSessionEditorPage({this.session, required this.courses});

  @override
  State<_LiveSessionEditorPage> createState() => _LiveSessionEditorPageState();
}

class _LiveSessionEditorPageState extends State<_LiveSessionEditorPage> {
  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final seatsCtrl = TextEditingController(text: '100');
  final priceCtrl = TextEditingController(text: '0');
  final durationCtrl = TextEditingController(text: '60');
  DateTime startsAt = DateTime.now().add(const Duration(days: 1));
  String? courseId;
  String audience = 'all';
  bool isPaid = false;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.session;
    if (s != null) {
      titleCtrl.text = (s['title'] ?? '').toString();
      descCtrl.text = (s['description'] ?? '').toString();
      seatsCtrl.text = (s['seats'] ?? 100).toString();
      priceCtrl.text = (s['price'] ?? 0).toString();
      durationCtrl.text = (s['duration_minutes'] ?? 60).toString();
      startsAt = DateTime.tryParse(s['starts_at'].toString())?.toLocal() ?? startsAt;
      courseId = s['course_id']?.toString();
      audience = (s['audience_type'] ?? 'all').toString();
      isPaid = s['is_paid'] == true;
    }
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    descCtrl.dispose();
    seatsCtrl.dispose();
    priceCtrl.dispose();
    durationCtrl.dispose();
    super.dispose();
  }

  Future<void> pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: startsAt,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(startsAt));
    if (time == null) return;
    setState(() => startsAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> save() async {
    if (titleCtrl.text.trim().isEmpty) {
      showMessage(context, 'أدخل عنوان الجلسة', isError: true);
      return;
    }
    setState(() => saving = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      final payload = {
        'title': titleCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'starts_at': startsAt.toUtc().toIso8601String(),
        'duration_minutes': int.tryParse(durationCtrl.text.trim()) ?? 60,
        'seats': int.tryParse(seatsCtrl.text.trim()) ?? 100,
        'audience_type': audience,
        'is_paid': isPaid,
        'price': isPaid ? (num.tryParse(priceCtrl.text.trim()) ?? 0) : 0,
        'course_id': courseId,
      };
      if (widget.session == null) {
        await supabase.from('live_sessions').insert({
          ...payload,
          'instructor_id': uid,
          'status': 'scheduled',
          'approval_status': 'pending',
        });
      } else {
        await supabase.from('live_sessions').update(payload).eq('id', widget.session!['id'].toString());
      }
      if (!mounted) return;
      showMessage(context, 'تم حفظ الجلسة (بانتظار اعتماد الإدارة) ✓');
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
      appBar: AppBar(title: Text(widget.session == null ? 'جلسة مباشرة جديدة' : 'تعديل الجلسة')),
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
                    TextField(controller: titleCtrl, decoration: appInput('عنوان الجلسة *', Icons.title)),
                    const SizedBox(height: 12),
                    TextField(controller: descCtrl, maxLines: 3, decoration: appInput('وصف الجلسة', Icons.description_outlined)),
                    const SizedBox(height: 12),
                    if (widget.courses.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: courseId,
                        decoration: appInput('الدورة المرتبطة (اختياري)', Icons.video_library_outlined),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('بدون دورة مرتبطة')),
                          ...widget.courses.map((c) => DropdownMenuItem(value: c['id'].toString(), child: Text(c['title'].toString()))),
                        ],
                        onChanged: (v) => setState(() => courseId = v),
                      ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: pickDateTime,
                      icon: const Icon(Icons.calendar_month_rounded),
                      label: Text('التاريخ والوقت: ${formatDateAr(startsAt.toIso8601String())} — ${startsAt.hour.toString().padLeft(2, '0')}:${startsAt.minute.toString().padLeft(2, '0')}'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: durationCtrl, keyboardType: TextInputType.number, decoration: appInput('المدة (دقيقة)', Icons.schedule_rounded))),
                        const SizedBox(width: 10),
                        Expanded(child: TextField(controller: seatsCtrl, keyboardType: TextInputType.number, decoration: appInput('عدد المقاعد', Icons.event_seat_rounded))),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: audience,
                      decoration: appInput('الجمهور المسموح', Icons.groups_outlined),
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('جميع المستخدمين')),
                        DropdownMenuItem(value: 'enrolled', child: Text('مشتركو الدورة فقط')),
                      ],
                      onChanged: (v) => setState(() => audience = v ?? 'all'),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('جلسة مدفوعة'),
                      value: isPaid,
                      onChanged: (v) => setState(() => isPaid = v),
                    ),
                    if (isPaid)
                      TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: appInput('سعر الجلسة بالدولار', Icons.attach_money)),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                        onPressed: saving ? null : save,
                        child: Text(saving ? 'جاري الحفظ...' : 'حفظ الجلسة'),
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

// ======================================================
// ADMIN: LIVE MANAGEMENT (approvals, permissions, provider)
// ======================================================

class LiveAdminPage extends StatefulWidget {
  final Map<String, dynamic>? permissions;
  const LiveAdminPage({super.key, this.permissions});

  factory LiveAdminPage.staffMode({required Map<String, dynamic> permissions}) =>
      LiveAdminPage(permissions: permissions);

  @override
  State<LiveAdminPage> createState() => _LiveAdminPageState();
}

class _LiveAdminPageState extends State<LiveAdminPage> {
  bool _isAdmin = false;
  bool _canCancel = false;
  bool _canApprove = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _isAdmin = await appPermCache.isAdmin();
    _canCancel = _isAdmin || (widget.permissions?['cancel_live'] == true);
    _canApprove = _isAdmin || (widget.permissions?['approve_live'] == true);
    _loaded = true;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(appBar: AppBar(title: const Text('إدارة الجلسات المباشرة')), body: const Center(child: CircularProgressIndicator()));
    }
    final tabs = <Tab>[const Tab(icon: Icon(Icons.hourglass_top_rounded), text: 'المراجعة')];
    final views = <Widget>[_LiveReviewTab(canApprove: _canApprove, canCancel: _canCancel, isAdmin: _isAdmin)];
    if (_isAdmin) {
      tabs.add(const Tab(icon: Icon(Icons.badge_rounded), text: 'صلاحيات المدربين'));
      tabs.add(const Tab(icon: Icon(Icons.settings_rounded), text: 'مزود البث'));
      views.add(const _LivePermissionsTab());
      views.add(const _LiveProviderTab());
    }
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة الجلسات المباشرة'),
          bottom: TabBar(tabs: tabs),
        ),
        body: TabBarView(children: views),
      ),
    );
  }
}

class _LiveReviewTab extends StatefulWidget {
  final bool canApprove;
  final bool canCancel;
  final bool isAdmin;
  const _LiveReviewTab({required this.canApprove, required this.canCancel, required this.isAdmin});

  @override
  State<_LiveReviewTab> createState() => _LiveReviewTabState();
}

class _LiveReviewTabState extends State<_LiveReviewTab> {
  bool loading = true;
  List<Map<String, dynamic>> sessions = [];
  Map<String, String> names = {};

  @override
  void initState() {
    super.initState();
    loadSessions();
  }

  Future<void> loadSessions() async {
    setState(() => loading = true);
    try {
      final rows = await supabase.from('live_sessions').select('*').order('starts_at', ascending: false).limit(100);
      final list = List<Map<String, dynamic>>.from(rows);
      final ids = list.where((s) => s['instructor_id'] != null).map((s) => s['instructor_id'].toString()).toSet().toList();
      final map = <String, String>{};
      if (ids.isNotEmpty) {
        try {
          final pRows = await supabase.rpc('get_public_profiles', params: {'p_ids': ids});
          if (pRows is List) {
            for (final p in pRows) {
              map[p['id'].toString()] = (p['full_name'] ?? 'مدرّب').toString();
            }
          }
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        sessions = list;
        names = map;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> updateSession(Map<String, dynamic> s, Map<String, dynamic> patch) async {
    await supabase.from('live_sessions').update(patch).eq('id', s['id'].toString());
    if (!mounted) return;
    showMessage(context, 'تم تحديث الجلسة ✓');
    loadSessions();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: loadSessions,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: sessions.length,
        itemBuilder: (context, i) {
          final s = sessions[i];
          final approval = s['approval_status'].toString();
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(s['title'].toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                      Chip(
                        label: Text(approval, style: const TextStyle(fontSize: 11)),
                        backgroundColor: approval == 'approved' ? Colors.green.withValues(alpha: 0.12) : Colors.orange.withValues(alpha: 0.12),
                        side: BorderSide.none,
                      ),
                    ],
                  ),
                  Text(
                    '${(s['instructor_id'] != null ? names[s['instructor_id'].toString()] : null) ?? 'مدرّب'} • ${formatDateAr(s['starts_at'])} • ${s['status']}',
                    style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      if ((widget.isAdmin || widget.canApprove) && approval != 'approved')
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
                          onPressed: () => updateSession(s, {'approval_status': 'approved'}),
                          child: const Text('اعتماد'),
                        ),
                      if ((widget.isAdmin || widget.canApprove) && approval != 'rejected')
                        OutlinedButton(
                          onPressed: () => updateSession(s, {'approval_status': 'rejected'}),
                          child: const Text('رفض'),
                        ),
                      if ((widget.isAdmin || widget.canCancel) && s['status'] != 'cancelled')
                        TextButton(
                          onPressed: () => updateSession(s, {'status': 'cancelled'}),
                          child: const Text('إلغاء الجلسة', style: TextStyle(color: Colors.red)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LivePermissionsTab extends StatefulWidget {
  const _LivePermissionsTab();

  @override
  State<_LivePermissionsTab> createState() => _LivePermissionsTabState();
}

class _LivePermissionsTabState extends State<_LivePermissionsTab> {
  bool loading = true;
  List<Map<String, dynamic>> instructors = [];
  Map<String, bool> perms = {};

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      final rows = await supabase.from('profiles').select('id, full_name').eq('role', 'instructor');
      final list = List<Map<String, dynamic>>.from(rows);
      final permRows = await supabase.from('live_permissions').select('user_id, can_create');
      final map = <String, bool>{};
      for (final p in (permRows as List)) {
        map[p['user_id'].toString()] = p['can_create'] == true;
      }
      if (!mounted) return;
      setState(() {
        instructors = list;
        perms = map;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> togglePerm(String userId, bool value) async {
    await supabase.from('live_permissions').upsert({
      'user_id': userId,
      'can_create': value,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');
    if (!mounted) return;
    showMessage(context, value ? 'تم السماح بإنشاء الجلسات ✓' : 'تم إيقاف صلاحية الجلسات ✓');
    loadData();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: instructors.length,
        itemBuilder: (context, i) {
          final ins = instructors[i];
          final uid = ins['id'].toString();
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: SwitchListTile(
              title: Text(ins['full_name'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('السماح بإنشاء الجلسات المباشرة'),
              value: perms[uid] == true,
              onChanged: (v) => togglePerm(uid, v),
            ),
          );
        },
      ),
    );
  }
}

class _LiveProviderTab extends StatefulWidget {
  const _LiveProviderTab();

  @override
  State<_LiveProviderTab> createState() => _LiveProviderTabState();
}

class _LiveProviderTabState extends State<_LiveProviderTab> {
  bool loading = true;
  bool saving = false;
  String provider = 'jitsi';
  final templateCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  @override
  void dispose() {
    templateCtrl.dispose();
    super.dispose();
  }

  Future<void> loadSettings() async {
    setState(() => loading = true);
    try {
      final row = await supabase.from('platform_settings').select('live_provider, live_join_url_template').eq('id', 1).maybeSingle();
      if (!mounted) return;
      if (row != null) {
        provider = (row['live_provider'] ?? 'jitsi').toString();
        templateCtrl.text = (row['live_join_url_template'] ?? '').toString();
      }
      setState(() => loading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      await supabase.from('platform_settings').update({
        'live_provider': provider,
        'live_join_url_template': templateCtrl.text.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', 1);
      if (!mounted) return;
      showMessage(context, 'تم حفظ إعدادات مزود البث ✓');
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
                  const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: LamhahColors.navy),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'لا يوجد بث وهمي: تُستخدم روابط مزود حقيقي فقط عند إعدادها هنا واختبارها. اترك القالب فارغاً حتى يتوفر المزود.',
                          style: TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: provider,
                    decoration: appInput('مزود البث', Icons.live_tv_outlined),
                    items: const [
                      DropdownMenuItem(value: 'jitsi', child: Text('Jitsi Meet (مجاني)')),
                      DropdownMenuItem(value: 'youtube', child: Text('YouTube Live')),
                      DropdownMenuItem(value: 'custom', child: Text('رابط مخصص')),
                    ],
                    onChanged: (v) => setState(() => provider = v ?? 'jitsi'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: templateCtrl,
                    decoration: appInput('قالب رابط الدخول (مثال: https://meet.jit.si/lamhah-)', Icons.link),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'يُضاف معرف الجلسة تلقائياً في نهاية القالب لتوليد رابط فريد لكل جلسة.',
                    style: TextStyle(fontSize: 11.5, color: Colors.black54),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 50,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                      onPressed: saving ? null : save,
                      child: Text(saving ? 'جاري الحفظ...' : 'حفظ إعدادات البث'),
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
