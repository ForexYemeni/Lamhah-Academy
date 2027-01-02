import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../interactive_courses/deferred_course_router.dart';
import '../interactive_courses/rich_medical_lesson_renderer.dart';
import '../lesson_questions/lesson_questions_feature.dart';
import 'semester_exam_and_pricing_widgets.dart';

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
  bool _systemEnabled = true;
  List<Map<String, dynamic>> _specialties = [];
  Map<String, dynamic>? _selectedSpecialty;
  String _track = 'bachelor'; // 'diploma' | 'bachelor'
  int _level = 1;
  int _semester = 1;
  List<Map<String, dynamic>> _subjects = [];
  Map<String, int> _unitCounts = {};
  Map<String, dynamic>? _currentPricing;
  bool _semesterUnlocked = true;
  bool _hasPendingEnrollment = false;

  @override
  void initState() {
    super.initState();
    _loadSpecialties();
  }

  Future<void> _loadSpecialties() async {
    setState(() => _loading = true);
    try {
      final client = Supabase.instance.client;
      final settings = await client
          .from('academy_settings')
          .select('curricula_enabled')
          .eq('id', 'global')
          .maybeSingle();
      final enabled = settings?['curricula_enabled'] != false;
      if (!enabled) {
        if (mounted) {
          setState(() {
            _systemEnabled = false;
            _loading = false;
          });
        }
        return;
      }

      final rows = await client
          .from('academic_specialties')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);
      final list = List<Map<String, dynamic>>.from(rows as List);
      if (mounted) {
        setState(() {
          _systemEnabled = true;
          _specialties = list;
          _selectedSpecialty = list.isNotEmpty ? list.first : null;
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
      final client = Supabase.instance.client;
      final pricingRow = await client
          .from('academic_semester_pricing')
          .select()
          .eq('specialty_id', spec['id'])
          .eq('level_number', _level)
          .eq('semester_number', _semester)
          .maybeSingle();

      bool unlocked = pricingRow == null || pricingRow['is_free'] == true;
      bool pending = false;

      if (!unlocked) {
        final uid = client.auth.currentUser?.id;
        if (uid != null) {
          final enrolls = await client
              .from('academic_semester_enrollments')
              .select()
              .eq('user_id', uid)
              .eq('specialty_id', spec['id'])
              .eq('level_number', _level);
          for (final e in (enrolls as List)) {
            final st = (e['status'] ?? '').toString();
            final pt = (e['payment_type'] ?? '').toString();
            final matchesSem = pt == 'level_bundle' || e['semester_number'] == _semester;
            if (matchesSem && st == 'approved') unlocked = true;
            if (matchesSem && st == 'pending') pending = true;
          }
        }
      }

      List<Map<String, dynamic>> list = [];
      try {
        final bridgeRows = await client
            .from('academic_specialty_subjects')
            .select(
                'id, specialty_id, subject_id, degree_track, level_number, semester_number, credit_hours, sort_order, is_active, academic_subjects(*)')
            .eq('specialty_id', spec['id'])
            .eq('level_number', _level)
            .eq('semester_number', _semester)
            .order('sort_order', ascending: true);
        for (final row in (bridgeRows as List)) {
          if (row['is_active'] == false) continue;
          final subObj = row['academic_subjects'];
          if (subObj is! Map) continue;
          final merged = Map<String, dynamic>.from(subObj);
          if (merged['is_active'] == false) continue;
          merged['level_number'] = row['level_number'] ?? merged['level_number'];
          merged['semester_number'] =
              row['semester_number'] ?? merged['semester_number'];
          merged['degree_track'] = row['degree_track'] ?? merged['degree_track'];
          if (row['credit_hours'] != null) {
            merged['credit_hours'] = row['credit_hours'];
          }
          final dt = (merged['degree_track'] ?? 'both').toString();
          if (dt == 'both' || dt == _track) {
            list.add(merged);
          }
        }
      } catch (_) {}

      if (list.isEmpty) {
        final rows = await client
            .from('academic_subjects')
            .select()
            .eq('specialty_id', spec['id'])
            .eq('level_number', _level)
            .eq('semester_number', _semester)
            .order('sort_order', ascending: true);
        list = List<Map<String, dynamic>>.from(rows as List).where((s) {
          if (s['is_active'] == false) return false;
          final dt = (s['degree_track'] ?? 'both').toString();
          return dt == 'both' || dt == _track;
        }).toList();
      }

      final counts = <String, int>{};
      if (list.isNotEmpty) {
        final ids = list.map((e) => e['id'].toString()).toList();
        final uRows = await client
            .from('academic_subject_units')
            .select('subject_id')
            .inFilter('subject_id', ids);
        for (final u in (uRows as List)) {
          final sid = (u['subject_id'] ?? '').toString();
          counts[sid] = (counts[sid] ?? 0) + 1;
        }
      }

      if (mounted) {
        setState(() {
          _currentPricing = pricingRow;
          _semesterUnlocked = unlocked;
          _hasPendingEnrollment = pending;
          _subjects = list;
          _unitCounts = counts;
        });
      }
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
            : !_systemEnabled
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0A1931), Color(0xFF173B6C)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                              color: const Color(0xFFD4AF37), width: 1.5),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.lock_outline_rounded,
                                color: Color(0xFFF3E5AB), size: 52),
                            SizedBox(height: 14),
                            Text(
                              'بوابة المناهج الجامعية متوقفة مؤقتاً',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'تقوم إدارة أكاديمية لمحة بتحديث وتنظيم المناهج الجامعية حالياً، وستعود متاحة قريباً.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF071327), Color(0xFF0F294D), Color(0xFF173B6C)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(26),
                      ),
                      border: const Border(
                        bottom: BorderSide(color: Color(0xFFD4AF37), width: 1.8),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0A1931).withValues(alpha: 0.22),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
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
                        : !_semesterUnlocked &&
                                _selectedSpecialty != null &&
                                _currentPricing != null
                            ? SingleChildScrollView(
                                child: AcademicSemesterPaywallCard(
                                  specialty: _selectedSpecialty!,
                                  levelNumber: _level,
                                  semesterNumber: _semester,
                                  pricing: _currentPricing!,
                                  hasPendingRequest: _hasPendingEnrollment,
                                  onSubmitted: _loadSubjects,
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(14),
                                itemCount: _subjects.length + 1,
                                itemBuilder: (_, idx) {
                                  if (idx == 0) {
                                    final isFree =
                                        _currentPricing?['is_free'] == true;
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF0A1931),
                                            Color(0xFF132F5C)
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                            color: const Color(0xFFD4AF37),
                                            width: 1.4),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                              Icons.workspace_premium_rounded,
                                              color: Color(0xFFF3E5AB),
                                              size: 34),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  isFree
                                                      ? '🎁 عرض مجاني 100% — الاختبار الشامل للترم'
                                                      : '🎓 الاختبار الشامل لنهاية الترم والشهادة 4K',
                                                  style: const TextStyle(
                                                    color: Color(0xFFF3E5AB),
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 13.5,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                const Text(
                                                  'اجتز اختبار الترم واحصل على شهادة معتمدة باسمك ونسبة نجاحك',
                                                  style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 11.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  const Color(0xFFD4AF37),
                                              foregroundColor:
                                                  const Color(0xFF0A1931),
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          10)),
                                            ),
                                            onPressed: _selectedSpecialty ==
                                                    null
                                                ? null
                                                : () => Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (_) =>
                                                            AcademicSemesterExamPage(
                                                          specialty:
                                                              _selectedSpecialty!,
                                                          levelNumber: _level,
                                                          semesterNumber:
                                                              _semester,
                                                          pricing:
                                                              _currentPricing ??
                                                                  const {},
                                                        ),
                                                      ),
                                                    ),
                                            child: const Text('ابدأ الاختبار',
                                                style: TextStyle(
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 12)),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                  final i = idx - 1;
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
                                                _badge(
                                                  '📚 ${_unitCounts[sub['id'].toString()] ?? 0} محاضرة جامعية',
                                                  const Color(0xFFECFDF5),
                                                  const Color(0xFF047857),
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
                                      Container(
                                        width: 32,
                                        height: 32,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0A1931)
                                              .withValues(alpha: 0.06),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 14,
                                          color: Color(0xFF0A1931),
                                        ),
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
            .select(
              'id, slug, title, subtitle, category, cover_asset, is_paid, price_usd, price_yer, '
              'is_published, built_in_key, category_id, pass_percentage, retake_fee_yer, '
              'exam_duration_minutes',
            )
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
    final summary = (widget.subject['summary'] ?? '').toString().trim();
    final isSem2 = (widget.subject['semester_number'] ?? 1) == 2;
    final totalMcqs = _units.fold<int>(
      0,
      (sum, u) => sum + ((u['quiz_json'] is List) ? (u['quiz_json'] as List).length : 0),
    );
    final totalTables = _units.where((u) => u['comparison_table'] != null).length;
    final isAssessmentElite =
        widget.subject['id']?.toString() == '440a1bc4-a542-4f24-bff7-cc97a8908a06' ||
        nameAr.contains('التقييم الصحي والفحص السريري');
    final isMicrobiologyImperial =
        widget.subject['id']?.toString() == 'bf6ff948-93ee-4d36-aa84-3d911f1204c8' ||
        nameAr.contains('الأحياء الدقيقة');
    final isBiochemMolecular =
        widget.subject['id']?.toString() == 'ad597ee9-727b-4126-8a54-c6542dbf33f6' ||
        nameAr.contains('الكيمياء الحيوية');
    final isPharmaRoyal =
        widget.subject['id']?.toString() == 'df6a3ea4-ad08-4a61-8b02-4f091926a050' ||
        nameAr.contains('علم الأدوية');
    final isPathologyRobbins =
        widget.subject['id']?.toString() == '8e4743ad-c7cf-4bc3-9c48-6bdd0dc9732e' ||
        nameAr.contains('علم الأمراض');
    final isNutritionEmerald =
        widget.subject['id']?.toString() == 'e6ec3e5c-4de7-4d12-b6b8-e3b85679eff2' ||
        nameAr.contains('التغذية الأساسية');
    final isMedSurgOneElite =
        widget.subject['id']?.toString() == '405f2265-08a8-4ef6-8728-5852eb129bdd' ||
        nameAr.contains('باطني جراحي 1');
    final isMedSurgTwoElite =
        widget.subject['id']?.toString() == 'c990827b-191b-4c61-bf77-b44422ed86e8' ||
        nameAr.contains('باطني جراحي 2');
    final isAppliedPharmaImperial =
        widget.subject['id']?.toString() == 'c12aab39-940f-4b54-aa6c-75d731f6beee' ||
        nameAr.contains('الأدوية التطبيقي');
    final isEliteTheme = isAssessmentElite ||
        isMicrobiologyImperial ||
        isBiochemMolecular ||
        isPharmaRoyal ||
        isPathologyRobbins ||
        isNutritionEmerald ||
        isMedSurgOneElite ||
        isMedSurgTwoElite ||
        isAppliedPharmaImperial;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isEliteTheme
            ? const Color(0xFFFAF9F6)
            : (isSem2 ? const Color(0xFFF8FAFC) : const Color(0xFFF3F6FB)),
        appBar: AppBar(
          backgroundColor: isMicrobiologyImperial
              ? const Color(0xFF064E3B)
              : (isAssessmentElite
                  ? const Color(0xFF091428)
                  : (isSem2 ? const Color(0xFF0B192C) : const Color(0xFF0A1931))),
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
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: isMicrobiologyImperial
                            ? const [
                                Color(0xFF064E3B),
                                Color(0xFF091428),
                                Color(0xFF0F766E),
                              ]
                            : (isAssessmentElite
                                ? const [
                                    Color(0xFF091428),
                                    Color(0xFF1E3A8A),
                                    Color(0xFF0F766E),
                                  ]
                                : (isSem2
                                    ? const [
                                        Color(0xFF0B192C),
                                        Color(0xFF0F4C5C),
                                        Color(0xFF0F766E),
                                      ]
                                    : const [Color(0xFF0A1931), Color(0xFF173B6C)])),
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFD4AF37).withValues(
                            alpha: (isEliteTheme || isSem2) ? 0.9 : 0.65),
                        width: (isEliteTheme || isSem2) ? 1.6 : 1.0,
                      ),
                      boxShadow: (isEliteTheme || isSem2)
                          ? [
                              BoxShadow(
                                color: const Color(0xFF091428).withValues(alpha: 0.25),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isEliteTheme || isSem2) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD4AF37).withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFD4AF37).withValues(alpha: 0.75),
                              ),
                            ),
                            child: Text(
                              isAppliedPharmaImperial
                                  ? '✦ APPLIED PHARMACOLOGY — IMPERIAL CLINICAL APOTHECARY'
                                  : (isMedSurgTwoElite
                                      ? '✦ MEDICAL-SURGICAL NURSING II — ROYAL SURGICAL EXCELLENCE'
                                      : (isMedSurgOneElite
                                          ? '✦ MEDICAL-SURGICAL NURSING I — ROYAL CLINICAL EXCELLENCE'
                                          : (isNutritionEmerald
                                              ? '✦ BASIC NUTRITION — EMERALD VITALITY EDITION'
                                              : (isPathologyRobbins
                                                  ? '✦ GENERAL & SYSTEMIC PATHOLOGY — ROBBINS ELITE EDITION'
                                                  : (isPharmaRoyal
                                                      ? '✦ CLINICAL PHARMACOLOGY — ROYAL APOTHECARY EDITION'
                                                      : (isBiochemMolecular
                                                          ? '✦ CLINICAL BIOCHEMISTRY — ROYAL MOLECULAR EDITION'
                                                          : (isMicrobiologyImperial
                                                              ? '✦ MICROBIOLOGY — IMPERIAL SCIENCE EDITION'
                                                              : (isAssessmentElite
                                                                  ? '✦ CLINICAL ASSESSMENT — ROYAL PLATINUM EDITION'
                                                                  : '✦ SEMESTER TWO — SIGNATURE ELITE EDITION')))))))),
                              style: const TextStyle(
                                color: Color(0xFFF3E5AB),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Text(
                          nameAr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                        if (nameEn.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            nameEn,
                            style: const TextStyle(
                              color: Color(0xFFFDE68A),
                              fontSize: 12.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        if (summary.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            summary,
                            style: const TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 12.2,
                              height: 1.5,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _eliteChip(Icons.school_rounded,
                                'المستوى ${widget.subject['level_number']} • الفصل ${widget.subject['semester_number']}'),
                            _eliteChip(Icons.schedule_rounded,
                                '${widget.subject['credit_hours']} ساعات معتمدة'),
                            _eliteChip(Icons.menu_book_rounded, '${_units.length} وحدات'),
                            if (totalTables > 0)
                              _eliteChip(Icons.table_chart_rounded, '$totalTables جداول علمية'),
                            if (totalMcqs > 0)
                              _eliteChip(Icons.quiz_rounded, '$totalMcqs سؤال تفاعلي'),
                          ],
                        ),
                        if (isSem2) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _openSem2ClinicalSimulator(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD4AF37),
                                foregroundColor: const Color(0xFF0B192C),
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.biotech_rounded, size: 19),
                              label: const Text(
                                'تشغيل المحاكي السريري التفاعلي (حساب الجرعات & العزل PPE)',
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
                              ),
                            ),
                          ),
                        ],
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
                    ..._units.map((u) {
                      final quizList = (u['quiz_json'] is List)
                          ? List<Map<String, dynamic>>.from(
                              (u['quiz_json'] as List)
                                  .whereType<Map>()
                                  .map((e) => Map<String, dynamic>.from(e)),
                            )
                          : <Map<String, dynamic>>[];
                      final pearls = (u['exam_pearls'] ?? '').toString().trim();
                      final unitNum = int.tryParse('${u['unit_number']}') ?? 1;
                      final accentColor = isMicrobiologyImperial
                          ? switch (unitNum) {
                              1 => const Color(0xFF065F46), // Deep Emerald
                              2 => const Color(0xFF0F766E), // Royal Teal
                              3 => const Color(0xFF9F1239), // Virology Crimson
                              4 => const Color(0xFFB45309), // Antique Gold
                              _ => const Color(0xFF1E3A8A), // Immunology Navy
                            }
                          : (isAssessmentElite
                              ? switch (unitNum) {
                                  1 => const Color(0xFF1D4ED8), // Royal Sapphire
                                  2 => const Color(0xFF9F1239), // Crimson Heart
                                  3 => const Color(0xFF0F766E), // Emerald Teal
                                  4 => const Color(0xFF4338CA), // Deep Indigo Neuro
                                  _ => const Color(0xFFB45309), // Champagne Amber
                                }
                              : const Color(0xFF1D4E89));
                      final unitIcon = isMicrobiologyImperial
                          ? switch (unitNum) {
                              1 => Icons.biotech_rounded,
                              2 => Icons.science_rounded,
                              3 => Icons.coronavirus_rounded,
                              4 => Icons.bug_report_rounded,
                              _ => Icons.vaccines_rounded,
                            }
                          : switch (unitNum) {
                              1 => Icons.medical_services_rounded,
                              2 => Icons.monitor_heart_rounded,
                              3 => Icons.air_rounded,
                              4 => Icons.psychology_rounded,
                              _ => Icons.accessibility_new_rounded,
                            };
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isEliteTheme
                                ? accentColor.withValues(alpha: 0.42)
                                : const Color(0xFFD4AF37).withValues(alpha: 0.45),
                            width: isEliteTheme ? 1.5 : 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (isEliteTheme
                                      ? accentColor
                                      : const Color(0xFF0A1931))
                                  .withValues(alpha: isEliteTheme ? 0.11 : 0.06),
                              blurRadius: isEliteTheme ? 18 : 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            leading: Container(
                              width: isEliteTheme ? 44 : 38,
                              height: isEliteTheme ? 44 : 38,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                  colors: isEliteTheme
                                      ? [const Color(0xFF091428), accentColor]
                                      : const [Color(0xFF0A1931), Color(0xFF1D4E89)],
                                ),
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: const Color(0xFFD4AF37),
                                  width: 1.2,
                                ),
                              ),
                              child: isEliteTheme
                                  ? Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(unitIcon, color: const Color(0xFFF3E5AB), size: 17),
                                        Text(
                                          '$unitNum',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 10.5,
                                            height: 1.1,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(
                                      '${u['unit_number']}',
                                      style: const TextStyle(
                                        color: Color(0xFFFDE68A),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                      ),
                                    ),
                            ),
                            title: Text(
                              'المحاضرة ${u['unit_number']}: ${u['title']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: Color(0xFF0A1931),
                              ),
                            ),
                            subtitle: quizList.isNotEmpty
                                ? Text(
                                    isEliteTheme
                                        ? 'مرجع جامعي شامل • جدول مقارن • ${quizList.length} سؤالاً تفاعلياً • ~25 دقيقة'
                                        : 'شرح جامعي شامل • ${quizList.length} أسئلة تفاعلية بالتصحيح الفوري',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: isEliteTheme
                                          ? accentColor
                                          : const Color(0xFF0F766E),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : null,
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(14, 6, 14, 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    RichMedicalLessonRenderer(
                                      rawContent: (u['content'] ?? '').toString(),
                                      accentColor: const Color(0xFF0A1931),
                                    ),
                                    if (u['comparison_table'] is Map &&
                                        ((u['comparison_table'] as Map)['rows']
                                                is List) &&
                                        (((u['comparison_table'] as Map)['rows']
                                                as List)
                                            .isNotEmpty)) ...[
                                      const SizedBox(height: 14),
                                      _buildComparisonTableCard(
                                        Map<String, dynamic>.from(
                                            u['comparison_table'] as Map),
                                      ),
                                    ],
                                    if (pearls.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.all(13),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFFBEB),
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: const Color(0xFFF59E0B)
                                                .withValues(alpha: 0.6),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              '🎯 خلاصة الامتحان الذهبية (High-Yield Pearls)',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 12.5,
                                                color: Color(0xFFB45309),
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              pearls,
                                              style: const TextStyle(
                                                fontSize: 12.8,
                                                color: Color(0xFF78350F),
                                                height: 1.55,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    if (quizList.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      _LectureInteractiveQuiz(
                                          questions: quizList),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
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

  Widget _eliteChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFFFDE68A)),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  void _openSem2ClinicalSimulator(BuildContext context) {
    final desiredCtrl = TextEditingController(text: '500');
    final haveCtrl = TextEditingController(text: '250');
    final volCtrl = TextEditingController(text: '5');
    int ppeIndex = 0;
    const ppeCases = [
      (
        'مريض سل رئوي نشط (Active Pulmonary TB)',
        'عزل هوائي (Airborne): كمامة N95 + غرفة ضغط سالب + إغلاق الباب دائماً.',
      ),
      (
        'مريض إنفلونزا أو التهاب سحايا بكتيري',
        'عزل رذاذي (Droplet): كمامة جراحية ضمن مسافة 1–2 متر + واقي عينين عند الرذاذ.',
      ),
      (
        'مريض بكتيريا مقاومة (MRSA) أو إسهال C. difficile',
        'عزل تلامسي (Contact): قفازات + مريول واقٍ (Gown) + غسل اليدين بالماء والصابون في C. diff!',
      ),
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          final d = double.tryParse(desiredCtrl.text.trim()) ?? 0;
          final h = double.tryParse(haveCtrl.text.trim()) ?? 1;
          final v = double.tryParse(volCtrl.text.trim()) ?? 1;
          final doseResult = h > 0 ? (d / h) * v : 0.0;
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: const Color(0xFFF8FAFC),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: const Row(
                children: [
                  Icon(Icons.biotech_rounded, color: Color(0xFF0F766E)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'المحاكي السريري — الفصل الثاني',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: Color(0xFF0B192C),
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '1️⃣ محاكي حساب الجرعة الدوائية: (D ÷ H) × V',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: Color(0xFF0B192C),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: desiredCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'الموصوفة (D)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (_) => setSt(() {}),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: haveCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'المتوفرة (H)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (_) => setSt(() {}),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: volCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'الحجم (V)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (_) => setSt(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F766E).withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF0F766E)),
                      ),
                      child: Text(
                        '✅ الجرعة المحسوبة: ${doseResult.toStringAsFixed(2)} mL / وحدة',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F766E),
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    const Divider(height: 22),
                    const Text(
                      '2️⃣ محاكي اختيار احتياطات العزل ومعدات الوقاية (PPE):',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: Color(0xFF0B192C),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: List.generate(ppeCases.length, (i) {
                        final sel = ppeIndex == i;
                        return ChoiceChip(
                          label: Text(
                            i == 0 ? 'سل رئوي TB' : (i == 1 ? 'إنفلونزا/سحايا' : 'MRSA / C.diff'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: sel ? Colors.white : const Color(0xFF0B192C),
                            ),
                          ),
                          selected: sel,
                          selectedColor: const Color(0xFF0B192C),
                          onSelected: (_) => setSt(() => ppeIndex = i),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B192C),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ppeCases[ppeIndex].$1,
                            style: const TextStyle(
                              color: Color(0xFFFDE68A),
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ppeCases[ppeIndex].$2,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إغلاق'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildComparisonTableCard(Map<String, dynamic> tbl) {
    final title = (tbl['title'] ?? 'جدول مقارنة علمي').toString();
    final headers = (tbl['headers'] is List)
        ? (tbl['headers'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final rows = (tbl['rows'] is List)
        ? (tbl['rows'] as List)
            .whereType<List>()
            .map((r) => r.map((c) => c.toString()).toList())
            .toList()
        : <List<String>>[];
    if (headers.isEmpty || rows.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF0A1931).withValues(alpha: 0.22),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A1931).withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0A1931), Color(0xFF1D4E89)],
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.table_chart_rounded,
                      color: Color(0xFFE0B43E), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 12.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(const Color(0xFFF1F5F9)),
                dataRowMinHeight: 40,
                dataRowMaxHeight: 72,
                columnSpacing: 16,
                horizontalMargin: 12,
                columns: headers
                    .map(
                      (h) => DataColumn(
                        label: Text(
                          h,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12.2,
                            color: Color(0xFF0A1931),
                          ),
                        ),
                      ),
                    )
                    .toList(),
                rows: rows.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final r = entry.value;
                  return DataRow(
                    color: WidgetStateProperty.all(
                      idx.isEven ? Colors.white : const Color(0xFFF8FAFC),
                    ),
                    cells: List.generate(
                      headers.length,
                      (cIdx) => DataCell(
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 210),
                          child: Text(
                            cIdx < r.length ? r[cIdx] : '',
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              fontWeight: cIdx == 0
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: cIdx == 0
                                  ? const Color(0xFF0A1931)
                                  : const Color(0xFF334155),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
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
  static const _navyDark = Color(0xFF0A1931);
  static const _navy = Color(0xFF132F5C);
  static const _gold = Color(0xFFD4AF37);
  static const _goldSoft = Color(0xFFF3E5AB);
  static const _emerald = Color(0xFF059669);
  static const _crimson = Color(0xFFDC2626);

  bool _loading = true;
  bool _systemEnabled = true;
  List<Map<String, dynamic>> _specialties = [];
  List<Map<String, dynamic>> _allMasterSubjects = [];
  List<Map<String, dynamic>> _bridgeLinks = [];
  String? _selectedSpecialtyId;
  int _filterLevel = 0; // 0 = all
  int _filterSemester = 0; // 0 = all
  String _search = '';
  List<Map<String, dynamic>> _subjects = [];
  Map<String, int> _unitCounts = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final client = Supabase.instance.client;
      final settingsRow = await client
          .from('academy_settings')
          .select('curricula_enabled')
          .eq('id', 'global')
          .maybeSingle();
      final specsRows = await client
          .from('academic_specialties')
          .select()
          .order('sort_order', ascending: true);
      final subsRows = await client
          .from('academic_subjects')
          .select()
          .order('level_number', ascending: true)
          .order('semester_number', ascending: true)
          .order('sort_order', ascending: true);
      final unitsRows =
          await client.from('academic_subject_units').select('subject_id');
      List<Map<String, dynamic>> bridgeList = [];
      try {
        final bRows = await client
            .from('academic_specialty_subjects')
            .select(
                'id, specialty_id, subject_id, degree_track, level_number, semester_number, credit_hours, sort_order, is_active, academic_subjects(*)')
            .order('level_number', ascending: true)
            .order('semester_number', ascending: true)
            .order('sort_order', ascending: true);
        for (final row in (bRows as List)) {
          final subObj = row['academic_subjects'];
          if (subObj is! Map) continue;
          final merged = Map<String, dynamic>.from(subObj);
          merged['bridge_id'] = row['id'];
          merged['specialty_id'] = row['specialty_id'];
          merged['level_number'] = row['level_number'] ?? merged['level_number'];
          merged['semester_number'] =
              row['semester_number'] ?? merged['semester_number'];
          merged['degree_track'] = row['degree_track'] ?? merged['degree_track'];
          if (row['credit_hours'] != null) {
            merged['credit_hours'] = row['credit_hours'];
          }
          merged['is_active'] =
              row['is_active'] != false && merged['is_active'] != false;
          bridgeList.add(merged);
        }
      } catch (_) {}

      final counts = <String, int>{};
      for (final u in (unitsRows as List)) {
        final sid = (u['subject_id'] ?? '').toString();
        counts[sid] = (counts[sid] ?? 0) + 1;
      }
      final specs = List<Map<String, dynamic>>.from(specsRows as List);
      final masterSubs = List<Map<String, dynamic>>.from(subsRows as List);
      if (mounted) {
        setState(() {
          _systemEnabled = settingsRow?['curricula_enabled'] != false;
          _specialties = specs;
          _selectedSpecialtyId ??=
              specs.isNotEmpty ? specs.first['id'].toString() : null;
          _allMasterSubjects = masterSubs;
          _bridgeLinks = bridgeList;
          _subjects = bridgeList.isNotEmpty ? bridgeList : masterSubs;
          _unitCounts = counts;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleGlobalSystem(bool val) async {
    setState(() => _systemEnabled = val);
    try {
      await Supabase.instance.client
          .from('academy_settings')
          .update({'curricula_enabled': val}).eq('id', 'global');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: val ? _emerald : _crimson,
          content: Text(val
              ? 'تم تشغيل نظام المناهج الجامعية بالكامل'
              : 'تم إيقاف نظام المناهج الجامعية مؤقتاً'),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  Future<void> _toggleSpecialty(Map<String, dynamic> spec, bool val) async {
    try {
      await Supabase.instance.client
          .from('academic_specialties')
          .update({'is_active': val}).eq('id', spec['id']);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  Future<void> _toggleSubject(Map<String, dynamic> sub, bool val) async {
    try {
      if (sub['bridge_id'] != null) {
        await Supabase.instance.client
            .from('academic_specialty_subjects')
            .update({'is_active': val}).eq('id', sub['bridge_id']);
      } else {
        await Supabase.instance.client
            .from('academic_subjects')
            .update({'is_active': val}).eq('id', sub['id']);
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  Future<void> _linkSharedSubjectDialog() async {
    if (_selectedSpecialtyId == null || _allMasterSubjects.isEmpty) return;
    String? pickedSubId = _allMasterSubjects.first['id'].toString();
    int lvl = _filterLevel > 0 ? _filterLevel : 1;
    int sem = _filterSemester > 0 ? _filterSemester : 1;
    String track = 'bachelor';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Row(
              children: [
                Icon(Icons.link_rounded, color: _navyDark),
                SizedBox(width: 8),
                Text('ربط مادة مشتركة بالتخصص',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: _navyDark)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'اربط أي مادة موجودة بنفس محاضراتها واختباراتها مباشرة دون تكرارها:',
                    style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: pickedSubId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'اختر المادة المرجعية',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: _allMasterSubjects
                        .map((m) => DropdownMenuItem<String>(
                              value: m['id'].toString(),
                              child: Text(
                                '${m['name_ar']} (م${m['level_number']} • ت${m['semester_number']})',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setD(() => pickedSubId = v),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: lvl,
                          decoration: InputDecoration(
                            labelText: 'المستوى',
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          items: [1, 2, 3, 4]
                              .map((e) => DropdownMenuItem(
                                  value: e, child: Text('مستوى $e')))
                              .toList(),
                          onChanged: (v) => setD(() => lvl = v ?? 1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: sem,
                          decoration: InputDecoration(
                            labelText: 'الترم',
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          items: [1, 2]
                              .map((e) => DropdownMenuItem(
                                  value: e, child: Text('ترم $e')))
                              .toList(),
                          onChanged: (v) => setD(() => sem = v ?? 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: track,
                    decoration: InputDecoration(
                      labelText: 'المسار الدراسي',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'bachelor', child: Text('بكالوريوس')),
                      DropdownMenuItem(value: 'diploma', child: Text('دبلوم')),
                      DropdownMenuItem(
                          value: 'both', child: Text('بكالوريوس ودبلوم معاً')),
                    ],
                    onChanged: (v) => setD(() => track = v ?? 'bachelor'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('إلغاء')),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _navyDark, foregroundColor: _goldSoft),
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.link_rounded, size: 18),
                label: const Text('ربط الآن',
                    style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true || pickedSubId == null) return;
    try {
      await Supabase.instance.client.from('academic_specialty_subjects').upsert(
        {
          'specialty_id': _selectedSpecialtyId,
          'subject_id': pickedSubId,
          'degree_track': track,
          'level_number': lvl,
          'semester_number': sem,
          'is_active': true,
        },
        onConflict: 'specialty_id,subject_id,degree_track',
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: _emerald,
            content: Text('تم ربط المادة المشتركة بالتخصص بنجاح دون تكرار!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ أثناء الربط: $e')));
      }
    }
  }

  Future<void> _deleteSubject(Map<String, dynamic> sub) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد حذف المنهج',
              style: TextStyle(fontWeight: FontWeight.w900, color: _crimson)),
          content: Text(
              'هل أنت متأكد من حذف منهج «${sub['name_ar']}» وجميع محاضراته نهائياً؟ لا يمكن التراجع عن هذا الإجراء.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _crimson),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف نهائياً',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
    if (confirm != true) return;
    try {
      await Supabase.instance.client
          .from('academic_subject_units')
          .delete()
          .eq('subject_id', sub['id']);
      await Supabase.instance.client
          .from('academic_subjects')
          .delete()
          .eq('id', sub['id']);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              backgroundColor: _crimson, content: Text('تم حذف المنهج بنجاح')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  Future<void> _addSubjectDialog() async {
    if (_selectedSpecialtyId == null) return;
    final nameArCtrl = TextEditingController();
    final nameEnCtrl = TextEditingController();
    final levelCtrl = TextEditingController(
        text: _filterLevel > 0 ? '$_filterLevel' : '1');
    final semCtrl = TextEditingController(
        text: _filterSemester > 0 ? '$_filterSemester' : '1');
    final hoursCtrl = TextEditingController(text: '3');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إضافة منهج جامعي جديد'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameArCtrl,
                    decoration:
                        const InputDecoration(labelText: 'اسم المنهج (عربي)')),
                TextField(
                    controller: nameEnCtrl,
                    decoration: const InputDecoration(
                        labelText: 'اسم المنهج (إنجليزي)')),
                TextField(
                    controller: levelCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'المستوى (1-4)')),
                TextField(
                    controller: semCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'الترم (1-2)')),
                TextField(
                    controller: hoursCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'الساعات المعتمدة')),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء')),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('إضافة المنهج')),
          ],
        ),
      ),
    );
    if (ok != true || nameArCtrl.text.trim().isEmpty) return;
    try {
      await Supabase.instance.client.from('academic_subjects').insert({
        'specialty_id': _selectedSpecialtyId,
        'degree_track': 'both',
        'level_number': int.tryParse(levelCtrl.text.trim()) ?? 1,
        'semester_number': int.tryParse(semCtrl.text.trim()) ?? 1,
        'name_ar': nameArCtrl.text.trim(),
        'name_en': nameEnCtrl.text.trim(),
        'credit_hours': int.tryParse(hoursCtrl.text.trim()) ?? 3,
        'is_active': true,
      });
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  Future<void> _addLectureDialog(Map<String, dynamic> sub) async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    final nextNum = (_unitCounts[sub['id'].toString()] ?? 0) + 1;
    final numCtrl = TextEditingController(text: '$nextNum');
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
        'unit_number': int.tryParse(numCtrl.text.trim()) ?? nextNum,
        'title': titleCtrl.text.trim(),
        'content': contentCtrl.text.trim(),
      });
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: _emerald,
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
    final filtered = _subjects.where((s) {
      if (_selectedSpecialtyId != null &&
          s['specialty_id']?.toString() != _selectedSpecialtyId) {
        return false;
      }
      if (_filterLevel > 0 && s['level_number'] != _filterLevel) return false;
      if (_filterSemester > 0 && s['semester_number'] != _filterSemester) {
        return false;
      }
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        final ar = (s['name_ar'] ?? '').toString().toLowerCase();
        final en = (s['name_en'] ?? '').toString().toLowerCase();
        if (!ar.contains(q) && !en.contains(q)) return false;
      }
      return true;
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF2F6FB),
        appBar: AppBar(
          title: const Text(
            '🎓 مركز إدارة المناهج الجامعية',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.monetization_on_rounded, color: _goldSoft),
              tooltip: 'التسعير والعروض والطلبات',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      AdminSemesterPricingPage(specialties: _specialties),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.link_rounded, color: _goldSoft),
              tooltip: 'ربط مادة مشتركة بالتخصص',
              onPressed: _linkSharedSubjectDialog,
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded, color: _goldSoft),
              tooltip: 'إضافة منهج جديد',
              onPressed: _addSubjectDialog,
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load,
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  // 1. Global Master ON/OFF Control Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _systemEnabled
                            ? [_navyDark, _navy]
                            : [const Color(0xFF450A0A), _crimson],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _gold, width: 1.4),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _systemEnabled
                              ? Icons.verified_user_rounded
                              : Icons.power_settings_new_rounded,
                          color: _goldSoft,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'التحكم الشامل بنظام المناهج الجامعية',
                                style: TextStyle(
                                    color: _goldSoft,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _systemEnabled
                                    ? 'النظام يعمل ومتاح لجميع الطلاب حالياً'
                                    : 'النظام متوقف بالكامل مؤقتاً عن الطلاب',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _systemEnabled,
                          activeColor: _gold,
                          onChanged: _toggleGlobalSystem,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 1.5 Luxury Executive Stats Row
                  Row(
                    children: [
                      Expanded(
                        child: _adminStatCard(
                          'التخصصات',
                          '${_specialties.length}',
                          Icons.school_rounded,
                          _navyDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _adminStatCard(
                          'مواد التخصص',
                          '${filtered.length}',
                          Icons.menu_book_rounded,
                          _emerald,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _adminStatCard(
                          'إجمالي المحاضرات',
                          '${_unitCounts.values.fold<int>(0, (a, b) => a + b)}',
                          Icons.auto_stories_rounded,
                          const Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 2. Specialties Luxury Strip with ON/OFF Switch
                  const Text('التخصصات الجامعية (تشغيل / إيقاف)',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _navyDark,
                          fontSize: 14)),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 92,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _specialties.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, i) {
                        final sp = _specialties[i];
                        final isSel =
                            sp['id'].toString() == _selectedSpecialtyId;
                        final active = sp['is_active'] != false;
                        return GestureDetector(
                          onTap: () => setState(() =>
                              _selectedSpecialtyId = sp['id'].toString()),
                          child: Container(
                            width: 210,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isSel ? _navyDark : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: isSel ? _gold : Colors.grey.shade300,
                                  width: isSel ? 1.6 : 1),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  (sp['name_ar'] ?? '').toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                    color: isSel ? _goldSoft : _navyDark,
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      active ? 'مفعّل' : 'متوقف',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: active ? _emerald : _crimson,
                                      ),
                                    ),
                                    Switch(
                                      value: active,
                                      activeColor: _gold,
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      onChanged: (v) => _toggleSpecialty(sp, v),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 3. Search + Level/Semester Filter
                  TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: InputDecoration(
                      hintText: 'ابحث عن منهج جامعي...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (int lvl = 0; lvl <= 4; lvl++)
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChoiceChip(
                              label: Text(lvl == 0 ? 'كل المستويات' : 'مستوى $lvl'),
                              selected: _filterLevel == lvl,
                              selectedColor: _navyDark,
                              labelStyle: TextStyle(
                                color: _filterLevel == lvl
                                    ? _goldSoft
                                    : _navyDark,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                              onSelected: (_) =>
                                  setState(() => _filterLevel = lvl),
                            ),
                          ),
                        const SizedBox(width: 8),
                        for (int sem = 0; sem <= 2; sem++)
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChoiceChip(
                              label: Text(sem == 0 ? 'كل الأترام' : 'ترم $sem'),
                              selected: _filterSemester == sem,
                              selectedColor: _gold,
                              labelStyle: const TextStyle(
                                  color: _navyDark,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12),
                              onSelected: (_) =>
                                  setState(() => _filterSemester = sem),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 4. Luxury Subject Cards (Toggle ON/OFF, Add Lecture, Delete Subject)
                  ...filtered.map((s) {
                    final active = s['is_active'] != false;
                    final count = _unitCounts[s['id'].toString()] ?? 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: active
                              ? _gold.withValues(alpha: 0.45)
                              : _crimson.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (s['name_ar'] ?? '').toString(),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14.5,
                                        color: active
                                            ? _navyDark
                                            : Colors.grey.shade600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'مستوى ${s['level_number']} • ترم ${s['semester_number']} • ${s['credit_hours']} ساعات • $count محاضرة',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF475569)),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: active,
                                activeColor: _emerald,
                                onChanged: (v) => _toggleSubject(s, v),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _navyDark,
                                    foregroundColor: _goldSoft,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                  onPressed: () => _addLectureDialog(s),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('إضافة محاضرة',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _crimson,
                                  side: const BorderSide(color: _crimson),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                                onPressed: () => _deleteSubject(s),
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 18),
                                label: const Text('حذف',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w800)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }

  Widget _adminStatCard(
      String label, String value, IconData icon, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: accent,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive University Quiz widget with instant Right/Wrong feedback and full rationale.
class _LectureInteractiveQuiz extends StatefulWidget {
  final List<Map<String, dynamic>> questions;
  const _LectureInteractiveQuiz({required this.questions});

  @override
  State<_LectureInteractiveQuiz> createState() =>
      _LectureInteractiveQuizState();
}

class _LectureInteractiveQuizState extends State<_LectureInteractiveQuiz> {
  final Map<int, int> _picked = {};

  @override
  Widget build(BuildContext context) {
    int correctCount = 0;
    for (int i = 0; i < widget.questions.length; i++) {
      final ans = int.tryParse('${widget.questions[i]['correct'] ?? 0}') ?? 0;
      if (_picked[i] == ans) correctCount++;
    }

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0A1931), Color(0xFF132F5C)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD4AF37).withValues(alpha: 0.7),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.quiz_rounded,
                  color: Color(0xFFFDE68A), size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'اختبار المحاضرة التفاعلي (تصحيح فوري مع التفسير)',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFD4AF37),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$correctCount / ${widget.questions.length}',
                  style: const TextStyle(
                    color: Color(0xFF0A1931),
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(widget.questions.length, (qi) {
            final q = widget.questions[qi];
            final opts = (q['options'] is List)
                ? (q['options'] as List).map((e) => e.toString()).toList()
                : <String>[];
            final correctIdx = int.tryParse('${q['correct'] ?? 0}') ?? 0;
            final rationale = (q['rationale'] ?? '').toString();
            final picked = _picked[qi];
            final answered = picked != null;
            final isRight = answered && picked == correctIdx;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'س${qi + 1}: ${(q['q'] ?? '').toString()}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(opts.length, (oi) {
                    Color bg = Colors.white.withValues(alpha: 0.08);
                    Color border = Colors.white.withValues(alpha: 0.2);
                    IconData? icon;
                    Color iconColor = Colors.white;
                    if (answered) {
                      if (oi == correctIdx) {
                        bg = const Color(0xFF059669).withValues(alpha: 0.28);
                        border = const Color(0xFF34D399);
                        icon = Icons.check_circle_rounded;
                        iconColor = const Color(0xFF6EE7B7);
                      } else if (oi == picked) {
                        bg = const Color(0xFFDC2626).withValues(alpha: 0.28);
                        border = const Color(0xFFF87171);
                        icon = Icons.cancel_rounded;
                        iconColor = const Color(0xFFFCA5A5);
                      }
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: InkWell(
                        onTap: () => setState(() => _picked[qi] = oi),
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  opts[oi],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (icon != null)
                                Icon(icon, color: iconColor, size: 20),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  if (answered) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: isRight
                            ? const Color(0xFF065F46).withValues(alpha: 0.55)
                            : const Color(0xFF7F1D1D).withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: isRight
                              ? const Color(0xFF34D399)
                              : const Color(0xFFF87171),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRight
                                ? '✅ إجابة صحيحة! أحسنت'
                                : '❌ إجابة خاطئة — إليك التفسير العلمي:',
                            style: TextStyle(
                              color: isRight
                                  ? const Color(0xFF6EE7B7)
                                  : const Color(0xFFFCA5A5),
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            rationale,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

