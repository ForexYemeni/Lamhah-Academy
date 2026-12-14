// ======================================================
// LEARNING STATISTICS DASHBOARD
// ======================================================
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_core.dart';

class LearningStatsPage extends StatefulWidget {
  const LearningStatsPage({super.key});

  @override
  State<LearningStatsPage> createState() => _LearningStatsPageState();
}

class _LearningStatsPageState extends State<LearningStatsPage> {
  bool _loading = true;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _courseStats = [];
  List<Map<String, dynamic>> _recentQuizzes = [];
  List<Map<String, dynamic>> _difficultLessons = [];
  String? _error;

  final _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final uid = _supabase.auth.currentUser!.id;

      // 1. Overall enrollment counts
      final enrollmentsRaw = await _supabase
          .from('enrollments')
          .select('id, status, course_id, enrolled_at, completed_at, courses(title)')
          .eq('student_id', uid)
          .order('enrolled_at', ascending: false);
      final enrollments = List<Map<String, dynamic>>.from(enrollmentsRaw as List);

      final active = enrollments.where((e) => e['status'] == 'active').length;
      final completed = enrollments.where((e) => e['status'] == 'completed').length;

      // 2. Quiz attempts
      final attemptsRaw = await _supabase
          .from('quiz_attempts')
          .select(
              'id, score, passed, submitted_at, time_taken_seconds, tab_switches, quizzes(title, course_id, pass_percentage)')
          .eq('student_id', uid)
          .order('submitted_at', ascending: false)
          .limit(20);
      final attempts = List<Map<String, dynamic>>.from(attemptsRaw as List);

      final totalQuizzes = attempts.length;
      final passedQuizzes = attempts.where((a) => a['passed'] == true).length;
      final avgScore = attempts.isEmpty
          ? 0.0
          : attempts.map((a) => (a['score'] as num?)?.toDouble() ?? 0).reduce((a, b) => a + b) / attempts.length;
      final totalTimeSec = attempts.fold<int>(0, (sum, a) => sum + ((a['time_taken_seconds'] as num?)?.toInt() ?? 0));
      final totalTabSwitches = attempts.fold<int>(0, (sum, a) => sum + ((a['tab_switches'] as num?)?.toInt() ?? 0));

      // 3. Per-course progress
      // Fetch this user's lesson_progress once (not per course) to keep the page fast
      List<Map<String, dynamic>> progList = [];
      try {
        final progRaw = await _supabase
            .from('lesson_progress')
            .select('completed, watch_percent, last_position_seconds, total_duration_seconds, lesson_id')
            .eq('student_id', uid);
        progList = List<Map<String, dynamic>>.from(progRaw as List);
      } catch (_) {
        progList = [];
      }
      final List<Map<String, dynamic>> courseStats = [];
      for (final e in enrollments) {
        final cid = e['course_id'].toString();
        final title = (e['courses'] is Map ? e['courses']['title'] : 'دورة')?.toString() ?? 'دورة';
        int totalLessons = 0;
        int doneLessons = 0;
        double avgPct = 0;
        int totalWatchSec = 0;
        try {
          final lessonsRaw = await _supabase
              .from('lessons')
              .select('id, section_id, course_sections!inner(course_id)')
              .eq('course_sections.course_id', cid);
          final lessonIds = (lessonsRaw as List).map((l) => l['id'].toString()).toSet();
          totalLessons = lessonIds.length;
          final myProg = progList.where((p) => lessonIds.contains(p['lesson_id']?.toString())).toList();
          doneLessons = myProg.where((p) => p['completed'] == true).length;
          avgPct = myProg.isEmpty
              ? 0
              : myProg.map((p) => (p['watch_percent'] as num?)?.toDouble() ?? 0).reduce((a, b) => a + b) / myProg.length;
          totalWatchSec = myProg.fold<int>(0, (s, p) => s + ((p['last_position_seconds'] as num?)?.toInt() ?? 0));
        } catch (_) {
          totalLessons = 0;
        }
        courseStats.add({
          'course_id': cid,
          'title': title,
          'status': e['status']?.toString() ?? 'active',
          'total_lessons': totalLessons,
          'completed_lessons': doneLessons,
          'completion_pct': totalLessons > 0 ? (doneLessons / totalLessons * 100) : 0,
          'avg_watch_pct': avgPct,
          'total_watch_minutes': (totalWatchSec / 60).round(),
        });
      }

      // 4. Difficult lessons
      final List<Map<String, dynamic>> difficult = [];
      try {
        List<dynamic> lessonsRaw = [];
        final enrolledCourseIds = enrollments
            .map((e) => e['course_id']?.toString())
            .where((id) => id != null && id.isNotEmpty)
            .toSet()
            .toList();
        if (enrolledCourseIds.isNotEmpty) {
          try {
            lessonsRaw = await _supabase
                .from('lessons')
                .select('id, title, content_type, section_id, course_sections!inner(course_id, courses(title))')
                .inFilter('course_sections.course_id', enrolledCourseIds)
                .limit(100);
          } catch (_) {
            try {
              lessonsRaw = await _supabase
                  .from('lessons')
                  .select('id, title, content_type, course_sections!inner(course_id)')
                  .inFilter('course_sections.course_id', enrolledCourseIds)
                  .limit(100);
            } catch (_) {
              lessonsRaw = [];
            }
          }
        }
        // Reuse the already-fetched lesson_progress (single query per page load)
        final progMap = <String, Map<String, dynamic>>{};
        for (final p in progList) {
          progMap[p['lesson_id'].toString()] = p;
        }
        for (final l in lessonsRaw) {
          final lm = Map<String, dynamic>.from(l as Map);
          final lid = lm['id'].toString();
          final p = progMap[lid];
          final pct = (p?['watch_percent'] as num?)?.toDouble() ?? 0;
          final comp = p?['completed'] == true;
          if (!comp && pct < 50 && pct > 0) {
            String courseTitle = '';
            try {
              final cs = lm['course_sections'];
              if (cs is Map) {
                final c = cs['courses'];
                if (c is Map) courseTitle = c['title']?.toString() ?? '';
              }
            } catch (_) {}
            difficult.add({
              'title': lm['title']?.toString() ?? '',
              'course': courseTitle,
              'watch_pct': pct,
            });
          }
        }
        difficult.sort((a, b) => (a['watch_pct'] as num).compareTo(b['watch_pct'] as num));
      } catch (_) {}

      final atRisk = courseStats.where((c) => c['status'] == 'active' && (c['completion_pct'] as num) < 25).length;

      if (!mounted) return;
      setState(() {
        _summary = {
          'active_courses': active,
          'completed_courses': completed,
          'total_quizzes': totalQuizzes,
          'passed_quizzes': passedQuizzes,
          'avg_score': avgScore,
          'total_time_minutes': (totalTimeSec / 60).round(),
          'total_tab_switches': totalTabSwitches,
          'at_risk_courses': atRisk,
        };
        _courseStats = courseStats;
        _recentQuizzes = attempts.take(10).map((a) {
          return {
            'title': (a['quizzes'] is Map ? a['quizzes']['title'] : 'اختبار')?.toString() ?? 'اختبار',
            'score': (a['score'] as num?)?.toDouble() ?? 0,
            'passed': a['passed'] == true,
            'time_minutes': ((a['time_taken_seconds'] as num?)?.toInt() ?? 0) / 60,
            'date': a['submitted_at']?.toString(),
          };
        }).toList();
        _difficultLessons = difficult.take(8).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'حدث خطأ غير متوقع أثناء تحميل الإحصائيات. المحاولة تتم تلقائياً عند إعادة الفتح.';
        _loading = false;
      });
    }
  }

  String _fmtMin(int min) {
    if (min < 60) return '$min دقيقة';
    final h = min ~/ 60;
    final m = min % 60;
    return '$h ساعة $m د';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إحصائيات التعلم'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadStats,
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'تعذر تحميل الإحصائيات: $_error',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadStats,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Summary cards
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.6,
                        children: [
                          _statCard(Icons.school_rounded, 'الدورات النشطة', '${_summary['active_courses']}', LamhahColors.navy),
                          _statCard(Icons.emoji_events_rounded, 'الدورات المكتملة', '${_summary['completed_courses']}', Colors.green),
                          _statCard(Icons.quiz_rounded, 'الاختبارات', '${_summary['passed_quizzes']}/${_summary['total_quizzes']}', LamhahColors.gold),
                          _statCard(Icons.bar_chart_rounded, 'متوسط النتائج', '${(_summary['avg_score'] as num).toStringAsFixed(0)}%', Colors.indigo),
                          _statCard(Icons.timer_outlined, 'وقت الاختبارات', _fmtMin(_summary['total_time_minutes'] as int), Colors.teal),
                          _statCard(Icons.warning_amber_rounded, 'دورات تحتاج متابعة', '${_summary['at_risk_courses']}', Colors.orange),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Per-course progress
                      const Text(
                        'تقدم الدورات',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: LamhahColors.navy),
                      ),
                      const SizedBox(height: 10),
                      if (_courseStats.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Text('لا توجد دورات مسجلة.'),
                          ),
                        )
                      else
                        ...(_courseStats.map(
                          (c) => Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          c['title'],
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: c['status'] == 'completed' ? Colors.green.shade100 : LamhahColors.softBlue,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          c['status'] == 'completed' ? 'مكتملة' : 'نشطة',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: c['status'] == 'completed' ? Colors.green.shade800 : LamhahColors.navy,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: ((c['completion_pct'] as num) / 100).clamp(0.0, 1.0),
                                      minHeight: 8,
                                      backgroundColor: Colors.grey.shade200,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        c['completion_pct'] >= 100 ? Colors.green : LamhahColors.gold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${c['completed_lessons']}/${c['total_lessons']} درس مكتمل (${(c['completion_pct'] as num).toStringAsFixed(0)}%) • ${_fmtMin(c['total_watch_minutes'] as int)} مشاهدة',
                                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )),
                      const SizedBox(height: 20),
                      // Recent quizzes
                      const Text(
                        'أحدث الاختبارات',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: LamhahColors.navy),
                      ),
                      const SizedBox(height: 10),
                      if (_recentQuizzes.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Text('لم تقم بأي اختبارات بعد.'),
                          ),
                        )
                      else
                        ...(_recentQuizzes.map(
                          (q) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: Icon(
                                q['passed'] == true ? Icons.check_circle_rounded : Icons.cancel_rounded,
                                color: q['passed'] == true ? Colors.green : Colors.orange,
                                size: 28,
                              ),
                              title: Text(q['title'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                'النتيجة: ${(q['score'] as num).toStringAsFixed(0)}% • الوقت: ${(q['time_minutes'] as num).toStringAsFixed(1)} دقيقة',
                                style: const TextStyle(fontSize: 11),
                              ),
                              trailing: Text(
                                '${(q['score'] as num).toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: q['passed'] == true ? Colors.green : Colors.orange,
                                ),
                              ),
                            ),
                          ),
                        )),
                      const SizedBox(height: 20),
                      // Difficult lessons
                      if (_difficultLessons.isNotEmpty) ...[
                        const Text(
                          'دروس تحتاج مراجعة',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: LamhahColors.navy),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'دروس لم تكتمل وكانت نسبة المشاهدة/القراءة فيها منخفضة.',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                        const SizedBox(height: 10),
                        ...(_difficultLessons.map(
                          (d) => Card(
                            margin: const EdgeInsets.only(bottom: 6),
                            child: ListTile(
                              leading: const Icon(Icons.help_outline_rounded, color: Colors.orange),
                              title: Text(d['title'], style: const TextStyle(fontSize: 13)),
                              subtitle: Text(d['course'], style: const TextStyle(fontSize: 11)),
                              trailing: Text(
                                '${(d['watch_pct'] as num).toStringAsFixed(0)}%',
                                style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        )),
                      ],
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
    );
  }

  Widget _statCard(IconData icon, String label, String value, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const Spacer(),
            Text(
              value,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
            ),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}
