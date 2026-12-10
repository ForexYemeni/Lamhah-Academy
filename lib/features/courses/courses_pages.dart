import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../payments/payments_and_wallet_page.dart';
import '../quizzes/quizzes_and_assignments_page.dart';

// ======================================================
// STUDENT COURSES CATALOG & MY LIBRARY
// ======================================================

class CoursesCatalogPage extends StatefulWidget {
  final bool myLibraryOnly;

  const CoursesCatalogPage({super.key, this.myLibraryOnly = false});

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

  String? selectedCategoryId;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    loadCatalog();
  }

  Future<void> loadCatalog() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;

      final catRows = await supabase
          .from('categories')
          .select('id, name')
          .eq('is_active', true)
          .order('sort_order');

      final enrollRows = await supabase
          .from('enrollments')
          .select('course_id')
          .eq('student_id', uid)
          .inFilter('status', ['active', 'completed']);

      final favRows = await supabase
          .from('course_favorites')
          .select('course_id')
          .eq('student_id', uid);

      final enrolledSet = (enrollRows as List)
          .map((e) => e['course_id'].toString())
          .toSet();
      final favSet =
          (favRows as List).map((e) => e['course_id'].toString()).toSet();

      List<Map<String, dynamic>> courseList = [];
      if (!widget.myLibraryOnly || enrolledSet.isNotEmpty) {
        var query = supabase
            .from('courses')
            .select('*, categories(name)')
            .eq('status', 'published');
        if (widget.myLibraryOnly) {
          query = query.inFilter('id', enrolledSet.toList());
        }
        final cRows = await query.order('created_at', ascending: false);
        courseList = List<Map<String, dynamic>>.from(cRows);
      }

      final instIds = courseList
          .map((c) => c['instructor_id'].toString())
          .toSet()
          .toList();
      final instMap = <String, String>{};
      if (instIds.isNotEmpty) {
        final pRows = await supabase
            .rpc('get_public_profiles', params: {'p_ids': instIds});
        if (pRows is List) {
          for (final p in pRows) {
            instMap[p['id'].toString()] =
                (p['full_name'] ?? 'مدرّس الأكاديمية').toString();
          }
        }
      }

      if (!mounted) return;
      setState(() {
        categories = List<Map<String, dynamic>>.from(catRows);
        courses = courseList;
        enrolledCourseIds = enrolledSet;
        favoriteIds = favSet;
        instructorNames = instMap;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل الدورات', isError: true);
    }
  }

  Future<void> toggleFavorite(String courseId) async {
    final uid = supabase.auth.currentUser!.id;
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
          widget.myLibraryOnly ? 'مكتبتي التعليمية' : 'الدورات التعليمية',
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadCatalog,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextField(
                    onChanged: (v) => setState(() => searchQuery = v),
                    decoration: appInput('ابحث عن دورة...', Icons.search),
                  ),
                  if (categories.isNotEmpty && !widget.myLibraryOnly) ...[
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: ChoiceChip(
                              label: const Text('الكل'),
                              selected: selectedCategoryId == null,
                              onSelected: (_) =>
                                  setState(() => selectedCategoryId = null),
                            ),
                          ),
                          ...categories.map((cat) {
                            final cid = cat['id'].toString();
                            return Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: ChoiceChip(
                                label: Text(cat['name'].toString()),
                                selected: selectedCategoryId == cid,
                                onSelected: (_) =>
                                    setState(() => selectedCategoryId = cid),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Center(
                          child: Text(
                            widget.myLibraryOnly
                                ? 'لم تشترك في أي دورة بعد. تصفح قسم "الدورات التعليمية" وابدأ رحلتك!'
                                : 'لا توجد دورات مطابقة للبحث حالياً.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ...filtered.map((course) {
                    final cid = course['id'].toString();
                    final enrolled = enrolledCourseIds.contains(cid);
                    final isFav = favoriteIds.contains(cid);
                    final price = num.tryParse(course['price'].toString()) ?? 0;
                    final isFree = course['is_free'] == true || price == 0;
                    final catName =
                        ((course['categories'] as Map?)?['name'] ?? 'عام')
                            .toString();
                    final instName =
                        instructorNames[course['instructor_id'].toString()] ??
                            'مدرّس الأكاديمية';
                    final coverUrl = publicStorageUrl(
                      'course-covers',
                      course['cover_path']?.toString(),
                    );

                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      clipBehavior: Clip.antiAlias,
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
                            if (coverUrl != null)
                              SizedBox(
                                height: 155,
                                child: Image.network(
                                  coverUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      _defaultCoverBanner(catName),
                                ),
                              )
                            else
                              _defaultCoverBanner(catName),
                            Padding(
                              padding: const EdgeInsets.all(15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Chip(
                                        label: Text(
                                          catName,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Chip(
                                        label: Text(
                                          levelLabelAr(
                                            course['level']?.toString(),
                                          ),
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        onPressed: () => toggleFavorite(cid),
                                        icon: Icon(
                                          isFav
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color:
                                              isFav ? Colors.red : Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    course['title'].toString(),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: LamhahColors.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'المدرّس: $instName',
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if ((course['short_description'] ?? '')
                                      .toString()
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      course['short_description'].toString(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                  const Divider(height: 22),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        enrolled
                                            ? 'مشترك بالفعل'
                                            : isFree
                                                ? 'مجانية'
                                                : '$price ${course['currency'] ?? 'USD'}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: enrolled || isFree
                                              ? Colors.green
                                              : LamhahColors.navy,
                                        ),
                                      ),
                                      const Row(
                                        children: [
                                          Text(
                                            'التفاصيل والدروس',
                                            style: TextStyle(
                                              color: LamhahColors.blue,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Icon(
                                            Icons.chevron_right,
                                            color: LamhahColors.blue,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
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

  Widget _defaultCoverBanner(String category) {
    return Container(
      height: 110,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [LamhahColors.blue, LamhahColors.navy],
        ),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.menu_book_rounded,
        size: 46,
        color: LamhahColors.gold,
      ),
    );
  }
}

// ======================================================
// COURSE DETAIL, ENROLLMENT, LESSONS PLAYER & REVIEWS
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
  List<Map<String, dynamic>> sections = [];
  Map<String, List<Map<String, dynamic>>> lessonsBySection = {};
  Set<String> completedLessonIds = {};
  List<Map<String, dynamic>> reviews = [];

  @override
  void initState() {
    super.initState();
    loadDetails();
  }

  Future<void> loadDetails() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      final cid = widget.course['id'].toString();

      final enroll = await supabase
          .from('enrollments')
          .select('id, status')
          .eq('student_id', uid)
          .eq('course_id', cid)
          .maybeSingle();

      final enrolled = enroll != null &&
          (enroll['status'] == 'active' || enroll['status'] == 'completed');

      final secRows = await supabase
          .from('course_sections')
          .select('*')
          .eq('course_id', cid)
          .order('sort_order');

      final secList = List<Map<String, dynamic>>.from(secRows);
      final secIds = secList.map((s) => s['id'].toString()).toList();

      final lMap = <String, List<Map<String, dynamic>>>{};
      final allLessonIds = <String>[];

      if (secIds.isNotEmpty) {
        final lRows = await supabase
            .from('lessons')
            .select('*')
            .inFilter('section_id', secIds)
            .order('sort_order');
        for (final l in (lRows as List)) {
          final item = Map<String, dynamic>.from(l);
          final sid = item['section_id'].toString();
          lMap.putIfAbsent(sid, () => []).add(item);
          allLessonIds.add(item['id'].toString());
        }
      }

      final doneSet = <String>{};
      if (enrolled && allLessonIds.isNotEmpty) {
        final progRows = await supabase
            .from('lesson_progress')
            .select('lesson_id')
            .eq('student_id', uid)
            .eq('completed', true)
            .inFilter('lesson_id', allLessonIds);
        for (final p in (progRows as List)) {
          doneSet.add(p['lesson_id'].toString());
        }
      }

      final revRows = await supabase
          .from('course_reviews')
          .select('*')
          .eq('course_id', cid)
          .eq('is_visible', true)
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        isEnrolled = enrolled;
        sections = secList;
        lessonsBySection = lMap;
        completedLessonIds = doneSet;
        reviews = List<Map<String, dynamic>>.from(revRows);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> enrollFree() async {
    setState(() => enrolling = true);
    try {
      await supabase.from('enrollments').insert({
        'student_id': supabase.auth.currentUser!.id,
        'course_id': widget.course['id'].toString(),
        'status': 'active',
      });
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

  @override
  Widget build(BuildContext context) {
    final price = num.tryParse(widget.course['price'].toString()) ?? 0;
    final isFree = widget.course['is_free'] == true || price == 0;
    final cid = widget.course['id'].toString();
    final isOwner =
        widget.course['instructor_id'] == supabase.auth.currentUser?.id;

    final totalLessons = lessonsBySection.values
        .fold<int>(0, (sum, list) => sum + list.length);

    return Scaffold(
      appBar: AppBar(title: Text(widget.course['title'].toString())),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                buildGradientBanner(
                  title: widget.course['title'].toString(),
                  subtitle:
                      'المدرّس: ${widget.instructorName}  •  المستوى: ${levelLabelAr(widget.course['level']?.toString())}',
                  badge: isEnrolled
                      ? 'التقدم: ${completedLessonIds.length} من $totalLessons دروس'
                      : isFree
                          ? 'دورة مجانية'
                          : 'السعر: $price ${widget.course['currency'] ?? 'USD'}',
                ),
                const SizedBox(height: 14),
                if (!isEnrolled && !isOwner)
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                      ),
                      onPressed: enrolling
                          ? null
                          : () async {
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
                      icon: const Icon(Icons.play_circle_fill),
                      label: Text(
                        isFree
                            ? 'اشترك مجاناً وابدأ التعلم الآن'
                            : 'الاشتراك وشراء الدورة ($price ${widget.course['currency'] ?? 'USD'})',
                      ),
                    ),
                  ),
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
                        icon: const Icon(Icons.star_outline),
                        label: const Text('تقييم الدورة'),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: LamhahColors.navy,
                        ),
                        onPressed: claimCertificate,
                        icon: const Icon(
                          Icons.workspace_premium,
                          color: LamhahColors.gold,
                        ),
                        label: const Text('إصدار الشهادة'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                if ((widget.course['description'] ?? '')
                    .toString()
                    .isNotEmpty) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'عن الدورة',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: LamhahColors.navy,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(widget.course['description'].toString()),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const Text(
                  'محتوى الدورة والدروس',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: LamhahColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                if (sections.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('سيتم رفع أقسام ودروس هذه الدورة قريباً.'),
                    ),
                  ),
                ...sections.map((sec) {
                  final sid = sec['id'].toString();
                  final secLessons = lessonsBySection[sid] ?? [];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ExpansionTile(
                      initiallyExpanded: true,
                      title: Text(
                        sec['title'].toString(),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      children: secLessons.isEmpty
                          ? const [
                              ListTile(
                                title: Text(
                                  'لا توجد دروس متاحة للعرض قبل الاشتراك.',
                                  style: TextStyle(
                                    color: Colors.black54,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ]
                          : secLessons.map((lesson) {
                              final lid = lesson['id'].toString();
                              final done = completedLessonIds.contains(lid);
                              final preview = lesson['is_preview'] == true;
                              final canOpen = isEnrolled || preview || isOwner;

                              return ListTile(
                                leading: Icon(
                                  done
                                      ? Icons.check_circle
                                      : canOpen
                                          ? Icons.play_circle_outline
                                          : Icons.lock_outline,
                                  color: done
                                      ? Colors.green
                                      : canOpen
                                          ? LamhahColors.blue
                                          : Colors.grey,
                                ),
                                title: Text(lesson['title'].toString()),
                                subtitle: Text(
                                  'النوع: ${lesson['content_type']}${preview && !isEnrolled ? ' • معاينة مجانية' : ''}',
                                ),
                                onTap: canOpen
                                    ? () async {
                                        await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => LessonViewerPage(
                                              lesson: lesson,
                                              isEnrolled: isEnrolled,
                                              isCompleted: done,
                                            ),
                                          ),
                                        );
                                        loadDetails();
                                      }
                                    : null,
                              );
                            }).toList(),
                    ),
                  );
                }),
                if (reviews.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'تقييمات المتدربين',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: LamhahColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...reviews.map(
                    (r) => Card(
                      child: ListTile(
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star, color: Colors.amber),
                            Text('${r['rating']}/5'),
                          ],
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

class LessonViewerPage extends StatefulWidget {
  final Map<String, dynamic> lesson;
  final bool isEnrolled;
  final bool isCompleted;

  const LessonViewerPage({
    super.key,
    required this.lesson,
    required this.isEnrolled,
    required this.isCompleted,
  });

  @override
  State<LessonViewerPage> createState() => _LessonViewerPageState();
}

class _LessonViewerPageState extends State<LessonViewerPage> {
  late bool completed;
  bool saving = false;
  String? signedStorageUrl;

  @override
  void initState() {
    super.initState();
    completed = widget.isCompleted;
    _loadSignedFileIfAny();
  }

  Future<void> _loadSignedFileIfAny() async {
    final path = (widget.lesson['storage_path'] ?? '').toString();
    if (path.isEmpty) return;
    try {
      final url = await supabase.storage
          .from('lesson-content')
          .createSignedUrl(path, 3600);
      if (mounted) setState(() => signedStorageUrl = url);
    } catch (_) {}
  }

  Future<void> toggleComplete() async {
    if (!widget.isEnrolled) return;
    setState(() => saving = true);
    try {
      final next = !completed;
      await supabase.from('lesson_progress').upsert(
        {
          'student_id': supabase.auth.currentUser!.id,
          'lesson_id': widget.lesson['id'].toString(),
          'completed': next,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'student_id,lesson_id',
      );
      if (!mounted) return;
      setState(() => completed = next);
      showMessage(context, next ? 'تم تسجيل إكمال الدرس' : 'تم إلغاء الإكمال');
    } catch (_) {
      if (mounted) {
        showMessage(context, 'تعذر تحديث حالة الدرس', isError: true);
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final extUrl = (widget.lesson['external_url'] ?? '').toString();
    final body = (widget.lesson['body'] ?? '').toString();
    final desc = (widget.lesson['description'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(title: Text(widget.lesson['title'].toString())),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.lesson['title'].toString(),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: LamhahColors.navy,
                    ),
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(desc, style: const TextStyle(color: Colors.black54)),
                  ],
                  if (extUrl.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: LamhahColors.blue,
                      ),
                      onPressed: () => openExternalLink(context, extUrl),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('فتح محتوى الدرس / الفيديو الخارجي'),
                    ),
                  ],
                  if (signedStorageUrl != null) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () =>
                          openExternalLink(context, signedStorageUrl!),
                      icon: const Icon(Icons.cloud_download_outlined),
                      label: const Text('فتح المرفق المرفوع للدرس'),
                    ),
                  ],
                  if (body.isNotEmpty) ...[
                    const Divider(height: 28),
                    SelectableText(
                      body,
                      style: const TextStyle(fontSize: 16, height: 1.6),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (widget.isEnrolled) ...[
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor:
                      completed ? Colors.green : LamhahColors.navy,
                ),
                onPressed: saving ? null : toggleComplete,
                icon: Icon(
                  completed ? Icons.check_circle : Icons.check_circle_outline,
                ),
                label: Text(
                  completed ? 'مكتمل ✓' : 'تحديد هذا الدرس كمكتمل',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ======================================================
// INSTRUCTOR & ADMIN COURSE MANAGEMENT + CURRICULUM BUILDER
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

      var query = supabase.from('courses').select('*, categories(name)');
      if (!widget.isAdmin) {
        query = query.eq('instructor_id', uid);
      }
      final cRows = await query.order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        categories = List<Map<String, dynamic>>.from(catRows);
        courses = List<Map<String, dynamic>>.from(cRows);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isAdmin ? 'إدارة ومراجعة الدورات' : 'دوراتي التدريبية'),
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
                  if (courses.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(
                          child: Text('لا توجد دورات بعد. أنشئ أول دورة الآن!'),
                        ),
                      ),
                    ),
                  ...courses.map((c) {
                    final st = c['status']?.toString() ?? 'draft';
                    final cid = c['id'].toString();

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
                                    c['title'].toString(),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: LamhahColors.navy,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: courseStatusColor(st)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    courseStatusLabelAr(st),
                                    style: TextStyle(
                                      color: courseStatusColor(st),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'السعر: ${c['price']} ${c['currency']}  •  الرابط: ${c['slug']}',
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 13,
                              ),
                            ),
                            const Divider(height: 22),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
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
                                  icon: const Icon(Icons.video_library_outlined),
                                  label: const Text('الأقسام والدروس'),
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
                                IconButton(
                                  tooltip: 'تعديل بيانات الدورة',
                                  onPressed: () => openCourseEditor(course: c),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    color: LamhahColors.blue,
                                  ),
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
                                    onPressed: () =>
                                        updateStatus(c, 'published'),
                                    child: const Text('اعتماد ونشر'),
                                  ),
                                if (widget.isAdmin && st == 'published')
                                  TextButton(
                                    onPressed: () =>
                                        updateStatus(c, 'archived'),
                                    child: const Text('أرشفة'),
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
  late final TextEditingController slugCtrl;
  late final TextEditingController shortDescCtrl;
  late final TextEditingController descCtrl;
  late final TextEditingController priceCtrl;
  String? categoryId;
  String level = 'beginner';
  PlatformFile? coverFile;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    titleCtrl = TextEditingController(text: c?['title']?.toString() ?? '');
    slugCtrl = TextEditingController(
      text: c?['slug']?.toString() ??
          'course-${DateTime.now().millisecondsSinceEpoch}',
    );
    shortDescCtrl = TextEditingController(
      text: c?['short_description']?.toString() ?? '',
    );
    descCtrl = TextEditingController(
      text: c?['description']?.toString() ?? '',
    );
    priceCtrl = TextEditingController(
      text: (c?['price'] ?? 0).toString(),
    );
    categoryId = c?['category_id']?.toString() ??
        (widget.categories.isNotEmpty
            ? widget.categories.first['id'].toString()
            : null);
    level = c?['level']?.toString() ?? 'beginner';
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    slugCtrl.dispose();
    shortDescCtrl.dispose();
    descCtrl.dispose();
    priceCtrl.dispose();
    super.dispose();
  }

  Future<void> saveCourse() async {
    final title = titleCtrl.text.trim();
    final slug = slugCtrl.text.trim().toLowerCase();
    final price = num.tryParse(priceCtrl.text.trim()) ?? 0;

    if (title.isEmpty || slug.isEmpty) {
      showMessage(context, 'أدخل عنوان الدورة والرابط المختصر', isError: true);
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

      final payload = {
        'title': title,
        'slug': slug,
        'category_id': categoryId,
        'short_description': shortDescCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'level': level,
        'price': price,
        'is_free': price == 0,
        'cover_path': coverPath,
      };

      if (widget.course == null) {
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
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.course == null ? 'إنشاء دورة جديدة' : 'تعديل الدورة'),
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
                    TextField(
                      controller: slugCtrl,
                      decoration: appInput(
                        'الرابط المختصر بالإنجليزية (slug) *',
                        Icons.link,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (widget.categories.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        value: categoryId,
                        decoration: appInput('التصنيف', Icons.category_outlined),
                        items: widget.categories.map((c) {
                          return DropdownMenuItem(
                            value: c['id'].toString(),
                            child: Text(c['name'].toString()),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() => categoryId = v),
                      ),
                      const SizedBox(height: 12),
                    ],
                    DropdownButtonFormField<String>(
                      value: level,
                      decoration: appInput('المستوى', Icons.stairs_outlined),
                      items: const [
                        DropdownMenuItem(value: 'beginner', child: Text('مبتدئ')),
                        DropdownMenuItem(
                          value: 'intermediate',
                          child: Text('متوسط'),
                        ),
                        DropdownMenuItem(value: 'advanced', child: Text('متقدم')),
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
          .order('sort_order');
      final sList = List<Map<String, dynamic>>.from(sRows);
      final sIds = sList.map((s) => s['id'].toString()).toList();

      final lMap = <String, List<Map<String, dynamic>>>{};
      if (sIds.isNotEmpty) {
        final lRows = await supabase
            .from('lessons')
            .select('*')
            .inFilter('section_id', sIds)
            .order('sort_order');
        for (final l in (lRows as List)) {
          final item = Map<String, dynamic>.from(l);
          lMap.putIfAbsent(item['section_id'].toString(), () => []).add(item);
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

  Future<void> addLesson(String sectionId, int nextOrder) async {
    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _LessonFormDialog(defaultOrder: nextOrder),
    );
    if (payload == null || !mounted) return;
    try {
      await supabase.from('lessons').insert({
        ...payload,
        'section_id': sectionId,
      });
      await loadCurriculum();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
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
        label: const Text('إضافة قسم'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                if (sections.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('ابدأ بإضافة القسم الأول للدورة ثم أضف الدروس.'),
                      ),
                    ),
                  ),
                ...sections.map((s) {
                  final sid = s['id'].toString();
                  final secLessons = lessons[sid] ?? [];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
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
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    addLesson(sid, secLessons.length),
                                icon: const Icon(Icons.add),
                                label: const Text('إضافة درس'),
                              ),
                            ],
                          ),
                          const Divider(),
                          ...secLessons.map((l) {
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.play_lesson_outlined,
                                color: LamhahColors.blue,
                              ),
                              title: Text(l['title'].toString()),
                              subtitle: Text(
                                '${l['content_type']}${l['is_preview'] == true ? ' • معاينة مجانية' : ''}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () async {
                                  await supabase
                                      .from('lessons')
                                      .delete()
                                      .eq('id', l['id'].toString());
                                  loadCurriculum();
                                },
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

  const _SimpleTitleDialog({required this.label});

  @override
  State<_SimpleTitleDialog> createState() => _SimpleTitleDialogState();
}

class _SimpleTitleDialogState extends State<_SimpleTitleDialog> {
  final ctrl = TextEditingController();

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
          child: const Text('إضافة'),
        ),
      ],
    );
  }
}

class _LessonFormDialog extends StatefulWidget {
  final int defaultOrder;

  const _LessonFormDialog({required this.defaultOrder});

  @override
  State<_LessonFormDialog> createState() => _LessonFormDialogState();
}

class _LessonFormDialogState extends State<_LessonFormDialog> {
  final titleCtrl = TextEditingController();
  final urlCtrl = TextEditingController();
  final bodyCtrl = TextEditingController();
  String contentType = 'text';
  bool isPreview = false;

  @override
  void dispose() {
    titleCtrl.dispose();
    urlCtrl.dispose();
    bodyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إضافة درس جديد'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: appInput('عنوان الدرس', Icons.play_lesson_outlined),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: contentType,
              decoration: appInput('نوع الدرس', Icons.perm_media_outlined),
              items: const [
                DropdownMenuItem(value: 'text', child: Text('درس نصي / مقالة')),
                DropdownMenuItem(
                  value: 'video',
                  child: Text('فيديو (رابط يوتيوب / خارجي)'),
                ),
                DropdownMenuItem(value: 'pdf', child: Text('ملف PDF / مرجع')),
                DropdownMenuItem(
                  value: 'external_link',
                  child: Text('رابط خارجي'),
                ),
              ],
              onChanged: (v) => setState(() => contentType = v ?? 'text'),
            ),
            const SizedBox(height: 10),
            if (contentType != 'text')
              TextField(
                controller: urlCtrl,
                decoration: appInput('رابط الفيديو أو الملف', Icons.link),
              ),
            const SizedBox(height: 10),
            TextField(
              controller: bodyCtrl,
              maxLines: 4,
              decoration: appInput(
                contentType == 'text'
                    ? 'محتوى الدرس النصي *'
                    : 'ملاحظات وشرح نصي للدرس (اختياري)',
                Icons.article_outlined,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('إتاحة كمعاينة مجانية قبل الاشتراك'),
              value: isPreview,
              onChanged: (v) => setState(() => isPreview = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
          onPressed: () {
            if (titleCtrl.text.trim().isEmpty) return;
            if (contentType == 'text' && bodyCtrl.text.trim().isEmpty) return;
            Navigator.pop(context, {
              'title': titleCtrl.text.trim(),
              'content_type': contentType,
              'external_url':
                  urlCtrl.text.trim().isEmpty ? null : urlCtrl.text.trim(),
              'body': contentType == 'text'
                  ? bodyCtrl.text.trim()
                  : (bodyCtrl.text.trim().isEmpty
                      ? null
                      : bodyCtrl.text.trim()),
              'is_preview': isPreview,
              'sort_order': widget.defaultOrder,
            });
          },
          child: const Text('حفظ الدرس'),
        ),
      ],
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
  List<Map<String, dynamic>> enrollments = [];
  Map<String, String> studentNames = {};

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
          enrollments = [];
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
        final profs = await supabase
            .rpc('get_public_profiles', params: {'p_ids': sids});
        if (profs is List) {
          for (final p in profs) {
            nameMap[p['id'].toString()] =
                (p['full_name'] ?? 'طالب').toString();
          }
        }
      }

      if (!mounted) return;
      setState(() {
        enrollments = list;
        studentNames = nameMap;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلابي المشتركون')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                buildGradientBanner(
                  title: 'متابعة المتعلمين',
                  subtitle: 'إجمالي الاشتراكات في دوراتك: ${enrollments.length}',
                ),
                const SizedBox(height: 14),
                if (enrollments.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('لا يوجد طلاب مشتركون في دوراتك بعد.'),
                      ),
                    ),
                  ),
                ...enrollments.map((e) {
                  final sName =
                      studentNames[e['student_id'].toString()] ?? 'طالب';
                  final cTitle =
                      ((e['courses'] as Map?)?['title'] ?? '').toString();
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: LamhahColors.softBlue,
                        child: Icon(Icons.person, color: LamhahColors.navy),
                      ),
                      title: Text(sName),
                      subtitle: Text(
                        '$cTitle • ${formatDateAr(e['enrolled_at'])}',
                      ),
                      trailing: Chip(label: Text(e['status'].toString())),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
