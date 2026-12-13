import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

// ======================================================
// INSTRUCTOR & ADMIN QUIZ MANAGEMENT
// ======================================================

class ManageCourseQuizzesPage extends StatefulWidget {
  final String courseId;
  final String courseTitle;

  const ManageCourseQuizzesPage({
    super.key,
    required this.courseId,
    required this.courseTitle,
  });

  @override
  State<ManageCourseQuizzesPage> createState() =>
      _ManageCourseQuizzesPageState();
}

class _ManageCourseQuizzesPageState extends State<ManageCourseQuizzesPage> {
  bool loading = true;
  List<Map<String, dynamic>> quizzes = [];

  @override
  void initState() {
    super.initState();
    loadQuizzes();
  }

  Future<void> loadQuizzes() async {
    setState(() => loading = true);
    try {
      final rows = await supabase
          .from('quizzes')
          .select('*')
          .eq('course_id', widget.courseId)
          .order('created_at');

      if (!mounted) return;
      setState(() {
        quizzes = List<Map<String, dynamic>>.from(rows);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل الاختبارات', isError: true);
    }
  }

  Future<void> openQuizDialog({Map<String, dynamic>? quiz}) async {
    final res = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _QuizFormDialog(quiz: quiz),
    );
    if (res == null || !mounted) return;

    try {
      if (quiz == null) {
        await supabase.from('quizzes').insert({
          ...res,
          'course_id': widget.courseId,
        });
      } else {
        await supabase
            .from('quizzes')
            .update(res)
            .eq('id', quiz['id'].toString());
      }
      if (!mounted) return;
      showMessage(context, 'تم حفظ بيانات الاختبار');
      await loadQuizzes();
    } catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر حفظ الاختبار: $e', isError: true);
      }
    }
  }

  Future<void> deleteQuiz(String quizId) async {
    try {
      await supabase.from('quizzes').delete().eq('id', quizId);
      if (!mounted) return;
      showMessage(context, 'تم حذف الاختبار');
      await loadQuizzes();
    } catch (_) {
      if (mounted) {
        showMessage(context, 'تعذر حذف الاختبار', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('اختبارات: ${widget.courseTitle}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openQuizDialog(),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إضافة اختبار'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                if (quizzes.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(26),
                      child: Center(
                        child: Text('لا توجد اختبارات مضافة لهذه الدورة بعد.'),
                      ),
                    ),
                  ),
                ...quizzes.map((q) {
                  final published = q['is_published'] == true;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: LamhahColors.softBlue,
                        child: Icon(
                          Icons.quiz,
                          color: published ? Colors.green : LamhahColors.navy,
                        ),
                      ),
                      title: Text(
                        q['title'].toString(),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'نسبة النجاح: ${q['pass_percentage']}%  •  ${published ? 'منشور للطلاب' : 'مسودة مخفية'}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'إدارة الأسئلة',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ManageQuizQuestionsPage(
                                    quizId: q['id'].toString(),
                                    quizTitle: q['title'].toString(),
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.list_alt,
                              color: LamhahColors.blue,
                            ),
                          ),
                          IconButton(
                            tooltip: 'تعديل الإعدادات',
                            onPressed: () => openQuizDialog(quiz: q),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'حذف',
                            onPressed: () => deleteQuiz(q['id'].toString()),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                          ),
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

class _QuizFormDialog extends StatefulWidget {
  final Map<String, dynamic>? quiz;

  const _QuizFormDialog({this.quiz});

  @override
  State<_QuizFormDialog> createState() => _QuizFormDialogState();
}

class _QuizFormDialogState extends State<_QuizFormDialog> {
  late final TextEditingController titleCtrl;
  late final TextEditingController passCtrl;
  late bool isPublished;

  @override
  void initState() {
    super.initState();
    titleCtrl = TextEditingController(
      text: widget.quiz?['title']?.toString() ?? '',
    );
    passCtrl = TextEditingController(
      text: (widget.quiz?['pass_percentage'] ?? 70).toString(),
    );
    isPublished = widget.quiz?['is_published'] == true;
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.quiz == null ? 'إنشاء اختبار جديد' : 'تعديل الاختبار'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: titleCtrl,
            decoration: appInput('عنوان الاختبار', Icons.quiz_outlined),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: passCtrl,
            keyboardType: TextInputType.number,
            decoration: appInput('نسبة النجاح المطلوبة (%)', Icons.percent),
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('نشر الاختبار للطلاب'),
            value: isPublished,
            onChanged: (v) => setState(() => isPublished = v),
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
          onPressed: () {
            final title = titleCtrl.text.trim();
            final pass = num.tryParse(passCtrl.text.trim()) ?? 70;
            if (title.isEmpty || pass < 0 || pass > 100) return;
            Navigator.pop(context, {
              'title': title,
              'pass_percentage': pass,
              'is_published': isPublished,
            });
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}

class ManageQuizQuestionsPage extends StatefulWidget {
  final String quizId;
  final String quizTitle;

  const ManageQuizQuestionsPage({
    super.key,
    required this.quizId,
    required this.quizTitle,
  });

  @override
  State<ManageQuizQuestionsPage> createState() =>
      _ManageQuizQuestionsPageState();
}

class _ManageQuizQuestionsPageState extends State<ManageQuizQuestionsPage> {
  bool loading = true;
  List<Map<String, dynamic>> questions = [];
  Map<String, dynamic> answerKeys = {};

  @override
  void initState() {
    super.initState();
    loadQuestions();
  }

  Future<void> loadQuestions() async {
    setState(() => loading = true);
    try {
      final qRows = await supabase
          .from('quiz_questions')
          .select('*')
          .eq('quiz_id', widget.quizId)
          .order('sort_order');

      final kRows = await supabase.rpc(
        'get_quiz_answer_keys',
        params: {'p_quiz_id': widget.quizId},
      );

      final keyMap = <String, dynamic>{};
      if (kRows is List) {
        for (final row in kRows) {
          keyMap[row['question_id'].toString()] = row['correct_answers'];
        }
      }

      if (!mounted) return;
      setState(() {
        questions = List<Map<String, dynamic>>.from(qRows);
        answerKeys = keyMap;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل الأسئلة', isError: true);
    }
  }

  Future<void> addOrEditQuestion({Map<String, dynamic>? question}) async {
    final qid = question?['id']?.toString();
    final existingKey = qid != null ? answerKeys[qid] : null;

    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _QuestionFormDialog(
        question: question,
        existingCorrect: existingKey,
        defaultOrder: questions.length,
      ),
    );

    if (payload == null || !mounted) return;

    try {
      await supabase.rpc(
        'upsert_quiz_question_with_key',
        params: {
          'p_quiz_id': widget.quizId,
          'p_question': payload['question'],
          'p_question_type': payload['question_type'],
          'p_options': payload['options'],
          'p_correct_answers': payload['correct_answers'],
          'p_points': payload['points'],
          'p_sort_order': payload['sort_order'],
          'p_question_id': qid,
        },
      );
      if (!mounted) return;
      showMessage(context, 'تم حفظ السؤال ومفتاح الإجابة بأمان');
      await loadQuestions();
    } on PostgrestException catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر حفظ السؤال: ${e.message}', isError: true);
      }
    }
  }

  Future<void> deleteQuestion(String id) async {
    try {
      await supabase.from('quiz_questions').delete().eq('id', id);
      await loadQuestions();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('أسئلة: ${widget.quizTitle}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => addOrEditQuestion(),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إضافة سؤال'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: questions.isEmpty ? 1 : questions.length,
              itemBuilder: (context, index) {
                if (questions.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('أضف أسئلة الاختبار من الزر بالأسفل.'),
                      ),
                    ),
                  );
                }
                final q = questions[index];
                final qtype = q['question_type']?.toString() ?? 'single_choice';
                final opts = (q['options'] as List?) ?? [];
                final key = answerKeys[q['id'].toString()];
                final typeLabel = switch(qtype) {
                  'true_false' => 'صح/خطأ',
                  'short_answer' => 'إجابة قصيرة',
                  _ => 'اختيار من متعدد',
                };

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
                                'س${index + 1}: ${q['question']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            Chip(label: Text(typeLabel, style: const TextStyle(fontSize: 10)), visualDensity: VisualDensity.compact, backgroundColor: LamhahColors.softBlue),
                            const SizedBox(width: 4),
                            Chip(label: Text('${q['points']} درجة'), visualDensity: VisualDensity.compact),
                            IconButton(
                              onPressed: () => addOrEditQuestion(question: q),
                              icon: const Icon(Icons.edit_outlined, color: LamhahColors.blue, size: 20),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            IconButton(
                              onPressed: () => deleteQuestion(q['id'].toString()),
                              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (qtype == 'short_answer') ...[
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                            child: Row(children: [
                              const Icon(Icons.check_circle, color: Colors.green, size: 18),
                              const SizedBox(width: 8),
                              Expanded(child: Text('الإجابة النموذجية: ${key ?? ''}', style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.w600))),
                            ]),
                          ),
                        ] else ...opts.asMap().entries.map((e) {
                          final isCorrect = key == e.key ||
                              (qtype=='true_false' && ((key==true && e.key==0) || (key==false && e.key==1)));
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                Icon(
                                  isCorrect
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  size: 18,
                                  color: isCorrect ? Colors.green : Colors.grey,
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(e.value.toString())),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _QuestionFormDialog extends StatefulWidget {
  final Map<String, dynamic>? question;
  final dynamic existingCorrect;
  final int defaultOrder;

  const _QuestionFormDialog({
    this.question,
    this.existingCorrect,
    required this.defaultOrder,
  });

  @override
  State<_QuestionFormDialog> createState() => _QuestionFormDialogState();
}

class _QuestionFormDialogState extends State<_QuestionFormDialog> {
  late final TextEditingController questionCtrl;
  late final TextEditingController pointsCtrl;
  late final TextEditingController shortAnswerCtrl;
  late List<TextEditingController> optionCtrls;
  String qType = 'single_choice';
  int correctIndex = 0;
  bool tfAnswer = true; // true=صح / false=خطأ
  String shortCorrect = '';

  static const _typeLabels = {
    'single_choice': 'اختيار من متعدد',
    'true_false': 'صح / خطأ',
    'short_answer': 'إجابة قصيرة',
  };

  @override
  void initState() {
    super.initState();
    questionCtrl = TextEditingController(
      text: widget.question?['question']?.toString() ?? '',
    );
    pointsCtrl = TextEditingController(
      text: (widget.question?['points'] ?? 1).toString(),
    );
    shortAnswerCtrl = TextEditingController();

    final existingType = widget.question?['question_type']?.toString();
    if (existingType != null && _typeLabels.containsKey(existingType)) {
      qType = existingType;
    }

    final rawOpts = (widget.question?['options'] as List?) ?? [];
    if (rawOpts.isNotEmpty) {
      optionCtrls = rawOpts
          .map((o) => TextEditingController(text: o.toString()))
          .toList();
    } else {
      optionCtrls = List.generate(4, (_) => TextEditingController());
    }

    final ec = widget.existingCorrect;
    if (qType == 'true_false') {
      if (ec is bool) tfAnswer = ec;
      else if (ec == true || ec == 1 || ec == 'true' || ec == '1') tfAnswer = true;
      else tfAnswer = false;
    } else if (qType == 'short_answer') {
      shortCorrect = ec?.toString() ?? '';
      shortAnswerCtrl.text = shortCorrect;
    } else {
      if (ec is int) correctIndex = ec;
      else if (ec is num) correctIndex = ec.toInt();
    }
  }

  void _addOption() {
    setState(() => optionCtrls.add(TextEditingController()));
  }

  void _removeOption(int idx) {
    if (optionCtrls.length <= 2) return;
    setState(() {
      optionCtrls[idx].dispose();
      optionCtrls.removeAt(idx);
      if (correctIndex >= optionCtrls.length) correctIndex = optionCtrls.length - 1;
    });
  }

  @override
  void dispose() {
    questionCtrl.dispose();
    pointsCtrl.dispose();
    shortAnswerCtrl.dispose();
    for (final c in optionCtrls) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.question == null ? 'إضافة سؤال' : 'تعديل السؤال'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: questionCtrl,
              maxLines: 3,
              decoration: appInput('نص السؤال', Icons.help_outline),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pointsCtrl,
              keyboardType: TextInputType.number,
              decoration: appInput('درجة السؤال', Icons.grade_outlined),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: qType,
              decoration: appInput('نوع السؤال', Icons.category_rounded),
              items: _typeLabels.entries
                  .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                  .toList(),
              onChanged: (v) => setState(() => qType = v ?? 'single_choice'),
            ),
            const SizedBox(height: 14),
            if (qType == 'single_choice') ...[
              const Text('الخيارات (اختر الإجابة الصحيحة):',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              ...optionCtrls.asMap().entries.map((entry) {
                final idx = entry.key;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Radio<int>(
                      value: idx,
                      groupValue: correctIndex,
                      activeColor: Colors.green,
                      onChanged: (v) => setState(() => correctIndex = v ?? 0),
                    ),
                    Expanded(
                      child: TextField(
                        controller: entry.value,
                        decoration: InputDecoration(
                          labelText: 'الخيار ${idx + 1}',
                          isDense: true,
                          border: const OutlineInputBorder(),
                          suffixIcon: optionCtrls.length > 2
                              ? IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => _removeOption(idx))
                              : null,
                        ),
                      ),
                    ),
                  ]),
                );
              }),
              TextButton.icon(
                onPressed: _addOption,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('إضافة خيار'),
              ),
            ] else if (qType == 'true_false') ...[
              const Text('الإجابة الصحيحة:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: RadioListTile<bool>(
                  title: const Text('صح'),
                  value: true,
                  groupValue: tfAnswer,
                  activeColor: Colors.green,
                  onChanged: (v) => setState(() => tfAnswer = v ?? true),
                )),
                Expanded(child: RadioListTile<bool>(
                  title: const Text('خطأ'),
                  value: false,
                  groupValue: tfAnswer,
                  activeColor: Colors.red,
                  onChanged: (v) => setState(() => tfAnswer = v ?? false),
                )),
              ]),
            ] else if (qType == 'short_answer') ...[
              const Text('اكتب الإجابة الصحيحة النموذجية (تقبل أي إجابة تحتوي على هذه الكلمات):',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 8),
              TextField(
                controller: shortAnswerCtrl,
                maxLines: 2,
                decoration: appInput('الإجابة النموذجية', Icons.check_circle_outline),
              ),
            ],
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
            final qText = questionCtrl.text.trim();
            if (qText.isEmpty) return;
            final pts = num.tryParse(pointsCtrl.text.trim()) ?? 1;
            final sortOrd = widget.question?['sort_order'] ?? widget.defaultOrder;
            Map<String, dynamic> payload;
            if (qType == 'single_choice') {
              final opts = optionCtrls.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList();
              if (opts.length < 2) return;
              final safeCorrect = correctIndex < opts.length ? correctIndex : 0;
              payload = {
                'question': qText,
                'question_type': 'single_choice',
                'options': opts,
                'correct_answers': safeCorrect,
                'points': pts,
                'sort_order': sortOrd,
              };
            } else if (qType == 'true_false') {
              payload = {
                'question': qText,
                'question_type': 'true_false',
                'options': ['صح', 'خطأ'],
                'correct_answers': tfAnswer,
                'points': pts,
                'sort_order': sortOrd,
              };
            } else {
              final ans = shortAnswerCtrl.text.trim();
              if (ans.isEmpty) return;
              payload = {
                'question': qText,
                'question_type': 'short_answer',
                'options': <String>[],
                'correct_answers': ans,
                'points': pts,
                'sort_order': sortOrd,
              };
            }
            Navigator.pop(context, payload);
          },
          child: const Text('حفظ السؤال'),
        ),
      ],
    );
  }
}

// ======================================================
// STUDENT QUIZ TAKING & HUB
// ======================================================

class StudentQuizzesHubPage extends StatefulWidget {
  const StudentQuizzesHubPage({super.key});

  @override
  State<StudentQuizzesHubPage> createState() => _StudentQuizzesHubPageState();
}

class _StudentQuizzesHubPageState extends State<StudentQuizzesHubPage> {
  bool loading = true;
  List<Map<String, dynamic>> quizzes = [];
  Map<String, Map<String, dynamic>> bestAttempts = {};

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      // Load enrollments (use a try-catch because RLS/structure may vary)
      List<String> courseIds = [];
      try {
        final enrollments = await supabase
            .from('enrollments')
            .select('course_id')
            .eq('student_id', uid)
            .inFilter('status', ['active', 'completed']);
        courseIds = (enrollments as List)
            .map((e) => e['course_id']?.toString() ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
      } catch (e) {
        debugPrint('enrollments fetch err: $e');
      }

      List<Map<String, dynamic>> qRows = [];
      if (courseIds.isNotEmpty) {
        qRows = List<Map<String, dynamic>>.from(await supabase
            .from('quizzes')
            .select('*, courses(title)')
            .inFilter('course_id', courseIds)
            .eq('is_published', true)
            .order('created_at', ascending: false));
      }

      // Also fetch attempts
      List attemptsList = [];
      try {
        attemptsList = await supabase
            .from('quiz_attempts')
            .select('*')
            .eq('student_id', uid)
            .order('score', ascending: false);
      } catch (e) {
        debugPrint('quiz_attempts fetch err: $e');
      }

      final map = <String, Map<String, dynamic>>{};
      for (final a in attemptsList) {
        final qid = a['quiz_id']?.toString() ?? '';
        if (qid.isNotEmpty) {
          map.putIfAbsent(qid, () => Map<String, dynamic>.from(a));
        }
      }

      if (!mounted) return;
      setState(() {
        quizzes = qRows;
        bestAttempts = map;
        loading = false;
      });
    } catch (e) {
      debugPrint('quizzes load err: $e');
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل الاختبارات: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الاختبارات التقييمية')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  buildGradientBanner(
                    title: 'اختبارات دوراتي',
                    subtitle:
                        'اجتز الاختبارات المنشورة لقياس مستواك واستكمال متطلبات الشهادة.',
                    badge: 'المتاحة: ${quizzes.length}',
                  ),
                  const SizedBox(height: 16),
                  if (quizzes.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(
                          child: Text(
                            'لا توجد اختبارات متاحة حالياً في الدورات المسجّل بها.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ...quizzes.map((q) {
                    final qid = q['id'].toString();
                    final best = bestAttempts[qid];
                    final passed = best?['passed'] == true;
                    final courseTitle =
                        ((q['courses'] as Map?)?['title'] ?? '').toString();

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: passed
                              ? Colors.green.shade50
                              : LamhahColors.softBlue,
                          child: Icon(
                            passed ? Icons.check_circle : Icons.quiz,
                            color: passed ? Colors.green : LamhahColors.navy,
                          ),
                        ),
                        title: Text(
                          q['title'].toString(),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '$courseTitle\nنسبة النجاح: ${q['pass_percentage']}%'
                          '${best != null ? '  •  أعلى درجة: ${best['score']}%' : ''}',
                        ),
                        isThreeLine: true,
                        trailing: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: LamhahColors.navy,
                          ),
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TakeQuizPage(quiz: q),
                              ),
                            );
                            loadData();
                          },
                          child: Text(best == null ? 'ابدأ' : 'إعادة'),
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

class TakeQuizPage extends StatefulWidget {
  final Map<String, dynamic> quiz;

  const TakeQuizPage({super.key, required this.quiz});

  @override
  State<TakeQuizPage> createState() => _TakeQuizPageState();
}

class _TakeQuizPageState extends State<TakeQuizPage> {
  bool loading = true;
  bool submitting = false;
  List<Map<String, dynamic>> questions = [];
  final Map<String, dynamic> answers = {};
  final Map<String, TextEditingController> _shortCtrls = {};
  Map<String, dynamic>? result;

  @override
  void dispose() {
    for (final c in _shortCtrls.values) { c.dispose(); }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    loadQuestions();
  }

  Future<void> loadQuestions() async {
    try {
      final rows = await supabase
          .from('quiz_questions')
          .select('id, question, question_type, options, points, sort_order')
          .eq('quiz_id', widget.quiz['id'].toString())
          .order('sort_order');

      final qList = List<Map<String, dynamic>>.from(rows);
      // Initialize short-answer controllers
      for (final q in qList) {
        if (q['question_type']?.toString() == 'short_answer') {
          final qid = q['id'].toString();
          _shortCtrls.putIfAbsent(qid, () => TextEditingController());
        }
      }

      if (!mounted) return;
      setState(() {
        questions = qList;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل أسئلة الاختبار', isError: true);
    }
  }

  Future<void> submitQuiz() async {
    // Validate all answered
    for (final q in questions) {
      final qid = q['id'].toString();
      final qt = q['question_type']?.toString() ?? 'single_choice';
      if (qt == 'short_answer') {
        final txt = _shortCtrls[qid]?.text.trim() ?? '';
        if (txt.isEmpty) {
          showMessage(context, 'يرجى الإجابة على جميع الأسئلة أولاً', isError: true);
          return;
        }
        answers[qid] = txt;
      } else if (!answers.containsKey(qid)) {
        showMessage(context, 'يرجى الإجابة على جميع الأسئلة أولاً', isError: true);
        return;
      }
    }

    setState(() => submitting = true);
    try {
      final payload = jsonDecode(jsonEncode(answers));
      final res = await supabase.rpc(
        'submit_quiz_attempt',
        params: {
          'p_quiz_id': widget.quiz['id'].toString(),
          'p_answers': payload,
        },
      );

      if (!mounted) return;
      setState(() {
        result = Map<String, dynamic>.from(res as Map);
      });
    } on PostgrestException catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر تسليم الاختبار: ${e.message}', isError: true);
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.quiz['title'].toString())),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : result != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              result!['passed'] == true
                                  ? Icons.emoji_events_rounded
                                  : Icons.sentiment_dissatisfied_rounded,
                              size: 64,
                              color: result!['passed'] == true
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              result!['passed'] == true
                                  ? 'تهانينا! لقد اجتزت الاختبار بنجاح'
                                  : 'لم تحقق نسبة النجاح المطلوبة بعد',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'نتيجتك: ${result!['score']}% (المطلوب: ${result!['pass_percentage']}%)',
                              style: const TextStyle(fontSize: 17),
                            ),
                            const SizedBox(height: 20),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: LamhahColors.navy,
                              ),
                              onPressed: () => Navigator.pop(context),
                              child: const Text('العودة'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (questions.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: Text('لا توجد أسئلة مضافة في هذا الاختبار.'),
                          ),
                        ),
                      ),
                    ...questions.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final q = entry.value;
                      final qid = q['id'].toString();
                      final qt = q['question_type']?.toString() ?? 'single_choice';
                      final opts = (q['options'] as List?) ?? [];
                      final typeLabel = switch(qt) {
                        'true_false' => ' (صح/خطأ)',
                        'short_answer' => ' (إجابة قصيرة)',
                        _ => ' (اختيار من متعدد)',
                      };

                      Widget answerWidget;
                      if (qt == 'true_false') {
                        answerWidget = Row(children: [
                          Expanded(child: RadioListTile<bool>(
                            contentPadding: EdgeInsets.zero,
                            value: true,
                            groupValue: answers[qid] is bool ? answers[qid] : null,
                            title: const Text('صح'),
                            activeColor: Colors.green,
                            onChanged: (val) => setState(() => answers[qid] = true),
                          )),
                          Expanded(child: RadioListTile<bool>(
                            contentPadding: EdgeInsets.zero,
                            value: false,
                            groupValue: answers[qid] is bool ? answers[qid] : null,
                            title: const Text('خطأ'),
                            activeColor: Colors.red,
                            onChanged: (val) => setState(() => answers[qid] = false),
                          )),
                        ]);
                      } else if (qt == 'short_answer') {
                        final ctrl = _shortCtrls.putIfAbsent(qid, () => TextEditingController());
                        answerWidget = Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: TextField(
                            controller: ctrl,
                            maxLines: 2,
                            decoration: appInput('اكتب إجابتك هنا...', Icons.edit_rounded),
                          ),
                        );
                      } else {
                        // single_choice (default)
                        answerWidget = Column(children: opts.asMap().entries.map((opt) {
                          return RadioListTile<int>(
                            contentPadding: EdgeInsets.zero,
                            value: opt.key,
                            groupValue: answers[qid] is int ? answers[qid] : null,
                            title: Text(opt.value.toString()),
                            onChanged: (val) {
                              if (val != null) setState(() => answers[qid] = val);
                            },
                          );
                        }).toList());
                      }

                      return Card(
                        margin: const EdgeInsets.only(bottom: 14),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'س${idx + 1}: ${q['question']}$typeLabel • ${q['points']} درجة',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 8),
                              answerWidget,
                            ],
                          ),
                        ),
                      );
                    }),
                    if (questions.isNotEmpty)
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: LamhahColors.navy,
                          ),
                          onPressed: submitting ? null : submitQuiz,
                          child: Text(
                            submitting
                                ? 'جاري التصحيح وحفظ النتيجة...'
                                : 'إرسال الإجابات وعرض النتيجة',
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}

// ======================================================
// COURSE ASSIGNMENTS & SUBMISSIONS
// ======================================================

class CourseAssignmentsPage extends StatefulWidget {
  final String courseId;
  final String courseTitle;
  final bool isManager;

  const CourseAssignmentsPage({
    super.key,
    required this.courseId,
    required this.courseTitle,
    required this.isManager,
  });

  @override
  State<CourseAssignmentsPage> createState() => _CourseAssignmentsPageState();
}

class _CourseAssignmentsPageState extends State<CourseAssignmentsPage> {
  bool loading = true;
  List<Map<String, dynamic>> assignments = [];
  Map<String, Map<String, dynamic>> mySubmissions = {};

  @override
  void initState() {
    super.initState();
    loadAssignments();
  }

  Future<void> loadAssignments() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      final rows = await supabase
          .from('assignments')
          .select('*')
          .eq('course_id', widget.courseId)
          .order('created_at');

      final subMap = <String, Map<String, dynamic>>{};
      if (!widget.isManager) {
        final subs = await supabase
            .from('assignment_submissions')
            .select('*')
            .eq('student_id', uid);
        for (final s in (subs as List)) {
          subMap[s['assignment_id'].toString()] = Map<String, dynamic>.from(s);
        }
      }

      if (!mounted) return;
      setState(() {
        assignments = List<Map<String, dynamic>>.from(rows);
        mySubmissions = subMap;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل الواجبات', isError: true);
    }
  }

  Future<void> createAssignment() async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _AssignmentFormDialog(),
    );
    if (data == null || !mounted) return;

    try {
      await supabase.from('assignments').insert({
        ...data,
        'course_id': widget.courseId,
      });
      await loadAssignments();
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر إضافة الواجب', isError: true);
    }
  }

  Future<void> submitSolution(Map<String, dynamic> assignment) async {
    final aid = assignment['id'].toString();
    final existing = mySubmissions[aid];

    final content = await showDialog<String>(
      context: context,
      builder: (_) => _StudentSubmissionDialog(
        initialContent: (existing?['content'] ?? '').toString(),
      ),
    );

    if (content == null || !mounted) return;

    try {
      final uid = supabase.auth.currentUser!.id;
      if (existing == null) {
        await supabase.from('assignment_submissions').insert({
          'assignment_id': aid,
          'student_id': uid,
          'content': content,
        });
      } else {
        await supabase
            .from('assignment_submissions')
            .update({'content': content})
            .eq('id', existing['id'].toString());
      }
      if (!mounted) return;
      showMessage(context, 'تم إرسال إجابتك بنجاح');
      await loadAssignments();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('واجبات: ${widget.courseTitle}')),
      floatingActionButton: widget.isManager
          ? FloatingActionButton.extended(
              onPressed: createAssignment,
              backgroundColor: LamhahColors.navy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('إضافة واجب'),
            )
          : null,
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (assignments.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('لا توجد واجبات في هذه الدورة.')),
                    ),
                  ),
                ...assignments.map((a) {
                  final aid = a['id'].toString();
                  final sub = mySubmissions[aid];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a['title'].toString(),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: LamhahColors.navy,
                            ),
                          ),
                          if ((a['instructions'] ?? '')
                              .toString()
                              .isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(a['instructions'].toString()),
                          ],
                          const Divider(height: 22),
                          if (widget.isManager)
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ReviewAssignmentSubmissionsPage(
                                        assignmentId: aid,
                                        assignmentTitle: a['title'].toString(),
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.grading),
                                label: const Text('مراجعة تسليمات الطلاب'),
                              ),
                            )
                          else ...[
                            if (sub != null) ...[
                              Text(
                                sub['grade'] != null
                                    ? 'الدرجة المرصودة: ${sub['grade']}'
                                    : 'تم التسليم (بانتظار التقييم)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: sub['grade'] != null
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                              ),
                              if ((sub['feedback'] ?? '')
                                  .toString()
                                  .isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text('ملاحظة المدرب: ${sub['feedback']}'),
                              ],
                              const SizedBox(height: 8),
                            ],
                            if (sub == null || sub['grade'] == null)
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: LamhahColors.navy,
                                ),
                                onPressed: () => submitSolution(a),
                                icon: const Icon(Icons.send),
                                label: Text(
                                  sub == null ? 'تسليم الواجب' : 'تعديل التسليم',
                                ),
                              ),
                          ],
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

class _AssignmentFormDialog extends StatefulWidget {
  const _AssignmentFormDialog();

  @override
  State<_AssignmentFormDialog> createState() => _AssignmentFormDialogState();
}

class _AssignmentFormDialogState extends State<_AssignmentFormDialog> {
  final titleCtrl = TextEditingController();
  final instCtrl = TextEditingController();

  @override
  void dispose() {
    titleCtrl.dispose();
    instCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إضافة واجب عملي'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: titleCtrl,
            decoration: appInput('عنوان الواجب', Icons.assignment_outlined),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: instCtrl,
            maxLines: 4,
            decoration: appInput('التعليمات والمطلوب', Icons.notes),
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
          onPressed: () {
            if (titleCtrl.text.trim().isEmpty) return;
            Navigator.pop(context, {
              'title': titleCtrl.text.trim(),
              'instructions': instCtrl.text.trim(),
            });
          },
          child: const Text('إضافة'),
        ),
      ],
    );
  }
}

class _StudentSubmissionDialog extends StatefulWidget {
  final String initialContent;

  const _StudentSubmissionDialog({required this.initialContent});

  @override
  State<_StudentSubmissionDialog> createState() =>
      _StudentSubmissionDialogState();
}

class _StudentSubmissionDialogState extends State<_StudentSubmissionDialog> {
  late final TextEditingController ctrl;

  @override
  void initState() {
    super.initState();
    ctrl = TextEditingController(text: widget.initialContent);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إرسال حل الواجب'),
      content: TextField(
        controller: ctrl,
        maxLines: 5,
        decoration: const InputDecoration(
          labelText: 'اكتب إجابتك أو ضع رابط الحل / المشروع',
          border: OutlineInputBorder(),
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
            if (ctrl.text.trim().isEmpty) return;
            Navigator.pop(context, ctrl.text.trim());
          },
          child: const Text('إرسال'),
        ),
      ],
    );
  }
}

class ReviewAssignmentSubmissionsPage extends StatefulWidget {
  final String assignmentId;
  final String assignmentTitle;

  const ReviewAssignmentSubmissionsPage({
    super.key,
    required this.assignmentId,
    required this.assignmentTitle,
  });

  @override
  State<ReviewAssignmentSubmissionsPage> createState() =>
      _ReviewAssignmentSubmissionsPageState();
}

class _ReviewAssignmentSubmissionsPageState
    extends State<ReviewAssignmentSubmissionsPage> {
  bool loading = true;
  List<Map<String, dynamic>> submissions = [];
  Map<String, String> names = {};

  @override
  void initState() {
    super.initState();
    loadSubmissions();
  }

  Future<void> loadSubmissions() async {
    setState(() => loading = true);
    try {
      final rows = await supabase
          .from('assignment_submissions')
          .select('*')
          .eq('assignment_id', widget.assignmentId)
          .order('submitted_at', ascending: false);

      final list = List<Map<String, dynamic>>.from(rows);
      final ids = list.map((e) => e['student_id'].toString()).toList();
      final nameMap = <String, String>{};
      if (ids.isNotEmpty) {
        final profs = await supabase
            .rpc('get_public_profiles', params: {'p_ids': ids});
        if (profs is List) {
          for (final p in profs) {
            nameMap[p['id'].toString()] = (p['full_name'] ?? 'طالب').toString();
          }
        }
      }

      if (!mounted) return;
      setState(() {
        submissions = list;
        names = nameMap;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> gradeSubmission(Map<String, dynamic> sub) async {
    final res = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _GradeDialog(
        initialGrade: sub['grade']?.toString() ?? '',
        initialFeedback: sub['feedback']?.toString() ?? '',
      ),
    );
    if (res == null || !mounted) return;

    try {
      await supabase
          .from('assignment_submissions')
          .update({
            'grade': res['grade'],
            'feedback': res['feedback'],
            'graded_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', sub['id'].toString());
      await loadSubmissions();
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر حفظ الدرجة', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('تسليمات: ${widget.assignmentTitle}')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (submissions.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('لا توجد تسليمات حتى الآن.')),
                    ),
                  ),
                ...submissions.map((s) {
                  final sid = s['student_id'].toString();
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
                                  names[sid] ?? 'طالب',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(
                                  s['grade'] != null
                                      ? 'الدرجة: ${s['grade']}'
                                      : 'غير مقيم',
                                ),
                              ),
                            ],
                          ),
                          const Divider(),
                          SelectableText((s['content'] ?? '').toString()),
                          const SizedBox(height: 10),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: LamhahColors.navy,
                              ),
                              onPressed: () => gradeSubmission(s),
                              icon: const Icon(Icons.check),
                              label: const Text('رصد الدرجة والملاحظة'),
                            ),
                          ),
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

class _GradeDialog extends StatefulWidget {
  final String initialGrade;
  final String initialFeedback;

  const _GradeDialog({
    required this.initialGrade,
    required this.initialFeedback,
  });

  @override
  State<_GradeDialog> createState() => _GradeDialogState();
}

class _GradeDialogState extends State<_GradeDialog> {
  late final TextEditingController gradeCtrl;
  late final TextEditingController fbCtrl;

  @override
  void initState() {
    super.initState();
    gradeCtrl = TextEditingController(text: widget.initialGrade);
    fbCtrl = TextEditingController(text: widget.initialFeedback);
  }

  @override
  void dispose() {
    gradeCtrl.dispose();
    fbCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تقييم الواجب'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: gradeCtrl,
            keyboardType: TextInputType.number,
            decoration: appInput('الدرجة (من 100)', Icons.score),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: fbCtrl,
            maxLines: 3,
            decoration: appInput('ملاحظات للطالب', Icons.comment_outlined),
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
          onPressed: () {
            final g = num.tryParse(gradeCtrl.text.trim());
            if (g == null) return;
            Navigator.pop(context, {
              'grade': g,
              'feedback': fbCtrl.text.trim(),
            });
          },
          child: const Text('حفظ التقييم'),
        ),
      ],
    );
  }
}
