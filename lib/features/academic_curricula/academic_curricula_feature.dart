import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../interactive_courses/deferred_course_router.dart';
import '../interactive_courses/rich_medical_lesson_renderer.dart';
import '../lesson_questions/lesson_questions_feature.dart';

/// Luxury University Curricula Portal ("بوابة المناهج الجامعية — صنعاء").
class AcademicCurriculaPortalPage extends StatefulWidget {
  const AcademicCurriculaPortalPage({super.key});

  @override
  State<AcademicCurriculaPortalPage> createState() =>
      _AcademicCurriculaPortalPageState();
}

class _AcademicCurriculaPortalPageState
    extends State<AcademicCurriculaPortalPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _specialties = [];
  Map<String, dynamic>? _selectedSpecialty;
  String _track = 'bachelor'; // 'diploma' | 'bachelor'
  int _level = 1;
  int _semester = 1;
  List<Map<String, dynamic>> _subjects = [];

  @override
  void initState() {
    super.initState();
    _loadSpecialties();
  }

  Future<void> _loadSpecialties() async {
    setState(() => _loading = true);
    try {
      final rows = await Supabase.instance.client
          .from('academic_specialties')
          .select()
          .order('sort_order', ascending: true);
      final list = List<Map<String, dynamic>>.from(rows as List);
      Map<String, dynamic>? active;
      for (final s in list) {
        if (s['is_active'] == true) {
          active = s;
          break;
        }
      }
      if (mounted) {
        setState(() {
          _specialties = list;
          _selectedSpecialty = active ?? (list.isNotEmpty ? list.first : null);
        });
      }
      await _loadSubjects();
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadSubjects() async {
    final spec = _selectedSpecialty;
    if (spec == null) return;
    try {
      final rows = await Supabase.instance.client
          .from('academic_subjects')
          .select()
          .eq('specialty_id', spec['id'])
          .eq('level_number', _level)
          .eq('semester_number', _semester)
          .order('sort_order', ascending: true);
      final list = List<Map<String, dynamic>>.from(rows as List).where((s) {
        final dt = (s['degree_track'] ?? 'both').toString();
        return dt == 'both' || dt == _track;
      }).toList();
      if (mounted) setState(() => _subjects = list);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final maxLevel = _track == 'diploma' ? 3 : 4;
    if (_level > maxLevel) _level = maxLevel;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0A1931),
          foregroundColor: Colors.white,
          title: const Text(
            '🎓 المناهج الجامعية (صنعاء)',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF0A1931), Color(0xFF173B6C)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Specialties horizontal strip
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _specialties.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final s = _specialties[i];
                              final active = s['is_active'] == true;
                              final selected =
                                  _selectedSpecialty?['id'] == s['id'];
                              return InkWell(
                                onTap: () {
                                  if (!active) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'منهج ${s['name_ar']} قيد الإعداد الرسمي وسيُضاف قريباً!',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  setState(() => _selectedSpecialty = s);
                                  _loadSubjects();
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? const Color(0xFFD4AF37)
                                        : Colors.white.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    active
                                        ? (s['name_ar'] ?? '').toString()
                                        : '${s['name_ar']} (قريباً)',
                                    style: TextStyle(
                                      color: selected
                                          ? const Color(0xFF0A1931)
                                          : Colors.white.withValues(
                                              alpha: active ? 1 : 0.65),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Diploma vs Bachelor track
                        Row(
                          children: [
                            Expanded(
                              child: _trackBtn(
                                'diploma',
                                'دبلوم (3 مستويات • 6 أترام)',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _trackBtn(
                                'bachelor',
                                'بكالوريوس (4 مستويات • 8 أترام)',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Level selector
                        Row(
                          children: List.generate(maxLevel, (idx) {
                            final lvl = idx + 1;
                            final sel = _level == lvl;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                    left: idx == maxLevel - 1 ? 0 : 6),
                                child: InkWell(
                                  onTap: () {
                                    setState(() => _level = lvl);
                                    _loadSubjects();
                                  },
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: sel
                                          ? Colors.white
                                          : Colors.white
                                              .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'مستوى $lvl',
                                      style: TextStyle(
                                        color: sel
                                            ? const Color(0xFF0A1931)
                                            : Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 10),
                        // Semester selector
                        Row(
                          children: [
                            Expanded(
                              child: _semBtn(1, 'الفصل الدراسي الأول (الترم 1)'),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child:
                                  _semBtn(2, 'الفصل الدراسي الثاني (الترم 2)'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _subjects.isEmpty
                        ? const Center(
                            child: Text(
                              'لا توجد مواد مضافة في هذا الترم بعد',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(14),
                            itemCount: _subjects.length,
                            itemBuilder: (_, i) {
                              final sub = _subjects[i];
                              final hasCourse =
                                  (sub['linked_course_slug'] ?? '')
                                      .toString()
                                      .trim()
                                      .isNotEmpty;
                              return InkWell(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AcademicSubjectDetailPage(subject: sub),
                                  ),
                                ),
                                borderRadius: BorderRadius.circular(18),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 11),
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: hasCourse
                                          ? const Color(0xFFD4AF37)
                                              .withValues(alpha: 0.7)
                                          : const Color(0xFFE2E8F0),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.04),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF0A1931),
                                              Color(0xFF1D4E89)
                                            ],
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          '${i + 1}',
                                          style: const TextStyle(
                                            color: Color(0xFFFDE68A),
                                            fontWeight: FontWeight.w900,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              (sub['name_ar'] ?? '').toString(),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 14.5,
                                                color: Color(0xFF0F172A),
                                              ),
                                            ),
                                            if ((sub['name_en'] ?? '')
                                                .toString()
                                                .isNotEmpty)
                                              Text(
                                                (sub['name_en'] ?? '')
                                                    .toString(),
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: Color(0xFF64748B),
                                                ),
                                              ),
                                            const SizedBox(height: 6),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                _badge(
                                                  '${sub['credit_hours'] ?? 3} ساعات معتمدة',
                                                  const Color(0xFFEFF6FF),
                                                  const Color(0xFF1D4ED8),
                                                ),
                                                if (hasCourse)
                                                  _badge(
                                                    '✨ مرتبط بدورة تفاعلية/محاكي',
                                                    const Color(0xFFFFFBEB),
                                                    const Color(0xFFB45309),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.arrow_forward_ios_rounded,
                                        size: 16,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _trackBtn(String id, String label) {
    final sel = _track == id;
    return InkWell(
      onTap: () {
        setState(() {
          _track = id;
          if (id == 'diploma' && _level > 3) _level = 3;
        });
        _loadSubjects();
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: sel
              ? const Color(0xFF10B981)
              : Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }

  Widget _semBtn(int sem, String label) {
    final sel = _semester == sem;
    return InkWell(
      onTap: () {
        setState(() => _semester = sem);
        _loadSubjects();
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: sel
              ? const Color(0xFFD4AF37)
              : Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: sel ? const Color(0xFF0A1931) : Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.8,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

/// Subject detail page showing University Lectures + Linked Interactive Course + Ask Question.
class AcademicSubjectDetailPage extends StatefulWidget {
  final Map<String, dynamic> subject;
  const AcademicSubjectDetailPage({super.key, required this.subject});

  @override
  State<AcademicSubjectDetailPage> createState() =>
      _AcademicSubjectDetailPageState();
}

class _AcademicSubjectDetailPageState extends State<AcademicSubjectDetailPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _units = [];
  Map<String, dynamic>? _linkedCourse;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await Supabase.instance.client
          .from('academic_subject_units')
          .select()
          .eq('subject_id', widget.subject['id'])
          .order('unit_number', ascending: true);
      Map<String, dynamic>? course;
      final slug = (widget.subject['linked_course_slug'] ?? '').toString().trim();
      if (slug.isNotEmpty) {
        final c = await Supabase.instance.client
            .from('interactive_courses')
            .select()
            .eq('slug', slug)
            .maybeSingle();
        if (c != null) course = Map<String, dynamic>.from(c);
      }
      if (mounted) {
        setState(() {
          _units = List<Map<String, dynamic>>.from(rows as List);
          _linkedCourse = course;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nameAr = (widget.subject['name_ar'] ?? '').toString();
    final nameEn = (widget.subject['name_en'] ?? '').toString();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0A1931),
          foregroundColor: Colors.white,
          title: Text(
            nameAr,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0A1931), Color(0xFF173B6C)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.65),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nameAr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                        if (nameEn.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            nameEn,
                            style: const TextStyle(
                              color: Color(0xFFFDE68A),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          'المستوى ${widget.subject['level_number']} • الترم ${widget.subject['semester_number']} • ${widget.subject['credit_hours']} ساعات معتمدة',
                          style: const TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_linkedCourse != null) ...[
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              buildDeferredInteractiveCoursePage(_linkedCourse!),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF6D365), Color(0xFFD4AF37)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.auto_awesome_rounded,
                                color: Color(0xFF0A1931), size: 26),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'الدورة التفاعلية / المحاكي المرتبط بهذه المادة:',
                                    style: TextStyle(
                                      color: Color(0xFF0A1931),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  Text(
                                    (_linkedCourse!['title'] ?? '').toString(),
                                    style: const TextStyle(
                                      color: Color(0xFF0A1931),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.play_circle_fill_rounded,
                                color: Color(0xFF0A1931), size: 28),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Text(
                    '📖 المحاضرات والملخصات الجامعية',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15.5,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_units.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Text(
                        'محاضرات هذه المادة قيد الإعداد الأكاديمي العميق وستُضاف قريباً (يمكنك البدء بالدورة التفاعلية المرتبطة أعلاه أو إرسال سؤالك للمدرب أدناه).',
                        style: TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 13.5,
                          height: 1.55,
                        ),
                      ),
                    )
                  else
                    ..._units.map((u) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          child: ExpansionTile(
                            title: Text(
                              'المحاضرة ${u['unit_number']}: ${u['title']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: Color(0xFF0A1931),
                              ),
                            ),
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(14, 4, 14, 14),
                                child: RichMedicalLessonRenderer(
                                  rawContent: (u['content'] ?? '').toString(),
                                  accentColor: const Color(0xFF0A1931),
                                ),
                              ),
                            ],
                          ),
                        )),
                  LessonAskQuestionCard(
                    courseType: 'interactive',
                    courseId: widget.subject['id'].toString(),
                    courseTitle: 'منهج جامعي: $nameAr',
                    lessonId: 'subject_${widget.subject['id']}',
                    lessonTitle: nameAr,
                    instructorId: null,
                  ),
                ],
              ),
      ),
    );
  }
}

/// Admin page to manage University Curricula subjects & add new university lectures.
class AdminAcademicCurriculaPage extends StatefulWidget {
  const AdminAcademicCurriculaPage({super.key});

  @override
  State<AdminAcademicCurriculaPage> createState() =>
      _AdminAcademicCurriculaPageState();
}

class _AdminAcademicCurriculaPageState
    extends State<AdminAcademicCurriculaPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _subjects = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await Supabase.instance.client
          .from('academic_subjects')
          .select()
          .order('level_number', ascending: true)
          .order('semester_number', ascending: true)
          .order('sort_order', ascending: true);
      if (mounted) {
        setState(() {
          _subjects = List<Map<String, dynamic>>.from(rows as List);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addLectureDialog(Map<String, dynamic> sub) async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    final numCtrl = TextEditingController(text: '1');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('إضافة محاضرة — ${sub['name_ar']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: numCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'رقم المحاضرة'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان المحاضرة'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: contentCtrl,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'الشرح الجامعي المفصّل',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء')),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حفظ المحاضرة')),
          ],
        ),
      ),
    );
    if (ok != true || titleCtrl.text.trim().isEmpty) return;
    try {
      await Supabase.instance.client.from('academic_subject_units').insert({
        'subject_id': sub['id'],
        'unit_number': int.tryParse(numCtrl.text.trim()) ?? 1,
        'title': titleCtrl.text.trim(),
        'content': contentCtrl.text.trim(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF047857),
            content: Text('تم حفظ المحاضرة الجامعية بنجاح!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        appBar: AppBar(
          title: const Text(
            '🎓 إدارة المناهج الجامعية',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          backgroundColor: const Color(0xFF0A1931),
          foregroundColor: Colors.white,
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: _subjects.length,
                itemBuilder: (_, i) {
                  final s = _subjects[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      title: Text(
                        (s['name_ar'] ?? '').toString(),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: Text(
                        'مستوى ${s['level_number']} • ترم ${s['semester_number']} • ${s['credit_hours']} ساعات',
                      ),
                      trailing: ElevatedButton.icon(
                        onPressed: () => _addLectureDialog(s),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('إضافة محاضرة'),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
