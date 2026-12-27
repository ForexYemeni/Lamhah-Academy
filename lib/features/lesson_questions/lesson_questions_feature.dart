import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Luxury widget placed at the bottom of every Regular Lesson, Interactive Course
/// Module, and Clinical Simulator so students can submit all their lesson
/// questions in ONE comprehensive message.
class LessonAskQuestionCard extends StatefulWidget {
  final String courseType; // 'regular' | 'interactive' | 'simulator'
  final String courseId;
  final String courseTitle;
  final String lessonId;
  final String lessonTitle;
  final String? instructorId;

  const LessonAskQuestionCard({
    super.key,
    required this.courseType,
    required this.courseId,
    required this.courseTitle,
    required this.lessonId,
    required this.lessonTitle,
    this.instructorId,
  });

  @override
  State<LessonAskQuestionCard> createState() => _LessonAskQuestionCardState();
}

class _LessonAskQuestionCardState extends State<LessonAskQuestionCard> {
  final _ctrl = TextEditingController();
  bool _expanded = false;
  bool _loading = false;
  bool _sending = false;
  Map<String, dynamic>? _existingPending;
  Map<String, dynamic>? _latestAnswered;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  @override
  void didUpdateWidget(covariant LessonAskQuestionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lessonId != widget.lessonId ||
        oldWidget.courseId != widget.courseId) {
      _ctrl.clear();
      _expanded = false;
      _existingPending = null;
      _latestAnswered = null;
      _loadExisting();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _loadExisting() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    setState(() => _loading = true);
    try {
      final rows = await Supabase.instance.client
          .from('lesson_questions')
          .select()
          .eq('student_id', uid)
          .eq('course_id', widget.courseId)
          .eq('lesson_id', widget.lessonId)
          .order('created_at', ascending: false)
          .limit(5);
      final list = List<Map<String, dynamic>>.from(rows as List);
      Map<String, dynamic>? pending;
      Map<String, dynamic>? answered;
      for (final r in list) {
        if (r['status'] == 'pending' && pending == null) pending = r;
        if (r['status'] == 'answered' && answered == null) answered = r;
      }
      if (mounted) {
        setState(() {
          _existingPending = pending;
          _latestAnswered = answered;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    final text = _ctrl.text.trim();
    if (text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى كتابة سؤالك بشكل واضح وكامل قبل الإرسال'),
        ),
      );
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تسجيل الدخول أولاً لإرسال سؤالك')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      String studentName = 'طالب';
      try {
        final prof = await Supabase.instance.client
            .from('profiles')
            .select('full_name')
            .eq('id', user.id)
            .maybeSingle();
        final fn = (prof?['full_name'] ?? '').toString().trim();
        if (fn.isNotEmpty) studentName = fn;
      } catch (_) {}

      final inserted = await Supabase.instance.client
          .from('lesson_questions')
          .insert({
            'student_id': user.id,
            'student_name': studentName,
            'course_type': widget.courseType,
            'course_id': widget.courseId,
            'course_title': widget.courseTitle,
            'lesson_id': widget.lessonId,
            'lesson_title': widget.lessonTitle,
            'instructor_id': (widget.instructorId != null &&
                    widget.instructorId!.trim().isNotEmpty)
                ? widget.instructorId
                : null,
            'question_text': text,
            'status': 'pending',
          })
          .select()
          .single();

      _ctrl.clear();
      if (mounted) {
        setState(() {
          _existingPending = Map<String, dynamic>.from(inserted);
          _expanded = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF047857),
            content: Text(
              'تم إرسال سؤالك بنجاح! سيصلك إشعار فوري فور إجابة المدرب، ويمكنك متابعته من قسم "أسئلتي".',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إرسال السؤال: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 18, bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F2544), Color(0xFF173B6C)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD4AF37).withValues(alpha: 0.65),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2544).withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4AF37).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.help_outline_rounded,
                    color: Color(0xFFFDE68A),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'هل لديك سؤال حول هذا الدرس؟',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'أرسل أسئلتك مباشرة لمدرب الدورة وتابع الإجابة من قسم "أسئلتي"',
                        style: TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: const Color(0xFFFDE68A),
                  size: 26,
                ),
              ],
            ),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(
                color: Color(0xFFD4AF37),
                backgroundColor: Colors.white24,
              ),
            ),
          if (_existingPending != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFFBBF24).withValues(alpha: 0.55),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.hourglass_top_rounded,
                          color: Color(0xFFFDE68A), size: 17),
                      SizedBox(width: 6),
                      Text(
                        'لديك سؤال قيد المراجعة على هذا الدرس',
                        style: TextStyle(
                          color: Color(0xFFFDE68A),
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (_existingPending!['question_text'] ?? '').toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_latestAnswered != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF34D399).withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle_rounded,
                          color: Color(0xFF6EE7B7), size: 17),
                      SizedBox(width: 6),
                      Text(
                        'آخر إجابة من المدرب على هذا الدرس:',
                        style: TextStyle(
                          color: Color(0xFF6EE7B7),
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (_latestAnswered!['answer_text'] ?? '').toString(),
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
          if (_expanded && _existingPending == null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFFBBF24).withValues(alpha: 0.6),
                ),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.campaign_rounded,
                      color: Color(0xFFFDE68A), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'تنبيه مهم: يرجى جمع وكتابة جميع أسئلتك حول هذا الدرس في رسالة واحدة شاملة، بدلاً من إرسال سؤال متفرق كل بضع دقائق، ليتمكن المدرب من الرد عليك بدقة وسرعة.',
                      style: TextStyle(
                        color: Color(0xFFFEF3C7),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              maxLines: 4,
              minLines: 3,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'اكتب جميع أسئلتك حول هذا الدرس هنا بالتفصيل...',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 13,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.09),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFFD4AF37),
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _sending ? null : _submit,
                borderRadius: BorderRadius.circular(14),
                child: Ink(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF6D365), Color(0xFFD4AF37), Color(0xFFB8860B)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.38),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_sending)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Color(0xFF0B1F3A),
                          ),
                        )
                      else
                        const Icon(
                          Icons.send_rounded,
                          size: 19,
                          color: Color(0xFF0B1F3A),
                        ),
                      const SizedBox(width: 10),
                      Text(
                        _sending ? 'جاري إرسال أسئلتك...' : 'إرسال أسئلتي للمدرب',
                        style: const TextStyle(
                          color: Color(0xFF0B1F3A),
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Luxury "أسئلتي" page inside the Student Account.
class StudentMyQuestionsPage extends StatefulWidget {
  const StudentMyQuestionsPage({super.key});

  @override
  State<StudentMyQuestionsPage> createState() => _StudentMyQuestionsPageState();
}

class _StudentMyQuestionsPageState extends State<StudentMyQuestionsPage> {
  bool _loading = true;
  String _filter = 'all'; // all | pending | answered
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final rows = await Supabase.instance.client
          .from('lesson_questions')
          .select()
          .eq('student_id', uid)
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          _items = List<Map<String, dynamic>>.from(rows as List);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _courseTypeLabel(String t) {
    if (t == 'regular') return 'دورة عادية';
    if (t == 'simulator') return 'محاكاة سريرية';
    return 'دورة تفاعلية';
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((e) {
      if (_filter == 'pending') return e['status'] == 'pending';
      if (_filter == 'answered') return e['status'] == 'answered';
      return true;
    }).toList();
    final pendingCount = _items.where((e) => e['status'] == 'pending').length;
    final answeredCount = _items.where((e) => e['status'] == 'answered').length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        appBar: AppBar(
          title: const Text(
            'أسئلتي',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          backgroundColor: const Color(0xFF0F2544),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load,
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0F2544), Color(0xFF1D4E89)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: Row(
                children: [
                  _filterChip('all', 'الكل (${_items.length})'),
                  const SizedBox(width: 8),
                  _filterChip('pending', 'قيد المراجعة ($pendingCount)'),
                  const SizedBox(width: 8),
                  _filterChip('answered', 'تمت الإجابة ($answeredCount)'),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.question_answer_outlined,
                                    size: 56, color: Colors.grey.shade400),
                                const SizedBox(height: 12),
                                const Text(
                                  'لا توجد أسئلة في هذا القسم بعد',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'يمكنك إرسال أسئلتك من نهاية أي درس في الدورات العادية أو التفاعلية أو المحاكيات.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(14),
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              final q = filtered[i];
                              final answered = q['status'] == 'answered';
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: answered
                                        ? const Color(0xFF10B981)
                                            .withValues(alpha: 0.45)
                                        : const Color(0xFFF59E0B)
                                            .withValues(alpha: 0.45),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: answered
                                                ? const Color(0xFFECFDF5)
                                                : const Color(0xFFFFFBEB),
                                            borderRadius:
                                                BorderRadius.circular(99),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                answered
                                                    ? Icons.check_circle_rounded
                                                    : Icons
                                                        .hourglass_top_rounded,
                                                size: 14,
                                                color: answered
                                                    ? const Color(0xFF059669)
                                                    : const Color(0xFFD97706),
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                answered
                                                    ? 'تمت الإجابة'
                                                    : 'قيد المراجعة',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: answered
                                                      ? const Color(0xFF059669)
                                                      : const Color(0xFFD97706),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEFF6FF),
                                            borderRadius:
                                                BorderRadius.circular(99),
                                          ),
                                          child: Text(
                                            _courseTypeLabel(
                                                (q['course_type'] ?? '')
                                                    .toString()),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF1D4ED8),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      (q['course_title'] ?? '').toString(),
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'الدرس / الوحدة: ${(q['lesson_title'] ?? '').toString()}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF475569),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        (q['question_text'] ?? '').toString(),
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          color: Color(0xFF1E293B),
                                          height: 1.55,
                                        ),
                                      ),
                                    ),
                                    if (answered &&
                                        (q['answer_text'] ?? '')
                                            .toString()
                                            .isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFECFDF5),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: const Color(0xFF6EE7B7),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'إجابة ${(q['answered_by_name'] ?? 'المدرب').toString()}:',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w900,
                                                color: Color(0xFF047857),
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              (q['answer_text'] ?? '')
                                                  .toString(),
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                color: Color(0xFF064E3B),
                                                height: 1.6,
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
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String id, String label) {
    final active = _filter == id;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _filter = id),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFFD4AF37)
                : Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: active ? const Color(0xFF0F2544) : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// Luxury "أسئلة الطلاب" page for Instructors & Admins.
class InstructorStudentQuestionsPage extends StatefulWidget {
  final bool isAdmin;
  const InstructorStudentQuestionsPage({super.key, this.isAdmin = false});

  @override
  State<InstructorStudentQuestionsPage> createState() =>
      _InstructorStudentQuestionsPageState();
}

class _InstructorStudentQuestionsPageState
    extends State<InstructorStudentQuestionsPage> {
  bool _loading = true;
  String _filter = 'pending'; // pending | answered | all
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      var q = Supabase.instance.client.from('lesson_questions').select();
      if (!widget.isAdmin) {
        q = q.eq('instructor_id', uid);
      }
      final rows = await q.order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          _items = List<Map<String, dynamic>>.from(rows as List);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openReplyDialog(Map<String, dynamic> item) async {
    final ctrl = TextEditingController(
      text: (item['answer_text'] ?? '').toString(),
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            'الرد على الطالب: ${(item['student_name'] ?? 'طالب').toString()}',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item['course_title']} — ${item['lesson_title']}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    (item['question_text'] ?? '').toString(),
                    style: const TextStyle(fontSize: 13, height: 1.5),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  maxLines: 5,
                  minLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'اكتب إجابتك العلمية الوافية هنا',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F2544),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text('إرسال الإجابة'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final answer = ctrl.text.trim();
    if (answer.isEmpty) return;

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    String responderName = widget.isAdmin ? 'إدارة أكاديمية لمحة' : 'المدرب';
    try {
      final prof = await Supabase.instance.client
          .from('profiles')
          .select('full_name')
          .eq('id', user.id)
          .maybeSingle();
      final fn = (prof?['full_name'] ?? '').toString().trim();
      if (fn.isNotEmpty) responderName = fn;
    } catch (_) {}

    try {
      await Supabase.instance.client.from('lesson_questions').update({
        'answer_text': answer,
        'answered_by': user.id,
        'answered_by_name': responderName,
        'answered_at': DateTime.now().toUtc().toIso8601String(),
        'status': 'answered',
      }).eq('id', item['id']);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF047857),
            content: Text('تم إرسال الإجابة بنجاح ووصل إشعار فوري للطالب!'),
          ),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إرسال الإجابة: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((e) {
      if (_filter == 'pending') return e['status'] == 'pending';
      if (_filter == 'answered') return e['status'] == 'answered';
      return true;
    }).toList();
    final pendingCount = _items.where((e) => e['status'] == 'pending').length;
    final answeredCount = _items.where((e) => e['status'] == 'answered').length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        appBar: AppBar(
          title: const Text(
            'أسئلة الطلاب',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          backgroundColor: const Color(0xFF0F2544),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load,
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0F2544), Color(0xFF1D4E89)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: Row(
                children: [
                  _chip('pending', 'بانتظار الرد ($pendingCount)'),
                  const SizedBox(width: 8),
                  _chip('answered', 'تم الرد ($answeredCount)'),
                  const SizedBox(width: 8),
                  _chip('all', 'الكل (${_items.length})'),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'لا توجد أسئلة في هذا التبويب حالياً',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(14),
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              final q = filtered[i];
                              final answered = q['status'] == 'answered';
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: answered
                                        ? const Color(0xFF10B981)
                                            .withValues(alpha: 0.45)
                                        : const Color(0xFFF59E0B)
                                            .withValues(alpha: 0.55),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const CircleAvatar(
                                          radius: 16,
                                          backgroundColor: Color(0xFFEFF6FF),
                                          child: Icon(Icons.person_rounded,
                                              size: 18,
                                              color: Color(0xFF1D4ED8)),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                (q['student_name'] ?? 'طالب')
                                                    .toString(),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              Text(
                                                '${q['course_title']} • ${q['lesson_title']}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Color(0xFF475569),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        (q['question_text'] ?? '').toString(),
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          height: 1.55,
                                        ),
                                      ),
                                    ),
                                    if (answered &&
                                        (q['answer_text'] ?? '')
                                            .toString()
                                            .isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFECFDF5),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          'ردّك: ${(q['answer_text'] ?? '').toString()}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: Color(0xFF065F46),
                                            height: 1.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: ElevatedButton.icon(
                                        onPressed: () => _openReplyDialog(q),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: answered
                                              ? const Color(0xFF334155)
                                              : const Color(0xFF0F2544),
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                        icon: Icon(
                                          answered
                                              ? Icons.edit_rounded
                                              : Icons.reply_rounded,
                                          size: 18,
                                        ),
                                        label: Text(
                                          answered
                                              ? 'تعديل الإجابة'
                                              : 'الرد على الطالب',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String id, String label) {
    final active = _filter == id;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _filter = id),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFFD4AF37)
                : Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: active ? const Color(0xFF0F2544) : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
