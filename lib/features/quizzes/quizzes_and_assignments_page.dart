import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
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
  late final TextEditingController attemptsCtrl;
  late final TextEditingController timeCtrl;
  late bool isPublished;
  late bool shuffleQs;
  late bool onePage;

  @override
  void initState() {
    super.initState();
    titleCtrl = TextEditingController(text: widget.quiz?['title']?.toString() ?? '');
    passCtrl = TextEditingController(text: (widget.quiz?['pass_percentage'] ?? 70).toString());
    attemptsCtrl = TextEditingController(text: (widget.quiz?['max_attempts'] ?? 1).toString());
    timeCtrl = TextEditingController(text: (widget.quiz?['time_limit_minutes'] ?? 0).toString());
    isPublished = widget.quiz?['is_published'] == true;
    shuffleQs = widget.quiz?['shuffle_questions'] == true;
    onePage = widget.quiz?['one_question_per_page'] == true;
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    passCtrl.dispose();
    attemptsCtrl.dispose();
    timeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.quiz == null ? 'إنشاء اختبار جديد' : 'تعديل الاختبار'),
      content: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: titleCtrl, decoration: appInput('عنوان الاختبار', Icons.quiz_outlined)),
          const SizedBox(height: 12),
          TextField(controller: passCtrl, keyboardType: TextInputType.number, decoration: appInput('نسبة النجاح (%)', Icons.percent)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: attemptsCtrl, keyboardType: TextInputType.number, decoration: appInput('عدد المحاولات', Icons.repeat_rounded))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: timeCtrl, keyboardType: TextInputType.number, decoration: appInput('الوقت (دقيقة)', Icons.timer_outlined))),
          ]),
          const SizedBox(height: 6),
          const Text('0 = بدون وقت محدد • عدد المحاولات 1-10', style: TextStyle(fontSize: 11, color: Colors.black54)),
          const SizedBox(height: 8),
          SwitchListTile(contentPadding: EdgeInsets.zero, dense: true,
            title: const Text('خلط الأسئلة عشوائياً'),
            subtitle: const Text('ترتيب مختلف لكل طالب', style: TextStyle(fontSize: 11)),
            value: shuffleQs, onChanged: (v) => setState(() => shuffleQs = v)),
          SwitchListTile(contentPadding: EdgeInsets.zero, dense: true,
            title: const Text('سؤال واحد في كل صفحة'),
            value: onePage, onChanged: (v) => setState(() => onePage = v)),
          SwitchListTile(contentPadding: EdgeInsets.zero, dense: true,
            title: const Text('نشر الاختبار للطلاب'),
            value: isPublished, onChanged: (v) => setState(() => isPublished = v)),
        ],
      )),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
          onPressed: () {
            final title = titleCtrl.text.trim();
            final pass = num.tryParse(passCtrl.text.trim()) ?? 70;
            final attempts = int.tryParse(attemptsCtrl.text.trim()) ?? 1;
            final time = int.tryParse(timeCtrl.text.trim()) ?? 0;
            if (title.isEmpty || pass < 0 || pass > 100) return;
            Navigator.pop(context, {
              'title': title,
              'pass_percentage': pass,
              'max_attempts': attempts.clamp(1, 10),
              'time_limit_minutes': time,
              'shuffle_questions': shuffleQs,
              'one_question_per_page': onePage,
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
  // Multi-select: indices of correct options
  final Set<int> _multiCorrectIndices = {};
  // Matching: list of (left, right) pairs
  late List<_MatchPair> _matchPairs;
  // Ordering: ordered list of item controllers (correct order is the order entered)
  late List<TextEditingController> _orderCtrls;
  String qType = 'single_choice';
  int correctIndex = 0;
  bool tfAnswer = true;
  String shortCorrect = '';

  static const _typeLabels = {
    'single_choice': 'اختيار من متعدد',
    'multi_select': 'اختيار متعدد (أكثر من إجابة)',
    'true_false': 'صح / خطأ',
    'short_answer': 'إجابة قصيرة',
    'fill_blank': 'املأ الفراغ',
    'matching': 'مطابقة (توصيل)',
    'ordering': 'ترتيب (تسلسل صحيح)',
  };

  @override
  void initState() {
    super.initState();
    questionCtrl = TextEditingController(text: widget.question?['question']?.toString() ?? '');
    pointsCtrl = TextEditingController(text: (widget.question?['points'] ?? 1).toString());
    shortAnswerCtrl = TextEditingController();

    final existingType = widget.question?['question_type']?.toString();
    if (existingType != null && _typeLabels.containsKey(existingType)) {
      qType = existingType;
    }

    final rawOpts = (widget.question?['options'] as List?) ?? [];
    final ec = widget.existingCorrect;

    // Default initializations
    if (rawOpts.isNotEmpty && (qType == 'single_choice' || qType == 'multi_select')) {
      optionCtrls = rawOpts.map((o) => TextEditingController(text: o.toString())).toList();
    } else {
      optionCtrls = List.generate(4, (_) => TextEditingController());
    }

    // Matching pairs
    _matchPairs = [];
    if (qType == 'matching' && rawOpts.isNotEmpty) {
      // options is a list of {"l":"..","r":".."} pairs
      for (final p in rawOpts) {
        if (p is Map) {
          _matchPairs.add(_MatchPair(
            TextEditingController(text: p['l']?.toString() ?? ''),
            TextEditingController(text: p['r']?.toString() ?? ''),
          ));
        }
      }
    }
    if (_matchPairs.isEmpty) _matchPairs = List.generate(3, (_) => _MatchPair(TextEditingController(), TextEditingController()));

    // Ordering items
    _orderCtrls = [];
    if (qType == 'ordering' && rawOpts.isNotEmpty) {
      _orderCtrls = rawOpts.map((o) => TextEditingController(text: o.toString())).toList();
    }
    if (_orderCtrls.isEmpty) _orderCtrls = List.generate(3, (_) => TextEditingController());

    if (qType == 'true_false') {
      if (ec is bool) tfAnswer = ec;
      else if (ec == true || ec == 1 || ec == 'true' || ec == '1') tfAnswer = true;
      else tfAnswer = false;
    } else if (qType == 'short_answer' || qType == 'fill_blank') {
      shortCorrect = ec?.toString() ?? '';
      shortAnswerCtrl.text = shortCorrect;
    } else if (qType == 'multi_select') {
      if (ec is List) {
        for (final v in ec) {
          if (v is int) _multiCorrectIndices.add(v);
          else if (v is num) _multiCorrectIndices.add(v.toInt());
        }
      }
      correctIndex = 0;
    } else if (qType == 'matching') {
      // correct_answers is {leftIdx: rightIdx} — correct order is 0→0,1→1 etc. as entered
    } else if (qType == 'ordering') {
      // correct_answers is [0,1,2,...] — the order as entered
    } else {
      if (ec is int) correctIndex = ec;
      else if (ec is num) correctIndex = ec.toInt();
    }
  }

  void _addOption() { setState(() => optionCtrls.add(TextEditingController())); }
  void _removeOption(int idx) {
    if (optionCtrls.length <= 2) return;
    setState(() {
      optionCtrls[idx].dispose();
      optionCtrls.removeAt(idx);
      _multiCorrectIndices.removeWhere((i) => i == idx);
      final shifted = <int>{};
      for (final i in _multiCorrectIndices) { shifted.add(i > idx ? i - 1 : i); }
      _multiCorrectIndices
        ..clear()
        ..addAll(shifted);
      if (correctIndex >= optionCtrls.length) correctIndex = optionCtrls.length - 1;
    });
  }
  void _addMatchPair() { setState(() => _matchPairs.add(_MatchPair(TextEditingController(), TextEditingController()))); }
  void _removeMatchPair(int idx) {
    if (_matchPairs.length <= 2) return;
    setState(() { _matchPairs[idx].dispose(); _matchPairs.removeAt(idx); });
  }
  void _addOrderItem() { setState(() => _orderCtrls.add(TextEditingController())); }
  void _removeOrderItem(int idx) {
    if (_orderCtrls.length <= 2) return;
    setState(() { _orderCtrls[idx].dispose(); _orderCtrls.removeAt(idx); });
  }

  @override
  void dispose() {
    questionCtrl.dispose();
    pointsCtrl.dispose();
    shortAnswerCtrl.dispose();
    for (final c in optionCtrls) { c.dispose(); }
    for (final p in _matchPairs) { p.dispose(); }
    for (final c in _orderCtrls) { c.dispose(); }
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
            TextField(controller: questionCtrl, maxLines: 3, decoration: appInput('نص السؤال', Icons.help_outline)),
            const SizedBox(height: 12),
            TextField(controller: pointsCtrl, keyboardType: TextInputType.number, decoration: appInput('درجة السؤال', Icons.grade_outlined)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: qType,
              decoration: appInput('نوع السؤال', Icons.category_rounded),
              items: _typeLabels.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, style: const TextStyle(fontSize: 12)))).toList(),
              onChanged: (v) => setState(() => qType = v ?? 'single_choice'),
            ),
            const SizedBox(height: 14),
            // ---------- SINGLE CHOICE ----------
            if (qType == 'single_choice') ...[
              const Text('الخيارات (اختر الإجابة الصحيحة):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              ...optionCtrls.asMap().entries.map((entry) {
                final idx = entry.key;
                return Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
                  Radio<int>(value: idx, groupValue: correctIndex, activeColor: Colors.green,
                    onChanged: (v) => setState(() => correctIndex = v ?? 0)),
                  Expanded(child: TextField(controller: entry.value,
                    decoration: InputDecoration(labelText: 'الخيار ${idx + 1}', isDense: true, border: const OutlineInputBorder(),
                      suffixIcon: optionCtrls.length > 2 ? IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => _removeOption(idx)) : null))),
                ]));
              }),
              TextButton.icon(onPressed: _addOption, icon: const Icon(Icons.add, size: 18), label: const Text('إضافة خيار')),
            // ---------- MULTI SELECT ----------
            ] else if (qType == 'multi_select') ...[
              const Text('الخيارات (علّم ✅ على جميع الإجابات الصحيحة):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              ...optionCtrls.asMap().entries.map((entry) {
                final idx = entry.key;
                return Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
                  Checkbox(value: _multiCorrectIndices.contains(idx), activeColor: Colors.green,
                    onChanged: (v) => setState(() { if (v == true) _multiCorrectIndices.add(idx); else _multiCorrectIndices.remove(idx); })),
                  Expanded(child: TextField(controller: entry.value,
                    decoration: InputDecoration(labelText: 'الخيار ${idx + 1}', isDense: true, border: const OutlineInputBorder(),
                      suffixIcon: optionCtrls.length > 2 ? IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => _removeOption(idx)) : null))),
                ]));
              }),
              TextButton.icon(onPressed: _addOption, icon: const Icon(Icons.add, size: 18), label: const Text('إضافة خيار')),
            // ---------- TRUE/FALSE ----------
            ] else if (qType == 'true_false') ...[
              const Text('الإجابة الصحيحة:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: RadioListTile<bool>(title: const Text('صح'), value: true, groupValue: tfAnswer, activeColor: Colors.green, onChanged: (v) => setState(() => tfAnswer = v ?? true))),
                Expanded(child: RadioListTile<bool>(title: const Text('خطأ'), value: false, groupValue: tfAnswer, activeColor: Colors.red, onChanged: (v) => setState(() => tfAnswer = v ?? false))),
              ]),
            // ---------- SHORT ANSWER / FILL BLANK ----------
            ] else if (qType == 'short_answer' || qType == 'fill_blank') ...[
              Text(qType == 'fill_blank' ? 'اكتب الكلمة التي تملأ الفراغ (مطابقة دقيقة غير حساسة لحالة الأحرف):'
                : 'اكتب الإجابة الصحيحة النموذجية:',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 8),
              TextField(controller: shortAnswerCtrl, maxLines: 2, decoration: appInput('الإجابة النموذجية', Icons.check_circle_outline)),
            // ---------- MATCHING ----------
            ] else if (qType == 'matching') ...[
              const Text('أزواج المطابقة (العمود الأيسر مع العمود الأيمن الصحيح):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              ..._matchPairs.asMap().entries.map((entry) {
                final idx = entry.key;
                final p = entry.value;
                return Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [
                  Expanded(child: TextField(controller: p.left, decoration: InputDecoration(labelText: 'العنصر ${idx+1} (أ)', isDense: true, border: const OutlineInputBorder()))),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.swap_horiz, size: 18, color: Colors.grey)),
                  Expanded(child: TextField(controller: p.right, decoration: InputDecoration(labelText: 'يطابق (ب)', isDense: true, border: const OutlineInputBorder(),
                    suffixIcon: _matchPairs.length > 2 ? IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => _removeMatchPair(idx)) : null))),
                ]));
              }),
              TextButton.icon(onPressed: _addMatchPair, icon: const Icon(Icons.add, size: 18), label: const Text('إضافة زوج')),
            // ---------- ORDERING ----------
            ] else if (qType == 'ordering') ...[
              const Text('عناصر الترتيب (ادخلها بالترتيب الصحيح من الأول إلى الأخير):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              ..._orderCtrls.asMap().entries.map((entry) {
                final idx = entry.key;
                return Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
                  CircleAvatar(radius: 12, backgroundColor: LamhahColors.navy, child: Text('${idx+1}', style: const TextStyle(color: Colors.white, fontSize: 11))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: entry.value,
                    decoration: InputDecoration(labelText: 'الخطوة ${idx + 1}', isDense: true, border: const OutlineInputBorder(),
                      suffixIcon: _orderCtrls.length > 2 ? IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => _removeOrderItem(idx)) : null))),
                ]));
              }),
              TextButton.icon(onPressed: _addOrderItem, icon: const Icon(Icons.add, size: 18), label: const Text('إضافة عنصر')),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy), onPressed: () {
          final qText = questionCtrl.text.trim();
          if (qText.isEmpty) return;
          final pts = num.tryParse(pointsCtrl.text.trim()) ?? 1;
          final sortOrd = widget.question?['sort_order'] ?? widget.defaultOrder;
          Map<String, dynamic> payload;
          if (qType == 'single_choice') {
            final opts = optionCtrls.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList();
            if (opts.length < 2) return;
            payload = {'question': qText, 'question_type': 'single_choice', 'options': opts, 'correct_answers': correctIndex < opts.length ? correctIndex : 0, 'points': pts, 'sort_order': sortOrd};
          } else if (qType == 'multi_select') {
            final opts = optionCtrls.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList();
            if (opts.length < 2) return;
            final correct = _multiCorrectIndices.where((i) => i < opts.length).toList()..sort();
            if (correct.isEmpty) return;
            payload = {'question': qText, 'question_type': 'multi_select', 'options': opts, 'correct_answers': correct, 'points': pts, 'sort_order': sortOrd};
          } else if (qType == 'true_false') {
            payload = {'question': qText, 'question_type': 'true_false', 'options': ['صح', 'خطأ'], 'correct_answers': tfAnswer, 'points': pts, 'sort_order': sortOrd};
          } else if (qType == 'fill_blank') {
            final ans = shortAnswerCtrl.text.trim(); if (ans.isEmpty) return;
            payload = {'question': qText, 'question_type': 'fill_blank', 'options': <String>[], 'correct_answers': ans, 'points': pts, 'sort_order': sortOrd};
          } else if (qType == 'short_answer') {
            final ans = shortAnswerCtrl.text.trim(); if (ans.isEmpty) return;
            payload = {'question': qText, 'question_type': 'short_answer', 'options': <String>[], 'correct_answers': ans, 'points': pts, 'sort_order': sortOrd};
          } else if (qType == 'matching') {
            final pairs = _matchPairs.where((p) => p.left.text.trim().isNotEmpty && p.right.text.trim().isNotEmpty).toList();
            if (pairs.length < 2) return;
            final opts = pairs.map((p) => {'l': p.left.text.trim(), 'r': p.right.text.trim()}).toList();
            // correct_answers maps each left index (0..n-1) to right index (0..n-1) — by construction 0→0,1→1
            final correct = <String, int>{};
            for (var i = 0; i < pairs.length; i++) correct[i.toString()] = i;
            payload = {'question': qText, 'question_type': 'matching', 'options': opts, 'correct_answers': correct, 'points': pts, 'sort_order': sortOrd};
          } else if (qType == 'ordering') {
            final opts = _orderCtrls.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList();
            if (opts.length < 2) return;
            // correct_answers is the array of indices [0,1,..n-1] representing entered order
            payload = {'question': qText, 'question_type': 'ordering', 'options': opts, 'correct_answers': List<int>.generate(opts.length, (i) => i), 'points': pts, 'sort_order': sortOrd};
          } else { return; }
          Navigator.pop(context, payload);
        }, child: const Text('حفظ السؤال')),
      ],
    );
  }
}

class _MatchPair {
  final TextEditingController left;
  final TextEditingController right;
  _MatchPair(this.left, this.right);
  void dispose() { left.dispose(); right.dispose(); }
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
  Map<String, int> attemptCounts = {};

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
      final counts = <String, int>{};
      for (final a in attemptsList) {
        final qid = a['quiz_id']?.toString() ?? '';
        if (qid.isNotEmpty) {
          map.putIfAbsent(qid, () => Map<String, dynamic>.from(a));
          counts[qid] = (counts[qid] ?? 0) + 1;
        }
      }

      if (!mounted) return;
      setState(() {
        quizzes = qRows;
        bestAttempts = map;
        attemptCounts = counts;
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
                    final maxAtt = (q['max_attempts'] as num?)?.toInt() ?? 1;
                    final usedAtt = attemptCounts[qid] ?? 0;
                    final locked = passed || usedAtt >= maxAtt;
                    final courseTitle =
                        ((q['courses'] as Map?)?['title'] ?? '').toString();
                    final timeLimit = (q['time_limit_minutes'] as num?)?.toInt() ?? 0;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: passed
                              ? Colors.green.shade50
                              : locked ? Colors.red.shade50 : LamhahColors.softBlue,
                          child: Icon(
                            passed ? Icons.check_circle : (locked ? Icons.lock : Icons.quiz),
                            color: passed ? Colors.green : (locked ? Colors.red : LamhahColors.navy),
                          ),
                        ),
                        title: Text(
                          q['title'].toString(),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '$courseTitle\nنسبة النجاح: ${q['pass_percentage']}%  •  محاولة $usedAtt/$maxAtt'
                          '${best != null ? '  •  أعلى درجة: ${best['score']}%' : ''}'
                          '${timeLimit > 0 ? '  •  ⏱$timeLimit د' : ''}',
                        ),
                        isThreeLine: true,
                        trailing: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: locked ? Colors.grey : LamhahColors.navy,
                          ),
                          onPressed: locked ? null : () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TakeQuizPage(quiz: q),
                              ),
                            );
                            loadData();
                          },
                          child: Text(passed ? 'ناجح ✓' : (locked ? 'مقفل' : (best == null ? 'ابدأ' : 'إعادة'))),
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

class _TakeQuizPageState extends State<TakeQuizPage> with WidgetsBindingObserver {
  bool loading = true;
  bool submitting = false;
  bool timedOut = false;
  bool started = false;      // user accepted disclaimer and started
  bool lockCheckLoading = true;
  bool lockedByLessons = false;
  int totalLessons = 0, completedLessons = 0;
  List<Map<String, dynamic>> questions = [];
  final Map<String, dynamic> answers = {};
  final Map<String, TextEditingController> _shortCtrls = {};
  Map<String, dynamic>? result;
  int _currentQIndex = 0;
  int _tabSwitches = 0;
  int _maxTabSwitches = 0;
  bool _autoSubmitOnTabSwitch = true;
  String? _sessionId;
  Duration _remaining = Duration.zero;
  Timer? _timer;
  Timer? _tick;
  int? _maxAttempts;
  int _attemptNumber = 0;
  bool _attemptsLocked = false;
  DateTime? _startedAt;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _tick?.cancel();
    for (final c in _shortCtrls.values) { c.dispose(); }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      if (started && result == null && !submitting && !timedOut) {
        _tabSwitches++;
        // Lamhah 2.0: the leaving event is recorded server-side (quiz_events).
        _recordEvent('tab_switch', {'count': _tabSwitches});
        // BUG-3 FIXED: Auto-submit if max tab switches exceeded and policy enabled
        if (_maxTabSwitches > 0 && _tabSwitches > _maxTabSwitches && _autoSubmitOnTabSwitch) {
          submitQuiz(autoSubmit: true);
          return;
        }
        if (mounted) setState(() {});
      }
    }
  }

  /// Server-side quiz event logging (never breaks the quiz flow on failure).
  Future<void> _recordEvent(String event, [Map<String, dynamic>? details]) async {
    final sid = _sessionId;
    if (sid == null || sid.isEmpty) return;
    try {
      await supabase.rpc('record_quiz_event',
          params: {'p_session_id': sid, 'p_event': event, 'p_details': details ?? {}});
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkLockAndLoadAttempts();
  }

  // _shuffleList removed in Lamhah 2.0 — question ordering is server-side now.

  Future<void> _checkLockAndLoadAttempts() async {
    try {
      final quizId = widget.quiz['id'].toString();
      final courseId = widget.quiz['course_id']?.toString();
      final uid = supabase.auth.currentUser!.id;

      // Check existing attempts
      final attemptRows = await supabase.from('quiz_attempts').select('id,score,passed').eq('quiz_id', quizId).order('submitted_at', ascending: false);
      _attemptNumber = (attemptRows as List).length;
      _maxAttempts = ((await supabase.from('quizzes').select('max_attempts').eq('id', quizId).maybeSingle()) as Map?)?['max_attempts'] as int? ?? 1;
      _attemptsLocked = _attemptNumber >= _maxAttempts!;

      // Check lesson completion for students
      if (courseId != null) {
        final course = await supabase.from('courses').select('instructor_id').eq('id', courseId).maybeSingle();
        final isInstructor = course?['instructor_id'] == uid;
        if (!isInstructor) {
          try {
            final totals = await supabase.rpc('check_course_ready_for_quiz', params: {'p_course_id': courseId});
            if (totals is Map) {
              totalLessons = (totals['total_lessons'] as num?)?.toInt() ?? 0;
              completedLessons = (totals['done_lessons'] as num?)?.toInt() ?? 0;
              lockedByLessons = completedLessons < totalLessons;
            }
          } catch (e) {
            debugPrint('course ready check err: $e');
          }
        }
      }
    } catch (e) {
      debugPrint('lock check err: $e');
    }
    if (mounted) setState(() => lockCheckLoading = false);
  }

  Future<void> _startQuiz() async {
    setState(() => loading = true);
    try {
      final quizId = widget.quiz['id'].toString();

      // Server-side start — MANDATORY since Lamhah 2.0:
      // enforces attempts/cooldown/lesson locks server-side and creates the
      // auditable session (question_order/options_order stay server-side).
      // The old silent fallback to a client-side flow was a cheat bypass.
      final s = await supabase.rpc('start_quiz_attempt', params: {'p_quiz_id': quizId});
      final sessionInfo = Map<String, dynamic>.from(s as Map);
      _sessionId = sessionInfo['session_id']?.toString();
      _maxTabSwitches = (sessionInfo['max_tab_switches'] as num?)?.toInt() ?? 0;
      _autoSubmitOnTabSwitch = sessionInfo['auto_submit_on_tab_switch'] != false;
      final quizMeta = Map<String, dynamic>.from(sessionInfo);

      // Questions are served BY the session: server-ordered, options
      // re-indexed, and no answer data is ever included.
      // Compatibility fallback: the get_quiz_attempt_questions RPC exists only
      // after the M2 quiz-integrity migration is applied to the database.
      // Until then (or if it errors for any reason) we load the SAME questions
      // directly with an explicit safe column list — the quiz_questions table
      // stores NO answer data (answers live in private.quiz_answer_keys and
      // grading always happens server-side inside submit_quiz_attempt), so
      // nothing is leaked to the client either way.
      List<Map<String, dynamic>> qList;
      try {
        final bundle = await supabase.rpc('get_quiz_attempt_questions',
            params: {'p_session_id': _sessionId});
        final bundleMap = Map<String, dynamic>.from(bundle as Map);
        final rows = (bundleMap['questions'] as List?) ?? [];
        qList = List<Map<String, dynamic>>.from(rows);
      } catch (_) {
        final rows = await supabase
            .from('quiz_questions')
            .select('id,question,question_type,options,points,sort_order')
            .eq('quiz_id', quizId)
            .order('sort_order', ascending: true);
        qList = List<Map<String, dynamic>>.from(rows);
      }

      for (final q in qList) {
        final qt = q['question_type']?.toString() ?? 'single_choice';
        if (qt == 'short_answer' || qt == 'fill_blank') {
          final qid = q['id'].toString();
          _shortCtrls.putIfAbsent(qid, () => TextEditingController());
        }
      }

      final timeLimit = (quizMeta['time_limit_minutes'] as num?)?.toInt() ?? 0;
      _startedAt = DateTime.now();
      if (timeLimit > 0) {
        _remaining = Duration(minutes: timeLimit);
        _timer = Timer.periodic(const Duration(seconds: 1), (t) {
          if (!mounted) { t.cancel(); return; }
          setState(() {
            _remaining = _remaining - const Duration(seconds: 1);
            if (_remaining.inSeconds <= 0) {
              t.cancel();
              timedOut = true;
              submitQuiz(autoSubmit: true);
            }
          });
        });
      }

      if (!mounted) return;
      setState(() {
        questions = qList;
        loading = false;
        started = true;
      });
    } catch (e) {
      debugPrint('quiz load err: $e');
      if (!mounted) return;
      setState(() => loading = false);
      final msg = e.toString();
      if (msg.contains('cooldown_active')) {
        showMessage(context, 'فترة انتظار بين المحاولات لم تنتهِ بعد — حاول لاحقاً', isError: true);
      } else if (msg.contains('max_attempts_reached')) {
        showMessage(context, 'انتهت محاولاتك المتاحة لهذا الاختبار', isError: true);
      } else if (msg.contains('prerequisite_lessons')) {
        showMessage(context, 'أكمل الدروس المطلوبة أولاً قبل بدء الاختبار', isError: true);
      } else if (msg.contains('not_enrolled')) {
        showMessage(context, 'يجب التسجيل في الدورة لبدء الاختبار', isError: true);
      } else {
        showMessage(context, 'تعذر تحميل أسئلة الاختبار: $msg', isError: true);
      }
    }
  }

  bool _isQuestionAnswered(Map<String,dynamic> q) {
    final qid = q['id'].toString();
    final qt = q['question_type']?.toString() ?? 'single_choice';
    if (qt == 'short_answer' || qt == 'fill_blank') {
      return (_shortCtrls[qid]?.text.trim().isNotEmpty ?? false);
    }
    if (qt == 'multi_select') {
      return answers[qid] is List && (answers[qid] as List).isNotEmpty;
    }
    if (qt == 'matching') {
      if (answers[qid] is! Map) return false;
      final opts = (q['options'] as List?) ?? [];
      final m = answers[qid] as Map;
      return m.length == opts.length && m.values.every((v) => v != null);
    }
    if (qt == 'ordering') {
      if (answers[qid] is! List) return false;
      final opts = (q['options'] as List?) ?? [];
      return (answers[qid] as List).length == opts.length;
    }
    return answers.containsKey(qid) && answers[qid] != null;
  }

  Future<bool> _handleBack() async {
    if (result != null || !started) {
      Navigator.pop(context, result);
      return true;
    }
    // If mid-quiz: auto-submit with what's answered
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('إنهاء الاختبار؟'),
      content: const Text('سيتم تسليم إجاباتك الحالية وإنهاء الاختبار. هل أنت متأكد؟'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('متابعة الاختبار')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('تسليم وخروج')),
      ],
    ));
    if (ok == true) {
      await submitQuiz(autoSubmit: true);
      return false;
    }
    return false;
  }

  Future<void> submitQuiz({bool autoSubmit = false}) async {
    _timer?.cancel();
    if (!autoSubmit) {
      for (final q in questions) {
        final qid = q['id'].toString();
        final qt = q['question_type']?.toString() ?? 'single_choice';
        // Sync text controllers into answers map
        if (qt == 'short_answer' || qt == 'fill_blank') {
          final txt = _shortCtrls[qid]?.text.trim() ?? '';
          answers[qid] = txt;
        }
        if (!_isQuestionAnswered(q)) {
          showMessage(context, 'يرجى الإجابة على جميع الأسئلة أولاً', isError: true); return;
        }
      }
    } else {
      for (final q in questions) {
        final qid = q['id'].toString();
        final qt = q['question_type']?.toString() ?? 'single_choice';
        if (qt == 'short_answer' || qt == 'fill_blank') {
          answers[qid] = _shortCtrls[qid]?.text.trim() ?? '';
        }
      }
    }
    // Strip shuffle order keys from answers payload (shuf_, matchR_, ord_)
    final cleanAnswers = <String, dynamic>{};
    answers.forEach((k, v) {
      if (!k.startsWith('shuf_') && !k.startsWith('matchR_') && !k.startsWith('ord_')) cleanAnswers[k] = v;
    });

    setState(() => submitting = true);
    try {
      final payload = jsonDecode(jsonEncode(cleanAnswers));
      final timeLimit = (widget.quiz['time_limit_minutes'] as num?)?.toInt() ?? 0;
      final timeTaken = _startedAt != null ? DateTime.now().difference(_startedAt!).inSeconds : (timeLimit > 0 ? timeLimit*60 - _remaining.inSeconds : null);
      final params = <String, dynamic>{
        'p_quiz_id': widget.quiz['id'].toString(),
        'p_answers': payload,
        'p_tab_switches': _tabSwitches,
        'p_time_taken_seconds': timeTaken,
      };
      // Lamhah 2.0: session is mandatory — the server computes elapsed time
      // from quiz_sessions.server_start and ignores client-supplied values.
      if (_sessionId != null) {
        params['p_session_id'] = _sessionId;
      }
      dynamic res;
      if (_sessionId == null || _sessionId!.isEmpty) {
        throw const PostgrestException(
            code: 'P0001', message: 'session_required: لا توجد جلسة اختبار صالحة');
      }
      res = await supabase.rpc('submit_quiz_attempt', params: params);

      if (!mounted) return;
      final resultMap = Map<String, dynamic>.from(res as Map);
      final violations = (resultMap['violations'] as List?) ?? [];
      setState(() { result = resultMap; _attemptsLocked = true; });
      if (violations.isNotEmpty && mounted) {
        showMessage(context, '⚠ سُجّلت مخالفات في هذه المحاولة (وقت/مغادرة) وسيتم عرضها للإدارة', isError: true);
      }
    } on PostgrestException catch (e) {
      _recordEvent('submit_failed', {'error': e.message});
      if (mounted) {
        final msg = e.message;
        if (msg.contains('استنفدت') || msg.contains('attempt') || msg.contains('محاولات')) {
          _attemptsLocked = true;
          showMessage(context, 'انتهت محاولاتك المتاحة لهذا الاختبار', isError: true);
        } else if (msg.contains('session_required') || msg.contains('session')) {
          showMessage(context, 'انتهت جلسة الاختبار — ابدأ المحاولة من جديد', isError: true);
        } else {
          showMessage(context, 'تعذر تسليم الاختبار: $msg', isError: true);
        }
      }
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر تسليم الاختبار: $e', isError: true);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Widget _buildAnswerWidget(Map<String,dynamic> q) {
    final qid = q['id'].toString();
    final qt = q['question_type']?.toString() ?? 'single_choice';
    final opts = (q['options'] as List?) ?? [];
    final key = 'shuf_$qid';

    // Helper: shuffled order for options-based questions
    List<int> getShuffledOrder() {
      if (!answers.containsKey(key) && opts.length > 1) {
        final o = List<int>.generate(opts.length, (i) => i)..shuffle(Random(q['id'].hashCode ^ 0xA5));
        answers[key] = o;
      }
      return (answers[key] as List<int>?) ?? List<int>.generate(opts.length, (i) => i);
    }

    if (qt == 'true_false') {
      return Row(children: [
        Expanded(child: RadioListTile<bool>(contentPadding: EdgeInsets.zero, value: true, groupValue: answers[qid] is bool ? answers[qid] : null, title: const Text('صح'), activeColor: Colors.green, onChanged: (val) => setState(() => answers[qid] = true))),
        Expanded(child: RadioListTile<bool>(contentPadding: EdgeInsets.zero, value: false, groupValue: answers[qid] is bool ? answers[qid] : null, title: const Text('خطأ'), activeColor: Colors.red, onChanged: (val) => setState(() => answers[qid] = false))),
      ]);
    }
    if (qt == 'short_answer' || qt == 'fill_blank') {
      final ctrl = _shortCtrls.putIfAbsent(qid, () => TextEditingController());
      final hint = qt == 'fill_blank' ? 'املأ الفراغ...' : 'اكتب إجابتك هنا...';
      return Padding(padding: const EdgeInsets.only(top: 4), child: TextField(controller: ctrl, maxLines: 2, decoration: appInput(hint, Icons.edit_rounded)));
    }
    if (qt == 'multi_select') {
      final selected = (answers[qid] as List?)?.cast<int>() ?? <int>[];
      answers[qid] = selected;
      final order = getShuffledOrder();
      return Column(children: order.map((origIdx) => CheckboxListTile(
        contentPadding: EdgeInsets.zero, value: selected.contains(origIdx), title: Text(opts[origIdx].toString()),
        onChanged: (val) => setState(() {
          if (val == true) { if (!selected.contains(origIdx)) selected.add(origIdx); } else { selected.remove(origIdx); }
        }),
      )).toList());
    }
    if (qt == 'matching') {
      // opts is a list of {"l": "...", "r": "..."} pairs
      final pairs = opts.map((o) => Map<String, dynamic>.from(o as Map)).toList();
      // Shuffle right-side labels for the student
      final rightKey = 'matchR_$qid';
      List<int> rightOrder;
      if (!answers.containsKey(rightKey) && pairs.length > 1) {
        rightOrder = List<int>.generate(pairs.length, (i) => i)..shuffle(Random(q['id'].hashCode ^ 0x3C));
        answers[rightKey] = rightOrder;
      } else {
        rightOrder = (answers[rightKey] as List<int>?) ?? List<int>.generate(pairs.length, (i) => i);
      }
      final matchMap = (answers[qid] as Map?) ?? <String, int>{};
      answers[qid] = matchMap;
      final rightLabels = rightOrder.map((i) => pairs[i]['r']?.toString() ?? '').toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('اختر من القائمة المنسدلة المطابقة الصحيحة لكل عنصر:', style: TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 8),
        ...List.generate(pairs.length, (i) {
          final leftText = pairs[i]['l']?.toString() ?? '';
          final currentMatch = matchMap[i.toString()];
          return Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
            Expanded(flex: 2, child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: LamhahColors.softBlue, borderRadius: BorderRadius.circular(8)),
              child: Text(leftText, style: const TextStyle(fontWeight: FontWeight.w600)))),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_back_rounded, size: 18, color: Colors.grey)),
            Expanded(flex: 2, child: DropdownButtonFormField<int>(
              value: currentMatch, decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                hintText: 'اختر',
                isDense: true,
              ),
              items: rightOrder.asMap().entries.map((e) => DropdownMenuItem(value: e.value, child: Text(rightLabels[e.key], style: const TextStyle(fontSize: 12)))).toList(),
              onChanged: (v) => setState(() { if (v != null) matchMap[i.toString()] = v; }),
            )),
          ]));
        }),
      ]);
    }
    if (qt == 'ordering') {
      // Items are draggable. answer is list of original indices in chosen order
      final ordKey = 'ord_$qid';
      if (!answers.containsKey(ordKey)) {
        final init = List<int>.generate(opts.length, (i) => i)..shuffle(Random(q['id'].hashCode ^ 0x7F));
        answers[ordKey] = init;
      }
      final order = List<int>.from(answers[ordKey] as List);
      answers[qid] = order;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('اسحب العناصر لإعادة ترتيبها بالتسلسل الصحيح (من الأعلى إلى الأسفل):', style: TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 8),
        ...List.generate(order.length, (pos) {
          final origIdx = order[pos];
          return LongPressDraggable<int>(
            data: origIdx,
            axis: Axis.vertical,
            feedback: Material(elevation: 4, child: Container(padding: const EdgeInsets.all(12), width: 300, decoration: BoxDecoration(color: LamhahColors.gold.withValues(alpha:0.9), borderRadius: BorderRadius.circular(8)),
              child: Text(opts[origIdx].toString(), style: const TextStyle(fontWeight: FontWeight.bold)))),
            childWhenDragging: Opacity(opacity: 0.3, child: _orderTile('', pos, Colors.grey.shade300)),
            child: DragTarget<int>(
              onWillAccept: (data) => data != null && data != origIdx,
              onAccept: (data) {
                setState(() {
                  final from = order.indexOf(data);
                  if (from == -1) return;
                  order.removeAt(from);
                  order.insert(pos, data);
                  answers[ordKey] = List<int>.from(order);
                  answers[qid] = List<int>.from(order);
                });
              },
              builder: (ctx, cand, _) => _orderTile(opts[origIdx].toString(), pos, cand.isNotEmpty ? const Color(0xFFFBF0D0) : Colors.white),
            ),
          );
        }),
      ]);
    }
    // single_choice (default)
    final order = getShuffledOrder();
    return Column(children: order.map((origIdx) => RadioListTile<int>(
      contentPadding: EdgeInsets.zero, value: origIdx, groupValue: answers[qid] is int ? answers[qid] : null, title: Text(opts[origIdx].toString()),
      onChanged: (val) { if (val != null) setState(() => answers[qid] = val); },
    )).toList());
  }

  Widget _orderTile(String text, int position, Color bg) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: bg, border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        CircleAvatar(radius: 12, backgroundColor: LamhahColors.navy, child: Text('${position + 1}', style: const TextStyle(color: Colors.white, fontSize: 11))),
        const SizedBox(width: 10),
        Icon(Icons.drag_indicator_rounded, color: Colors.grey.shade500, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
      ]),
    );
  }

  Widget _buildQuestionCard(Map<String,dynamic> q, int idx) {
    final qt = q['question_type']?.toString() ?? 'single_choice';
    final typeLabel = switch(qt) {
      'true_false' => ' (صح/خطأ)',
      'short_answer' => ' (إجابة قصيرة)',
      'fill_blank' => ' (املأ الفراغ)',
      'multi_select' => ' (اختيار متعدد)',
      'matching' => ' (مطابقة/توصيل)',
      'ordering' => ' (ترتيب)',
      _ => ' (اختيار من متعدد)'
    };
    return Card(margin: const EdgeInsets.only(bottom: 14), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('س${idx + 1}: ${q['question']}$typeLabel • ${q['points']} درجة', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      const SizedBox(height: 8),
      _buildAnswerWidget(q),
    ])));
  }

  String _fmtDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2,'0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2,'0');
    if (d.inHours > 0) return '${d.inHours}:$m:$s';
    return '$m:$s';
  }

  // Disclaimer/start card before starting the quiz
  Widget _buildDisclaimer() {
    return Center(child: Padding(padding: const EdgeInsets.all(20), child: SingleChildScrollView(child: Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)), elevation: 8, child: Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(colors: [Color(0xFF1E3A8A), Color(0xFF4F46E5)], begin: Alignment.topRight, end: Alignment.bottomLeft)),
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Center(child: Icon(Icons.quiz_rounded, color: LamhahColors.gold, size: 72)),
        const SizedBox(height: 12),
        Text(widget.quiz['title']?.toString() ?? 'اختبار', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 18),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
          Text('📜 تعليمات الاختبار:', style: TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.bold, fontSize: 14)),
          SizedBox(height: 10),
          Text('• عدد المحاولات المسموح بها: محاولة واحدة فقط', style: TextStyle(color: Colors.white, fontSize: 13, height: 1.7)),
          Text('• في حالة الخروج من الاختبار لأي سبب سيتم تسليم ما تمت إجابته تلقائياً', style: TextStyle(color: Colors.white, fontSize: 13, height: 1.7)),
          Text('• لا يمكنك فتح تطبيقات أخرى أو تبديل الصفحة أثناء الاختبار', style: TextStyle(color: Colors.white, fontSize: 13, height: 1.7)),
          Text('• تأكد من مراجعة جميع الدروس قبل البدء', style: TextStyle(color: Colors.white, fontSize: 13, height: 1.7)),
          Text('• بعد إرسال الإجابات لا يمكن إعادة الاختبار', style: TextStyle(color: Colors.white, fontSize: 13, height: 1.7)),
        ])),
        const SizedBox(height: 18),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: LamhahColors.gold, foregroundColor: LamhahColors.navy, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          onPressed: _startQuiz,
          child: const Text('ابدأ الاختبار الآن', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        const SizedBox(height: 10),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('العودة للخلف', style: TextStyle(color: Colors.white70))),
      ]),
    )))));
  }

  @override
  Widget build(BuildContext context) {
    final onePage = widget.quiz['one_question_per_page'] == true;
    final timeLimit = (widget.quiz['time_limit_minutes'] as num?)?.toInt() ?? 0;

    return WillPopScope(
      onWillPop: _handleBack,
      child: Scaffold(
        appBar: started && result == null && !timedOut
          ? AppBar(
              title: Text(widget.quiz['title'].toString()),
              automaticallyImplyLeading: false,
              leading: IconButton(icon: const Icon(Icons.close), onPressed: _handleBack),
              bottom: (timeLimit > 0) ? PreferredSize(preferredSize: const Size.fromHeight(4), child: LinearProgressIndicator(
                value: _remaining.inSeconds / (timeLimit*60),
                minHeight: 4,
                backgroundColor: Colors.grey.shade300,
                valueColor: AlwaysStoppedAnimation<Color>(_remaining.inMinutes < 1 ? Colors.red : LamhahColors.gold),
              )) : null,
            )
          : AppBar(title: Text(widget.quiz['title'].toString())),
        body: lockCheckLoading
          ? const Center(child: CircularProgressIndicator())
          : lockedByLessons && result == null
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Card(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.menu_book_rounded, size: 64, color: Colors.orange),
                const SizedBox(height: 14),
                const Text('أكمل الدروس أولاً', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                const SizedBox(height: 10),
                Text('يجب إكمال جميع دروس الدورة قبل فتح الاختبار.\nالمكتمل: $completedLessons من $totalLessons درس', textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton(style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy), onPressed: () => Navigator.pop(context), child: const Text('العودة')),
              ])))))
          : _attemptsLocked && result == null
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Card(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.lock_clock_rounded, size: 64, color: Colors.redAccent),
                const SizedBox(height: 14),
                const Text('انتهت المحاولات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                const SizedBox(height: 10),
                Text('لقد استخدمت جميع محاولاتك ($_maxAttempts) لهذا الاختبار. لا يمكن إعادة المحاولة.', textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton(style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy), onPressed: () => Navigator.pop(context), child: const Text('العودة')),
              ])))))
          : !started
            ? _buildDisclaimer()
            : loading
              ? const Center(child: CircularProgressIndicator())
              : result != null
                ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Card(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(result!['passed']==true ? Icons.emoji_events_rounded : Icons.sentiment_dissatisfied_rounded, size: 64, color: result!['passed']==true ? Colors.green : Colors.orange),
                    const SizedBox(height: 14),
                    Text(result!['passed']==true ? 'تهانينا! لقد اجتزت الاختبار بنجاح' : (timedOut ? 'انتهى الوقت!' : 'لم تحقق نسبة النجاح المطلوبة'),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    Text('نتيجتك: ${result!['score']}% (المطلوب: ${result!['pass_percentage']}%)', style: const TextStyle(fontSize: 17)),
                    if (result!['attempt_number'] != null) Padding(padding: const EdgeInsets.only(top:6), child: Text('المحاولة ${result!['attempt_number']} من ${result!['max_attempts'] ?? _maxAttempts}', style: const TextStyle(fontSize: 13, color: Colors.black54))),
                    if (_tabSwitches > 0) Padding(padding: const EdgeInsets.only(top:6), child: Text('عدد مرات مغادرة الاختبار: $_tabSwitches', style: const TextStyle(fontSize: 12, color: Colors.orange))),
                    const SizedBox(height: 20),
                    FilledButton(style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy), onPressed: () => Navigator.pop(context, result), child: const Text('العودة')),
                  ])))))
                : Column(children: [
                    Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), color: LamhahColors.softBlue, child: Row(children: [
                      if (timeLimit > 0) ...[
                        Icon(Icons.timer_outlined, color: _remaining.inMinutes < 1 ? Colors.red : LamhahColors.navy, size: 20),
                        const SizedBox(width: 6),
                        Text(_fmtDuration(_remaining), style: TextStyle(fontWeight: FontWeight.bold, color: _remaining.inMinutes < 1 ? Colors.red : LamhahColors.navy, fontSize: 16)),
                      ],
                      const Spacer(),
                      Text('المحاولة ${_attemptNumber + 1} من $_maxAttempts', style: const TextStyle(fontSize: 12, color: Colors.black87)),
                    ])),
                    if (_tabSwitches > 0) Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), color: Colors.orange.shade100, child: Row(children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text('تنبيه: تم تسجيل $_tabSwitches مغادرة للاختبار. يتم حفظ ذلك في سجل المحاولة.', style: const TextStyle(fontSize: 12, color: Colors.black87))),
                    ])),
                    Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
                      if (questions.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد أسئلة مضافة في هذا الاختبار.')))),
                      if (onePage && questions.isNotEmpty) ...[
                        _buildQuestionCard(questions[_currentQIndex], _currentQIndex),
                        Row(children: [
                          if (_currentQIndex > 0) Expanded(child: OutlinedButton(onPressed: () => setState(() => _currentQIndex--), child: const Text('السؤال السابق'))),
                          const SizedBox(width: 10),
                          if (_currentQIndex < questions.length - 1)
                            Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                              onPressed: () {
                                if (!_isQuestionAnswered(questions[_currentQIndex])) {
                                  showMessage(context, 'يرجى الإجابة على السؤال أولاً', isError: true);
                                  return;
                                }
                                setState(() => _currentQIndex++);
                              },
                              child: const Text('السؤال التالي')))
                          else
                            Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: LamhahColors.gold, foregroundColor: LamhahColors.navy),
                              onPressed: submitting ? null : () {
                                if (!_isQuestionAnswered(questions[_currentQIndex])) {
                                  showMessage(context, 'يرجى الإجابة على السؤال أولاً', isError: true);
                                  return;
                                }
                                submitQuiz();
                              },
                              child: Text(submitting ? 'جاري التسليم...' : 'إرسال الإجابات'))),
                        ]),
                      ] else ...[
                        ...questions.asMap().entries.map((entry) => _buildQuestionCard(entry.value, entry.key)),
                        if (questions.isNotEmpty) SizedBox(height: 52, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                          onPressed: submitting ? null : () => submitQuiz(),
                          child: Text(submitting ? 'جاري التصحيح وحفظ النتيجة...' : (timedOut ? 'انتهى الوقت - جاري التسليم تلقائياً' : 'إرسال الإجابات وعرض النتيجة')))),
                      ],
                    ])),
                  ]),
      ),
    );
  }
}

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
