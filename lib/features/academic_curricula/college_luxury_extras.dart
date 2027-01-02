import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../certificates/certificate_view_page.dart';
import '../interactive_courses/rich_medical_lesson_renderer.dart';
import 'lamhah_college_certificate_page.dart';

/// 1) Official Academic Transcript & GPA Page (كشف الدرجات والسجل الأكاديمي).
class LamhahAcademicTranscriptPage extends StatefulWidget {
  final Map<String, dynamic>? studentProfile;
  final String specialtyName;

  const LamhahAcademicTranscriptPage({
    super.key,
    required this.studentProfile,
    required this.specialtyName,
  });

  @override
  State<LamhahAcademicTranscriptPage> createState() =>
      _LamhahAcademicTranscriptPageState();
}

class _LamhahAcademicTranscriptPageState
    extends State<LamhahAcademicTranscriptPage> {
  static const _navyDark = Color(0xFF071327);
  static const _gold = Color(0xFFD4AF37);
  static const _goldSoft = Color(0xFFF3E5AB);
  static const _emerald = Color(0xFF059669);

  bool _loading = true;
  int _completedUnits = 0;
  int _notesCount = 0;
  List<Map<String, dynamic>> _certificates = [];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    final client = Supabase.instance.client;
    int completed = 0;
    int notes = 0;
    List<Map<String, dynamic>> certs = [];

    try {
      final progRows = await client
          .from('academic_student_unit_progress')
          .select('id')
          .eq('user_id', uid);
      completed = (progRows as List).length;
    } catch (_) {}

    try {
      final noteRows = await client
          .from('academic_student_notes')
          .select('id')
          .eq('user_id', uid);
      notes = (noteRows as List).length;
    } catch (_) {}

    try {
      final certRows = await client
          .from('academic_semester_exam_attempts')
          .select(
              'id, certificate_code, certificate_title, score_pct, level_number, semester_number, created_at')
          .eq('user_id', uid)
          .eq('passed', true)
          .not('certificate_code', 'is', null)
          .order('created_at', ascending: false);
      certs = List<Map<String, dynamic>>.from(certRows as List)
          .where((r) =>
              (r['certificate_code'] ?? '').toString().trim().isNotEmpty)
          .toList();
    } catch (_) {}

    if (mounted) {
      setState(() {
        _completedUnits = completed;
        _notesCount = notes;
        _certificates = certs;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.studentProfile ?? {};
    final score = (p['entrance_exam_score'] as num?)?.toInt() ?? 0;
    final gpa = ((score / 100.0) * 4.0).clamp(0.0, 4.0);
    final gradeLabel = score >= 90
        ? 'امتياز مع مرتبة الشرف'
        : score >= 80
            ? 'جيد جداً'
            : score >= 70
                ? 'جيد'
                : 'مقبول';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          title: const Text('📜 السجل الأكاديمي وكشف الدرجات',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_navyDark, Color(0xFF173B6C)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: _gold, width: 1.6),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.school_rounded,
                                color: _goldSoft, size: 28),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'كلية لمحة الطبية — السجل الأكاديمي الرسمي',
                                style: TextStyle(
                                  color: _goldSoft,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(color: Colors.white24, height: 22),
                        Text(
                          (p['full_name'] ?? 'طالب كلية لمحة الطبية').toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'رقم القيد: ${p['student_academic_id'] ?? '—'} • القسم: ${widget.specialtyName}',
                          style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _metricBox(
                                  'المعدل التراكمي',
                                  '${gpa.toStringAsFixed(2)} / 4.0',
                                  _goldSoft),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _metricBox(
                                  'التقدير العام', gradeLabel, const Color(0xFF6EE7B7)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _statTile('درجة القبول', '$score%',
                            Icons.verified_rounded, _emerald),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _statTile('الوحدات المكتملة', '$_completedUnits',
                            Icons.check_circle_rounded, const Color(0xFF1D4ED8)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _statTile('ملاحظاتي', '$_notesCount',
                            Icons.edit_note_rounded, const Color(0xFFB45309)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    '🎓 شهاداتي المعتمدة من كلية لمحة الطبية',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: _navyDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_certificates.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Text(
                        'اجتز الاختبار الشامل للترم بنسبة 60% فأكثر لتصدر شهادتك المعتمدة تلقائياً وتظهر هنا مع رمز التحقق QR!',
                        style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF64748B),
                            height: 1.5),
                      ),
                    )
                  else
                    ..._certificates.map((cert) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _gold, width: 1.3),
                          ),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: _navyDark,
                                child: Icon(Icons.workspace_premium_rounded,
                                    color: _goldSoft),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (cert['certificate_title'] ??
                                              'المستوى ${cert['level_number']} • الترم ${cert['semester_number']}')
                                          .toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13.5,
                                        color: _navyDark,
                                      ),
                                    ),
                                    Text(
                                      '${cert['certificate_code']} • النسبة: ${cert['score_pct'] ?? 0}%',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: _emerald,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _navyDark,
                                  foregroundColor: _goldSoft,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                ),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CertificateViewPage(
                                      code: (cert['certificate_code'] ?? '')
                                          .toString(),
                                    ),
                                  ),
                                ),
                                child: const Text('PDF / عرض',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w900)),
                              ),
                            ],
                          ),
                        )),
                ],
              ),
      ),
    );
  }

  Widget _metricBox(String label, String value, Color valColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  color: valColor, fontWeight: FontWeight.w900, fontSize: 15)),
        ],
      ),
    );
  }

  Widget _statTile(String label, String val, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(val,
              style: TextStyle(
                  fontWeight: FontWeight.w900, fontSize: 17, color: color)),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B))),
        ],
      ),
    );
  }
}

/// 2) Honor Roll / Top Students Leaderboard (لوحة الشرف وأوائل الكلية).
class LamhahHonorRollPage extends StatefulWidget {
  final String? specialtyId;
  final String specialtyName;

  const LamhahHonorRollPage({
    super.key,
    required this.specialtyId,
    required this.specialtyName,
  });

  @override
  State<LamhahHonorRollPage> createState() => _LamhahHonorRollPageState();
}

class _LamhahHonorRollPageState extends State<LamhahHonorRollPage> {
  static const _navyDark = Color(0xFF071327);
  static const _gold = Color(0xFFD4AF37);

  bool _loading = true;
  List<Map<String, dynamic>> _leaders = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final client = Supabase.instance.client;
      var q = client
          .from('academic_student_profiles')
          .select('full_name, student_academic_id, entrance_exam_score, degree_track');
      if (widget.specialtyId != null) {
        q = q.eq('specialty_id', widget.specialtyId!);
      }
      final rows =
          await q.order('entrance_exam_score', ascending: false).limit(20);
      if (mounted) {
        setState(() {
          _leaders = List<Map<String, dynamic>>.from(rows as List);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          title: Text('🏆 لوحة الشرف — ${widget.specialtyName}',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _leaders.isEmpty
                ? const Center(
                    child: Text('لا يوجد طلاب في لوحة الشرف بعد',
                        style: TextStyle(color: Color(0xFF64748B))),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: _leaders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final st = _leaders[i];
                      final medal = i == 0
                          ? '🥇'
                          : i == 1
                              ? '🥈'
                              : i == 2
                                  ? '🥉'
                                  : '${i + 1}';
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: i < 3
                                ? _gold
                                : const Color(0xFFE2E8F0),
                            width: i < 3 ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: i < 3
                                    ? _navyDark
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                medal,
                                style: TextStyle(
                                  fontSize: i < 3 ? 19 : 14,
                                  fontWeight: FontWeight.w900,
                                  color: i < 3 ? Colors.white : _navyDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (st['full_name'] ?? '').toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14.5,
                                      color: _navyDark,
                                    ),
                                  ),
                                  Text(
                                    '${st['student_academic_id']} • ${st['degree_track'] == 'diploma' ? 'دبلوم' : 'بكالوريوس'}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF64748B),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: _gold),
                              ),
                              child: Text(
                                '${st['entrance_exam_score'] ?? 0}%',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

/// 4) Personal Note Dialog per Unit (مفكرة الطالب وملاحظاته الخاصة).
Future<void> showUnitPersonalNoteDialog({
  required BuildContext context,
  required String subjectId,
  required String unitId,
  required String unitTitle,
}) async {
  final uid = Supabase.instance.client.auth.currentUser?.id;
  if (uid == null) return;

  String existing = '';
  try {
    final row = await Supabase.instance.client
        .from('academic_student_notes')
        .select('note_text')
        .eq('user_id', uid)
        .eq('unit_id', unitId)
        .maybeSingle();
    existing = (row?['note_text'] ?? '').toString();
  } catch (_) {}

  if (!context.mounted) return;
  final ctrl = TextEditingController(text: existing);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.edit_note_rounded, color: Color(0xFF071327)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'ملاحظاتي — $unitTitle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
              ),
            ),
          ],
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: InputDecoration(
            hintText: 'اكتب ملاحظاتك المهمة لمراجعتها ليلة الاختبار...',
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF071327),
              foregroundColor: const Color(0xFFF3E5AB),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حفظ الملاحظة',
                style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    ),
  );

  if (ok != true) return;
  try {
    await Supabase.instance.client.from('academic_student_notes').upsert(
      {
        'user_id': uid,
        'subject_id': subjectId,
        'unit_id': unitId,
        'note_text': ctrl.text.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'user_id,unit_id',
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF059669),
          content: Text('تم حفظ ملاحظتك الخاصة بنجاح ✍️'),
        ),
      );
    }
  } catch (_) {}
}

/// 5) Exam Night Rapid Review Mode (المراجعة المركزة ليلة الاختبار ⚡).
class ExamNightRapidReviewPage extends StatelessWidget {
  final String subjectName;
  final List<Map<String, dynamic>> units;

  const ExamNightRapidReviewPage({
    super.key,
    required this.subjectName,
    required this.units,
  });

  List<String> _extractKeyBlocks(String content) {
    final cleaned = content.replaceAll('**', '');
    final blocks = cleaned
        .split(RegExp(r'\n\s*\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final matched = blocks.where((b) {
      final f = b.split('\n').first;
      return f.contains('ملخص') ||
          f.contains('أخطاء شائعة') ||
          f.contains('تحذير') ||
          f.contains('الأهمية التمريضية') ||
          f.contains('التطبيق التمريضي') ||
          f.contains('التطبيق السريري') ||
          f.contains('النقاط الذهبية') ||
          f.contains('القاعدة الذهبية') ||
          f.contains('الأهداف التعليمية') ||
          (f.contains('المصطلح') && f.contains('المعنى'));
    }).toList();
    if (matched.isNotEmpty) return matched;
    // Fallback: include the first 2 foundational blocks so every unit is covered 100%
    return blocks.take(2).toList();
  }

  @override
  Widget build(BuildContext context) {
    final extracted = <String>[];
    for (final u in units) {
      final keyBlocks = _extractKeyBlocks((u['content'] ?? '').toString());
      if (keyBlocks.isNotEmpty) {
        extracted.add('أولاً: خلاصة ${u['title']}');
        extracted.addAll(keyBlocks);
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          backgroundColor: const Color(0xFF071327),
          foregroundColor: Colors.white,
          title: Text('⚡ مراجعة ليلة الاختبار — $subjectName',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        ),
        body: extracted.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'ستظهر هنا تلقائياً جميع الملخصات والأخطاء الشائعة والتطبيقات السريرية والجداول المستخرجة من وحدات المادة.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF64748B), height: 1.6),
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: RichMedicalLessonRenderer(
                  rawContent: extracted.join('\n\n'),
                ),
              ),
      ),
    );
  }
}

/// Dedicated "My Notes" Page (مفكرتي — جميع ملاحظاتي المحفوظة).
class LamhahMyNotesPage extends StatefulWidget {
  const LamhahMyNotesPage({super.key});

  @override
  State<LamhahMyNotesPage> createState() => _LamhahMyNotesPageState();
}

class _LamhahMyNotesPageState extends State<LamhahMyNotesPage> {
  static const _navyDark = Color(0xFF071327);
  static const _gold = Color(0xFFD4AF37);
  static const _crimson = Color(0xFFDC2626);

  bool _loading = true;
  List<Map<String, dynamic>> _notes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final rows = await Supabase.instance.client
          .from('academic_student_notes')
          .select(
              'id, subject_id, unit_id, note_text, updated_at, academic_subjects(name_ar), academic_subject_units(title)')
          .eq('user_id', uid)
          .order('updated_at', ascending: false);
      if (mounted) {
        setState(() {
          _notes = List<Map<String, dynamic>>.from(rows as List)
              .where((n) => (n['note_text'] ?? '').toString().trim().isNotEmpty)
              .toList();
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          title: const Text('✍️ مفكرتي — جميع ملاحظاتي',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _notes.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'لم تدوّن أي ملاحظات بعد. افتح أي وحدة واضغط على «ملاحظاتي ✍️» لحفظ ملخصاتك الخاصة هنا!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w700,
                            height: 1.5),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: _notes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final n = _notes[i];
                      final subName =
                          (n['academic_subjects']?['name_ar'] ?? 'مادة جامعية')
                              .toString();
                      final unitTitle =
                          (n['academic_subject_units']?['title'] ?? 'وحدة')
                              .toString();
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border:
                              Border.all(color: _gold.withValues(alpha: 0.45)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(subName,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 13.5,
                                              color: _navyDark)),
                                      Text(unitTitle,
                                          style: const TextStyle(
                                              fontSize: 11.5,
                                              color: Color(0xFF64748B),
                                              fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit_rounded,
                                      size: 20, color: _navyDark),
                                  onPressed: () async {
                                    await showUnitPersonalNoteDialog(
                                      context: context,
                                      subjectId: n['subject_id'].toString(),
                                      unitId: n['unit_id'].toString(),
                                      unitTitle: unitTitle,
                                    );
                                    await _load();
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      size: 20, color: _crimson),
                                  onPressed: () async {
                                    await Supabase.instance.client
                                        .from('academic_student_notes')
                                        .delete()
                                        .eq('id', n['id']);
                                    await _load();
                                  },
                                ),
                              ],
                            ),
                            const Divider(height: 14),
                            Text(
                              (n['note_text'] ?? '').toString(),
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF1E293B),
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

/// 6) Dean's Announcements Banner for Students + Admin Manager Sheet.
class DeanAnnouncementBanner extends StatefulWidget {
  final String? specialtyId;

  const DeanAnnouncementBanner({super.key, required this.specialtyId});

  @override
  State<DeanAnnouncementBanner> createState() => _DeanAnnouncementBannerState();
}

class _DeanAnnouncementBannerState extends State<DeanAnnouncementBanner> {
  Map<String, dynamic>? _ann;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant DeanAnnouncementBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.specialtyId != widget.specialtyId) _load();
  }

  Future<void> _load() async {
    try {
      final rows = await Supabase.instance.client
          .from('academic_dean_announcements')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: false)
          .limit(10);
      final list = List<Map<String, dynamic>>.from(rows as List);
      final match = list.firstWhere(
        (a) =>
            a['specialty_id'] == null ||
            a['specialty_id'].toString() == widget.specialtyId,
        orElse: () => <String, dynamic>{},
      );
      if (mounted) {
        setState(() => _ann = match.isNotEmpty ? match : null);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_ann == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFD4AF37).withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.campaign_rounded,
              color: Color(0xFFB45309), size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (_ann!['title'] ?? '').toString(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                    color: Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  (_ann!['body'] ?? '').toString(),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF78350F),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Admin Sheet to Publish & Manage Dean's Announcements.
Future<void> showAdminDeanAnnouncementsSheet(
  BuildContext context,
  List<Map<String, dynamic>> specialties,
) async {
  final titleCtrl = TextEditingController();
  final bodyCtrl = TextEditingController();
  String? targetSpecId;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: EdgeInsets.fromLTRB(
              18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 18),
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.campaign_rounded, color: Color(0xFF071327)),
                    SizedBox(width: 8),
                    Text(
                      'نشر إعلان من عمادة كلية لمحة الطبية',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                        color: Color(0xFF071327),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  value: targetSpecId,
                  decoration: InputDecoration(
                    labelText: 'الجمهور المستهدف',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                        value: null, child: Text('جميع طلاب الكلية')),
                    ...specialties.map((s) => DropdownMenuItem<String?>(
                          value: s['id'].toString(),
                          child: Text('قسم ${s['name_ar']} فقط'),
                        )),
                  ],
                  onChanged: (v) => setS(() => targetSpecId = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: 'عنوان الإعلان *',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'نص الإعلان *',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF071327),
                      foregroundColor: const Color(0xFFF3E5AB),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () async {
                      if (titleCtrl.text.trim().isEmpty ||
                          bodyCtrl.text.trim().isEmpty) return;
                      await Supabase.instance.client
                          .from('academic_dean_announcements')
                          .insert({
                        'specialty_id': targetSpecId,
                        'title': titleCtrl.text.trim(),
                        'body': bodyCtrl.text.trim(),
                        'is_active': true,
                      });
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Color(0xFF059669),
                            content: Text('تم نشر إعلان العمادة بنجاح 📢'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('نشر الإعلان الآن',
                        style: TextStyle(fontWeight: FontWeight.w900)),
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
