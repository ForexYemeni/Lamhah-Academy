import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/app_core.dart';
import '../../core/telegram_media_service.dart';
import '../subscriptions/alt_system_page.dart';
import '../../core/perf_cache.dart';
import '../certificates/certificate_view_page.dart';
import '../lesson_questions/lesson_questions_feature.dart';
import '../interactive_courses/ecg_mastery_page.dart';
import '../interactive_courses/interactive_courses_admin_page.dart';
import '../instructor_application/instructor_application_page.dart';
import '../payments/payments_and_wallet_page.dart';
import '../quizzes/quizzes_and_assignments_page.dart';
import 'web_media_platform.dart' show WebMediaHandle;
import 'web_media_platform.dart'
    if (dart.library.html) 'web_media_platform_web.dart' as web_media;

String lessonTypeLabelAr(String? type) {
  switch (type) {
    case 'video':
      return 'فيديو تعليمي';
    case 'audio':
      return 'درس صوتي';
    case 'pdf':
      return 'ملف PDF';
    case 'image':
      return 'صورة توضيحية';
    case 'text':
      return 'مقالة نصية';
    case 'external_link':
      return 'مرجع خارجي';
    default:
      return 'درس تعليمي';
  }
}

IconData lessonTypeIcon(String? type) {
  switch (type) {
    case 'video':
      return Icons.play_circle_fill_rounded;
    case 'audio':
      return Icons.headphones_rounded;
    case 'pdf':
      return Icons.picture_as_pdf_rounded;
    case 'image':
      return Icons.image_rounded;
    case 'text':
      return Icons.menu_book_rounded;
    case 'external_link':
      return Icons.link_rounded;
    default:
      return Icons.play_lesson_rounded;
  }
}

Color lessonTypeColor(String? type) {
  switch (type) {
    case 'video':
      return const Color(0xFF2563EB);
    case 'audio':
      return const Color(0xFF7C3AED);
    case 'pdf':
      return const Color(0xFFDC2626);
    case 'image':
      return const Color(0xFF059669);
    case 'text':
      return LamhahColors.navy;
    default:
      return LamhahColors.blue;
  }
}

String formatDurationAr(int? seconds) {
  final s = seconds ?? 0;
  if (s <= 0) return '';
  final mins = (s / 60).ceil();
  return '$mins د';
}

// ======================================================
// STUDENT COURSES CATALOG & MY LIBRARY (PREMIUM REDESIGN)
// ======================================================

/// Royal navy-gold architectural fallback cover shared by catalog & detail pages

Widget defaultCourseCoverBanner(String category) {
  return Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF0B1120), LamhahColors.navy, LamhahColors.blue],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ),
    ),
    alignment: Alignment.center,
    child: Stack(
      alignment: Alignment.center,
      children: [
        // Decorative royal gold arcs
        Positioned(
          top: -30,
          left: -30,
          child: Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Color(0xFF22D3EE).withValues(alpha: 0.22),
                width: 14,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -40,
          right: -20,
          child: Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Color(0xFF22D3EE).withValues(alpha: 0.16),
                width: 18,
              ),
            ),
          ),
        ),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Color(0xFF22D3EE).withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Color(0xFF22D3EE).withValues(alpha: 0.55),
                ),
              ),
              child: const Icon(
                Icons.school_rounded,
                size: 34,
                color: Color(0xFF22D3EE),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              category,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'أكاديمية لمحة للتعليم والتدريب',
              style: TextStyle(
                color: Color(0xFF22D3EE),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class CoursesCatalogPage extends StatefulWidget {
  final bool myLibraryOnly;
  final bool embeddedInHub;

  const CoursesCatalogPage({
    super.key,
    this.myLibraryOnly = false,
    this.embeddedInHub = false,
  });

  @override
  State<CoursesCatalogPage> createState() => _CoursesCatalogPageState();
}

class _CoursesCatalogPageState extends State<CoursesCatalogPage> {
  bool loading = true;
  List<Map<String, dynamic>> courses = [];
  List<Map<String, dynamic>> categories = [];
  Set<String> enrolledCourseIds = {};
  Set<String> favoriteIds = {};
  Map<String, String> instructorNames = {};
  Map<String, double> avgRatings = {};
  Map<String, int> reviewCounts = {};
  Map<String, double> progressByCourse = {};
  Map<String, int> totalLessonsByCourse = {};

  String? selectedCategoryId;
  String? selectedLevel;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    loadCatalog();
  }

  Future<void> loadCatalog() async {
    final user = supabase.auth.currentUser;
    final uid = user?.id;
    LamhahPerfCache.instance.ensureAuthBound(supabase);
    final cacheKey = LamhahCacheKeys.coursesCatalog(widget.myLibraryOnly);
    final cached = LamhahPerfCache.instance.get<Map<String, dynamic>>(
      cacheKey,
      uid: uid,
    );
    if (cached != null) {
      setState(() {
        categories = (cached['categories'] as List? ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        courses = (cached['courses'] as List? ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        enrolledCourseIds = Set<String>.from(
          (cached['enrolled'] as Iterable? ?? const []).map((e) => e.toString()),
        );
        favoriteIds = Set<String>.from(
          (cached['favorites'] as Iterable? ?? const []).map((e) => e.toString()),
        );
        instructorNames = (cached['instructors'] as Map? ?? const {}).map(
          (k, v) => MapEntry(k.toString(), v.toString()),
        );
        avgRatings = (cached['avgRatings'] as Map? ?? const {}).map(
          (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
        );
        reviewCounts = (cached['reviewCounts'] as Map? ?? const {}).map(
          (k, v) => MapEntry(k.toString(), (v as num).toInt()),
        );
        progressByCourse = (cached['progress'] as Map? ?? const {}).map(
          (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
        );
        totalLessonsByCourse = (cached['totalLessons'] as Map? ?? const {}).map(
          (k, v) => MapEntry(k.toString(), (v as num).toInt()),
        );
        loading = false;
      });
    } else if (!widget.myLibraryOnly) {
      // Fall back to LamhahSmartPrefetcher's warmed courses_list_v1 for 0ms first visit
      final prefetched = LamhahPerfCache.instance.get<List>(
        LamhahCacheKeys.coursesList,
        uid: uid,
      );
      if (prefetched != null && prefetched.isNotEmpty) {
        setState(() {
          courses = prefetched
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          loading = false;
        });
      } else {
        setState(() => loading = true);
      }
    } else {
      setState(() => loading = true);
    }

    try {
      List<dynamic> catRows = [];
      final enrolledSet = <String>{};
      final favSet = <String>{};
      List<Map<String, dynamic>> courseList = [];

      // Batch 1: run core queries IN PARALLEL (1 round-trip instead of 4!)
      await Future.wait([
        () async {
          catRows = await supabase
              .from('categories')
              .select('id, name')
              .eq('is_active', true)
              .order('sort_order', ascending: true);
        }(),
        if (uid != null)
          () async {
            final enrollRows = await supabase
                .from('enrollments')
                .select('course_id')
                .eq('student_id', uid)
                .not('course_id', 'is', null)
                .inFilter('status', ['active', 'completed']);
            for (final e in (enrollRows as List)) {
              final cid = e['course_id']?.toString();
              if (cid != null && cid.isNotEmpty && cid != 'null') {
                enrolledSet.add(cid);
              }
            }
          }(),
        if (uid != null)
          () async {
            final favRows = await supabase
                .from('course_favorites')
                .select('course_id')
                .eq('student_id', uid);
            favSet.addAll(
              (favRows as List).map((e) => e['course_id'].toString()),
            );
          }(),
        if (!widget.myLibraryOnly)
          () async {
            final cRows = await supabase
                .from('courses')
                .select('id, instructor_id, category_id, title, slug, short_description, level, language, cover_path, price, currency, is_free, status, published_at, created_at, original_price, discount_label, categories(name)')
                .eq('status', 'published')
                .order('created_at', ascending: false);
            courseList = List<Map<String, dynamic>>.from(cRows);
          }(),
      ]);

      if (widget.myLibraryOnly && enrolledSet.isNotEmpty) {
        final cRows = await supabase
            .from('courses')
            .select('id, instructor_id, category_id, title, slug, short_description, level, language, cover_path, price, currency, is_free, status, published_at, created_at, original_price, discount_label, categories(name)')
            .eq('status', 'published')
            .inFilter('id', enrolledSet.toList())
            .order('created_at', ascending: false);
        courseList = List<Map<String, dynamic>>.from(cRows);
      }

      // Render courses IMMEDIATELY after Batch 1 — zero waiting for ratings/progress!
      if (!mounted) return;
      final catList = List<Map<String, dynamic>>.from(catRows);
      setState(() {
        categories = catList;
        courses = courseList;
        enrolledCourseIds = enrolledSet;
        favoriteIds = favSet;
        loading = false;
      });

      // Batch 2: enrich instructor names, ratings, and progress IN PARALLEL in the background
      final instIds = courseList
          .where((c) => c['instructor_id'] != null)
          .map((c) => c['instructor_id'].toString())
          .toSet()
          .toList();
      final instMap = <String, String>{};
      final ratingSum = <String, double>{};
      final ratingCount = <String, int>{};
      final progressMap = <String, double>{};
      final lessonsCountMap = <String, int>{};

      await Future.wait([
        if (instIds.isNotEmpty)
          () async {
            try {
              final pRows = await supabase
                  .rpc('get_public_profiles', params: {'p_ids': instIds});
              if (pRows is List) {
                for (final p in pRows) {
                  instMap[p['id'].toString()] =
                      (p['full_name'] ?? 'مدرب الأكاديمية').toString();
                }
              }
            } catch (_) {}
          }(),
        if (courseList.isNotEmpty)
          () async {
            try {
              final cids = courseList.map((c) => c['id'].toString()).toList();
              final rRows = await supabase
                  .from('course_reviews')
                  .select('course_id, rating')
                  .eq('is_visible', true)
                  .inFilter('course_id', cids);
              for (final r in (rRows as List)) {
                final cid = r['course_id'].toString();
                final val = (num.tryParse(r['rating'].toString()) ?? 0).toDouble();
                ratingSum[cid] = (ratingSum[cid] ?? 0) + val;
                ratingCount[cid] = (ratingCount[cid] ?? 0) + 1;
              }
            } catch (_) {}
          }(),
        if (uid != null && enrolledSet.isNotEmpty)
          () async {
            try {
              final secRows = await supabase
                  .from('course_sections')
                  .select('id, course_id')
                  .inFilter('course_id', enrolledSet.toList())
                  .order('sort_order', ascending: true);
              final secToCourse = <String, String>{};
              for (final s in (secRows as List)) {
                secToCourse[s['id'].toString()] = s['course_id'].toString();
              }
              if (secToCourse.isNotEmpty) {
                final lessonRows = await supabase
                    .from('lessons')
                    .select('id, section_id')
                    .inFilter('section_id', secToCourse.keys.toList())
                    .order('sort_order', ascending: true);
                final lessonToCourse = <String, String>{};
                for (final l in (lessonRows as List)) {
                  final cid = secToCourse[l['section_id'].toString()];
                  if (cid != null) {
                    lessonToCourse[l['id'].toString()] = cid;
                    lessonsCountMap[cid] = (lessonsCountMap[cid] ?? 0) + 1;
                  }
                }
                if (lessonToCourse.isNotEmpty) {
                  final progRows = await supabase
                      .from('lesson_progress')
                      .select('lesson_id')
                      .eq('student_id', uid)
                      .eq('completed', true)
                      .inFilter('lesson_id', lessonToCourse.keys.toList());
                  final donePerCourse = <String, int>{};
                  for (final p in (progRows as List)) {
                    final cid = lessonToCourse[p['lesson_id'].toString()];
                    if (cid != null) {
                      donePerCourse[cid] = (donePerCourse[cid] ?? 0) + 1;
                    }
                  }
                  for (final cid in enrolledSet) {
                    final total = lessonsCountMap[cid] ?? 0;
                    final done = donePerCourse[cid] ?? 0;
                    progressMap[cid] =
                        total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
                  }
                }
              }
            } catch (_) {}
          }(),
      ]);

      final avgMap = <String, double>{};
      ratingSum.forEach((cid, sum) {
        final cnt = ratingCount[cid] ?? 1;
        avgMap[cid] = sum / cnt;
      });

      LamhahPerfCache.instance.set(
        cacheKey,
        {
          'categories': catList,
          'courses': courseList,
          'enrolled': enrolledSet,
          'favorites': favSet,
          'instructors': instMap,
          'avgRatings': avgMap,
          'reviewCounts': ratingCount,
          'progress': progressMap,
          'totalLessons': lessonsCountMap,
        },
        uid: uid,
      );

      if (!mounted) return;
      setState(() {
        instructorNames = instMap;
        avgRatings = avgMap;
        reviewCounts = ratingCount;
        progressByCourse = progressMap;
        totalLessonsByCourse = lessonsCountMap;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      if (courses.isEmpty) {
        showMessage(context, 'تعذر تحميل الدورات', isError: true);
      }
    }
  }

  Future<void> toggleFavorite(String courseId) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    final isFav = favoriteIds.contains(courseId);
    try {
      if (isFav) {
        await supabase
            .from('course_favorites')
            .delete()
            .eq('student_id', uid)
            .eq('course_id', courseId);
        setState(() => favoriteIds.remove(courseId));
      } else {
        await supabase.from('course_favorites').insert({
          'student_id': uid,
          'course_id': courseId,
        });
        setState(() => favoriteIds.add(courseId));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final filtered = courses.where((c) {
      if (selectedCategoryId != null &&
          c['category_id']?.toString() != selectedCategoryId) {
        return false;
      }
      if (selectedLevel != null && c['level']?.toString() != selectedLevel) {
        return false;
      }
      if (searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        final title = c['title'].toString().toLowerCase();
        final desc = c['short_description'].toString().toLowerCase();
        return title.contains(q) || desc.contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.myLibraryOnly ? 'مكتبتي التعليمية' : 'تصفّح الدورات التدريبية',
        ),
        actions: const [CurrencySelectorAction()],
      ),
      body: loading
          ? pageLoading()
          : RefreshIndicator(
              onRefresh: loadCatalog,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF0B1120),
                                  Color(0xFF1E1B4B),
                                  Color(0xFF0F172A),
                                ],
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                              ),
                              border: Border.all(
                                color: const Color(0xFF06B6D4)
                                    .withValues(alpha: 0.35),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0B1120)
                                      .withValues(alpha: 0.25),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF4F46E5),
                                            Color(0xFF06B6D4),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(
                                        widget.myLibraryOnly
                                            ? Icons.local_library_rounded
                                            : Icons.auto_awesome_rounded,
                                        color: Colors.white,
                                        size: 26,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            widget.myLibraryOnly
                                                ? 'دوراتي المشترك بها (${courses.length})'
                                                : 'اكتشف مسارك التعليمي القادم',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 19,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            widget.myLibraryOnly
                                                ? 'تابع دروسك المرئية والصوتية وملفات الـ PDF وأكمل تقدمك لإصدار الشهادة'
                                                : '${filtered.length} دورة تدريبية متكاملة بالصوت والفيديو والتطبيق العملي',
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: TextField(
                                    onChanged: (v) =>
                                        setState(() => searchQuery = v),
                                    decoration: InputDecoration(
                                      hintText:
                                          'ابحث باسم الدورة أو المهارة...',
                                      prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        color: LamhahColors.navy,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: BorderSide.none,
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!widget.myLibraryOnly && !widget.embeddedInHub)
                            const InteractiveCoursesSectionWidget(),
                          if (!widget.myLibraryOnly &&
                              categories.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _filterPill(
                                    label: 'جميع المجالات',
                                    selected: selectedCategoryId == null,
                                    onTap: () => setState(
                                      () => selectedCategoryId = null,
                                    ),
                                  ),
                                  ...categories.map((cat) {
                                    final cid = cat['id'].toString();
                                    return _filterPill(
                                      label: cat['name'].toString(),
                                      selected: selectedCategoryId == cid,
                                      onTap: () => setState(
                                        () => selectedCategoryId = cid,
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _levelChip(null, 'كل المستويات'),
                                  _levelChip('beginner', 'مبتدئ'),
                                  _levelChip('intermediate', 'متوسط'),
                                  _levelChip('advanced', 'متقدم'),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (filtered.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.myLibraryOnly
                                    ? Icons.school_outlined
                                    : Icons.search_off_rounded,
                                size: 64,
                                color: Colors.black26,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                widget.myLibraryOnly
                                    ? 'لم تشترك في أي دورة بعد.\nاستكشف الدورات التعليمية وابدأ التعلم الآن!'
                                    : 'لا توجد دورات مطابقة لفلتر البحث الحالي.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 430,
                          mainAxisExtent: 392,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, idx) => _buildCourseCard(filtered[idx]),
                          childCount: filtered.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _filterPill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
                  )
                : null,
            color: selected ? null : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? const Color(0xFF06B6D4)
                  : const Color(0xFFCBD5E1),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : const Color(0xFF0F172A),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _levelChip(String? val, String label) {
    final selected = selectedLevel == val;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : const Color(0xFF1E293B),
          ),
        ),
        selected: selected,
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFF0B1120),
        side: BorderSide(
          color: selected ? const Color(0xFF22D3EE) : Colors.black12,
        ),
        onSelected: (_) => setState(() => selectedLevel = val),
      ),
    );
  }

  Widget _buildCourseCard(Map<String, dynamic> course) {
    final cid = course['id'].toString();
    final enrolled = enrolledCourseIds.contains(cid);
    final isFav = favoriteIds.contains(cid);
    final price = num.tryParse(course['price'].toString()) ?? 0;
    final originalPrice =
        num.tryParse(course['original_price']?.toString() ?? '');
    final discountPercent =
        calculateDiscountPercent(price, originalPrice);
    final hasDiscount = discountPercent > 0 && !enrolled;
    final discountLabel = (course['discount_label'] ?? '').toString().trim();
    final isFree = course['is_free'] == true || price == 0;
    final catName = ((course['categories'] as Map?)?['name'] ?? 'عام').toString();
    final instName =
        (course['instructor_id'] != null ? instructorNames[course['instructor_id'].toString()] : null) ?? 'مدرب الأكاديمية';
    final coverUrl =
        publicStorageUrl('course-covers', course['cover_path']?.toString());
    final avg = avgRatings[cid];
    final revCount = reviewCounts[cid] ?? 0;
    final progress = progressByCourse[cid] ?? 0.0;
    final totalLessons = totalLessonsByCourse[cid] ?? 0;
    final isCompleted = enrolled && progress >= 1.0;
    final isInProgress = enrolled && progress > 0 && !isCompleted;

    return Card(
      elevation: 4,
      shadowColor: LamhahColors.navy.withValues(alpha: 0.16),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: InkWell(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CourseDetailPage(
                course: course,
                instructorName: instName,
              ),
            ),
          );
          loadCatalog();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 168,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (coverUrl != null)
                    Image.network(
                      coverUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => defaultCourseCoverBanner(catName),
                    )
                  else
                    defaultCourseCoverBanner(catName),
                  // Modern Obsidian-Cyan gradient overlay
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF0B1120).withValues(alpha: 0.45),
                          Colors.transparent,
                          const Color(0xFF0B1120).withValues(alpha: 0.85),
                        ],
                      ),
                    ),
                  ),
                  // Category pill (top-right)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B1120).withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFF22D3EE).withValues(alpha: 0.55),
                        ),
                      ),
                      child: Text(
                        catName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  // Favorite button (top-left)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => toggleFavorite(cid),
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            size: 20,
                            color: isFav ? Colors.red : LamhahColors.navy,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Ultra-luxury discount ribbon (corner, top-left below favorite)
                  if (hasDiscount)
                    Positioned(
                      top: 52,
                      left: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFE11D48), Color(0xFFBE123C)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: const BorderRadius.only(
                            topRight: Radius.circular(4),
                            bottomRight: Radius.circular(14),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                          border: Border.all(
                            color: Color(0xFF22D3EE).withValues(alpha: 0.65),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.local_offer_rounded,
                                  size: 14,
                                  color: Color(0xFF22D3EE),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'خصم $discountPercent%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            if (discountLabel.isNotEmpty)
                              Text(
                                discountLabel,
                                style: const TextStyle(
                                  color: Color(0xFF22D3EE),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  // Price pill with strikethrough original price (bottom-right)
                  Positioned(
                    bottom: 10,
                    right: 10,
                    child: ListenableBuilder(
                      listenable: PlatformConfig.instance,
                      builder: (context, _) {
                        final cfg = PlatformConfig.instance;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: enrolled
                                ? LinearGradient(
                                    colors: [
                                      Colors.green.shade700,
                                      Colors.green.shade500,
                                    ],
                                  )
                                : isFree
                                    ? const LinearGradient(
                                        colors: [
                                          Color(0xFF0F766E),
                                          Color(0xFF0D9488),
                                        ],
                                      )
                                    : const LinearGradient(
                                        colors: [
                                          Color(0xFF22D3EE),
                                          Color(0xFF06B6D4),
                                        ],
                                      ),
                            borderRadius: BorderRadius.circular(13),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 7,
                                offset: const Offset(0, 3),
                              ),
                            ],
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.5),
                            ),
                          ),
                          child: enrolled
                              ? const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'مشترك ✓',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                )
                              : isFree
                                  ? const Text(
                                      'مجانية',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12.5,
                                      ),
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (hasDiscount && originalPrice != null)
                                          Text(
                                            cfg.formatPriceUsd(originalPrice),
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.85),
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w600,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                              decorationColor: Colors.white,
                                              decorationThickness: 1.4,
                                            ),
                                          ),
                                        Text(
                                          cfg.formatPriceUsd(price),
                                          style: const TextStyle(
                                            color: Color(0xFF0B1120),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ],
                                    ),
                        );
                      },
                    ),
                  ),
                  // Level pill (bottom-left)
                  Positioned(
                    bottom: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        levelLabelAr(course['level']?.toString()),
                        style: const TextStyle(
                          color: LamhahColors.navy,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course['title'].toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                        color: LamhahColors.navy,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      (course['short_description'] ?? '').toString().isEmpty
                          ? 'دورة تدريبية تطبيقية شاملة مقدمة عبر أكاديمية لمحة.'
                          : course['short_description'].toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                    // Royal gold progress bar for enrolled courses
                    if (enrolled) ...[
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isCompleted
                                  ? Colors.green.withValues(alpha: 0.14)
                                  : Color(0xFF22D3EE).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isCompleted
                                    ? Colors.green.withValues(alpha: 0.4)
                                    : Color(0xFF0891B2)
                                        .withValues(alpha: 0.5),
                              ),
                            ),
                            child: Text(
                              isCompleted
                                  ? 'مكتملة ✓'
                                  : isInProgress
                                      ? 'قيد التعلم'
                                      : 'لم تبدأ بعد',
                              style: TextStyle(
                                color: isCompleted
                                    ? Colors.green.shade700
                                    : Color(0xFF0891B2),
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 7,
                                backgroundColor: LamhahColors.softBlue,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isCompleted
                                      ? Colors.green.shade600
                                      : Color(0xFF0891B2),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            '${(progress * 100).round()}%',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: LamhahColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const Spacer(),
                    Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [LamhahColors.navy, LamhahColors.blue],
                            ),
                            border: Border.all(
                              color: Color(0xFF22D3EE),
                              width: 1.2,
                            ),
                          ),
                          child: Text(
                            instName.isNotEmpty ? instName.characters.first : 'م',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF22D3EE),
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            instName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        if (totalLessons > 0) ...[
                          const Icon(
                            Icons.play_lesson_rounded,
                            size: 15,
                            color: LamhahColors.blue,
                          ),
                          Text(
                            ' $totalLessons درس',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.black54,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (avg != null) ...[
                          const Icon(Icons.star_rounded,
                              color: Colors.amber, size: 17),
                          Text(
                            '${avg.toStringAsFixed(1)} ($revCount)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        gradient: enrolled
                            ? LinearGradient(
                                colors: [
                                  Colors.green.shade700,
                                  Colors.green.shade500,
                                ],
                              )
                            : const LinearGradient(
                                colors: [LamhahColors.navy, LamhahColors.blue],
                              ),
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: (enrolled
                                    ? Colors.green.shade700
                                    : LamhahColors.navy)
                                .withValues(alpha: 0.22),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            enrolled
                                ? Icons.play_circle_fill_rounded
                                : Icons.visibility_outlined,
                            size: 18,
                            color: enrolled
                                ? Colors.white
                                : Color(0xFF22D3EE),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            enrolled
                                ? 'متابعة التعلّم الآن'
                                : 'عرض المنهج والتفاصيل',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

}

// ======================================================
// COURSE DETAIL, PROGRESS BAR, CURRICULUM & INLINE PLAYER LAUNCHER
// ======================================================

class CourseDetailPage extends StatefulWidget {
  final Map<String, dynamic> course;
  final String instructorName;

  const CourseDetailPage({
    super.key,
    required this.course,
    required this.instructorName,
  });

  @override
  State<CourseDetailPage> createState() => _CourseDetailPageState();
}

class _CourseDetailPageState extends State<CourseDetailPage> {
  bool loading = true;
  bool enrolling = false;
  bool isEnrolled = false;
  bool isAdmin = false;
  bool sequentialLock = false;
  bool preventSeek = false;
  int activeTab = 0; // 0 = المنهج والوحدات (أعلى الشاشة افتراضياً), 1 = عن الدورة, 2 = التقييمات
  String? selectedSectionFilter;
  List<Map<String, dynamic>> sections = [];
  Map<String, List<Map<String, dynamic>>> lessonsBySection = {};
  List<Map<String, dynamic>> flatLessons = [];
  Set<String> completedLessonIds = {};
  Set<String> lockedLessonIds = {};
  Map<String, Map<String, dynamic>> lessonProgressMap = {};
  List<Map<String, dynamic>> reviews = [];

  @override
  void initState() {
    super.initState();
    loadDetails();
  }

  Future<void> loadDetails() async {
    try {
      final user = supabase.auth.currentUser;
      final uid = user?.id;
      final cid = widget.course['id'].toString();
      LamhahPerfCache.instance.ensureAuthBound(supabase);

      // Instant SWR render from user-scoped cache (0ms on repeat visits)
      final detailCacheKey = LamhahCacheKeys.courseDetail(cid);
      final cached = LamhahPerfCache.instance.get<Map<String, dynamic>>(
        detailCacheKey,
        uid: uid,
        maxAge: const Duration(minutes: 10),
      );
      if (cached != null && mounted) {
        final cachedSec = (cached['sections'] as List? ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        final cachedFlat = (cached['flatLessons'] as List? ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        final cachedLMap = <String, List<Map<String, dynamic>>>{};
        for (final l in cachedFlat) {
          final sid = l['section_id']?.toString() ?? '';
          cachedLMap.putIfAbsent(sid, () => []).add(l);
        }
        final cachedProg = <String, Map<String, dynamic>>{};
        final rawProg = cached['lessonProgressMap'] as Map?;
        if (rawProg != null) {
          rawProg.forEach((k, v) {
            if (v is Map) {
              cachedProg[k.toString()] = Map<String, dynamic>.from(v);
            }
          });
        }
        setState(() {
          isEnrolled = cached['isEnrolled'] == true;
          isAdmin = cached['isAdmin'] == true;
          sequentialLock = cached['sequentialLock'] == true;
          preventSeek = cached['preventSeek'] == true;
          sections = cachedSec;
          lessonsBySection = cachedLMap;
          flatLessons = cachedFlat;
          completedLessonIds = Set<String>.from(
            (cached['completedLessonIds'] as Iterable? ?? const [])
                .map((e) => e.toString()),
          );
          lockedLessonIds = Set<String>.from(
            (cached['lockedLessonIds'] as Iterable? ?? const [])
                .map((e) => e.toString()),
          );
          lessonProgressMap = cachedProg;
          reviews = (cached['reviews'] as List? ?? const [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          loading = false;
        });
      }

      bool enrolled = false;
      bool admin = false;
      bool seqLock = false;
      bool prevSeek = false;
      List<dynamic> secRows = [];
      dynamic outlineRows;
      List<dynamic> revRows = [];

      // Wave 1: run ALL independent queries in PARALLEL (1 round-trip instead of 5).
      // Lesson content is intentionally NOT prefetched here — it loads on demand
      // when the student opens a specific lesson in LessonViewerPage.
      await Future.wait([
        if (uid != null)
          () async {
            try {
              final prof = await supabase
                  .from('profiles')
                  .select('role')
                  .eq('id', uid)
                  .maybeSingle();
              admin = prof?['role'] == 'admin';
            } catch (_) {}
          }(),
        if (uid != null)
          () async {
            try {
              final enroll = await supabase
                  .from('enrollments')
                  .select('id, status')
                  .eq('student_id', uid)
                  .eq('course_id', cid)
                  .maybeSingle();
              enrolled = enroll != null &&
                  (enroll['status'] == 'active' || enroll['status'] == 'completed');
            } catch (_) {}
          }(),
        () async {
          secRows = await supabase
              .from('course_sections')
              .select('id, course_id, title, sort_order')
              .eq('course_id', cid)
              .order('sort_order', ascending: true);
        }(),
        () async {
          outlineRows = await supabase.rpc(
            'get_course_curriculum_outline',
            params: {'p_course_id': cid},
          );
        }(),
        () async {
          try {
            revRows = await supabase
                .from('course_reviews')
                .select('id, course_id, student_id, rating, comment, created_at')
                .eq('course_id', cid)
                .eq('is_visible', true)
                .order('created_at', ascending: false)
                .limit(50);
          } catch (_) {}
        }(),
        () async {
          try {
            final courseMeta = await supabase
                .from('courses')
                .select('sequential_lock, prevent_seek')
                .eq('id', cid)
                .maybeSingle();
            seqLock = courseMeta?['sequential_lock'] == true;
            prevSeek = courseMeta?['prevent_seek'] == true;
          } catch (e) {
            debugPrint('course lock settings unavailable: $e');
          }
        }(),
      ]);

      final secList = List<Map<String, dynamic>>.from(secRows);
      final lMap = <String, List<Map<String, dynamic>>>{};
      final orderedLessons = <Map<String, dynamic>>[];

      if (outlineRows is List) {
        for (final row in outlineRows) {
          final outlineMap = Map<String, dynamic>.from(row);
          final sid = outlineMap['section_id'].toString();
          lMap.putIfAbsent(sid, () => []).add(outlineMap);
          orderedLessons.add(outlineMap);
        }
      }

      final doneSet = <String>{};
      final progressMap = <String, Map<String, dynamic>>{};
      final lockSet = <String>{};
      bool finalEnrolled = enrolled;

      // Wave 2: run dependent student-only queries IN PARALLEL (at most 1 extra round-trip).
      await Future.wait([
        if (enrolled && uid != null && orderedLessons.isNotEmpty)
          () async {
            try {
              final progRows = await supabase
                  .from('lesson_progress')
                  .select(
                    'lesson_id, completed, watch_percent, last_position_seconds, total_duration_seconds',
                  )
                  .eq('student_id', uid)
                  .inFilter(
                    'lesson_id',
                    orderedLessons.map((l) => l['id'].toString()).toList(),
                  );
              for (final p in (progRows as List)) {
                final pm = Map<String, dynamic>.from(p);
                final lid = p['lesson_id'].toString();
                progressMap[lid] = pm;
                if (p['completed'] == true) doneSet.add(lid);
              }
            } catch (_) {}
          }(),
        if (enrolled && uid != null && seqLock)
          () async {
            try {
              final ls = await supabase.rpc(
                'get_course_lesson_state',
                params: {'p_course_id': cid},
              );
              if (ls is Map && ls['lessons'] is List) {
                for (final l in (ls['lessons'] as List)) {
                  final lm = Map<String, dynamic>.from(l as Map);
                  if (lm['is_locked'] == true) {
                    lockSet.add(lm['lesson_id'].toString());
                  }
                }
              }
            } catch (e) {
              debugPrint('lesson state RPC unavailable: $e');
            }
          }(),
        if (!finalEnrolled)
          () async {
            try {
              final alt = await AltSystemService.checkAccess();
              if (alt.grantsFullAccess) finalEnrolled = true;
            } catch (_) {}
          }(),
      ]);

      final reviewsList = List<Map<String, dynamic>>.from(revRows);

      LamhahPerfCache.instance.set(
        detailCacheKey,
        {
          'isEnrolled': finalEnrolled,
          'isAdmin': admin,
          'sequentialLock': seqLock,
          'preventSeek': prevSeek,
          'sections': secList,
          'flatLessons': orderedLessons,
          'completedLessonIds': doneSet.toList(),
          'lockedLessonIds': lockSet.toList(),
          'lessonProgressMap': progressMap,
          'reviews': reviewsList,
        },
        uid: uid,
      );

      if (!mounted) return;
      setState(() {
        isEnrolled = finalEnrolled;
        isAdmin = admin;
        sequentialLock = seqLock;
        preventSeek = prevSeek;
        sections = secList;
        lessonsBySection = lMap;
        flatLessons = orderedLessons;
        completedLessonIds = doneSet;
        lockedLessonIds = lockSet;
        lessonProgressMap = progressMap;
        reviews = reviewsList;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> enrollFree() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      showMessage(context, 'يرجى تسجيل الدخول أولاً للاشتراك', isError: true);
      return;
    }
    setState(() => enrolling = true);
    try {
      await supabase.from('enrollments').insert({
        'student_id': uid,
        'course_id': widget.course['id'].toString(),
        'status': 'active',
      });
      LamhahPerfCache.instance.invalidate(
        LamhahCacheKeys.courseDetail(widget.course['id'].toString()),
        uid: uid,
      );
      if (!mounted) return;
      showMessage(context, 'تم الاشتراك في الدورة المجانية بنجاح!');
      await loadDetails();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => enrolling = false);
    }
  }

  Future<void> claimCertificate() async {
    try {
      final cert = await supabase.rpc(
        'claim_course_certificate',
        params: {'p_course_id': widget.course['id'].toString()},
      );
      if (!mounted) return;
      final map = Map<String, dynamic>.from(cert as Map);
      showMessage(
        context,
        'مبارك! تم إصدار شهادتك برقم: ${map['certificate_number']}',
      );
      // Lamhah 2.0: show the full certificate (QR + public link + PDF).
      final code = map['certificate_number']?.toString() ??
          map['verification_code']?.toString() ??
          '';
      if (code.isNotEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CertificateViewPage(code: code),
          ),
        );
      }
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  Future<void> addReview() async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _ReviewDialog(),
    );
    if (data == null || !mounted) return;

    try {
      final uid = supabase.auth.currentUser!.id;
      final cid = widget.course['id'].toString();
      await supabase.from('course_reviews').upsert(
        {
          'student_id': uid,
          'course_id': cid,
          'rating': data['rating'],
          'review': data['review'],
        },
        onConflict: 'student_id,course_id',
      );
      showMessage(context, 'شكراً لتقييمك!');
      await loadDetails();
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر حفظ التقييم', isError: true);
    }
  }

  Future<void> openLessonAtIndex(int index) async {
    final isOwner =
        widget.course['instructor_id'] == supabase.auth.currentUser?.id;
    final accessibleList = flatLessons.where((l) {
      return isEnrolled || isOwner || isAdmin || l['is_preview'] == true;
    }).toList();

    final targetId = flatLessons[index]['id'].toString();
    if (lockedLessonIds.contains(targetId)) {
      showMessage(context, 'هذا الدرس مقفل — أكمل الدروس السابقة أولاً');
      return;
    }
    final accessibleIndex =
        accessibleList.indexWhere((l) => l['id'].toString() == targetId);
    if (accessibleIndex < 0) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LessonViewerPage(
          lessons: accessibleList,
          initialIndex: accessibleIndex,
          isEnrolled: isEnrolled,
          preventSeek: preventSeek,
          sequentialLock: sequentialLock && !isOwner && !isAdmin,
          completedIds: completedLessonIds,
          progressMap: lessonProgressMap,
        ),
      ),
    );
    loadDetails();
  }

  @override
  Widget build(BuildContext context) {
    final price = num.tryParse(widget.course['price'].toString()) ?? 0;
    final originalPrice =
        num.tryParse(widget.course['original_price']?.toString() ?? '');
    final discountPercent =
        calculateDiscountPercent(price, originalPrice);
    final hasDiscount = discountPercent > 0;
    final discountLabel =
        (widget.course['discount_label'] ?? '').toString().trim();
    final isFree = widget.course['is_free'] == true || price == 0;
    final cid = widget.course['id'].toString();
    final isOwner =
        widget.course['instructor_id'] == supabase.auth.currentUser?.id;
    final coverUrl = publicStorageUrl(
      'course-covers',
      widget.course['cover_path']?.toString(),
    );

    final totalLessons = flatLessons.length;
    final doneCount = completedLessonIds.length;
    final progressRatio =
        totalLessons == 0 ? 0.0 : (doneCount / totalLessons).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.course['title'].toString()),
        actions: const [CurrencySelectorAction()],
      ),
      body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
              children: [
                // Hero Cover + Summary Card
                Card(
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 210,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (coverUrl != null)
                              Image.network(
                                coverUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    defaultCourseCoverBanner(
                                  ((widget.course['categories'] as Map?)?['name'] ??
                                          'عام')
                                      .toString(),
                                ),
                              )
                            else
                              defaultCourseCoverBanner(
                                ((widget.course['categories'] as Map?)?['name'] ??
                                        'عام')
                                    .toString(),
                              ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF0B1120)
                                        .withValues(alpha: 0.35),
                                    Colors.transparent,
                                    Color(0xFF0B1120)
                                        .withValues(alpha: 0.55),
                                  ],
                                ),
                              ),
                            ),
                            // Ultra-luxury discount ribbon on cover
                            if (hasDiscount && !isFree)
                              Positioned(
                                top: 14,
                                left: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFE11D48),
                                        Color(0xFFBE123C)
                                      ],
                                      begin: Alignment.topRight,
                                      end: Alignment.bottomLeft,
                                    ),
                                    borderRadius: const BorderRadius.only(
                                      topRight: Radius.circular(4),
                                      bottomRight: Radius.circular(16),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.4),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                    border: Border.all(
                                      color: Color(0xFF22D3EE)
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.local_offer_rounded,
                                            size: 16,
                                            color: Color(0xFF22D3EE),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            'خصم $discountPercent%',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (discountLabel.isNotEmpty)
                                        Text(
                                          discountLabel,
                                          style: const TextStyle(
                                            color: Color(0xFF22D3EE),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            // Instructor badge on cover
                            Positioned(
                              bottom: 12,
                              right: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Color(0xFF22D3EE)
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.person_rounded,
                                      size: 14,
                                      color: Color(0xFF22D3EE),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      widget.instructorName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [LamhahColors.navy, LamhahColors.blue],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _heroBadge(
                                  Icons.stairs_outlined,
                                  levelLabelAr(
                                    widget.course['level']?.toString(),
                                  ),
                                ),
                                _heroBadge(
                                  Icons.play_lesson_rounded,
                                  '$totalLessons درس',
                                ),
                                _heroBadge(
                                  Icons.folder_copy_outlined,
                                  '${sections.length} أقسام',
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              widget.course['title'].toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'تقديم المدرب: ${widget.instructorName}',
                              style: const TextStyle(
                                color: Color(0xFF22D3EE),
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            if (isEnrolled) ...[
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'نسبة إنجازك في الدورة',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    '${(progressRatio * 100).round()}% ($doneCount/$totalLessons)',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 7),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: progressRatio,
                                  minHeight: 9,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.2),
                                  color: Colors.greenAccent.shade400,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Luxury Pricing & Discount Card (multi-currency)
                if (!isEnrolled && !isOwner && !isAdmin)
                  ListenableBuilder(
                    listenable: PlatformConfig.instance,
                    builder: (context, _) {
                      final cfg = PlatformConfig.instance;
                      final selected = cfg.selectedCurrency;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Color(0xFF0891B2).withValues(alpha: 0.45),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0xFF0891B2)
                                  .withValues(alpha: 0.14),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    color: Color(0xFF22D3EE)
                                        .withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.payments_rounded,
                                    color: Color(0xFF0891B2),
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'سعر الاشتراك في الدورة',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: Colors.black54,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      if (isFree)
                                        const Text(
                                          'مجانية بالكامل',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF0F766E),
                                          ),
                                        )
                                      else ...[
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.baseline,
                                          textBaseline:
                                              TextBaseline.alphabetic,
                                          children: [
                                            Text(
                                              cfg.formatPriceUsd(price),
                                              style: const TextStyle(
                                                fontSize: 24,
                                                fontWeight: FontWeight.bold,
                                                color: LamhahColors.navy,
                                              ),
                                            ),
                                            if (hasDiscount &&
                                                originalPrice != null) ...[
                                              const SizedBox(width: 10),
                                              Text(
                                                cfg.formatPriceUsd(
                                                  originalPrice,
                                                ),
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  color: Colors.black45,
                                                  fontWeight: FontWeight.w600,
                                                  decoration: TextDecoration
                                                      .lineThrough,
                                                  decorationColor:
                                                      LamhahColors.crimson,
                                                  decorationThickness: 1.6,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          selected.code == 'USD'
                                              ? 'ما يعادل ${cfg.formatPriceUsd(price, currencyCode: 'YER')} بالريال اليمني • ${cfg.formatPriceUsd(price, currencyCode: 'SAR')} بالريال السعودي'
                                              : 'السعر الأساسي بالدولار: ${cfg.formatPriceUsd(price, currencyCode: 'USD')} • سعر الصرف: 1\$ = ${cfg.formatNumberSmart(selected.exchangeRate)} ${selected.symbol}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (hasDiscount && !isFree)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFE11D48),
                                          Color(0xFFBE123C)
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Color(0xFF22D3EE)
                                            .withValues(alpha: 0.6),
                                      ),
                                    ),
                                    child: Text(
                                      'وفّر $discountPercent%',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (hasDiscount && discountLabel.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: LamhahColors.crimson
                                      .withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: LamhahColors.crimson
                                        .withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.celebration_rounded,
                                      size: 16,
                                      color: LamhahColors.crimson,
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        discountLabel,
                                        style: const TextStyle(
                                          color: LamhahColors.crimson,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),

                // Primary CTA
                if (!isEnrolled && !isOwner && !isAdmin)
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: enrolling
                          ? null
                          : () async {
                              if (supabase.auth.currentUser == null) {
                                showMessage(
                                  context,
                                  'سجّل الدخول أولاً للاشتراك في الدورة',
                                  isError: true,
                                );
                                return;
                              }
                              if (isFree) {
                                await enrollFree();
                              } else {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CoursePaymentCheckoutPage(
                                      course: widget.course,
                                    ),
                                  ),
                                );
                                loadDetails();
                              }
                            },
                      icon: const Icon(Icons.play_circle_fill_rounded, size: 24),
                      label: ListenableBuilder(
                        listenable: PlatformConfig.instance,
                        builder: (context, _) => Text(
                          isFree
                              ? 'اشترك مجاناً وابدأ مشاهدة الدروس فوراً'
                              : 'الاشتراك وشراء الدورة (${PlatformConfig.instance.formatPriceUsd(price)})',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),

                if (isEnrolled && flatLessons.isNotEmpty) ...[
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: LamhahColors.navy,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        final nextIdx = flatLessons.indexWhere(
                          (l) =>
                              !completedLessonIds.contains(l['id'].toString()),
                        );
                        openLessonAtIndex(nextIdx >= 0 ? nextIdx : 0);
                      },
                      icon: const Icon(
                        Icons.play_arrow_rounded,
                        color: Color(0xFF22D3EE),
                      ),
                      label: Text(
                        doneCount == 0
                            ? 'ابدأ الدرس الأول الآن'
                            : 'متابعة التعلم من حيث توقفت',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                if (isEnrolled) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CourseAssignmentsPage(
                                courseId: cid,
                                courseTitle: widget.course['title'].toString(),
                                isManager: false,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.assignment_outlined),
                        label: const Text('واجبات الدورة'),
                      ),
                      OutlinedButton.icon(
                        onPressed: addReview,
                        icon: const Icon(Icons.star_outline_rounded),
                        label: const Text('تقييم الدورة'),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0D9488),
                        ),
                        onPressed: claimCertificate,
                        icon: const Icon(Icons.workspace_premium_rounded),
                        label: const Text('إصدار الشهادة المعتمدة'),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 16),

                // Top Luxury Segmented Navigation: المنهج والوحدات FIRST at the top!
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: LamhahColors.navy.withValues(alpha: 0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      _detailTabButton(
                        index: 0,
                        icon: Icons.view_module_rounded,
                        label: 'الوحدات والدروس ($totalLessons)',
                      ),
                      _detailTabButton(
                        index: 1,
                        icon: Icons.info_outline_rounded,
                        label: 'نبذة عن الدورة',
                      ),
                      _detailTabButton(
                        index: 2,
                        icon: Icons.star_outline_rounded,
                        label: 'التقييمات (${reviews.length})',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // TAB 0: CURRICULUM & UNITS RIGHT AT THE TOP!
                if (activeTab == 0) ...[
                  if (sections.length > 1) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: ChoiceChip(
                              label: const Text('كل الوحدات'),
                              selected: selectedSectionFilter == null,
                              selectedColor: LamhahColors.navy,
                              labelStyle: TextStyle(
                                color: selectedSectionFilter == null
                                    ? Colors.white
                                    : LamhahColors.navy,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                              onSelected: (_) => setState(
                                () => selectedSectionFilter = null,
                              ),
                            ),
                          ),
                          ...sections.asMap().entries.map((e) {
                            final idx = e.key + 1;
                            final sec = e.value;
                            final sid = sec['id'].toString();
                            final sel = selectedSectionFilter == sid;
                            return Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: ChoiceChip(
                                label: Text('الوحدة $idx: ${sec['title']}'),
                                selected: sel,
                                selectedColor: LamhahColors.navy,
                                labelStyle: TextStyle(
                                  color: sel ? Colors.white : LamhahColors.navy,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                ),
                                onSelected: (_) => setState(
                                  () => selectedSectionFilter = sid,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (sections.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'جاري إعداد وحدات ودروس هذه الدورة قريباً.',
                          ),
                        ),
                      ),
                    ),
                  ...sections.asMap().entries.where((entry) {
                    if (selectedSectionFilter == null) return true;
                    return entry.value['id'].toString() ==
                        selectedSectionFilter;
                  }).map((entry) {
                    final sIndex = entry.key + 1;
                    final sec = entry.value;
                    final sid = sec['id'].toString();
                    final secLessons = lessonsBySection[sid] ?? [];
                    final secCompleted = secLessons
                        .where(
                          (l) => completedLessonIds.contains(l['id'].toString()),
                        )
                        .length;

                    return Card(
                      elevation: 2,
                      shadowColor: Colors.black12,
                      margin: const EdgeInsets.only(bottom: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: true,
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          leading: Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [LamhahColors.navy, LamhahColors.blue],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$sIndex',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF22D3EE),
                                fontSize: 16,
                              ),
                            ),
                          ),
                          title: Text(
                            'الوحدة $sIndex: ${sec['title']}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: LamhahColors.navy,
                            ),
                          ),
                          subtitle: Text(
                            isEnrolled
                                ? 'أنجزت $secCompleted من ${secLessons.length} دروس'
                                : '${secLessons.length} دروس تعليمية',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Colors.black54,
                            ),
                          ),
                          children: secLessons.isEmpty
                              ? const [
                                  Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Text(
                                      'لا توجد دروس مضافة في هذه الوحدة بعد.',
                                      style: TextStyle(color: Colors.black54),
                                    ),
                                  ),
                                ]
                              : secLessons.map((lesson) {
                                  final lid = lesson['id'].toString();
                                  final done = completedLessonIds.contains(lid);
                                  final preview = lesson['is_preview'] == true;
                                  final isFreeCourse = widget.course['is_free'] == true;
                                  final isLocked = lockedLessonIds.contains(lid);
                                  final canOpen = (isEnrolled ||
                                      preview ||
                                      isFreeCourse ||
                                      isOwner ||
                                      isAdmin) && (!isLocked || preview || isFreeCourse);
                                  final cType =
                                      lesson['content_type']?.toString();
                                  final durText = formatDurationAr(
                                    lesson['duration_seconds'] as int?,
                                  );
                                  final globalIdx = flatLessons.indexWhere(
                                    (x) => x['id'].toString() == lid,
                                  );

                                  return Container(
                                    margin: const EdgeInsets.fromLTRB(
                                      12,
                                      0,
                                      12,
                                      10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: done
                                          ? Colors.green.withValues(alpha: 0.06)
                                          : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: done
                                            ? Colors.green
                                                .withValues(alpha: 0.35)
                                            : const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: ListTile(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      leading: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: lessonTypeColor(cType)
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          lessonTypeIcon(cType),
                                          color: lessonTypeColor(cType),
                                        ),
                                      ),
                                      title: Text(
                                        lesson['title'].toString(),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: canOpen
                                              ? LamhahColors.navy
                                              : Colors.black54,
                                        ),
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Wrap(
                                          spacing: 8,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              lessonTypeLabelAr(cType),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: lessonTypeColor(cType),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            if (durText.isNotEmpty)
                                              Text(
                                                '• $durText',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.black54,
                                                ),
                                              ),
                                            if (preview && !isEnrolled)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.teal
                                                      .withValues(alpha: 0.14),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: const Text(
                                                  'معاينة مجانية',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.teal,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      trailing: Icon(
                                        done
                                            ? Icons.check_circle_rounded
                                            : canOpen
                                                ? Icons
                                                    .play_circle_fill_rounded
                                                : Icons.lock_outline_rounded,
                                        color: done
                                            ? Colors.green
                                            : canOpen
                                                ? LamhahColors.blue
                                                : Colors.grey,
                                      ),
                                      onTap: canOpen && globalIdx >= 0
                                          ? () => openLessonAtIndex(globalIdx)
                                          : () => showMessage(
                                                context,
                                                isLocked
                                                    ? 'هذا الدرس مقفل — أكمل الدروس السابقة أولاً'
                                                    : 'اشترك في الدورة لفتح هذا الدرس ومشاهدته بالكامل',
                                              ),
                                    ),
                                  );
                                }).toList(),
                        ),
                      ),
                    );
                  }),
                ]

                // TAB 1: COURSE DESCRIPTION & OVERVIEW
                else if (activeTab == 1) ...[
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.menu_book_rounded,
                                color: LamhahColors.navy,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'نبذة تفصيلية عن الدورة',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17.5,
                                  color: LamhahColors.navy,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Text(
                            (widget.course['description'] ?? '')
                                    .toString()
                                    .trim()
                                    .isEmpty
                                ? 'لم يتم إدراج وصف مطوّل لهذه الدورة بعد.'
                                : widget.course['description'].toString(),
                            style: const TextStyle(
                              height: 1.75,
                              fontSize: 15,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ]

                // TAB 2: STUDENT REVIEWS
                else ...[
                  if (reviews.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('لا توجد تقييمات لهذه الدورة حتى الآن.'),
                        ),
                      ),
                    ),
                  ...reviews.map(
                    (r) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: Colors.amber,
                                size: 18,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${r['rating']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        title: Text(r['review'].toString()),
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _detailTabButton({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final selected = activeTab == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => activeTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [LamhahColors.navy, LamhahColors.blue],
                  )
                : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Color(0xFF22D3EE) : Colors.black54,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: selected ? Colors.white : LamhahColors.navy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog();

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  int rating = 5;
  final ctrl = TextEditingController();

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تقييم الدورة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final star = index + 1;
              return IconButton(
                onPressed: () => setState(() => rating = star),
                icon: Icon(
                  star <= rating ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                ),
              );
            }),
          ),
          TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: appInput('رأيك في الدورة', Icons.rate_review_outlined),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
          onPressed: () => Navigator.pop(context, {
            'rating': rating,
            'review': ctrl.text.trim(),
          }),
          child: const Text('إرسال'),
        ),
      ],
    );
  }
}

// ======================================================
// RICH INLINE LESSON PLAYER (VIDEO, AUDIO, IMAGE, PDF, TEXT + NEXT/PREV)
// ======================================================

class LessonViewerPage extends StatefulWidget {
  final List<Map<String, dynamic>> lessons;
  final int initialIndex;
  final bool isEnrolled;
  final bool preventSeek;
  final bool sequentialLock;
  final Set<String> completedIds;
  final Map<String, Map<String, dynamic>> progressMap;

  const LessonViewerPage({
    super.key,
    required this.lessons,
    required this.initialIndex,
    required this.isEnrolled,
    required this.completedIds,
    this.preventSeek = false,
    this.sequentialLock = false,
    this.progressMap = const {},
  });

  @override
  State<LessonViewerPage> createState() => _LessonViewerPageState();
}

class _LessonViewerPageState extends State<LessonViewerPage> {
  double _articleFontSize = 16.0;
  int _articleTheme = 0; // 0 = Light, 1 = Warm Sepia, 2 = Luxury Dark Navy
  late int currentIndex;
  late Set<String> doneIds;
  bool savingProgress = false;
  bool loadingMedia = false;
  String? resolvedMediaUrl;

  VideoPlayerController? _videoController;
  bool _videoReady = false;
  String? _videoError;
  String? _ytVideoId;
  WebViewController? _ytController;
  bool _videoInitialized = false;
  DateTime? _lastProgressSave;
  double _currentWatchPercent = 0;
  int _currentPosition = 0;
  int _currentDuration = 0;
  int _maxAllowedPosition = 0;
  bool _progressMarkedComplete = false;

  // ── Real-watch tracking (anti-fake-progress) ──
  // Progress for video/audio lessons is computed from ACCUMULATED PLAYBACK
  // TIME, not from the current position. Seeking cannot advance progress:
  // only seconds actually spent playing count, and each tick is capped so
  // freezing/tampering the clock cannot fast-forward the percentage.
  double _watchedSeconds = 0;
  DateTime? _lastWatchTick;

  // Web (Flutter Web) YouTube iframe player handle.
  WebMediaHandle? _webYtHandle;
  bool _webYtResumed = false;
  int _webYtResumeAt = 0;
  bool _wasPlayingVideo = false;
  bool _hasPlayedCurrentLesson = false;

  // Honest completion gates for non-media lessons.
  bool _pdfOpened = false;
  bool _linkOpened = false;

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _audioPlaying = false;
  Duration _audioPosition = Duration.zero;
  Duration _audioDuration = Duration.zero;

  // Periodic in-video quiz state
  bool _periodicQuizShown = false;
  int _periodicQuizInterval = 0;
  String? _periodicQuizQuestionId;
  int _lastPeriodicQuizAt = 0; // seconds
  // Text lesson reading tracking
  final ScrollController _scrollController = ScrollController();
  double _textReadPercent = 0;
  DateTime? _lessonOpenedAt;
  Timer? _textReadTimer;

  /// Accumulate real playback seconds. Only advances while actually playing,
  /// each tick capped at 5s so clock tampering cannot fast-forward progress.
  void _tickWatching(bool playing) {
    final now = DateTime.now();
    if (playing && _lastWatchTick != null) {
      final delta = now.difference(_lastWatchTick!).inMilliseconds / 1000.0;
      if (delta > 0 && delta <= 5) _watchedSeconds += delta;
    }
    _lastWatchTick = playing ? now : null;
  }

  /// REAL watched percentage for media lessons: accumulated playback seconds
  /// over the duration. Never decreases; seeking has no effect on it.
  double get _realWatchPct {
    if (_currentDuration <= 0) return 0;
    final pct = (_watchedSeconds / _currentDuration) * 100;
    return pct.clamp(0.0, 100.0).toDouble();
  }

  /// On-demand loaded full lesson payloads keyed by lesson id so we never
  /// download all lessons' bodies/URLs when opening CourseDetailPage.
  final Map<String, Map<String, dynamic>> _loadedLessonContents = {};

  Map<String, dynamic> get lesson {
    final base = widget.lessons[currentIndex];
    final lid = base['id']?.toString();
    if (lid != null && _loadedLessonContents.containsKey(lid)) {
      return {...base, ..._loadedLessonContents[lid]!};
    }
    return base;
  }

  /// Ensures the currently selected lesson has its full content fields
  /// (`storage_path`, `external_url`, `body`, `periodic_quiz_*`) loaded on
  /// demand, backed by user-scoped [LamhahPerfCache].
  Future<void> _ensureCurrentLessonContentLoaded() async {
    final base = widget.lessons[currentIndex];
    final lid = base['id']?.toString();
    if (lid == null || lid.isEmpty) return;

    // Already merged in memory or already passed with full content
    if (_loadedLessonContents.containsKey(lid) ||
        base.containsKey('storage_path') ||
        base.containsKey('external_url') ||
        base.containsKey('body')) {
      return;
    }

    final uid = supabase.auth.currentUser?.id;
    final cacheKey = LamhahCacheKeys.lessonContent(lid);
    final cached = LamhahPerfCache.instance.get<Map<String, dynamic>>(
      cacheKey,
      uid: uid,
      maxAge: const Duration(minutes: 30),
    );
    if (cached != null) {
      _loadedLessonContents[lid] = Map<String, dynamic>.from(cached);
      return;
    }

    try {
      final row = await supabase
          .from('lessons')
          .select(
            'id, description, storage_path, external_url, body, '
            'duration_seconds, periodic_quiz_question_id, '
            'periodic_quiz_interval_seconds',
          )
          .eq('id', lid)
          .maybeSingle();
      if (row != null) {
        final full = Map<String, dynamic>.from(row);
        _loadedLessonContents[lid] = full;
        LamhahPerfCache.instance.set(cacheKey, full, uid: uid);
      }
    } catch (e) {
      debugPrint('On-demand lesson content load error: $e');
    }
  }

  /// Send progress to server (throttled to every 10 seconds)
  Future<void> _saveWatchProgress({bool force = false}) async {
    if (!widget.isEnrolled) return;
    final lid = lesson['id']?.toString();
    if (lid == null || lid.isEmpty) return;
    final now = DateTime.now();
    if (!force && _lastProgressSave != null && now.difference(_lastProgressSave!).inSeconds < 10) return;
    _lastProgressSave = now;

    final cType = (lesson['content_type'] ?? 'text').toString();
    double pct = _currentWatchPercent;
    int pos = _currentPosition;
    int dur = _currentDuration;

    // For text lessons without media, progress is based on scroll (set separately)
    // For PDF, we also track via scroll (handled separately)
    if (cType == 'video' && _videoController != null && _videoController!.value.isInitialized) {
      final v = _videoController!.value;
      dur = v.duration.inSeconds;
      pos = v.position.inSeconds;
      _currentPosition = pos;
      _currentDuration = dur;
      pct = _realWatchPct;
      _currentWatchPercent = pct;
    } else if (cType == 'video') {
      // YouTube / embedded video: ALWAYS compute from real accumulated playback seconds
      // so _currentWatchPercent from a previous lesson can never leak 100% into a YouTube lesson.
      pct = _realWatchPct;
      _currentWatchPercent = pct;
    } else if (cType == 'audio') {
      dur = _audioDuration.inSeconds;
      pos = _audioPosition.inSeconds;
      _currentPosition = pos;
      _currentDuration = dur;
      pct = _realWatchPct;
      _currentWatchPercent = pct;
    }

    // Monotonic on the server too: never send less than what's already saved.
    final lid2 = lesson['id']?.toString();
    final savedMap = lid2 != null ? widget.progressMap[lid2] : null;
    final savedPct = (savedMap?['watch_percent'] as num?)?.toDouble() ?? 0;
    final savedPos = (savedMap?['last_position_seconds'] as num?)?.toInt() ?? 0;
    if (pct < savedPct) pct = savedPct;
    // Never clobber a saved resume position with 0 before the user plays the lesson.
    if (pos == 0 && savedPos > 0 && !_hasPlayedCurrentLesson) {
      pos = savedPos;
    }

    // Save if forced, or if media has duration, or if text lesson has progress > 0
    final shouldSave = force || dur > 0 || (cType == 'text' && pct > 0);

    if (shouldSave) {
      // Keep in-memory progressMap in sync so switching lessons preserves resume state.
      if (lid2 != null) {
        widget.progressMap[lid2] = {
          ...?savedMap,
          'watch_percent': pct,
          'last_position_seconds': pos,
          if (dur > 0) 'total_duration_seconds': dur,
          'completed': _progressMarkedComplete || (savedMap?['completed'] == true),
        };
      }
      try {
        final res = await supabase.rpc('update_lesson_progress', params: {
          'p_lesson_id': lid,
          'p_watch_percent': pct,
          'p_position_seconds': pos,
          'p_total_duration_seconds': dur > 0 ? dur : null,
        });
        final m = Map<String, dynamic>.from(res as Map);
        if (m['completed'] == true && !doneIds.contains(lid)) {
          if (mounted) setState(() => doneIds.add(lid));
          if (lid2 != null && widget.progressMap[lid2] != null) {
            widget.progressMap[lid2]!['completed'] = true;
          }
          if (force || m['auto_completed_now'] == true) {
            if (mounted) showMessage(context, '✅ تم تسجيل إكمال الدرس تلقائياً بعد المشاهدة', isError: false);
          }
        }
      } catch (e) {
        debugPrint('progress save err: $e');
      }
    }
  }

  /// Restore resume position for current lesson
  void _restoreResumePosition() {
    final lid = lesson['id']?.toString();
    if (lid == null) return;
    final prog = widget.progressMap[lid];
    if (prog == null) return;
    final resumePos = (prog['last_position_seconds'] as num?)?.toInt() ?? 0;
    final pct = (prog['watch_percent'] as num?)?.toDouble() ?? 0;
    final dur = (prog['total_duration_seconds'] as num?)?.toInt() ?? 0;
    _currentPosition = resumePos;
    _currentWatchPercent = pct;
    _currentDuration = dur;
    _progressMarkedComplete = prog['completed'] == true;
    // Restore accumulated watched seconds so live tracking continues from
    // the saved progress (prevents resetting to 0% on resume).
    if (dur > 0) {
      _watchedSeconds = (pct / 100.0) * dur;
    } else {
      _watchedSeconds = 0;
    }
    _lastWatchTick = null; // reset tick so first play starts accumulation correctly
    if (_progressMarkedComplete && !doneIds.contains(lid)) {
      doneIds.add(lid);
    }
  }

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialIndex;
    doneIds = Set<String>.from(widget.completedIds);

    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() => _audioPlaying = state == PlayerState.playing);
        // Reset the real-watch tick on pause so the paused wall-clock time is
        // never counted as watched time when playback resumes.
        _tickWatching(state == PlayerState.playing);
      }
    });
    _audioPlayer.onDurationChanged.listen((d) {
      if (mounted) setState(() => _audioDuration = d);
    });
    _audioPlayer.onPositionChanged.listen((p) {
      if (mounted) {
        setState(() => _audioPosition = p);
        _currentPosition = p.inSeconds;
        if (p.inSeconds > _maxAllowedPosition) _maxAllowedPosition = p.inSeconds;
        // REAL progress: seconds actually played, not the current position.
        _tickWatching(_audioPlaying);
        _currentWatchPercent = _realWatchPct;
        if (_audioDuration.inSeconds > 0 &&
            !_progressMarkedComplete &&
            _realWatchPct >= 95) {
          _currentWatchPercent = 100;
          _progressMarkedComplete = true;
          _saveWatchProgress(force: true);
        } else {
          _saveWatchProgress();
          if (_audioPlaying) _checkPeriodicQuiz();
        }
      }
    });
    _audioPlayer.onPlayerComplete.listen((_) {
      // Reaching the end counts ONLY if the real watched percentage qualifies.
      if (_realWatchPct >= 95) {
        _currentWatchPercent = 100;
        if (!_progressMarkedComplete) {
          _progressMarkedComplete = true;
          _saveWatchProgress(force: true);
        }
      } else {
        _saveWatchProgress(force: true);
      }
    });

    _prepareLessonMedia();
  }

  @override
  void dispose() {
    _saveWatchProgress(force: true);
    _disposeVideo();
    _audioPlayer.dispose();
    _textReadTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  /// Shared YouTube player-state handler (Android WebView channel + Web iframe
  /// postMessage). Updates position/duration, accumulates REAL watched seconds
  /// while state == 1 (playing), and auto-completes only at >= 95% REAL watch.
  void _handleYtState(int pos, int dur, int state) {
    if (!mounted) return;
    if (dur > 0) {
      _currentDuration = dur;
      if (state == 1) _hasPlayedCurrentLesson = true;
      if (pos > 0 || _hasPlayedCurrentLesson) {
        _currentPosition = pos;
      }
      _tickWatching(state == 1);
      _currentWatchPercent = _realWatchPct;
      // Web iframe: the player is considered ready once we receive real data.
      if (kIsWeb && !_videoReady) setState(() => _videoReady = true);
      // One-shot resume seek fallback (web iframe only; start param also set in playerVars).
      if (kIsWeb && !_webYtResumed && _webYtResumeAt > 5 && _webYtResumeAt < dur - 3) {
        if (state == 1 || state == 2 || state == 5) {
          _webYtResumed = true;
          if (pos < _webYtResumeAt - 3) {
            web_media.ytSeekTo(_webYtHandle, _webYtResumeAt);
          }
        }
      }
      final justPaused = _wasPlayingVideo && state == 2;
      _wasPlayingVideo = state == 1;
      if (!_progressMarkedComplete && _realWatchPct >= 95) {
        _currentWatchPercent = 100;
        _progressMarkedComplete = true;
        _saveWatchProgress(force: true);
      } else if (justPaused) {
        _saveWatchProgress(force: true);
      } else {
        _saveWatchProgress();
        if (state == 1) _checkPeriodicQuiz();
      }
      if (mounted) setState(() {});
    }
  }

  // Text lesson reading tracking: estimate progress via scroll position + time
  void _updateTextReadProgress() {
    if (!mounted || !widget.isEnrolled) return;
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final maxExtent = pos.maxScrollExtent;
    if (maxExtent <= 0) {
      // Short content (no scroll): mark 100% after 5s
      if (_lessonOpenedAt != null && DateTime.now().difference(_lessonOpenedAt!).inSeconds >= 45) {
        // Lamhah 2.0: 5 seconds was not meaningful reading time; raised to 45s.
        _textReadPercent = 100;
      }
    } else {
      final viewH = pos.viewportDimension;
      final scrollPct = ((pos.pixels + viewH) / (maxExtent + viewH) * 100).clamp(0.0, 100.0);
      // Combine scroll % with minimum time heuristic (don't mark 100% if just quick-scroll)
      final elapsed = _lessonOpenedAt != null ? DateTime.now().difference(_lessonOpenedAt!).inSeconds : 0;
      // Require minimum 10 seconds + scrolled to bottom for 100%, otherwise scroll %
      if (scrollPct >= 95 && elapsed >= 10) {
        _textReadPercent = 100;
      } else {
        _textReadPercent = scrollPct;
      }
    }
    _currentWatchPercent = _textReadPercent;
    if (_textReadPercent >= 95 && !_progressMarkedComplete) {
      _progressMarkedComplete = true;
      _saveWatchProgress(force: true);
    } else {
      _saveWatchProgress();
    }
    if (mounted) setState(() {});
  }

  // Periodic in-video quiz check: called during video/audio playback
  Future<void> _checkPeriodicQuiz() async {
    if (_periodicQuizShown) return;
    if (_periodicQuizInterval <= 0 || _periodicQuizQuestionId == null) return;
    if (_currentPosition <= 0 || _currentDuration <= 0) return;
    // Don't fire in last 30s
    if (_currentPosition >= _currentDuration - 30) return;
    // Only fire after reaching N seconds since last quiz (or start)
    if (_currentPosition - _lastPeriodicQuizAt < _periodicQuizInterval) return;
    _periodicQuizShown = true;
    _lastPeriodicQuizAt = _currentPosition;
    // Pause video
    _videoController?.pause();
    if (_ytController != null) {
      _ytController!.runJavaScript('if(player)player.pauseVideo();');
    }
    if (kIsWeb) web_media.ytPause(_webYtHandle);
    await _audioPlayer.pause();
    if (!mounted) return;
    await _showPeriodicQuizDialog();
    _periodicQuizShown = false;
  }

  Future<void> _showPeriodicQuizDialog() async {
    final ctrl = TextEditingController();
    try {
      final qRow = await supabase
          .from('quiz_questions')
          .select('id, question, question_type, options, points')
          .eq('id', _periodicQuizQuestionId!)
          .maybeSingle();
      if (qRow == null || !mounted) return;
      final opts = (qRow['options'] as List?) ?? [];
      final qt = qRow['question_type']?.toString() ?? 'single_choice';
      int? chosenInt;
      bool? chosenBool;
      final result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
          title: const Text('📝 سؤال مراجعة سريع'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('يجب الإجابة على هذا السؤال قبل متابعة المشاهدة.', style: TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 12),
            Text(qRow['question']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 12),
            if (qt == 'true_false')
              Row(children: [
                Expanded(child: RadioListTile<bool>(contentPadding: EdgeInsets.zero, title: const Text('صح'), value: true, groupValue: chosenBool, onChanged: (v) => setSt(() => chosenBool = v))),
                Expanded(child: RadioListTile<bool>(contentPadding: EdgeInsets.zero, title: const Text('خطأ'), value: false, groupValue: chosenBool, onChanged: (v) => setSt(() => chosenBool = v))),
              ])
            else if (qt == 'short_answer' || qt == 'fill_blank')
              TextField(controller: ctrl, decoration: appInput('إجابتك', Icons.edit_rounded))
            else
              Column(children: opts.asMap().entries.map((e) => RadioListTile<int>(
                contentPadding: EdgeInsets.zero,
                title: Text(e.value.toString(), style: const TextStyle(fontSize: 12)),
                value: e.key, groupValue: chosenInt, onChanged: (v) => setSt(() => chosenInt = v),
              )).toList()),
          ])),
          actions: [
            FilledButton(style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy), onPressed: () {
              if ((qt == 'single_choice' || qt == 'multi_select' || qt == 'matching' || qt == 'ordering') && chosenInt == null) return;
              if (qt == 'true_false' && chosenBool == null) return;
              if ((qt == 'short_answer' || qt == 'fill_blank') && ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            }, child: const Text('إجابة ومتابعة')),
          ],
        )),
      );
      if (result == true && mounted) {
        _videoController?.play();
        if (_ytController != null) {
          _ytController!.runJavaScript('if(player)player.playVideo();');
        }
        if (kIsWeb) web_media.ytPlay(_webYtHandle);
        await _audioPlayer.resume();
      }
    } catch (_) {
      _periodicQuizShown = false;
    } finally {
      ctrl.dispose();
    }
  }

  void _disposeVideo() {
    try {
      final ctrl = _videoController;
      final lid = lesson['id']?.toString();
      if (ctrl != null && ctrl.value.isInitialized && lid != null) {
        final pos = ctrl.value.position.inSeconds;
        if (pos > 2) {
          LamhahPerfCache.instance.set('video_pos_$lid', pos, uid: supabase.auth.currentUser?.id);
        }
      }
    } catch (_) {}
    _videoController?.dispose();
    _videoController = null;
    _videoReady = false;
    _videoError = null;
    _ytVideoId = null;
    _ytController = null;
    web_media.disposeYoutubePlayer(_webYtHandle);
    _webYtHandle = null;
    _webYtResumed = false;
    _watchedSeconds = 0;
    _lastWatchTick = null;
  }

  String? _extractYoutubeId(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    if (uri.host.contains('youtu.be')) {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    }
    if (uri.host.contains('youtube.com')) {
      if (uri.pathSegments.contains('shorts') && uri.pathSegments.length > 1) {
        return uri.pathSegments.last;
      }
      return uri.queryParameters['v'];
    }
    return null;
  }

  bool _isYoutubeUrl(String url) {
    final u = url.toLowerCase();
    return u.contains('youtube.com/') || u.contains('youtu.be/');
  }

  Future<void> _prepareLessonMedia() async {
    _saveWatchProgress(force: true);
    _disposeVideo();
    await _audioPlayer.stop();
    setState(() {
      loadingMedia = true;
      resolvedMediaUrl = null;
      _audioPosition = Duration.zero;
      _audioDuration = Duration.zero;
      _audioPlaying = false;
      _currentPosition = 0;
      _currentDuration = 0;
      _maxAllowedPosition = 0;
      _currentWatchPercent = 0;
      _progressMarkedComplete = false;
      _videoInitialized = false;
      _watchedSeconds = 0;
      _lastWatchTick = null;
      _wasPlayingVideo = false;
      _hasPlayedCurrentLesson = false;
      _pdfOpened = false;
      _linkOpened = false;
    });

    await _ensureCurrentLessonContentLoaded();
    if (!mounted) return;

    final storagePath = (lesson['storage_path'] ?? '').toString();
    final extUrl = (lesson['external_url'] ?? '').toString();
    final cType = (lesson['content_type'] ?? 'text').toString();

    String? mediaUrl;
    if (storagePath.isNotEmpty) {
      try {
        // Short-lived signed URL (5 min) for PDFs to limit link sharing/extraction;
        // longer duration (2h) preserved for streaming video/audio playback.
        final ttlSeconds = cType == 'pdf' ? 300 : 7200;
        mediaUrl = await supabase.storage
            .from('lesson-content')
            .createSignedUrl(storagePath, ttlSeconds);
      } catch (_) {}
    }
    mediaUrl ??= extUrl.isNotEmpty ? extUrl : null;

    if (!mounted) return;
    // Read periodic quiz config for this lesson
    _periodicQuizInterval = (lesson['periodic_quiz_interval_seconds'] as num?)?.toInt() ?? 0;
    _periodicQuizQuestionId = lesson['periodic_quiz_question_id']?.toString();
    _periodicQuizShown = false;
    _lastPeriodicQuizAt = 0;
    _textReadPercent = 0;
    _lessonOpenedAt = DateTime.now();

    setState(() {
      resolvedMediaUrl = mediaUrl;
      loadingMedia = false;
    });

    // Start text reading timer for text lessons
    _textReadTimer?.cancel();
    if (cType == 'text') {
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
      _textReadTimer = Timer.periodic(const Duration(seconds: 5), (_) => _updateTextReadProgress());
    }

    if (mediaUrl != null && cType == 'video') {
      if (_isYoutubeUrl(mediaUrl)) {
        final vid = _extractYoutubeId(mediaUrl);
        if (vid != null && vid.isNotEmpty) {
          _ytVideoId = vid;
          final lid = lesson['id']?.toString();
          final prog = lid != null ? widget.progressMap[lid] : null;
          _webYtResumeAt = (prog?['last_position_seconds'] as num?)?.toInt() ?? 0;
          if (kIsWeb) {
            // ── Flutter Web: real iframe player (webview_flutter does NOT
            //    support web). Same YouTube IFrame API, state via postMessage.
            _webYtHandle = web_media.registerYoutubePlayer(
              videoId: vid,
              onState: _handleYtState,
              resumeAt: _webYtResumeAt,
            );
            _restoreResumePosition();
            if (mounted) setState(() {});
            return;
          }
          // ── Android/iOS: WebView with mobile Chrome UA (bypasses error 153) ──
          final html = '<!DOCTYPE html><html><head>'
              '<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">'
              '<style>'
              '*{margin:0;padding:0;border:0;overflow:hidden}'
              'html,body{width:100%;height:100%;background:#000}'
              'iframe{border:0;width:100%;height:100%}'
              '#player{position:absolute;top:0;left:0;width:100%;height:100%}'
              '</style>'
              '</head><body><div id="player"></div>'
              '<script src="https://www.youtube.com/iframe_api"></script>'
              '<script>'
              'var p;var ytDur=0;function onYouTubeIframeAPIReady(){'
              'p=new YT.Player("player",{videoId:"$vid",'
              'playerVars:{autoplay:0,rel:0,modestbranding:1,controls:0,fs:0,iv_load_policy:3,cc_load_policy:0,playsinline:1,showinfo:0,disablekb:1,color:"white",enablejsapi:1,origin:"https://www.youtube-nocookie.com",widget_referrer:"https://www.youtube-nocookie.com"},'
              'events:{onReady:function(e){setTimeout(hideChrome,200);setTimeout(hideChrome,800);setTimeout(hideChrome,2000);setTimeout(hideChrome,4000);startObserver();try{e.target.setPlaybackQuality&&e.target.setPlaybackQuality("default");}catch(x){}setInterval(postState,1000);},onStateChange:function(e){postState();}}});'
              '}'
              'function postState(){'
              'try{if(!p||!p.getCurrentTime)return;var t=Math.floor(p.getCurrentTime()||0);var d=Math.floor(p.getDuration()||0);if(d>0)ytDur=d;var s=p.getPlayerState?p.getPlayerState():0;var msg=JSON.stringify({t:t,d:Math.max(ytDur,d),s:s});if(window.FlutterChannel&&window.FlutterChannel.postMessage)window.FlutterChannel.postMessage(msg);}catch(e){}'
              '}'
              'function ytSeekTo(sec){try{if(p&&p.seekTo){p.seekTo(sec,true);}}catch(e){}}'
              'function ytPlay(){try{if(p&&p.playVideo)p.playVideo();}catch(e){}}'
              'function forceHide(){'
              'try{'
              'var sel=".ytp-chrome-top,.ytp-chrome-top-buttons,.ytp-title,.ytp-show-cards-title,.ytp-share-button,.ytp-watch-later-button,.ytp-button[data-tooltip-target-id*=share],.ytp-button[data-tooltip-text*=share],.ytp-more-button,.ytp-size-button,.ytp-miniplayer-button,.ytp-endscreen-content,.ytp-endscreen-preferred,.ytp-ce-element,.ytp-pause-overlay,.ytp-cards-teaser,.ytp-watermark,.ytp-title-channel,.ytp-title-channel-logo,.ytp-spinner-message,a.ytp-title-link,.ytp-youtube-button,.ytp-logo,.ytp-branding,button[aria-label*=Share],button[aria-label*=share],button.ytp-share-button,.ytp-small-redirect,.html5-endscreen,.ytp-paid-content-overlay,.ytp-title-text a,.ytp-title-link,.ytp-large-play-button,.ytp-youtube-button-footer,.ytp-gradient-top,.ytp-gradient-bottom,.ytp-cued-thumbnail-overlay,.ytp-chrome-controls .ytp-right-controls button:nth-child(2),.ytp-chrome-controls .ytp-right-controls button:nth-child(3)";'
              'var all=document.querySelectorAll(sel);'
              'for(var i=0;i<all.length;i++){var el=all[i];el.style.setProperty("display","none","important");el.style.setProperty("visibility","hidden","important");el.style.setProperty("opacity","0","important");el.style.setProperty("pointer-events","none","important");el.style.setProperty("height","0px","important");el.style.setProperty("width","0px","important");el.style.setProperty("overflow","hidden","important");}'
              'var ifs=document.querySelectorAll("iframe");for(var j=0;j<ifs.length;j++){var src=ifs[j].src||"";if(src.indexOf("youtube")!==-1&&src.indexOf("embed/")===-1){ifs[j].style.setProperty("display","none","important");}}'
              '}catch(e){}'
              '}'
              'function hideChrome(){'
              'try{'
              'var s=document.getElementById("__lh_css__");if(!s){s=document.createElement("style");s.id="__lh_css__";document.head.appendChild(s);}'
              's.textContent="*{user-select:none;-webkit-user-select:none}.ytp-chrome-top,.ytp-chrome-top-buttons,.ytp-title,.ytp-show-cards-title,.ytp-share-button,.ytp-watch-later-button,.ytp-button[data-tooltip-target-id*=share],.ytp-button[data-tooltip-text*=share],.ytp-more-button,.ytp-size-button,.ytp-miniplayer-button,.ytp-endscreen-content,.ytp-endscreen-preferred,.ytp-ce-element,.ytp-pause-overlay,.ytp-cards-teaser,.ytp-watermark,.ytp-title-channel,.ytp-title-channel-logo,.ytp-spinner-message,a.ytp-title-link,.ytp-youtube-button,.ytp-logo,.ytp-branding,button[aria-label*=Share],button[aria-label*=share],button.ytp-share-button,.ytp-small-redirect,.html5-endscreen,.ytp-paid-content-overlay,.ytp-title-text a,.ytp-title-link,.ytp-large-play-button,.ytp-youtube-button-footer,.ytp-gradient-top,.ytp-gradient-bottom,.ytp-cued-thumbnail-overlay{display:none!important;visibility:hidden!important;opacity:0!important;pointer-events:none!important;height:0!important;width:0!important;overflow:hidden!important;position:absolute!important;z-index:-9999!important}#player{position:fixed;top:0;left:0;width:100%;height:100%}";'
              'forceHide();'
              '}catch(e){}'
              '}'
              'function startObserver(){'
              'try{'
              'var mo=new MutationObserver(function(){forceHide();});'
              'mo.observe(document.documentElement,{childList:true,subtree:true,attributes:true});'
              '}catch(e){}'
              'setInterval(forceHide,300);'
              '}'
              'window.addEventListener("load",function(){setTimeout(hideChrome,100);});'
              '</script></body></html>';
          final ctrl = WebViewController()
            ..setJavaScriptMode(JavaScriptMode.unrestricted)
            ..setBackgroundColor(Colors.black)
            ..enableZoom(false)
            ..addJavaScriptChannel('FlutterChannel', onMessageReceived: (msg) {
              if (!mounted) return;
              try {
                final data = jsonDecode(msg.message);
                final pos = (data['t'] as num?)?.toInt() ?? 0;
                final dur = (data['d'] as num?)?.toInt() ?? 0;
                final state = (data['s'] as num?)?.toInt() ?? -1;
                _handleYtState(pos, dur, state);
              } catch (_) {}
            })
            ..setUserAgent(
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
              '(KHTML, like Gecko) Chrome/121.0.0.0 Safari/537.36',
            )
            ..setNavigationDelegate(NavigationDelegate(
              onPageStarted: (_) {},
              onPageFinished: (_) async {
                if (mounted) setState(() => _videoReady = true);
                // Seek to resume position for YouTube after player is ready
                final lid = lesson['id']?.toString();
                final prog = lid != null ? widget.progressMap[lid] : null;
                final resumePos = (prog?['last_position_seconds'] as num?)?.toInt() ?? 0;
                if (resumePos > 5) {
                  await Future.delayed(const Duration(milliseconds: 2000));
                  try { _ytController?.runJavaScript('ytSeekTo($resumePos)'); } catch (_) {}
                }
              },
              onNavigationRequest: (req) {
                final u = req.url.toLowerCase();
                if (u.startsWith('data:') ||
                    u.startsWith('about:blank') ||
                    u.contains('youtube-nocookie.com') ||
                    u.contains('youtube.com/iframe_api') ||
                    u.contains('youtube.com/s/') ||
                    u.contains('googlevideo.com') ||
                    u.contains('ytimg.com') ||
                    u.contains('googleapis.com') ||
                    u.contains('gstatic.com')) {
                  return NavigationDecision.navigate;
                }
                return NavigationDecision.prevent;
              },
            ));
          _ytController = ctrl;
          ctrl.loadHtmlString(html, baseUrl: 'https://www.youtube-nocookie.com/');
          if (mounted) setState(() {});
        } else {
          if (mounted) {
            setState(() => _videoError = 'رابط YouTube غير صالح');
          }
        }
      } else {
        try {
          final ctrl = VideoPlayerController.networkUrl(Uri.parse(mediaUrl));
          _videoController = ctrl;
          await ctrl.initialize();
          // Restore saved resume position & watched seconds BEFORE attaching
          // listener so initial position=0 never overwrites saved progress.
          _restoreResumePosition();
          final lid = lesson['id']?.toString();
          final prog = widget.progressMap[lid];
          final resumePos = (prog?['last_position_seconds'] as num?)?.toInt() ?? 0;
          final dur = ctrl.value.duration.inSeconds;
          if (dur > 0) {
            _currentDuration = dur;
            final savedPct = (prog?['watch_percent'] as num?)?.toDouble() ?? 0;
            if (savedPct > 0 && _watchedSeconds <= 0) {
              _watchedSeconds = (savedPct / 100.0) * dur;
            }
          }
          _maxAllowedPosition = resumePos;
          if (resumePos > 0 && dur > 0 && resumePos < dur - 5) {
            try {
              await ctrl.seekTo(Duration(seconds: resumePos));
              _currentPosition = resumePos;
            } catch (_) {}
          }
          ctrl.addListener(() {
            if (!mounted) return;
            final v = ctrl.value;
            if (v.isInitialized) {
              final curPos = v.position.inSeconds;
              if (v.isPlaying) _hasPlayedCurrentLesson = true;
              if (curPos > 0 || _hasPlayedCurrentLesson) {
                _currentPosition = curPos;
              }
              _currentDuration = v.duration.inSeconds;
              // Seek prevention: don't allow jumping past max viewed position + 5s
              if (widget.preventSeek && _currentPosition > _maxAllowedPosition + 5) {
                // Force seek back to max allowed
                ctrl.seekTo(Duration(seconds: _maxAllowedPosition));
                return;
              }
              if (_currentPosition > _maxAllowedPosition) {
                _maxAllowedPosition = _currentPosition;
              }
              // REAL progress: accumulate playback seconds only while playing.
              // Seeking cannot advance progress — completion needs >= 95% REAL
              // watched time, not a position near the end.
              _tickWatching(v.isPlaying);
              _currentWatchPercent = _realWatchPct;
              final justPaused = _wasPlayingVideo && !v.isPlaying;
              _wasPlayingVideo = v.isPlaying;
              if (!_progressMarkedComplete && _realWatchPct >= 95) {
                _progressMarkedComplete = true;
                _saveWatchProgress(force: true);
              } else if (justPaused) {
                _saveWatchProgress(force: true);
              } else {
                _saveWatchProgress();
                // Periodic quiz check (non-blocking)
                if (v.isPlaying) _checkPeriodicQuiz();
              }
            }
            setState(() {});
          });
          _videoInitialized = true;
          if (mounted) {
            setState(() => _videoReady = true);
          }
        } catch (_) {
          if (mounted) {
            setState(
              () => _videoError = 'تعذر تشغيل الفيديو، يرجى المحاولة لاحقاً.',
            );
          }
        }
      }
    }
    _restoreResumePosition();
  }

  bool _isIndexUnlocked(int idx) {
    if (idx < 0 || idx >= widget.lessons.length) return false;
    if (!widget.sequentialLock || idx <= 0) return true;
    final prevId = widget.lessons[idx - 1]['id']?.toString();
    return prevId != null && doneIds.contains(prevId);
  }

  Future<void> _switchToIndex(int newIdx) async {
    if (newIdx < 0 || newIdx >= widget.lessons.length) return;
    if (newIdx > currentIndex && !_isIndexUnlocked(newIdx)) {
      showMessage(context, 'أكمل الدرس الحالي أولاً لفتح الدرس التالي', isError: true);
      return;
    }
    setState(() {
      currentIndex = newIdx;
      _currentWatchPercent = 0;
      _watchedSeconds = 0;
    });
    await _prepareLessonMedia();
  }

  /// Whether the complete button should be enabled for this lesson type
  bool get _canManuallyComplete {
    final cType = (lesson['content_type'] ?? 'text').toString();
    // For video/audio, must watch >= 95% first (auto-complete will fire)
    // For text/image, allow manual completion after the content is shown
    // For pdf/external_link, the content must actually be opened first —
    // opening is the minimum evidence of engagement (Lamhah 2.1).
    if (cType == 'video' || cType == 'audio') return false;
    if (cType == 'pdf') return _pdfOpened;
    if (cType == 'external_link') return _linkOpened;
    return true;
  }

  /// The watch progress percentage (0-100) to show in UI
  double get _watchProgressPct {
    final cType = (lesson['content_type'] ?? 'text').toString();
    final lid = lesson['id']?.toString();
    final prog = lid != null ? widget.progressMap[lid] : null;
    final savedPct = (prog?['watch_percent'] as num?)?.toDouble() ?? 0;
    if (cType == 'video' || cType == 'audio') {
      // REAL watched percent only — the position is meaningless after seeking.
      final real = _realWatchPct;
      return real > savedPct ? real : savedPct;
    }
    return _currentWatchPercent > 0 ? _currentWatchPercent : savedPct;
  }

  Future<void> toggleComplete() async {
    if (!widget.isEnrolled) return;
    final lid = lesson['id'].toString();
    final cType = (lesson['content_type'] ?? 'text').toString();
    final completed = doneIds.contains(lid);

    // For media lessons (video/audio), enforce watch requirement
    if (!completed && !_canManuallyComplete) {
      final cType2 = (lesson['content_type'] ?? 'text').toString();
      if (cType2 == 'video' || cType2 == 'audio') {
        final pct = _watchProgressPct;
        if (pct < 95) {
          showMessage(context, 'يجب مشاهدة ${cType2 == 'video' ? 'الفيديو' : 'المقطع الصوتي'} بنسبة 95% على الأقل قبل إكمال الدرس (مشاهدتك الفعلية الآن ${pct.toStringAsFixed(0)}%)', isError: true);
          return;
        }
      } else if (cType2 == 'pdf') {
        showMessage(context, 'افتح ملف PDF واقرأه أولاً ثم أكمل الدرس', isError: true);
        return;
      } else if (cType2 == 'external_link') {
        showMessage(context, 'افتح المرجع الخارجي أولاً ثم أكمل الدرس', isError: true);
        return;
      }
    }

    setState(() => savingProgress = true);
    try {
      final next = !completed;
      final pct = next ? 100.0 : 0.0;
      final Map<String, dynamic> params = {
        'p_lesson_id': lid,
        'p_watch_percent': pct,
        'p_position_seconds': next ? _currentPosition : 0,
        'p_total_duration_seconds': _currentDuration > 0 ? _currentDuration : null,
      };
      if (!next || _canManuallyComplete) {
        params['p_mark_completed'] = next;
      }
      await supabase.rpc('update_lesson_progress', params: params);
      if (!mounted) return;
      setState(() {
        if (next) { doneIds.add(lid); _progressMarkedComplete = true; _currentWatchPercent = 100; }
        else { doneIds.remove(lid); _progressMarkedComplete = false; _currentWatchPercent = 0; _currentPosition = 0; _maxAllowedPosition = 0; }
      });
      showMessage(context, next ? 'تم تسجيل إكمال الدرس ✓' : 'تم إلغاء الإكمال');
    } catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر تحديث حالة الدرس: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => savingProgress = false);
    }
  }

  String _fmtClock(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${d.inHours}:$m:$s';
    }
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final lid = lesson['id'].toString();
    final isDone = doneIds.contains(lid);
    final cType = (lesson['content_type'] ?? 'text').toString();
    final body = (lesson['body'] ?? '').toString();
    final desc = (lesson['description'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'درس ${currentIndex + 1} من ${widget.lessons.length}',
        ),
      ),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // Media Player Stage
          if (loadingMedia)
            Container(
              height: 210,
              decoration: BoxDecoration(
                color: LamhahColors.navy,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFF22D3EE)),
              ),
            )
          else if (cType == 'video' && resolvedMediaUrl != null)
            _buildVideoStage(resolvedMediaUrl!)
          else if (cType == 'audio' && resolvedMediaUrl != null)
            _buildAudioStage(resolvedMediaUrl!)
          else if (cType == 'image' && resolvedMediaUrl != null)
            _buildImageStage(resolvedMediaUrl!)
          else if (cType == 'pdf' && resolvedMediaUrl != null)
            _buildPdfStage(resolvedMediaUrl!)
          else if (resolvedMediaUrl != null)
            _buildExternalStage(resolvedMediaUrl!),

          const SizedBox(height: 16),

          // Lesson Header & Body Card
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: lessonTypeColor(cType).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              lessonTypeIcon(cType),
                              size: 16,
                              color: lessonTypeColor(cType),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              lessonTypeLabelAr(cType),
                              style: TextStyle(
                                color: lessonTypeColor(cType),
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (isDone)
                        const Chip(
                          label: Text(
                            'مكتمل ✓',
                            style: TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    lesson['title'].toString(),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: LamhahColors.navy,
                    ),
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      desc,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 14.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (body.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    // Luxury Reading Toolbar (Reading Time + Theme Switcher + Font Size)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF123B70), Color(0xFF0A2342)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Color(0xFF22D3EE).withValues(alpha: 0.45), width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: LamhahColors.navy.withValues(alpha: 0.14),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.auto_stories_rounded, size: 17, color: Color(0xFF22D3EE)),
                              const SizedBox(width: 6),
                              const Text(
                                'المادة العلمية',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '⏱ ${((body.trim().split(RegExp(r'\s+')).length) / 160).ceil().clamp(1, 99)} د قراءة',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF22D3EE),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Theme pills: Light / Sepia / Dark
                              for (final entry in const [
                                (0, Color(0xFFFFFFFF), 'فاتح'),
                                (1, Color(0xFFFBF5E6), 'دافئ'),
                                (2, Color(0xFF0E1D33), 'ليلي'),
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(left: 5),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () => setState(() => _articleTheme = entry.$1),
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: entry.$2,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _articleTheme == entry.$1 ? Color(0xFF22D3EE) : Colors.white38,
                                          width: _articleTheme == entry.$1 ? 2.4 : 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 6),
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => setState(() => _articleFontSize = (_articleFontSize - 1.5).clamp(13.5, 22.0)),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('أ-', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 4),
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => setState(() => _articleFontSize = (_articleFontSize + 1.5).clamp(13.5, 22.0)),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('أ+', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                      decoration: BoxDecoration(
                        color: _articleTheme == 2
                            ? const Color(0xFF0E1D33)
                            : (_articleTheme == 1 ? const Color(0xFFFBF5E6) : Colors.white),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _articleTheme == 2
                              ? Color(0xFF22D3EE).withValues(alpha: 0.35)
                              : (_articleTheme == 1 ? const Color(0xFFE7D7B1) : const Color(0xFFE8EEF5)),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: _articleTheme == 2 ? 0.22 : 0.04),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: _buildFormattedArticleBody(body),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Progress indicator for media lessons
          if (widget.isEnrolled && (cType == 'video' || cType == 'audio')) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: LamhahColors.softBlue, borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(cType=='video'?Icons.play_circle_outline:Icons.headphones_rounded, size: 18, color: LamhahColors.navy),
                  const SizedBox(width: 8),
                  Text(cType=='video'?'نسبة مشاهدة الفيديو:':'نسبة الاستماع:', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                  const Spacer(),
                  Text('${_watchProgressPct.toStringAsFixed(0)}%', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _watchProgressPct>=95 ? Colors.green : LamhahColors.navy)),
                ]),
                const SizedBox(height: 8),
                ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(
                  value: (_watchProgressPct/100).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: Colors.white,
                  valueColor: AlwaysStoppedAnimation<Color>(_watchProgressPct>=95 ? Colors.green : Color(0xFF22D3EE)),
                )),
                if (!isDone && _watchProgressPct < 95)
                  Padding(padding: const EdgeInsets.only(top: 6), child: Text(
                    cType=='video'
                      ? 'سيتم تمييز الدرس كمكتمل تلقائياً عند مشاهدة 95% من الفيديو'
                      : 'سيتم تمييز الدرس كمكتمل تلقائياً عند الاستماع لـ 95% من المقطع',
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  )),
              ]),
            ),
            const SizedBox(height: 10),
          ],
          // Progress indicator for text lessons
          if (widget.isEnrolled && cType == 'text') ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: LamhahColors.softBlue, borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.menu_book_rounded, size: 18, color: LamhahColors.navy),
                  const SizedBox(width: 8),
                  const Text('تقدم القراءة:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                  const Spacer(),
                  Text('${_textReadPercent.toStringAsFixed(0)}%', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _textReadPercent>=95 ? Colors.green : LamhahColors.navy)),
                ]),
                const SizedBox(height: 8),
                ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(
                  value: (_textReadPercent/100).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: Colors.white,
                  valueColor: AlwaysStoppedAnimation<Color>(_textReadPercent>=95 ? Colors.green : Color(0xFF22D3EE)),
                )),
                if (!isDone && _textReadPercent < 95)
                  const Padding(padding: EdgeInsets.only(top: 6), child: Text(
                    'تابع القراءة والتمرير لأسفل — سيتم تسجيل الإكمال تلقائياً عند قراءة 95% من المحتوى',
                    style: TextStyle(fontSize: 11, color: Colors.black54),
                  )),
              ]),
            ),
            const SizedBox(height: 10),
          ],
          // Mark Complete Button / Completed Achievement Banner
          if (widget.isEnrolled)
            if (isDone)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0E4D3B), Color(0xFF157347)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Color(0xFF22D3EE).withValues(alpha: 0.65),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF157347).withValues(alpha: 0.22),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Color(0xFF22D3EE).withValues(alpha: 0.7),
                        ),
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        color: Color(0xFF22D3EE),
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تم إكمال هذا الدرس بنجاح',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'تم توثيق إنجازك في سجل تقدمك الأكاديمي',
                            style: TextStyle(
                              color: Color(0xFFD8F3E6),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: (!_canManuallyComplete && _watchProgressPct < 95)
                        ? Colors.grey
                        : LamhahColors.navy,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: (savingProgress || (!_canManuallyComplete && _watchProgressPct < 95))
                      ? null
                      : toggleComplete,
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    !_canManuallyComplete
                        ? (cType == 'video'
                            ? 'شاهد الفيديو للاكتمال تلقائياً'
                            : 'استمع للمقطع للاكتمال تلقائياً')
                        : 'تحديد هذا الدرس كمكتمل',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15.5,
                    ),
                  ),
                ),
              ),

          const SizedBox(height: 14),

          LessonAskQuestionCard(
            courseType: 'regular',
            courseId: (widget.lessons[currentIndex]['course_id'] ?? '').toString(),
            courseTitle: (widget.lessons[currentIndex]['course_title'] ?? 'دورة تدريبية').toString(),
            lessonId: (widget.lessons[currentIndex]['id'] ?? 'lesson_$currentIndex').toString(),
            lessonTitle: (widget.lessons[currentIndex]['title'] ?? 'الدرس ${currentIndex + 1}').toString(),
            instructorId: null,
          ),

          // Premium Previous / Next Lesson Navigation Bar
          Builder(
            builder: (context) {
              final bool hasPrev = currentIndex > 0;
              final bool hasNextLesson = currentIndex < widget.lessons.length - 1;
              final bool canShowNext = hasNextLesson &&
                  _isIndexUnlocked(currentIndex + 1) &&
                  (isDone || _watchProgressPct >= 95);

              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE3EAF4)),
                  boxShadow: [
                    BoxShadow(
                      color: LamhahColors.navy.withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: LamhahColors.navy,
                          side: BorderSide(
                            color: hasPrev
                                ? LamhahColors.navy.withValues(alpha: 0.35)
                                : Colors.grey.shade300,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        onPressed: hasPrev
                            ? () => _switchToIndex(currentIndex - 1)
                            : null,
                        icon: const Icon(Icons.arrow_back_rounded, size: 19),
                        label: const Text(
                          'الدرس السابق',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (canShowNext) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: LamhahColors.navy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          onPressed: () => _switchToIndex(currentIndex + 1),
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 19,
                            color: Color(0xFF22D3EE),
                          ),
                          label: const Text(
                            'الدرس التالي',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ] else if (hasNextLesson) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F7FB),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.lock_clock_rounded,
                                size: 16,
                                color: Color(0xFF64748B),
                              ),
                              SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'أكمل الدرس لفتح التالي',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVideoStage(String url) {
    // ── YouTube: WebView with mobile Chrome UA (bypasses error 153) ──
    if (_ytVideoId != null) {
      return _buildYoutubeStage();
    }

    // ── Direct video file (storage/CDN) ──
    if (_videoReady && _videoController != null) {
      final ctrl = _videoController!;
      final pos = ctrl.value.position;
      final dur = ctrl.value.duration;
      final playing = ctrl.value.isPlaying;

      return Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio:
                  ctrl.value.aspectRatio > 0 ? ctrl.value.aspectRatio : 16 / 9,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  VideoPlayer(ctrl),
                  if (!playing)
                    IconButton(
                      iconSize: 64,
                      onPressed: () => ctrl.play(),
                      icon: const Icon(
                        Icons.play_circle_fill_rounded,
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
            Container(
              color: LamhahColors.navy,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Column(
                children: [
                  VideoProgressIndicator(
                    ctrl,
                    allowScrubbing: true,
                    colors: const VideoProgressColors(
                      playedColor: Color(0xFF22D3EE),
                      bufferedColor: Colors.white38,
                      backgroundColor: Colors.white12,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () =>
                            playing ? ctrl.pause() : ctrl.play(),
                        icon: Icon(
                          playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          final target = pos - const Duration(seconds: 10);
                          ctrl.seekTo(
                            target < Duration.zero ? Duration.zero : target,
                          );
                        },
                        icon: const Icon(
                          Icons.replay_10_rounded,
                          color: Colors.white70,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          final target = pos + const Duration(seconds: 10);
                          ctrl.seekTo(target > dur ? dur : target);
                        },
                        icon: const Icon(
                          Icons.forward_10_rounded,
                          color: Colors.white70,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_fmtClock(pos)} / ${_fmtClock(dur)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                      // زر ملء الشاشة فقط (بدون فتح خارجي)
                      IconButton(
                        tooltip: 'ملء الشاشة',
                        onPressed: () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => _FullscreenVideoPlayer(ctrl: ctrl, fmtClock: _fmtClock),
                          ));
                        },
                        icon: const Icon(
                          Icons.fullscreen_rounded,
                          color: Colors.white70,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // ── Error / loading state (no external link button) ──
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [LamhahColors.navy, LamhahColors.blue],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Icon(
            _videoError != null ? Icons.error_outline_rounded : Icons.ondemand_video_rounded,
            size: 56,
            color: Color(0xFF22D3EE),
          ),
          const SizedBox(height: 10),
          Text(
            _videoError ??
                (_isYoutubeUrl(url)
                    ? 'جاري تحميل مشغل يوتيوب المدمج...'
                    : 'جاري تجهيز مشغل الفيديو...'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 14.5),
          ),
        ],
      ),
    );
  }

  /// PDF stage: open in-app viewer instead of external browser.
  /// We remove the "open in new" behavior since PDFs are already in-app.
  Widget _buildPdfStage(String url) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.picture_as_pdf_rounded,
                  color: Colors.redAccent, size: 32),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ملف PDF تعليمي مرفوع',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: LamhahColors.navy),
                  ),
                  SizedBox(height: 4),
                  Text('اضغط لفتح وقراءة الملف داخل التطبيق', style: TextStyle(fontSize: 13, color: Colors.black54)),
                ],
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: () {
                // Mark engagement — completion for PDF lessons requires the
                // file to have been opened at least once.
                setState(() => _pdfOpened = true);
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => _InlinePdfViewer(url: url, title: lesson['title']?.toString() ?? 'ملف PDF'),
                ));
              },
              icon: const Icon(Icons.visibility_rounded),
              label: const Text('فتح الـ PDF'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExternalStage(String url) {
    // We intentionally open external links inside an in-app web view if possible;
    // for non-http links fall back to external browser (rare).
    final uri = Uri.tryParse(url);
    final isHttp = uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: const CircleAvatar(
          backgroundColor: LamhahColors.softBlue,
          child: Icon(Icons.link_rounded, color: LamhahColors.navy),
        ),
        title: const Text('مرفق / مرجع الدرس', style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const Text('اضغط لفتح المرفق داخل التطبيق'),
        trailing: FilledButton(
          onPressed: () {
            // Mark engagement — completion for external_link lessons requires
            // the reference to have been opened at least once.
            setState(() => _linkOpened = true);
            if (isHttp) {
              Navigator.push(context, MaterialPageRoute(builder: (_) => _InlineWebViewer(url: url)));
            } else {
              openExternalLink(context, url);
            }
          },
          child: const Text('فتح'),
        ),
      ),
    );
  }

  /// YouTube stage: WebView with mobile Chrome UA + Android media settings
  Widget _buildYoutubeStage() {
    if (kIsWeb && _webYtHandle == null) {
      return Container(
        height: 220,
        decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(22)),
        child: const Center(child: CircularProgressIndicator(color: Color(0xFF22D3EE))),
      );
    }
    if (!_webSafeAndroidReady()) {
      return Container(
        height: 220,
        decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(22)),
        child: const Center(child: CircularProgressIndicator(color: Color(0xFF22D3EE))),
      );
    }
    if (_videoError != null) {
      return Container(
        height: 220,
        decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(22)),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 48),
            const SizedBox(height: 8),
            Text(_videoError!, style: const TextStyle(color: Colors.white)),
          ]),
        ),
      );
    }
    final playing = kIsWeb ? _ytPlayingFromTick : _ytAndroidPlaying;
    final pct = _realWatchPct;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(22)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (kIsWeb)
                  HtmlElementView(viewType: _webYtHandle!.viewType)
                else
                  WebViewWidget(controller: _ytController!),
                // Full transparent interaction shield: blocks ALL clicks on
                // YouTube channel name, Share button, YouTube logo, and external links.
                // Tapping anywhere on the video cleanly toggles Play / Pause.
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (!_videoReady) return;
                      if (playing) {
                        if (kIsWeb) {
                          web_media.ytPause(_webYtHandle);
                        } else {
                          _ytController?.runJavaScript(
                              'if(player&&player.pauseVideo)player.pauseVideo();');
                        }
                      } else {
                        if (kIsWeb) {
                          web_media.ytPlay(_webYtHandle);
                        } else {
                          _ytController?.runJavaScript(
                              'if(typeof ytPlay==="function")ytPlay();');
                        }
                      }
                    },
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 220),
                      opacity: (!_videoReady || !playing) ? 1.0 : 0.0,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xF507152E), Color(0xF50E2650)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                        ),
                        child: Center(
                          child: !_videoReady
                              ? const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(
                                      color: Color(0xFF22D3EE),
                                      strokeWidth: 3,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'جاري تجهيز مشغّل أكاديمية لمحة...',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Color(0xFF22D3EE),
                                          width: 2,
                                        ),
                                      ),
                                      child: ClipOval(
                                        child: Image.asset(
                                          'assets/images/lamhah_logo.jpg',
                                          width: 54,
                                          height: 54,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 18, vertical: 9),
                                      decoration: BoxDecoration(
                                        color: Color(0xFF22D3EE),
                                        borderRadius: BorderRadius.circular(24),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Color(0xFF22D3EE)
                                                .withOpacity(0.35),
                                            blurRadius: 14,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.play_arrow_rounded,
                                            color: Color(0xFF0A1D3D),
                                            size: 22,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            _currentPosition > 0
                                                ? 'متابعة المشاهدة'
                                                : 'تشغيل الدرس الآن',
                                            style: const TextStyle(
                                              color: Color(0xFF0A1D3D),
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: LamhahColors.navy,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // REAL watched-percentage bar (position-based bar invites cheating)
                LinearProgressIndicator(
                  value: (pct / 100).clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: Colors.white12,
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF22D3EE)),
                ),
                Row(children: [
                  IconButton(
                    onPressed: () {
                      if (kIsWeb) {
                        web_media.ytPause(_webYtHandle);
                      } else {
                        _ytController?.runJavaScript('if(player&&player.pauseVideo)player.pauseVideo();');
                      }
                    },
                    icon: Icon(
                      Icons.pause_rounded,
                      color: playing ? Colors.white : Colors.white24,
                    ),
                    tooltip: 'إيقاف مؤقت',
                  ),
                  IconButton(
                    onPressed: () {
                      if (kIsWeb) {
                        web_media.ytPlay(_webYtHandle);
                      } else {
                        _ytController?.runJavaScript('if(typeof ytPlay==="function")ytPlay();');
                      }
                    },
                    icon: Icon(
                      Icons.play_arrow_rounded,
                      color: playing ? Colors.white24 : Colors.white,
                    ),
                    tooltip: 'تشغيل',
                  ),
                  IconButton(
                    onPressed: () {
                      final target = (_currentPosition - 10 < 0) ? 0 : _currentPosition - 10;
                      if (kIsWeb) {
                        web_media.ytSeekTo(_webYtHandle, target);
                      } else {
                        _ytController?.runJavaScript('ytSeekTo($target)');
                      }
                    },
                    icon: const Icon(Icons.replay_10_rounded, color: Colors.white70),
                    tooltip: 'رجوع 10 ثوان',
                  ),
                  const Spacer(),
                  Text(
                    '${_fmtClock(Duration(seconds: _currentPosition))} / ${_fmtClock(Duration(seconds: _currentDuration))}',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  Text(
                    '  مشاهدة فعلية ${pct.toStringAsFixed(0)}%',
                    style: const TextStyle(color: Color(0xFF22D3EE), fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Android WebView readiness guard (web iframe branch is handled above).
  bool _webSafeAndroidReady() {
    if (kIsWeb) return true;
    return _ytController != null;
  }

  /// Best-effort "is the YouTube player currently playing" flag.
  /// The web iframe reports state via _handleYtState; on Android we infer
  /// from the last tick time (playing keeps ticking, paused stops it).
  bool get _ytPlayingFromTick => _lastWatchTick != null;
  bool get _ytAndroidPlaying => _ytPlayingFromTick;

  Widget _buildAudioStage(String url) {
    final maxSec = _audioDuration.inSeconds > 0
        ? _audioDuration.inSeconds.toDouble()
        : 1.0;
    final curSec =
        _audioPosition.inSeconds.toDouble().clamp(0.0, maxSec);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF312E81), Color(0xFF4F46E5)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.headphones_rounded,
                  color: Color(0xFF22D3EE),
                  size: 32,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'المشغّل الصوتي المدمج',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                      ),
                    ),
                    Text(
                      lesson['title'].toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Color(0xFF22D3EE),
                  foregroundColor: LamhahColors.navy,
                ),
                iconSize: 32,
                onPressed: () async {
                  if (_audioPlaying) {
                    _saveWatchProgress(force: true);
                    await _audioPlayer.pause();
                  } else {
                    await _audioPlayer.play(UrlSource(url));
                    // Resume from last position
                    final lid = lesson['id']?.toString();
                    final prog = widget.progressMap[lid];
                    final resumePos = (prog?['last_position_seconds'] as num?)?.toInt() ?? 0;
                    if (resumePos > 0 && _audioDuration.inSeconds > 0 && resumePos < _audioDuration.inSeconds - 3) {
                      await Future.delayed(const Duration(milliseconds: 500));
                      await _audioPlayer.seek(Duration(seconds: resumePos));
                    }
                  }
                },
                icon: Icon(
                  _audioPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Slider(
            value: curSec,
            max: maxSec,
            activeColor: Color(0xFF22D3EE),
            inactiveColor: Colors.white24,
            onChanged: (v) {
              // Anti-cheat: seeking is clamped when the course/lesson enables
              // prevent_seek. Even when allowed, progress only comes from real
              // watched seconds — seeking can never inflate completion.
              final limit = _maxAllowedPosition.toDouble();
              final seekGuard = widget.preventSeek || lesson['prevent_seek'] == true;
              final target = (seekGuard && limit > 0 && v > limit + 5)
                  ? limit
                  : v;
              _audioPlayer.seek(Duration(seconds: target.round()));
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _fmtClock(_audioPosition),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                _fmtClock(_audioDuration),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormattedArticleBody(String rawText) {
    final lines = rawText.replaceAll('\r\n', '\n').split('\n');
    final widgets = <Widget>[];

    final isDark = _articleTheme == 2;
    final textColor = isDark ? const Color(0xFFEAF1F8) : (_articleTheme == 1 ? const Color(0xFF3A2E1F) : Colors.black87);
    final headingColor = isDark ? Color(0xFF22D3EE) : LamhahColors.navy;

    TextSpan parseInlineBold(String text, TextStyle base) {
      final parts = text.split('**');
      if (parts.length < 3) return TextSpan(text: text, style: base);
      final spans = <InlineSpan>[];
      for (int i = 0; i < parts.length; i++) {
        if (parts[i].isEmpty) continue;
        spans.add(TextSpan(
          text: parts[i],
          style: i.isOdd ? base.copyWith(fontWeight: FontWeight.bold, color: headingColor) : base,
        ));
      }
      return TextSpan(children: spans);
    }

    final baseStyle = TextStyle(
      fontSize: _articleFontSize,
      height: 1.85,
      color: textColor,
    );

    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) {
        widgets.add(const SizedBox(height: 10));
        continue;
      }

      // Headings (# / ## / ###)
      if (line.startsWith('### ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Text(
            line.substring(4),
            style: TextStyle(
              fontSize: _articleFontSize + 1.5,
              fontWeight: FontWeight.bold,
              color: LamhahColors.navy,
            ),
          ),
        ));
      } else if (line.startsWith('## ') || line.startsWith('# ')) {
        final clean = line.startsWith('## ') ? line.substring(3) : line.substring(2);
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Container(
            padding: const EdgeInsets.only(bottom: 4),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF22D3EE), width: 2)),
            ),
            child: Text(
              clean,
              style: TextStyle(
                fontSize: _articleFontSize + 3,
                fontWeight: FontWeight.bold,
                color: LamhahColors.navy,
              ),
            ),
          ),
        ));
      } else if (line.startsWith('> ') ||
          line.startsWith('ملاحظة:') ||
          line.startsWith('تنبيه:') ||
          line.startsWith('معلومة سريرية:')) {
        final clean = line.startsWith('> ') ? line.substring(2) : line;
        final isWarning = line.startsWith('تنبيه:');
        widgets.add(Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isWarning ? Colors.amber.withValues(alpha: 0.12) : LamhahColors.softBlue,
            borderRadius: BorderRadius.circular(14),
            border: Border(
              right: BorderSide(
                color: isWarning ? Colors.amber.shade700 : LamhahColors.navy,
                width: 4,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isWarning ? Icons.warning_amber_rounded : Icons.lightbulb_outline_rounded,
                size: 20,
                color: isWarning ? Colors.amber.shade800 : LamhahColors.navy,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SelectableText.rich(parseInlineBold(clean, baseStyle.copyWith(fontSize: _articleFontSize - 0.5))),
              ),
            ],
          ),
        ));
      } else if (line.startsWith('- ') || line.startsWith('* ') || line.startsWith('• ')) {
        final clean = line.substring(2).trim();
        widgets.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, left: 10),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: LamhahColors.navy,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(child: SelectableText.rich(parseInlineBold(clean, baseStyle))),
            ],
          ),
        ));
      } else if (RegExp(r'^\d+[\.\)]\s+').hasMatch(line)) {
        final match = RegExp(r'^(\d+)[\.\)]\s+(.*)$').firstMatch(line);
        final numStr = match?.group(1) ?? '1';
        final clean = match?.group(2) ?? line;
        widgets.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 4, left: 10),
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LamhahColors.navy.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  numStr,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: LamhahColors.navy,
                  ),
                ),
              ),
              Expanded(child: SelectableText.rich(parseInlineBold(clean, baseStyle))),
            ],
          ),
        ));
      } else {
        widgets.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: SelectableText.rich(parseInlineBold(line, baseStyle)),
        ));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  void _openFullscreenImage(String url) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            title: const Text('معاينة الصورة بالتكبير', style: TextStyle(color: Colors.white, fontSize: 15)),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 5.0,
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 64),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageStage(String url) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A1424),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: LamhahColors.navy.withValues(alpha: 0.2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 220, maxHeight: 460),
            child: Center(
              child: InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => _buildExternalStage(url),
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Material(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _openFullscreenImage(url),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.fullscreen_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 5),
                      Text('ملء الشاشة', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 10,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.zoom_in_rounded, color: Colors.white70, size: 14),
                  SizedBox(width: 4),
                  Text('يمكنك تكبير الصورة بإصبعين', style: TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

}

// Fullscreen video player (no external browser)
// ──────────────────────────────────────────────────────────
class _FullscreenVideoPlayer extends StatefulWidget {
  final VideoPlayerController ctrl;
  final String Function(Duration) fmtClock;
  const _FullscreenVideoPlayer({required this.ctrl, required this.fmtClock});
  @override
  State<_FullscreenVideoPlayer> createState() => _FullscreenVideoPlayerState();
}

class _FullscreenVideoPlayerState extends State<_FullscreenVideoPlayer> {
  @override
  void initState() { super.initState(); widget.ctrl.play(); }
  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)),
      body: Center(
        child: AspectRatio(
          aspectRatio: c.value.aspectRatio > 0 ? c.value.aspectRatio : 16/9,
          child: VideoPlayer(c),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Color(0xFF22D3EE),
        foregroundColor: LamhahColors.navy,
        onPressed: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
        child: Icon(c.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────
// In-app PDF viewer — uses Google Docs viewer inside WebView
// (no external browser, no URL bar shown to user)
// ──────────────────────────────────────────────────────────
class _InlinePdfViewer extends StatefulWidget {
  final String url;
  final String title;
  const _InlinePdfViewer({required this.url, required this.title});
  @override
  State<_InlinePdfViewer> createState() => _InlinePdfViewerState();
}

class _InlinePdfViewerState extends State<_InlinePdfViewer> {
  WebViewController? _ctrl;
  bool _loading = true;
  bool _error = false;
  WebMediaHandle? _webHandle;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    web_media.disposePdfViewer(_webHandle);
    _webHandle = null;
    super.dispose();
  }

  Future<void> _init() async {
    try {
      if (kIsWeb) {
        // ── Flutter Web: browser-native PDF rendering inside the page.
        // Google Docs viewer + webview_flutter never worked here — this was
        // the root cause of "تعذر عرض ملف PDF داخل التطبيق" on the website.
        _webHandle = web_media.registerPdfViewer(url: widget.url);
        if (mounted) {
          setState(() {
            _loading = false;
            _error = false;
          });
        }
        return;
      }
      // Encode PDF URL into Google Docs viewer for in-app rendering
      final encoded = Uri.encodeComponent(widget.url);
      final viewerUrl = 'https://docs.google.com/gview?embedded=true&url=$encoded';
      final c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.white)
        ..setNavigationDelegate(NavigationDelegate(
          onPageStarted: (_) { if (mounted) setState(() { _loading = true; _error = false; }); },
          onPageFinished: (_) { if (mounted) setState(() => _loading = false); },
          onNavigationRequest: (r) => NavigationDecision.navigate,
        ))
        ..loadRequest(Uri.parse(viewerUrl));
      if (mounted) setState(() => _ctrl = c);
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: Stack(
        children: [
          if (kIsWeb && _webHandle != null)
            HtmlElementView(viewType: _webHandle!.viewType)
          else if (_ctrl != null && !_error)
            WebViewWidget(controller: _ctrl!),
          if (_loading && (kIsWeb ? _webHandle == null : _ctrl != null))
            const Center(child: CircularProgressIndicator(color: Color(0xFF22D3EE))),
          if (_error)
            Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded, size: 64, color: Colors.redAccent),
                  const SizedBox(height: 12),
                  const Text('تعذر عرض ملف PDF داخل التطبيق', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('قد تكون صلاحية الرابط انتهت — أعد المحاولة أو ارجع للدرس وأعد فتحه', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                    onPressed: () {
                      setState(() { _error = false; _loading = true; });
                      _init();
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            )),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────
// In-app web viewer (for external links — currently external
// browser to keep it simple; user already pressed "open")
// ──────────────────────────────────────────────────────────
class _InlineWebViewer extends StatelessWidget {
  final String url;
  const _InlineWebViewer({required this.url});
  @override
  Widget build(BuildContext context) {
    // Open in external browser for non-video, non-YouTube links.
    // YouTube videos are handled inline by WebView; video files by VideoPlayer.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      openExternalLink(context, url);
      Navigator.pop(context);
    });
    return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFF22D3EE))));
  }
}

// ======================================================
// INSTRUCTOR & ADMIN COURSE MANAGEMENT + DIRECT MEDIA UPLOAD BUILDER
// ======================================================

class ManageCoursesPage extends StatefulWidget {
  final bool isAdmin;

  const ManageCoursesPage({super.key, required this.isAdmin});

  @override
  State<ManageCoursesPage> createState() => _ManageCoursesPageState();
}

class _ManageCoursesPageState extends State<ManageCoursesPage> {
  bool loading = true;
  List<Map<String, dynamic>> courses = [];
  List<Map<String, dynamic>> categories = [];
  Map<String, int> sectionsCountByCourse = {};
  Map<String, int> lessonsCountByCourse = {};

  @override
  void initState() {
    super.initState();
    loadCourses();
  }

  Future<void> loadCourses() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      final catRows =
          await supabase.from('categories').select('id, name').order('name');

      var query = supabase.from('courses').select('id, instructor_id, category_id, title, slug, short_description, level, language, cover_path, price, currency, is_free, status, published_at, created_at, original_price, discount_label, categories(name)');
      if (!widget.isAdmin) {
        query = query.eq('instructor_id', uid);
      }
      final cRows = await query.order('created_at', ascending: false);
      final courseList = List<Map<String, dynamic>>.from(cRows);

      // Curriculum stats per course (sections & lessons counts)
      final secCountMap = <String, int>{};
      final lessonCountMap = <String, int>{};
      if (courseList.isNotEmpty) {
        try {
          final cids = courseList.map((c) => c['id'].toString()).toList();
      final secRows = await supabase
          .from('course_sections')
          .select('id, course_id')
          .inFilter('course_id', cids)
          .order('sort_order', ascending: true);
          final secToCourse = <String, String>{};
          for (final s in (secRows as List)) {
            final cid = s['course_id'].toString();
            secToCourse[s['id'].toString()] = cid;
            secCountMap[cid] = (secCountMap[cid] ?? 0) + 1;
          }
          if (secToCourse.isNotEmpty) {
            final lessonRows = await supabase
                .from('lessons')
                .select('section_id')
                .inFilter('section_id', secToCourse.keys.toList())
                .order('sort_order', ascending: true);
            for (final l in (lessonRows as List)) {
              final cid = secToCourse[l['section_id'].toString()];
              if (cid != null) {
                lessonCountMap[cid] = (lessonCountMap[cid] ?? 0) + 1;
              }
            }
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        categories = List<Map<String, dynamic>>.from(catRows);
        courses = courseList;
        sectionsCountByCourse = secCountMap;
        lessonsCountByCourse = lessonCountMap;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل الدورات', isError: true);
    }
  }

  Future<void> openCourseEditor({Map<String, dynamic>? course}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseEditorPage(
          course: course,
          categories: categories,
          isAdmin: widget.isAdmin,
        ),
      ),
    );
    if (saved == true) loadCourses();
  }

  Future<void> updateStatus(Map<String, dynamic> course, String status) async {
    try {
      await supabase
          .from('courses')
          .update({
            'status': status,
            if (status == 'published')
              'published_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', course['id'].toString());
      if (!mounted) return;
      showMessage(context, 'تم تحديث حالة الدورة');
      await loadCourses();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  Future<void> deleteCourse(Map<String, dynamic> c) async {
    final title = c['title']?.toString() ?? 'الدورة';
    final desc = widget.isAdmin
        ? 'سيتم حذف الدورة نهائياً مع جميع دروسها واختباراتها. لا يمكن التراجع.'
        : 'سيتم حذف مسودة الدورة نهائياً.';
    final ok = await confirmDeleteDialog(context, 'حذف الدورة: $title', desc);
    if (!ok) return;
    if (widget.isAdmin) {
      if (!await confirmPasswordForDestructiveAction(context)) return;
    }
    try {
      await supabase.from('courses').delete().eq('id', c['id'].toString());
      if (mounted) { showMessage(context, '✅ تم حذف الدورة بنجاح'); loadCourses(); }
    } catch (e) {
      if (mounted) showMessage(context, 'خطأ: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final publishedCount =
        courses.where((c) => c['status'] == 'published').length;
    final pendingCount =
        courses.where((c) => c['status'] == 'pending_review').length;
    final discountedCount = courses.where((c) {
      final p = num.tryParse(c['price'].toString()) ?? 0;
      final op = num.tryParse(c['original_price']?.toString() ?? '');
      return calculateDiscountPercent(p, op) > 0;
    }).length;

    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.isAdmin ? 'إدارة ومراجعة الدورات' : 'دوراتي التدريبية'),
        actions: [
          IconButton(
            tooltip: 'اتفاقية نسبة المدرب والإدارة',
            onPressed: () => showDialog(
              context: context,
              builder: (_) => PartnershipAgreementSheet(
                academyRate:
                    PlatformConfig.instance.defaultAcademyCommissionRate,
              ),
            ),
            icon: const Icon(Icons.handshake_rounded),
          ),
          const CurrencySelectorAction(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openCourseEditor(),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إنشاء دورة جديدة'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadCourses,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  // Executive KPI Summary Strip
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF0B1120),
                          LamhahColors.navy,
                          LamhahColors.blue
                        ],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color:
                              Color(0xFF0B1120).withValues(alpha: 0.2),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _manageKpi(
                          '${courses.length}',
                          'إجمالي الدورات',
                          Icons.video_library_rounded,
                        ),
                        _manageKpi(
                          '$publishedCount',
                          'منشورة',
                          Icons.published_with_changes_rounded,
                        ),
                        _manageKpi(
                          '$pendingCount',
                          'قيد المراجعة',
                          Icons.hourglass_top_rounded,
                        ),
                        _manageKpi(
                          '$discountedCount',
                          'بعروض خصم',
                          Icons.local_offer_rounded,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (courses.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(
                          child: Text('لا توجد دورات بعد. أنشئ أول دورة الآن!'),
                        ),
                      ),
                    ),
                  ...courses.map((c) => _buildManageCourseCard(c)),
                ],
              ),
            ),
    );
  }

  Widget _manageKpi(String value, String label, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Color(0xFF22D3EE), size: 20),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildManageCourseCard(Map<String, dynamic> c) {
    final st = c['status']?.toString() ?? 'draft';
    final cid = c['id'].toString();
    final price = num.tryParse(c['price'].toString()) ?? 0;
    final originalPrice = num.tryParse(c['original_price']?.toString() ?? '');
    final discountPercent = calculateDiscountPercent(price, originalPrice);
    final hasDiscount = discountPercent > 0;
    final isFree = c['is_free'] == true || price == 0;
    final catName = ((c['categories'] as Map?)?['name'] ?? 'عام').toString();
    final coverUrl =
        publicStorageUrl('course-covers', c['cover_path']?.toString());
    final secCount = sectionsCountByCourse[cid] ?? 0;
    final lessonCount = lessonsCountByCourse[cid] ?? 0;
    final storedRate = num.tryParse(c['academy_commission_rate']?.toString() ?? '');
    final academyRate = (storedRate == null || storedRate <= 0
            ? PlatformConfig.instance.defaultAcademyCommissionRate
            : storedRate)
        .toDouble();
    final instructorRate = (100 - academyRate).clamp(0, 100);

    return Card(
      elevation: 3,
      shadowColor: LamhahColors.navy.withValues(alpha: 0.14),
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Rich cover header
          SizedBox(
            height: 120,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (coverUrl != null)
                  Image.network(
                    coverUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _manageCoverFallback(catName),
                  )
                else
                  _manageCoverFallback(catName),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF0B1120).withValues(alpha: 0.35),
                        Colors.transparent,
                        Color(0xFF0B1120).withValues(alpha: 0.82),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: courseStatusColor(st).withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      courseStatusLabelAr(st),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ),
                if (hasDiscount && !isFree)
                  Positioned(
                    top: 10,
                    left: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE11D48), Color(0xFFBE123C)],
                        ),
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(4),
                          bottomRight: Radius.circular(12),
                        ),
                        border: Border.all(
                          color: Color(0xFF22D3EE).withValues(alpha: 0.65),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_offer_rounded,
                            size: 13,
                            color: Color(0xFF22D3EE),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'خصم $discountPercent%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 10,
                  right: 12,
                  left: 12,
                  child: Text(
                    c['title'].toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Price + strikethrough + revenue-share split pill
                Row(
                  children: [
                    Expanded(
                      child: ListenableBuilder(
                        listenable: PlatformConfig.instance,
                        builder: (context, _) {
                          final cfg = PlatformConfig.instance;
                          return Row(
                            children: [
                              if (isFree)
                                const Text(
                                  'مجانية',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0F766E),
                                  ),
                                )
                              else ...[
                                Text(
                                  cfg.formatPriceUsd(price),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: LamhahColors.navy,
                                  ),
                                ),
                                if (hasDiscount && originalPrice != null) ...[
                                  const SizedBox(width: 7),
                                  Text(
                                    cfg.formatPriceUsd(originalPrice),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.black45,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.lineThrough,
                                      decorationColor: LamhahColors.crimson,
                                      decorationThickness: 1.4,
                                    ),
                                  ),
                                ],
                              ],
                            ],
                          );
                        },
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Color(0xFF22D3EE).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: Color(0xFF0891B2).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        'حصة المدرب ${PlatformConfig.instance.formatNumberSmart(instructorRate.toDouble())}% • الأكاديمية ${PlatformConfig.instance.formatNumberSmart(academyRate)}%',
                        style: const TextStyle(
                          color: Color(0xFF0891B2),
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Curriculum stats
                Row(
                  children: [
                    const Icon(
                      Icons.view_module_rounded,
                      size: 15,
                      color: LamhahColors.blue,
                    ),
                    Text(
                      ' $secCount وحدات',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.play_lesson_rounded,
                      size: 15,
                      color: LamhahColors.blue,
                    ),
                    Text(
                      ' $lessonCount دروس',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.stairs_outlined,
                      size: 15,
                      color: LamhahColors.blue,
                    ),
                    Text(
                      ' ${levelLabelAr(c['level']?.toString())}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                // Royal action bar
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CourseCurriculumPage(
                              courseId: cid,
                              courseTitle: c['title'].toString(),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: const Text('إدارة الوحدات والدروس'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => openCourseEditor(course: c),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('تعديل السعر والعرض'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ManageCourseQuizzesPage(
                              courseId: cid,
                              courseTitle: c['title'].toString(),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.quiz_outlined),
                      label: const Text('الاختبارات'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CourseAssignmentsPage(
                              courseId: cid,
                              courseTitle: c['title'].toString(),
                              isManager: true,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.assignment_outlined),
                      label: const Text('الواجبات'),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CourseDetailPage(
                              course: c,
                              instructorName: 'معاينة الدورة',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.visibility_outlined),
                      label: const Text('معاينة'),
                    ),
                    if (!widget.isAdmin &&
                        (st == 'draft' || st == 'rejected'))
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: LamhahColors.navy,
                        ),
                        onPressed: () =>
                            updateStatus(c, 'pending_review'),
                        child: const Text('إرسال للمراجعة'),
                      ),
                    if (widget.isAdmin && st != 'published')
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                        onPressed: () => updateStatus(c, 'published'),
                        child: const Text('اعتماد ونشر'),
                      ),
                    if (widget.isAdmin && st == 'published')
                      TextButton(
                        onPressed: () => updateStatus(c, 'archived'),
                        child: const Text('أرشفة'),
                      ),
                    if (widget.isAdmin && st == 'rejected')
                      TextButton(
                        onPressed: () => updateStatus(c, 'draft'),
                        child: const Text('إعادة للمسودة'),
                      ),
                    if (widget.isAdmin || (!widget.isAdmin && (st == 'draft' || st == 'rejected')))
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                        onPressed: () => deleteCourse(c),
                        icon: const Icon(Icons.delete_outline_rounded, size: 16),
                        label: const Text('حذف'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _manageCoverFallback(String category) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0B1120), LamhahColors.navy, LamhahColors.blue],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.school_rounded,
            size: 26,
            color: Color(0xFF22D3EE),
          ),
          const SizedBox(width: 8),
          Text(
            category,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class CourseEditorPage extends StatefulWidget {
  final Map<String, dynamic>? course;
  final List<Map<String, dynamic>> categories;
  final bool isAdmin;

  const CourseEditorPage({
    super.key,
    this.course,
    required this.categories,
    required this.isAdmin,
  });

  @override
  State<CourseEditorPage> createState() => _CourseEditorPageState();
}

class _CourseEditorPageState extends State<CourseEditorPage> {
  late final TextEditingController titleCtrl;
  late final TextEditingController shortDescCtrl;
  late final TextEditingController descCtrl;
  late final TextEditingController priceCtrl;
  late final TextEditingController originalPriceCtrl;
  late final TextEditingController discountLabelCtrl;
  late final TextEditingController academyCommissionCtrl;
  String? categoryId;
  String level = 'beginner';
  // Learning-integrity settings (server-enforced via get_course_lesson_state
  // and start_quiz_attempt; surfaced here so instructors can actually enable
  // them — before this, the fields existed only in the database).
  bool sequentialLock = false;
  bool preventSeek = false;
  PlatformFile? coverFile;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    titleCtrl = TextEditingController(text: c?['title']?.toString() ?? '');
    shortDescCtrl = TextEditingController(
      text: c?['short_description']?.toString() ?? '',
    );
    descCtrl = TextEditingController(
      text: c?['description']?.toString() ?? '',
    );
    priceCtrl = TextEditingController(
      text: (c?['price'] ?? 0).toString(),
    );
    originalPriceCtrl = TextEditingController(
      text: c?['original_price']?.toString() ?? '',
    );
    discountLabelCtrl = TextEditingController(
      text: c?['discount_label']?.toString() ?? '',
    );
    academyCommissionCtrl = TextEditingController(
      text: c?['academy_commission_rate']?.toString() ??
          PlatformConfig.instance.defaultAcademyCommissionRate.toString(),
    );
    categoryId = c?['category_id']?.toString() ??
        (widget.categories.isNotEmpty
            ? widget.categories.first['id'].toString()
            : null);
    level = c?['level']?.toString() ?? 'beginner';
    sequentialLock = c?['sequential_lock'] == true;
    preventSeek = c?['prevent_seek'] == true;

    // Live preview refresh for discount & revenue-share calculator
    priceCtrl.addListener(() => setState(() {}));
    originalPriceCtrl.addListener(() => setState(() {}));
    academyCommissionCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    shortDescCtrl.dispose();
    descCtrl.dispose();
    priceCtrl.dispose();
    originalPriceCtrl.dispose();
    discountLabelCtrl.dispose();
    academyCommissionCtrl.dispose();
    super.dispose();
  }

  Future<void> saveCourse() async {
    final title = titleCtrl.text.trim();
    final price = num.tryParse(priceCtrl.text.trim()) ?? 0;
    final originalPrice = num.tryParse(originalPriceCtrl.text.trim());
    final academyRate =
        num.tryParse(academyCommissionCtrl.text.trim()) ?? 0;

    if (title.isEmpty) {
      showMessage(context, 'أدخل عنوان الدورة أولاً', isError: true);
      return;
    }

    setState(() => saving = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      String? coverPath = widget.course?['cover_path']?.toString();

      if (coverFile != null && coverFile!.bytes != null) {
        final ext = (coverFile!.extension ?? 'jpg').toLowerCase();
        final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
        await supabase.storage.from('course-covers').uploadBinary(
              path,
              coverFile!.bytes!,
              fileOptions: const FileOptions(upsert: true),
            );
        coverPath = path;
      }

      final payload = <String, dynamic>{
        'title': title,
        'category_id': categoryId,
        'short_description': shortDescCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'level': level,
        'price': price,
        'original_price':
            (originalPrice != null && originalPrice > price)
                ? originalPrice
                : null,
        'discount_label': discountLabelCtrl.text.trim().isEmpty
            ? null
            : discountLabelCtrl.text.trim(),
        'cover_path': coverPath,
      };

      if (widget.isAdmin) {
        payload['academy_commission_rate'] = academyRate.clamp(0, 100);
      }
      payload['sequential_lock'] = sequentialLock;
      payload['prevent_seek'] = preventSeek;

      if (widget.course == null) {
        // Slug is auto-generated in code (and by DB trigger as fallback)
        payload['slug'] =
            'course-${DateTime.now().millisecondsSinceEpoch}';
        await supabase.from('courses').insert({
          ...payload,
          'instructor_id': uid,
          'status': widget.isAdmin ? 'published' : 'draft',
        });
      } else {
        await supabase
            .from('courses')
            .update(payload)
            .eq('id', widget.course!['id'].toString());
      }

      if (!mounted) return;
      showMessage(context, 'تم حفظ بيانات الدورة بنجاح');
      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر حفظ الدورة: ${e.message}', isError: true);
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final price = num.tryParse(priceCtrl.text.trim()) ?? 0;
    final originalPrice = num.tryParse(originalPriceCtrl.text.trim());
    final discountPercent =
        calculateDiscountPercent(price, originalPrice);
    final hasDiscount = discountPercent > 0;
    final academyRate = (num.tryParse(academyCommissionCtrl.text.trim()) ??
            PlatformConfig.instance.defaultAcademyCommissionRate)
        .clamp(0, 100)
        .toDouble();
    final instructorRate = (100 - academyRate).clamp(0, 100);
    final instructorNetPerSale = price * instructorRate / 100;
    final cfg = PlatformConfig.instance;

    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.course == null ? 'إنشاء دورة جديدة' : 'تعديل الدورة'),
        actions: const [CurrencySelectorAction()],
      ),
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
                    TextField(
                      controller: titleCtrl,
                      decoration: appInput('عنوان الدورة *', Icons.title),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: LamhahColors.softBlue.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Color(0xFF22D3EE).withValues(alpha: 0.4)),
                      ),
                      child: Column(children: [
                        SwitchListTile(
                          secondary: const Icon(Icons.lock_outline_rounded, color: LamhahColors.navy),
                          title: const Text('القفل التسلسلي للدروس', style: TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: const Text('الطالب يجب أن يكمل كل درس مطلوب لفتح ما بعده — مفروضة من الخادم', style: TextStyle(fontSize: 11.5)),
                          value: sequentialLock,
                          activeColor: Color(0xFF22D3EE),
                          onChanged: (v) => setState(() => sequentialLock = v),
                        ),
                        SwitchListTile(
                          secondary: const Icon(Icons.fast_forward_rounded, color: LamhahColors.navy),
                          title: const Text('منع التخطي في الفيديو والصوت', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                          subtitle: const Text('يمنع سحب شريط التقدم إلى ما بعد آخر موضع تمت مشاهدته فعلاً', style: TextStyle(fontSize: 11.5)),
                          value: preventSeek,
                          activeColor: Color(0xFF22D3EE),
                          onChanged: (v) => setState(() => preventSeek = v),
                        ),
                      ]),
                    ),
                    if (widget.categories.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        value: categoryId,
                        decoration:
                            appInput('التصنيف', Icons.category_outlined),
                        items: widget.categories
                            .map(
                              (c) => DropdownMenuItem(
                                value: c['id'].toString(),
                                child: Text(c['name'].toString()),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => categoryId = v),
                      ),
                      const SizedBox(height: 12),
                    ],
                    DropdownButtonFormField<String>(
                      value: level,
                      decoration: appInput('المستوى', Icons.stairs_outlined),
                      items: const [
                        DropdownMenuItem(
                          value: 'beginner',
                          child: Text('مبتدئ'),
                        ),
                        DropdownMenuItem(
                          value: 'intermediate',
                          child: Text('متوسط'),
                        ),
                        DropdownMenuItem(
                          value: 'advanced',
                          child: Text('متقدم'),
                        ),
                        DropdownMenuItem(
                          value: 'all',
                          child: Text('جميع المستويات'),
                        ),
                      ],
                      onChanged: (v) => setState(() => level = v ?? 'beginner'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: appInput(
                        'السعر بالدولار (ضع 0 للدورات المجانية)',
                        Icons.attach_money,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // ===== Luxury Discount Offer Section =====
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Color(0xFF0891B2).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.local_offer_rounded,
                                color: Color(0xFF0891B2),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'عرض التخفيض الفاخر (اختياري)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15.5,
                                  color: LamhahColors.navy,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'سيظهر شريط الخصم الملكي مباشرةً على غلاف الدورة وصفحتها',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: originalPriceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: appInput(
                              'السعر قبل الخصم بالدولار (اختياري)',
                              Icons.price_change_outlined,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: discountLabelCtrl,
                            decoration: appInput(
                              'عنوان العرض (مثال: عرض خاص لفترة محدودة)',
                              Icons.celebration_outlined,
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Live discount % badge + local currency equivalent preview
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Color(0xFF0891B2)
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: hasDiscount
                                            ? LamhahColors.crimson
                                            : Colors.black26,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        hasDiscount
                                            ? 'خصم $discountPercent%'
                                            : 'بدون خصم',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        price > 0
                                            ? 'السعر النهائي: ${cfg.formatPriceUsd(price)}  •  ما يعادل ${cfg.formatPriceUsd(price, currencyCode: 'YER')} بالريال اليمني'
                                            : 'الدورة مجانية بالكامل',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: Colors.black54,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (hasDiscount && originalPrice != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'السعر قبل الخصم: ${cfg.formatPriceUsd(originalPrice)}  •  توفير ${cfg.formatPriceUsd(originalPrice - price)} لكل طالب',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: LamhahColors.crimson,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // ===== Revenue-Share Calculator Section =====
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF0FDF4), Color(0xFFDCFCE7)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.green.shade300.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.calculate_rounded,
                                color: Color(0xFF15803D),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'حاسبة الأرباح ونسبة الشراكة',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15.5,
                                  color: LamhahColors.navy,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white
                                        .withValues(alpha: 0.8),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.green.shade200,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'صافي ربحك لكل مشترك',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.black54,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        cfg.formatPriceUsd(
                                          instructorNetPerSale,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF15803D),
                                        ),
                                      ),
                                      Text(
                                        'ما يعادل ${cfg.formatPriceUsd(instructorNetPerSale, currencyCode: 'YER')} بالريال اليمني',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white
                                        .withValues(alpha: 0.8),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.green.shade200,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'تقسيم العائد',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.black54,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'المدرب ${cfg.formatNumberSmart(instructorRate)}% • الأكاديمية ${cfg.formatNumberSmart(academyRate)}%',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.bold,
                                          color: LamhahColors.navy,
                                        ),
                                      ),
                                      Text(
                                        'عمولة الأكاديمية التشغيلية المعتمدة',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => showDialog(
                              context: context,
                              builder: (_) => PartnershipAgreementSheet(
                                academyRate: academyRate,
                              ),
                            ),
                            icon: const Icon(Icons.handshake_rounded),
                            label: const Text(
                              'قراءة اتفاقية الشراكة ونسبة الأرباح',
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Admin-only commission override
                    if (widget.isAdmin) ...[
                      const SizedBox(height: 14),
                      TextField(
                        controller: academyCommissionCtrl,
                        keyboardType: TextInputType.number,
                        decoration: appInput(
                          'نسبة عمولة الأكاديمية لهذه الدورة % (للإدارة فقط)',
                          Icons.percent_rounded,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'تُستخدم هذه النسبة لتقسيم عوائد هذه الدورة تحديداً، وتُحفظ مع الدورة.',
                        style: TextStyle(fontSize: 11.5, color: Colors.black54),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextField(
                      controller: shortDescCtrl,
                      maxLines: 2,
                      decoration: appInput('وصف مختصر', Icons.short_text),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 4,
                      decoration: appInput(
                        'الوصف التفصيلي للدورة',
                        Icons.description_outlined,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final res = await FilePicker.platform.pickFiles(
                          type: FileType.image,
                          withData: true,
                        );
                        if (res != null && res.files.isNotEmpty) {
                          setState(() => coverFile = res.files.first);
                        }
                      },
                      icon: const Icon(Icons.image_outlined),
                      label: Text(
                        coverFile == null
                            ? 'اختيار صورة غلاف للدورة (اختياري)'
                            : 'الغلاف المختار: ${coverFile!.name}',
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: LamhahColors.navy,
                        ),
                        onPressed: saving ? null : saveCourse,
                        child: Text(saving ? 'جاري الحفظ...' : 'حفظ الدورة'),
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

class CourseCurriculumPage extends StatefulWidget {
  final String courseId;
  final String courseTitle;

  const CourseCurriculumPage({
    super.key,
    required this.courseId,
    required this.courseTitle,
  });

  @override
  State<CourseCurriculumPage> createState() => _CourseCurriculumPageState();
}

class _CourseCurriculumPageState extends State<CourseCurriculumPage> {
  bool loading = true;
  List<Map<String, dynamic>> sections = [];
  Map<String, List<Map<String, dynamic>>> lessons = {};

  @override
  void initState() {
    super.initState();
    loadCurriculum();
  }

  Future<void> loadCurriculum() async {
    setState(() => loading = true);
    try {
      final sRows = await supabase
          .from('course_sections')
          .select('*')
          .eq('course_id', widget.courseId)
          .order('sort_order', ascending: true);
      final sList = List<Map<String, dynamic>>.from(sRows);
      final sIds = sList.map((s) => s['id'].toString()).toList();

      final lMap = <String, List<Map<String, dynamic>>>{};
      // Lamhah 2.0: instructor curriculum loads through the bundle RPC
      // (full fields are returned for the course owner / staff).
      try {
        final bundleRes = await supabase.rpc(
          'get_course_content_bundle',
          params: {'p_course_id': widget.courseId},
        );
        if (bundleRes is Map) {
          final bundleMap = Map<String, dynamic>.from(bundleRes);
          for (final l in (bundleMap['lessons'] as List? ?? [])) {
            final item = Map<String, dynamic>.from(l);
            lMap.putIfAbsent(item['section_id'].toString(), () => []).add(item);
          }
        }
      } catch (_) {
        if (sIds.isNotEmpty) {
          final lRows = await supabase
              .from('lessons')
              .select('*')
              .inFilter('section_id', sIds)
              .order('sort_order', ascending: true);
          for (final l in (lRows as List)) {
            final item = Map<String, dynamic>.from(l);
            lMap.putIfAbsent(item['section_id'].toString(), () => []).add(item);
          }
        }
      }

      if (!mounted) return;
      setState(() {
        sections = sList;
        lessons = lMap;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> addSection() async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const _SimpleTitleDialog(label: 'عنوان القسم الجديد'),
    );
    if (title == null || title.isEmpty || !mounted) return;
    await supabase.from('course_sections').insert({
      'course_id': widget.courseId,
      'title': title,
      'sort_order': sections.length,
    });
    await loadCurriculum();
  }

  /// Lamhah 2.0: explicit confirmation + orphan-file cleanup on lesson delete.
  Future<void> _confirmDeleteLesson(Map<String, dynamic> lesson) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حذف الدرس؟'),
        content: Text(
            'سيتم حذف "${lesson['title'] ?? ''}" نهائياً مع ملفه المرفوع. هل أنت متأكد؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final path = lesson['storage_path']?.toString();
    if (path != null && path.isNotEmpty) {
      try {
        await supabase.storage.from('lesson-content').remove([path]);
      } catch (_) {}
    }
    await supabase.from('lessons').delete().eq('id', lesson['id'].toString());
    if (mounted) showMessage(context, 'تم حذف الدرس');
    loadCurriculum();
  }

  /// Lamhah 2.0: full section management (rename / reorder / delete).
  Future<void> _sectionAction(
      String action, Map<String, dynamic> section, int index) async {
    final sid = section['id'].toString();
    switch (action) {
      case 'rename':
        final title = await showDialog<String>(
          context: context,
          builder: (_) => _SimpleTitleDialog(
            label: 'عنوان القسم الجديد',
            initial: section['title']?.toString(),
            confirmLabel: 'حفظ',
          ),
        );
        if (title == null || title.isEmpty || !mounted) return;
        await supabase
            .from('course_sections')
            .update({'title': title})
            .eq('id', sid);
        break;
      case 'up':
      case 'down':
        final neighborIndex = action == 'up' ? index - 1 : index + 1;
        if (neighborIndex < 0 || neighborIndex >= sections.length) return;
        final a = sections[index]['sort_order'] as int? ?? index;
        final b = sections[neighborIndex]['sort_order'] as int? ?? neighborIndex;
        await supabase
            .from('course_sections')
            .update({'sort_order': b})
            .eq('id', sections[index]['id'].toString());
        await supabase
            .from('course_sections')
            .update({'sort_order': a})
            .eq('id', sections[neighborIndex]['id'].toString());
        break;
      case 'delete':
        final hasLessons =
            (lessons[sid] ?? const <Map<String, dynamic>>[]).isNotEmpty;
        if (hasLessons) {
          if (mounted) {
            showMessage(context, 'انقل أو احذف دروس هذا القسم أولاً', isError: true);
          }
          return;
        }
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('حذف القسم؟'),
            content: const Text('لا يمكن التراجع عن حذف القسم.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(c, true),
                child: const Text('حذف'),
              ),
            ],
          ),
        );
        if (ok != true || !mounted) return;
        await supabase.from('course_sections').delete().eq('id', sid);
        break;
    }
    await loadCurriculum();
  }

  Future<void> openLessonEditor({
    required String sectionId,
    required int nextOrder,
    Map<String, dynamic>? existingLesson,
  }) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => LessonEditorPage(
          courseId: widget.courseId,
          sectionId: sectionId,
          defaultOrder: nextOrder,
          existingLesson: existingLesson,
        ),
      ),
    );
    if (saved == true) await loadCurriculum();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('محتوى: ${widget.courseTitle}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addSection,
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('إضافة قسم جديد'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
              children: [
                buildGradientBanner(
                  title: 'إدارة أقسام ودروس الدورة',
                  subtitle:
                      'ارفع ملفات الفيديو، الصوتيات، ملفات الـ PDF، أو الصور مباشرةً من جهازك إلى سحابة الأكاديمية.',
                ),
                const SizedBox(height: 14),
                if (sections.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'ابدأ بإضافة القسم الأول للدورة (مثل: المقدمة والأساسيات) ثم ارفع الدروس داخله.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ...sections.map((s) {
                  final sid = s['id'].toString();
                  final secLessons = lessons[sid] ?? [];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s['title'].toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16.5,
                                    color: LamhahColors.navy,
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'إدارة القسم',
                                onSelected: (v) =>
                                    _sectionAction(v, s, sections.indexOf(s)),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                      value: 'rename',
                                      child: Text('تعديل العنوان')),
                                  PopupMenuItem(
                                      value: 'up', child: Text('تحريك لأعلى')),
                                  PopupMenuItem(
                                      value: 'down',
                                      child: Text('تحريك لأسفل')),
                                  PopupMenuItem(
                                      value: 'delete', child: Text('حذف القسم')),
                                ],
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () => openLessonEditor(
                                  sectionId: sid,
                                  nextOrder: secLessons.length,
                                ),
                                icon: const Icon(Icons.upload_file_rounded),
                                label: const Text('إضافة / رفع درس'),
                              ),
                            ],
                          ),
                          const Divider(height: 22),
                          if (secLessons.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'لا توجد دروس في هذا القسم بعد.',
                                style: TextStyle(color: Colors.black54),
                              ),
                            ),
                          ...secLessons.map((l) {
                            final cType = l['content_type']?.toString();
                            final hasUploaded = (l['storage_path'] ?? '')
                                .toString()
                                .isNotEmpty;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: lessonTypeColor(cType)
                                    .withValues(alpha: 0.12),
                                child: Icon(
                                  lessonTypeIcon(cType),
                                  color: lessonTypeColor(cType),
                                ),
                              ),
                              title: Text(
                                l['title'].toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${lessonTypeLabelAr(cType)}'
                                '${hasUploaded ? ' • ملف مرفوع سحابياً ✓' : ''}'
                                '${l['is_preview'] == true ? ' • معاينة مجانية' : ''}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'تعديل الدرس',
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      color: LamhahColors.blue,
                                    ),
                                    onPressed: () => openLessonEditor(
                                      sectionId: sid,
                                      nextOrder: l['sort_order'] as int? ?? 0,
                                      existingLesson: l,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'حذف الدرس',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                    onPressed: () => _confirmDeleteLesson(l),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

class _SimpleTitleDialog extends StatefulWidget {
  final String label;
  final String? initial;
  final String confirmLabel;

  const _SimpleTitleDialog({
    required this.label,
    this.initial,
    this.confirmLabel = 'إضافة',
  });

  @override
  State<_SimpleTitleDialog> createState() => _SimpleTitleDialogState();
}

class _SimpleTitleDialogState extends State<_SimpleTitleDialog> {
  late final TextEditingController ctrl =
      TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.label),
      content: TextField(
        controller: ctrl,
        decoration: appInput(widget.label, Icons.folder_outlined),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
          onPressed: () => Navigator.pop(context, ctrl.text.trim()),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

// ======================================================
// FULL-SCREEN LESSON EDITOR WITH DIRECT FILE UPLOAD (VIDEO / AUDIO / PDF / IMAGE / TEXT)
// ======================================================

class LessonEditorPage extends StatefulWidget {
  final String courseId;
  final String sectionId;
  final int defaultOrder;
  final Map<String, dynamic>? existingLesson;

  const LessonEditorPage({
    super.key,
    required this.courseId,
    required this.sectionId,
    required this.defaultOrder,
    this.existingLesson,
  });

  @override
  State<LessonEditorPage> createState() => _LessonEditorPageState();
}

class _LessonEditorPageState extends State<LessonEditorPage> {
  late final TextEditingController titleCtrl;
  late final TextEditingController descCtrl;
  late final TextEditingController durationMinCtrl;
  late final TextEditingController urlCtrl;
  late final TextEditingController bodyCtrl;

  String contentType = 'video';
  bool useDirectUpload = true;
  bool isPreview = false;
  PlatformFile? selectedFile;
  bool saving = false;
  double uploadProgress = 0.0;
  String uploadStatus = '';

  // Lamhah 2.0: periodic in-video quiz settings (previously columns existed
  // with no instructor UI to configure them).
  String? periodicQuizQuestionId;
  int periodicQuizIntervalSeconds = 0;
  List<Map<String, dynamic>> periodicChoices = const [];

  @override
  void initState() {
    super.initState();
    final l = widget.existingLesson;
    titleCtrl = TextEditingController(text: l?['title']?.toString() ?? '');
    descCtrl = TextEditingController(text: l?['description']?.toString() ?? '');
    final durSec = (l?['duration_seconds'] as int?) ?? 0;
    durationMinCtrl = TextEditingController(
      text: durSec > 0 ? (durSec / 60).ceil().toString() : '',
    );
    urlCtrl = TextEditingController(text: l?['external_url']?.toString() ?? '');
    bodyCtrl = TextEditingController(text: l?['body']?.toString() ?? '');
    contentType = l?['content_type']?.toString() ?? 'video';
    isPreview = l?['is_preview'] == true;
    periodicQuizQuestionId = l?['periodic_quiz_question_id']?.toString();
    periodicQuizIntervalSeconds =
        (l?['periodic_quiz_interval_seconds'] as num?)?.toInt() ?? 0;
    if ((l?['external_url'] ?? '').toString().isNotEmpty &&
        (l?['storage_path'] ?? '').toString().isEmpty) {
      useDirectUpload = false;
    }
    _loadPeriodicChoices();
  }

  Future<void> _loadPeriodicChoices() async {
    try {
      final qz = await supabase
          .from('quizzes')
          .select('id')
          .eq('course_id', widget.courseId);
      final qids =
          (qz as List).map((e) => e['id'].toString()).toList();
      if (qids.isEmpty) return;
      final qq = await supabase
          .from('quiz_questions')
          .select('id, question, quiz_id')
          .inFilter('quiz_id', qids)
          .order('sort_order');
      if (!mounted) return;
      setState(() {
        periodicChoices = List<Map<String, dynamic>>.from(qq);
      });
    } catch (_) {
      // Choices stay empty; the picker shows a hint instead of failing.
    }
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    descCtrl.dispose();
    durationMinCtrl.dispose();
    urlCtrl.dispose();
    bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> pickLessonFile() async {
    FileType pickerType = FileType.any;
    List<String>? allowedExt;

    if (contentType == 'video') {
      pickerType = FileType.video;
    } else if (contentType == 'audio') {
      pickerType = FileType.audio;
    } else if (contentType == 'image') {
      pickerType = FileType.image;
    } else if (contentType == 'pdf') {
      pickerType = FileType.custom;
      allowedExt = ['pdf'];
    }

    final res = await FilePicker.platform.pickFiles(
      type: pickerType,
      allowedExtensions: allowedExt,
      withData: true,
    );

    if (res != null && res.files.isNotEmpty) {
      setState(() => selectedFile = res.files.first);
    }
  }

  String _guessMime(String ext) {
    switch (ext.toLowerCase()) {
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'webm':
        return 'video/webm';
      case 'mp3':
        return 'audio/mpeg';
      case 'm4a':
        return 'audio/mp4';
      case 'wav':
        return 'audio/wav';
      case 'ogg':
        return 'audio/ogg';
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> saveLesson() async {
    final title = titleCtrl.text.trim();
    if (title.isEmpty) {
      showMessage(context, 'يرجى إدخال عنوان الدرس', isError: true);
      return;
    }
    if (contentType == 'text' && bodyCtrl.text.trim().isEmpty) {
      showMessage(context, 'يرجى كتابة محتوى الدرس النصي', isError: true);
      return;
    }

    final existingStorage =
        (widget.existingLesson?['storage_path'] ?? '').toString();
    final needsMedia = ['video', 'audio', 'pdf', 'image'].contains(contentType);

    if (needsMedia && useDirectUpload) {
      if (selectedFile == null && existingStorage.isEmpty) {
        showMessage(
          context,
          'يرجى اختيار ملف (${lessonTypeLabelAr(contentType)}) لرفعه من جهازك',
          isError: true,
        );
        return;
      }
    } else if ((needsMedia && !useDirectUpload) ||
        contentType == 'external_link') {
      if (urlCtrl.text.trim().isEmpty) {
        showMessage(context, 'يرجى إدخال الرابط', isError: true);
        return;
      }
    }

    setState(() => saving = true);
    try {
      String? storagePath = existingStorage.isEmpty ? null : existingStorage;
      String? extUrl =
          urlCtrl.text.trim().isEmpty ? null : urlCtrl.text.trim();

      if (needsMedia && useDirectUpload && selectedFile != null) {
        if (selectedFile!.bytes == null) {
          showMessage(
            context,
            'تعذر قراءة بيانات الملف المختار، حاول ملفاً آخر.',
            isError: true,
          );
          setState(() => saving = false);
          return;
        }
        final ext = (selectedFile!.extension ?? 'bin').toLowerCase();
        if (['video', 'audio', 'pdf'].contains(contentType)) {
          final streamUrl = await TelegramMediaService.uploadMedia(
            bytes: selectedFile!.bytes!,
            fileName: selectedFile!.name,
            mimeType: _guessMime(ext),
            mediaKind: contentType,
            lessonTitle: title,
            courseId: widget.courseId,
            sectionId: widget.sectionId,
            onProgress: (p, status) {
              if (!mounted) return;
              setState(() {
                uploadProgress = p;
                uploadStatus = status;
              });
            },
          );
          storagePath = null;
          extUrl = streamUrl;
        } else {
          final objectPath =
              '${widget.courseId}/${DateTime.now().millisecondsSinceEpoch}.$ext';

          await supabase.storage.from('lesson-content').uploadBinary(
                objectPath,
                selectedFile!.bytes!,
                fileOptions: FileOptions(
                  upsert: true,
                  contentType: _guessMime(ext),
                ),
              );
          storagePath = objectPath;
          extUrl = null;
        }
      } else if (!useDirectUpload) {
        storagePath = null;
      }

      final mins = int.tryParse(durationMinCtrl.text.trim()) ?? 0;
      final payload = {
        'section_id': widget.sectionId,
        'title': title,
        'description': descCtrl.text.trim(),
        'content_type': contentType,
        'storage_path': storagePath,
        'external_url': extUrl,
        'body': contentType == 'text'
            ? bodyCtrl.text.trim()
            : (bodyCtrl.text.trim().isEmpty ? null : bodyCtrl.text.trim()),
        'duration_seconds': mins > 0 ? mins * 60 : 0,
        'is_preview': isPreview,
        'sort_order': widget.defaultOrder,
        // Lamhah 2.0: periodic quiz configuration
        'periodic_quiz_question_id': periodicQuizQuestionId,
        'periodic_quiz_interval_seconds':
            periodicQuizIntervalSeconds > 0 ? periodicQuizIntervalSeconds : 0,
      };

      if (widget.existingLesson == null) {
        await supabase.from('lessons').insert(payload);
      } else {
        await supabase
            .from('lessons')
            .update(payload)
            .eq('id', widget.existingLesson!['id'].toString());
        // Lamhah 2.0: drop the replaced upload so nothing is orphaned.
        final oldPath = widget.existingLesson!['storage_path']?.toString();
        if (oldPath != null &&
            oldPath.isNotEmpty &&
            payload['storage_path'] != oldPath) {
          try {
            await supabase.storage.from('lesson-content').remove([oldPath]);
          } catch (_) {}
        }
      }

      if (!mounted) return;
      showMessage(context, 'تم رفع وحفظ الدرس بنجاح!');
      Navigator.pop(context, true);
    } on StorageException catch (e) {
      if (mounted) {
        showMessage(
          context,
          'تعذر رفع الملف إلى السحابة: ${e.message}',
          isError: true,
        );
      }
    } on PostgrestException catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر حفظ الدرس: ${e.message}', isError: true);
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر رفع الملف: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
          uploadProgress = 0.0;
          uploadStatus = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final supportsUpload =
        ['video', 'audio', 'pdf', 'image'].contains(contentType);
    final existingStorage =
        (widget.existingLesson?['storage_path'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingLesson == null
              ? 'إضافة ورفع درس جديد'
              : 'تعديل بيانات الدرس',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '1. اختر نوع مادة الدرس:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: LamhahColors.navy,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _typeChoice('video', 'فيديو', Icons.videocam_rounded),
                        _typeChoice('audio', 'صوتي', Icons.mic_rounded),
                        _typeChoice(
                          'pdf',
                          'ملف PDF',
                          Icons.picture_as_pdf_rounded,
                        ),
                        _typeChoice('image', 'صورة', Icons.image_rounded),
                        _typeChoice('text', 'مقال نصي', Icons.article_rounded),
                        _typeChoice(
                          'external_link',
                          'رابط خارجي',
                          Icons.link_rounded,
                        ),
                      ],
                    ),
                    const Divider(height: 28),
                    TextField(
                      controller: titleCtrl,
                      decoration:
                          appInput('عنوان الدرس *', Icons.play_lesson_outlined),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: descCtrl,
                            decoration: appInput(
                              'وصف قصير للدرس (اختياري)',
                              Icons.short_text_rounded,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: durationMinCtrl,
                            keyboardType: TextInputType.number,
                            decoration: appInput(
                              'المدة (دقائق)',
                              Icons.timer_outlined,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Direct Upload vs External URL selector
                    if (supportsUpload) ...[
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: true,
                            icon: Icon(Icons.cloud_upload_rounded),
                            label: Text('رفع ملف مباشر من جهازي'),
                          ),
                          ButtonSegment(
                            value: false,
                            icon: Icon(Icons.link_rounded),
                            label: Text('استخدام رابط خارجي'),
                          ),
                        ],
                        selected: {useDirectUpload},
                        onSelectionChanged: (s) =>
                            setState(() => useDirectUpload = s.first),
                      ),
                      const SizedBox(height: 14),
                      if (useDirectUpload)
                        InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: saving ? null : pickLessonFile,
                          child: Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: LamhahColors.softBlue,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: LamhahColors.blue.withValues(alpha: 0.4),
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  lessonTypeIcon(contentType),
                                  size: 44,
                                  color: lessonTypeColor(contentType),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  selectedFile != null
                                      ? 'الملف المختار: ${selectedFile!.name} (${(selectedFile!.size / (1024 * 1024)).toStringAsFixed(2)} MB)'
                                      : existingStorage.isNotEmpty
                                          ? 'يوجد ملف مرفوع مسبقاً ✓ (اضغط لاستبداله بملف جديد)'
                                          : 'اضغط هنا لاختيار ورفع (${lessonTypeLabelAr(contentType)}) من الهاتف أو الكمبيوتر',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: LamhahColors.navy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        TextField(
                          controller: urlCtrl,
                          decoration: appInput(
                            'الرابط المباشر (يوتيوب / ملف خارجي)',
                            Icons.link_rounded,
                          ),
                        ),
                      const SizedBox(height: 14),
                    ] else if (contentType == 'external_link') ...[
                      TextField(
                        controller: urlCtrl,
                        decoration: appInput(
                          'الرابط الخارجي *',
                          Icons.link_rounded,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    TextField(
                      controller: bodyCtrl,
                      maxLines: contentType == 'text' ? 7 : 4,
                      decoration: appInput(
                        contentType == 'text'
                            ? 'محتوى الدرس النصي الكامل *'
                            : 'ملاحظات نصية وشرح إضافي أسفل الدرس (اختياري)',
                        Icons.notes_rounded,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'إتاحة هذا الدرس كمعاينة مجانية للطلاب قبل الاشتراك',
                      ),
                      value: isPreview,
                      onChanged: (v) => setState(() => isPreview = v),
                    ),
                    const SizedBox(height: 6),
                    // Lamhah 2.0: periodic in-video quiz configuration.
                    Card(
                      color: LamhahColors.softBlue.withValues(alpha: 0.25),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('اختبار دوري أثناء المشاهدة (اختياري)',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: LamhahColors.navy)),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              value: periodicQuizQuestionId,
                              isExpanded: true,
                              decoration: appInput(
                                'اختر سؤالاً من أسئلة اختبارات هذه الدورة',
                                Icons.quiz_rounded,
                              ),
                              items: [
                                const DropdownMenuItem(
                                    value: null, child: Text('بدون اختبار دوري')),
                                ...periodicChoices.map((q) => DropdownMenuItem(
                                      value: q['id'].toString(),
                                      child: Text(
                                        (q['question']?.toString() ?? 'سؤال'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    )),
                              ],
                              onChanged: (v) =>
                                  setState(() => periodicQuizQuestionId = v),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              keyboardType: TextInputType.number,
                              decoration: appInput(
                                'الفاصل الزمني بالثواني (مثال: 300 = كل 5 دقائق)',
                                Icons.timer_rounded,
                              ),
                              controller: TextEditingController(
                                text: periodicQuizIntervalSeconds > 0
                                    ? periodicQuizIntervalSeconds.toString()
                                    : '',
                              ),
                              onChanged: (v) => periodicQuizIntervalSeconds =
                                  int.tryParse(v.trim()) ?? 0,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (saving) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4FF),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: LamhahColors.navy.withOpacity(0.22),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    uploadStatus.isEmpty
                                        ? 'جاري رفع وحفظ الدرس...'
                                        : uploadStatus,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: LamhahColors.navy,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${(uploadProgress * 100).round()}%',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                    color: LamhahColors.blue,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: uploadProgress > 0 ? uploadProgress : null,
                                minHeight: 8,
                                backgroundColor: Colors.white,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  LamhahColors.blue,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'يستمر الرفع والحفظ تلقائياً في الخلفية حتى لو خرجت من هذه الشاشة.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: LamhahColors.navy,
                        ),
                        onPressed: saving ? null : saveLesson,
                        icon: saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.cloud_done_rounded),
                        label: Text(
                          saving
                              ? 'جاري رفع الملف وحفظ الدرس...'
                              : 'رفع وحفظ الدرس الآن',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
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

  Widget _typeChoice(String val, String label, IconData icon) {
    final selected = contentType == val;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 18,
        color: selected ? Colors.white : lessonTypeColor(val),
      ),
      label: Text(label),
      selected: selected,
      selectedColor: LamhahColors.navy,
      labelStyle: TextStyle(
        color: selected ? Colors.white : LamhahColors.navy,
        fontWeight: FontWeight.bold,
      ),
      onSelected: (_) {
        setState(() {
          contentType = val;
          selectedFile = null;
        });
      },
    );
  }
}

// ======================================================
// INSTRUCTOR ENROLLED STUDENTS PAGE
// ======================================================

class InstructorStudentsPage extends StatefulWidget {
  const InstructorStudentsPage({super.key});

  @override
  State<InstructorStudentsPage> createState() => _InstructorStudentsPageState();
}

class _InstructorStudentsPageState extends State<InstructorStudentsPage> {
  bool loading = true;
  // Grouped by student_id: { student_id, name, courses: [{title, enrolled_at, status}], courses_count }
  List<Map<String, dynamic>> groupedStudents = [];

  @override
  void initState() {
    super.initState();
    loadStudents();
  }

  Future<void> loadStudents() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      final myCourses = await supabase
          .from('courses')
          .select('id, title')
          .eq('instructor_id', uid);
      final courseIds =
          (myCourses as List).map((c) => c['id'].toString()).toList();

      if (courseIds.isEmpty) {
        if (!mounted) return;
        setState(() {
          groupedStudents = [];
          loading = false;
        });
        return;
      }

      final rows = await supabase
          .from('enrollments')
          .select('*, courses(title)')
          .inFilter('course_id', courseIds)
          .order('enrolled_at', ascending: false);

      final list = List<Map<String, dynamic>>.from(rows);
      final sids =
          list.map((e) => e['student_id'].toString()).toSet().toList();
      final nameMap = <String, String>{};
      if (sids.isNotEmpty) {
        try {
          final profs = await supabase
              .rpc('get_public_profiles', params: {'p_ids': sids});
          if (profs is List) {
            for (final p in profs) {
              nameMap[p['id'].toString()] =
                  (p['full_name'] ?? 'طالب').toString();
            }
          }
        } catch (_) {}
      }

      // Group enrollments by student_id
      final Map<String, Map<String, dynamic>> grouped = {};
      for (final e in list) {
        final sid = e['student_id'].toString();
        final cTitle = ((e['courses'] as Map?)?['title'] ?? '').toString();
        grouped.putIfAbsent(sid, () => {
          'student_id': sid,
          'name': nameMap[sid] ?? 'طالب',
          'courses': <Map<String, dynamic>>[],
          'first_enrolled': e['enrolled_at'],
        });
        (grouped[sid]!['courses'] as List).add({
          'title': cTitle,
          'enrolled_at': e['enrolled_at'],
          'status': e['status']?.toString() ?? 'active',
        });
      }
      final result = grouped.values.toList();
      for (final s in result) {
        s['courses_count'] = (s['courses'] as List).length;
      }
      result.sort((a, b) => (b['courses_count'] as int).compareTo(a['courses_count'] as int));

      if (!mounted) return;
      setState(() {
        groupedStudents = result;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalEnrollments = groupedStudents.fold<int>(
      0, (sum, s) => sum + ((s['courses'] as List).length as int));
    return Scaffold(
      appBar: AppBar(title: const Text('طلابي المشتركون')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadStudents,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  buildGradientBanner(
                    title: 'متابعة المتعلمين',
                    subtitle: '${groupedStudents.length} طالب مشترك • $totalEnrollments اشتراك في دوراتك',
                  ),
                  const SizedBox(height: 14),
                  if (groupedStudents.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('لا يوجد طلاب مشتركون في دوراتك بعد.'),
                        ),
                      ),
                    ),
                  ...groupedStudents.map((s) {
                    final courses = List<Map<String, dynamic>>.from(s['courses'] as List);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const CircleAvatar(
                                backgroundColor: LamhahColors.softBlue,
                                child: Icon(Icons.person, color: LamhahColors.navy),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s['name'].toString(),
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                    Text('مشترك في ${courses.length} دورة',
                                        style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                  ],
                                ),
                              ),
                              Chip(
                                label: Text('${courses.length}'),
                                backgroundColor: LamhahColors.softBlue,
                                labelStyle: const TextStyle(color: LamhahColors.navy, fontWeight: FontWeight.bold),
                              ),
                            ]),
                            const SizedBox(height: 10),
                            const Divider(height: 1),
                            const SizedBox(height: 8),
                            ...courses.map((c) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(children: [
                                const Icon(Icons.check_circle, size: 16, color: Colors.green),
                                const SizedBox(width: 8),
                                Expanded(child: Text(c['title'].toString(),
                                    style: const TextStyle(fontSize: 13))),
                                Text(formatDateAr(c['enrolled_at']?.toString() ?? ''),
                                    style: const TextStyle(fontSize: 11, color: Colors.black45)),
                              ]),
                            )),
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

