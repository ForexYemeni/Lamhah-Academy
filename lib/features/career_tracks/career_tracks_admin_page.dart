import 'package:flutter/material.dart';
import '../../core/app_core.dart';

class CareerTracksAdminPage extends StatefulWidget {
  final int initialTab;
  final bool embedded;
  final bool enrollmentsOnly;
  const CareerTracksAdminPage({
    super.key,
    this.initialTab = 0,
    this.embedded = false,
    this.enrollmentsOnly = false,
  });

  @override
  State<CareerTracksAdminPage> createState() => _CareerTracksAdminPageState();
}

class _CareerTracksAdminPageState extends State<CareerTracksAdminPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  bool _loading = true;
  String? _errorMsg;
  List<Map<String, dynamic>> _tracks = [];
  List<Map<String, dynamic>> _allCourses = [];
  Map<String, List<String>> _trackCourseIds = {};
  List<Map<String, dynamic>> _enrollments = [];
  Map<String, String> _trackTitlesById = {};
  Map<String, String> _studentNamesById = {};

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });

    List<Map<String, dynamic>> tracks = [];
    List<Map<String, dynamic>> courses = [];
    final courseMap = <String, List<String>>{};
    List<Map<String, dynamic>> enrollments = [];
    final trackTitles = <String, String>{};
    final studentNames = <String, String>{};

    try {
      final tracksRes = await supabase
          .from('career_tracks')
          .select('*')
          .order('sort_order', ascending: true);
      tracks = List<Map<String, dynamic>>.from(tracksRes);
      for (final t in tracks) {
        trackTitles[t['id'].toString()] = (t['title'] ?? '').toString();
      }
    } catch (e) {
      _errorMsg = 'تعذر تحميل الدبلومات: $e';
    }

    try {
      final coursesRes = await supabase
          .from('interactive_courses')
          .select('id, title, price_yer, is_paid')
          .order('sort_order', ascending: true);
      courses = List<Map<String, dynamic>>.from(coursesRes);
    } catch (_) {}

    try {
      final linksRes = await supabase
          .from('career_track_courses')
          .select('track_id, course_id, step_order')
          .order('step_order', ascending: true);
      for (final l in List<Map<String, dynamic>>.from(linksRes)) {
        final tid = l['track_id']?.toString() ?? '';
        final cid = l['course_id']?.toString() ?? '';
        if (tid.isEmpty || cid.isEmpty) continue;
        courseMap.putIfAbsent(tid, () => []).add(cid);
      }
    } catch (_) {}

    try {
      final enrRes = await supabase
          .from('career_track_enrollments')
          .select('*')
          .order('created_at', ascending: false);
      enrollments = List<Map<String, dynamic>>.from(enrRes);

      final uids = enrollments
          .map((e) => e['user_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();
      if (uids.isNotEmpty) {
        try {
          final profsRes = await supabase
              .from('profiles')
              .select('id, full_name, email')
              .inFilter('id', uids);
          for (final p in List<Map<String, dynamic>>.from(profsRes)) {
            final name = (p['full_name'] ?? '').toString().trim();
            final email = (p['email'] ?? '').toString().trim();
            studentNames[p['id'].toString()] =
                name.isNotEmpty ? name : (email.isNotEmpty ? email : 'طالب');
          }
        } catch (_) {}
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _tracks = tracks;
        _allCourses = courses;
        _trackCourseIds = courseMap;
        _enrollments = enrollments;
        _trackTitlesById = trackTitles;
        _studentNamesById = studentNames;
        _loading = false;
      });
    }
  }

  Future<void> _openTrackEditor({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final titleCtrl =
        TextEditingController(text: existing?['title']?.toString() ?? '');
    final subtitleCtrl =
        TextEditingController(text: existing?['subtitle']?.toString() ?? '');
    final descCtrl =
        TextEditingController(text: existing?['description']?.toString() ?? '');
    final slugCtrl = TextEditingController(
      text: existing?['slug']?.toString() ??
          'diploma-${DateTime.now().millisecondsSinceEpoch}',
    );
    final badgeCtrl = TextEditingController(
      text: existing?['badge_label']?.toString() ?? 'دبلوم مهني معتمد 🎓',
    );
    final discountCtrl = TextEditingController(
      text: existing?['discount_label']?.toString() ?? 'وفّر 35% ✨',
    );
    final priceYerCtrl =
        TextEditingController(text: (existing?['price_yer'] ?? 9000).toString());
    final origYerCtrl = TextEditingController(
        text: (existing?['original_price_yer'] ?? 14000).toString());
    final priceUsdCtrl =
        TextEditingController(text: (existing?['price_usd'] ?? 17).toString());
    final hoursCtrl =
        TextEditingController(text: (existing?['hours_count'] ?? 50).toString());
    final sortCtrl = TextEditingController(
        text: (existing?['sort_order'] ?? (_tracks.length + 1)).toString());
    bool isPublished = existing?['is_published'] ?? true;
    final selectedCourseIds = List<String>.from(
      existing != null ? (_trackCourseIds[existing['id'].toString()] ?? []) : [],
    );
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: !saving,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            backgroundColor: const Color(0xFF111827),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: const Color(0xFF22D3EE).withOpacity(0.35)),
            ),
            insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 560,
                maxHeight: MediaQuery.of(ctx).size.height * 0.85,
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.workspace_premium_rounded,
                            color: Color(0xFF22D3EE)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isEdit ? 'تعديل الدبلوم ودوراته' : 'إضافة دبلوم مهني جديد',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white60),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white12),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _field(titleCtrl, 'عنوان الدبلوم (بالعربية)'),
                            _field(subtitleCtrl, 'العنوان الفرعي (بالإنجليزية)'),
                            _field(descCtrl, 'الوصف التفصيلي', maxLines: 3),
                            if (!isEdit) _field(slugCtrl, 'الرابط المختصر (slug)'),
                            Row(
                              children: [
                                Expanded(
                                    child: _field(priceYerCtrl, 'السعر بالريال',
                                        isNumber: true)),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: _field(origYerCtrl, 'السعر قبل الخصم',
                                        isNumber: true)),
                              ],
                            ),
                            Row(
                              children: [
                                Expanded(
                                    child: _field(priceUsdCtrl, 'السعر بالدولار',
                                        isNumber: true)),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: _field(hoursCtrl, 'عدد الساعات',
                                        isNumber: true)),
                              ],
                            ),
                            Row(
                              children: [
                                Expanded(child: _field(badgeCtrl, 'الشارة (Badge)')),
                                const SizedBox(width: 10),
                                Expanded(child: _field(discountCtrl, 'نص الخصم')),
                              ],
                            ),
                            Row(
                              children: [
                                Expanded(
                                    child: _field(sortCtrl, 'الترتيب', isNumber: true)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: SwitchListTile(
                                    value: isPublished,
                                    onChanged: (v) => setDlg(() => isPublished = v),
                                    title: const Text('منشور',
                                        style: TextStyle(
                                            color: Colors.white, fontSize: 13)),
                                    activeColor: const Color(0xFF22D3EE),
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'اختر الدورات المضمّنة في الدبلوم (${selectedCourseIds.length} مختارة):',
                              style: const TextStyle(
                                  color: Color(0xFF22D3EE),
                                  fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            ..._allCourses.map((c) {
                              final cid = c['id'].toString();
                              final checked = selectedCourseIds.contains(cid);
                              return CheckboxListTile(
                                value: checked,
                                onChanged: (v) {
                                  setDlg(() {
                                    if (v == true) {
                                      if (!selectedCourseIds.contains(cid)) {
                                        selectedCourseIds.add(cid);
                                      }
                                    } else {
                                      selectedCourseIds.remove(cid);
                                    }
                                  });
                                },
                                title: Text(
                                  (c['title'] ?? '').toString(),
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 13),
                                ),
                                activeColor: const Color(0xFF22D3EE),
                                checkColor: const Color(0xFF0B1120),
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: saving
                            ? null
                            : () async {
                                if (titleCtrl.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    const SnackBar(
                                        content: Text('يرجى إدخال عنوان الدبلوم')),
                                  );
                                  return;
                                }
                                setDlg(() => saving = true);
                                try {
                                  final payload = {
                                    'title': titleCtrl.text.trim(),
                                    'subtitle': subtitleCtrl.text.trim(),
                                    'description': descCtrl.text.trim(),
                                    'badge_label': badgeCtrl.text.trim(),
                                    'discount_label': discountCtrl.text.trim(),
                                    'price_yer':
                                        int.tryParse(priceYerCtrl.text.trim()) ?? 0,
                                    'original_price_yer':
                                        int.tryParse(origYerCtrl.text.trim()) ?? 0,
                                    'price_usd':
                                        double.tryParse(priceUsdCtrl.text.trim()) ?? 0,
                                    'hours_count':
                                        int.tryParse(hoursCtrl.text.trim()) ?? 40,
                                    'sort_order':
                                        int.tryParse(sortCtrl.text.trim()) ?? 1,
                                    'is_published': isPublished,
                                    'updated_at': DateTime.now().toIso8601String(),
                                  };
                                  String trackId;
                                  if (isEdit) {
                                    trackId = existing['id'].toString();
                                    await supabase
                                        .from('career_tracks')
                                        .update(payload)
                                        .eq('id', trackId);
                                  } else {
                                    payload['slug'] = slugCtrl.text.trim();
                                    final ins = await supabase
                                        .from('career_tracks')
                                        .insert(payload)
                                        .select('id')
                                        .single();
                                    trackId = ins['id'].toString();
                                  }
                                  await supabase
                                      .from('career_track_courses')
                                      .delete()
                                      .eq('track_id', trackId);
                                  if (selectedCourseIds.isNotEmpty) {
                                    final rows = selectedCourseIds
                                        .asMap()
                                        .entries
                                        .map((e) => {
                                              'track_id': trackId,
                                              'course_id': e.value,
                                              'step_order': e.key + 1,
                                            })
                                        .toList();
                                    await supabase
                                        .from('career_track_courses')
                                        .insert(rows);
                                  }
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('✅ تم حفظ الدبلوم ودوراته بنجاح'),
                                        backgroundColor: Color(0xFF10B981),
                                      ),
                                    );
                                    _load();
                                  }
                                } catch (e) {
                                  setDlg(() => saving = false);
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(
                                        content: Text('خطأ أثناء الحفظ: $e'),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF22D3EE),
                          foregroundColor: const Color(0xFF0B1120),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(
                          saving ? 'جاري الحفظ...' : 'حفظ الدبلوم والدورات ✅',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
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

  Widget _field(TextEditingController c, String label,
      {int maxLines = 1, bool isNumber = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        maxLines: maxLines,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: const TextStyle(color: Colors.white, fontSize: 13.5),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white60, fontSize: 12.5),
          filled: true,
          fillColor: const Color(0xFF1F2937),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
      ),
    );
  }

  Future<void> _updateEnrollmentStatus(String id, String status,
      {String? note}) async {
    try {
      await supabase.from('career_track_enrollments').update({
        'status': status,
        'admin_note': note,
        'reviewed_at': DateTime.now().toIso8601String(),
      }).eq('id', id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(status == 'approved'
                ? '✅ تمت الموافقة وفتح جميع دورات الدبلوم تلقائياً + إرسال إشعار للطالب!'
                : 'تم رفض الطلب وإشعار الطالب.'),
            backgroundColor:
                status == 'approved' ? const Color(0xFF10B981) : Colors.orange,
          ),
        );
      }
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final innerContent = Container(
      color: const Color(0xFF0B1120),
      child: Column(
        children: [
          if (!widget.enrollmentsOnly)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              color: const Color(0xFF0F172A),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openTrackEditor(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF22D3EE),
                        foregroundColor: const Color(0xFF0B1120),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.add_circle_rounded, size: 19),
                      label: Text(
                        'إضافة دبلوم مهني جديد (${_tracks.length})',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    tooltip: 'تحديث',
                    onPressed: _load,
                    icon: const Icon(Icons.refresh_rounded,
                        color: Color(0xFF22D3EE)),
                  ),
                ],
              ),
            ),
          if (_errorMsg != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              color: Colors.redAccent.withOpacity(0.18),
              child: Text(
                _errorMsg!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 12),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: Color(0xFF22D3EE)))
                : widget.enrollmentsOnly
                    ? _buildEnrollmentsList()
                    : _buildTracksList(),
          ),
        ],
      ),
    );

    if (widget.embedded) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: innerContent,
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1120),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B1120),
          foregroundColor: Colors.white,
          title: Text(
            widget.enrollmentsOnly
                ? 'طلبات اشتراك الدبلومات والمسارات'
                : 'إدارة الدبلومات ومسارات التخصص',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load,
            ),
          ],
        ),
        body: innerContent,
      ),
    );
  }

  InputDecoration _darkFieldDeco(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5),
        floatingLabelStyle: const TextStyle(
          color: Color(0xFF22D3EE),
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
        filled: true,
        fillColor: const Color(0xFF1E293B),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF22D3EE), width: 1.5),
        ),
      );

  Future<void> _openCapstoneManager(Map<String, dynamic> track) async {
    bool enabled = track['capstone_enabled'] != false;
    final countCtrl = TextEditingController(
      text: '${track['capstone_question_count'] ?? 25}',
    );
    final passCtrl = TextEditingController(
      text: '${track['capstone_pass_percentage'] ?? 75}',
    );
    final durCtrl = TextEditingController(
      text: '${track['capstone_duration_minutes'] ?? 30}',
    );
    final feeCtrl = TextEditingController(
      text: '${track['capstone_retake_fee_yer'] ?? 1000}',
    );
    final List<Map<String, dynamic>> questions =
        List<Map<String, dynamic>>.from(
      ((track['capstone_questions_json'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e)),
    );
    bool saving = false;

    Future<void> addQuestionDialog(StateSetter setSheet, bool isTrueFalse) async {
      final qCtrl = TextEditingController();
      final o1 = TextEditingController(text: isTrueFalse ? 'صح' : '');
      final o2 = TextEditingController(text: isTrueFalse ? 'خطأ' : '');
      final o3 = TextEditingController();
      final o4 = TextEditingController();
      int correctIdx = 0;

      await showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDlg) => AlertDialog(
            backgroundColor: const Color(0xFF0F172A),
            title: Text(
              isTrueFalse ? 'إضافة سؤال (صح / خطأ)' : 'إضافة سؤال (اختيار من متعدد)',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: qCtrl,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    decoration: _darkFieldDeco('نص السؤال'),
                  ),
                  const SizedBox(height: 8),
                  if (isTrueFalse) ...[
                    for (int idx = 0; idx < 2; idx++)
                      ListTile(
                        dense: true,
                        onTap: () => setDlg(() => correctIdx = idx),
                        leading: Icon(
                          correctIdx == idx
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: const Color(0xFF22D3EE),
                        ),
                        title: Text(
                          idx == 0 ? 'الإجابة الصحيحة: صح' : 'الإجابة الصحيحة: خطأ',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                  ] else ...[
                    for (int idx = 0; idx < 4; idx++)
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => setDlg(() => correctIdx = idx),
                            icon: Icon(
                              correctIdx == idx
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: const Color(0xFF22D3EE),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: TextField(
                                controller: [o1, o2, o3, o4][idx],
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                decoration: _darkFieldDeco('الخيار ${idx + 1}'),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (qCtrl.text.trim().isEmpty) return;
                  final opts = isTrueFalse
                      ? ['صح', 'خطأ']
                      : [o1.text.trim(), o2.text.trim(), o3.text.trim(), o4.text.trim()]
                          .where((s) => s.isNotEmpty)
                          .toList();
                  if (opts.length < 2) return;
                  setSheet(() {
                    questions.add({
                      'type': isTrueFalse ? 'true_false' : 'mcq',
                      'question': qCtrl.text.trim(),
                      'options': opts,
                      'correct_index': correctIdx.clamp(0, opts.length - 1),
                    });
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('إضافة السؤال'),
              ),
            ],
          ),
        ),
      );
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            18,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '📝 إعدادات وبنك أسئلة الاختبار الشامل — ${track['title']}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  value: enabled,
                  activeThumbColor: const Color(0xFF22D3EE),
                  onChanged: (v) => setSheet(() => enabled = v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'تفعيل الاختبار الشامل النهائي للدبلوم',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: countCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                        decoration: _darkFieldDeco('عدد الأسئلة (حتى 100)'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: passCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                        decoration: _darkFieldDeco('نسبة النجاح (%)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: durCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                        decoration: _darkFieldDeco('الوقت (بالدقائق)'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: feeCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                        decoration: _darkFieldDeco('رسوم الإعادة (ريال)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => addQuestionDialog(setSheet, true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF34D399),
                          side: const BorderSide(color: Color(0xFF34D399)),
                        ),
                        icon: const Icon(Icons.check_box_rounded, size: 16),
                        label: const Text('+ صح / خطأ'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => addQuestionDialog(setSheet, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF22D3EE),
                          side: const BorderSide(color: Color(0xFF22D3EE)),
                        ),
                        icon: const Icon(Icons.list_alt_rounded, size: 16),
                        label: const Text('+ اختيار متعدد'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'بنك أسئلة الدبلوم المضافة يدوياً (${questions.length} سؤال) — يُكمل النظام تلقائياً من دورات الدبلوم حتى العدد المطلوب:',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 6),
                for (int i = 0; i < questions.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${i + 1}. [${questions[i]['type'] == 'true_false' ? 'صح/خطأ' : 'متعدد'}] ${questions[i]['question']}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                          onPressed: () => setSheet(() => questions.removeAt(i)),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheet(() => saving = true);
                          try {
                            await supabase.from('career_tracks').update({
                              'capstone_enabled': enabled,
                              'capstone_question_count':
                                  (int.tryParse(countCtrl.text.trim()) ?? 25).clamp(1, 100),
                              'capstone_pass_percentage':
                                  (int.tryParse(passCtrl.text.trim()) ?? 75).clamp(50, 100),
                              'capstone_duration_minutes':
                                  (int.tryParse(durCtrl.text.trim()) ?? 30).clamp(5, 180),
                              'capstone_retake_fee_yer':
                                  (int.tryParse(feeCtrl.text.trim()) ?? 1000).clamp(0, 100000),
                              'capstone_questions_json': questions,
                            }).eq('id', track['id']);
                            if (ctx.mounted) Navigator.pop(ctx);
                            await _load();
                          } catch (e) {
                            setSheet(() => saving = false);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF06B6D4),
                    foregroundColor: const Color(0xFF0B1120),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.save_rounded),
                  label: Text(
                    saving ? 'جاري الحفظ...' : 'حفظ إعدادات وبنك الاختبار الشامل',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTracksList() {
    if (_tracks.isEmpty) {
      return const Center(
        child: Text(
          'لا توجد دبلومات مضافة بعد. اضغط «إضافة دبلوم مهني جديد» للبدء.',
          style: TextStyle(color: Colors.white60),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        itemCount: _tracks.length,
        itemBuilder: (_, i) {
          final t = _tracks[i];
          final id = t['id'].toString();
          final count = (_trackCourseIds[id] ?? []).length;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: const Color(0xFF22D3EE).withOpacity(0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        (t['title'] ?? '').toString(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: (t['is_published'] == true
                                ? const Color(0xFF10B981)
                                : Colors.grey)
                            .withOpacity(0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        t['is_published'] == true ? 'منشور' : 'مخفي',
                        style: TextStyle(
                          color: t['is_published'] == true
                              ? const Color(0xFF34D399)
                              : Colors.white54,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '$count دورات • ${t['price_yer']} ريال (قبل الخصم: ${t['original_price_yer']}) • ${t['hours_count']} ساعة',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _openTrackEditor(existing: t),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF22D3EE),
                        side: const BorderSide(color: Color(0xFF22D3EE)),
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('تعديل الدبلوم والدورات'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () => _openCapstoneManager(t),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.quiz_rounded, size: 16),
                      label: const Text('الاختبار الشامل'),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Colors.redAccent),
                      onPressed: () async {
                        await supabase
                            .from('career_tracks')
                            .delete()
                            .eq('id', id);
                        _load();
                      },
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEnrollmentsList() {
    if (_enrollments.isEmpty) {
      return const Center(
        child: Text(
          'لا توجد طلبات اشتراك دبلومات حتى الآن.',
          style: TextStyle(color: Colors.white60),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        itemCount: _enrollments.length,
        itemBuilder: (_, i) {
          final e = _enrollments[i];
          final status = (e['status'] ?? 'pending').toString();
          final trackTitle =
              _trackTitlesById[e['track_id']?.toString() ?? ''] ?? 'دبلوم معتمد';
          final studentName =
              _studentNamesById[e['user_id']?.toString() ?? ''] ?? 'طالب';
          final receipt = (e['receipt_url'] ?? '').toString();

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: status == 'pending'
                    ? Colors.amber.withOpacity(0.5)
                    : status == 'approved'
                        ? const Color(0xFF10B981).withOpacity(0.4)
                        : Colors.redAccent.withOpacity(0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        studentName,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text(
                      status == 'approved'
                          ? '✅ مفعّل'
                          : status == 'rejected'
                              ? '❌ مرفوض'
                              : '⏳ قيد المراجعة',
                      style: TextStyle(
                        color: status == 'approved'
                            ? const Color(0xFF34D399)
                            : status == 'rejected'
                                ? Colors.redAccent
                                : Colors.amber,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('الدبلوم: $trackTitle',
                    style:
                        const TextStyle(color: Color(0xFF22D3EE), fontSize: 13)),
                Text(
                  'المبلغ: ${e['amount_yer']} ريال • الطريقة: ${e['payment_method_name'] ?? '-'}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                if (receipt.startsWith('http')) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => showDialog(
                      context: context,
                      builder: (_) => Dialog(
                        backgroundColor: const Color(0xFF0B1120),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: InteractiveViewer(
                                  child: Image.network(receipt, fit: BoxFit.contain),
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('إغلاق', style: TextStyle(color: Color(0xFF22D3EE))),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF22D3EE).withOpacity(0.35)),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              receipt,
                              height: 62,
                              width: 62,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'صورة إيصال التحويل المرفقة',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'اضغط للمعاينة بالحجم الكامل',
                                  style: TextStyle(color: Color(0xFF22D3EE), fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.zoom_in_rounded, color: Color(0xFF22D3EE), size: 20),
                        ],
                      ),
                    ),
                  ),
                ] else if (receipt.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('مرجع/ملاحظة الإيصال: $receipt',
                      style:
                          const TextStyle(color: Colors.white60, fontSize: 12)),
                ],
                if (status == 'pending') ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _updateEnrollmentStatus(
                              e['id'].toString(), 'approved'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.check_circle_rounded, size: 17),
                          label: const Text(
                            'موافقة وفتح كل الدورات ✅',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 12.5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => _updateEnrollmentStatus(
                            e['id'].toString(), 'rejected'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                        ),
                        child: const Text('رفض'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
