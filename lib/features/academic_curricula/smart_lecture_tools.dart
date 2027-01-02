import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'college_luxury_extras.dart';

/// Extracts Arabic ordinal section headings (أولاً..العشرون) from lecture text.
List<String> extractLectureHeadings(String raw) {
  final re = RegExp(
    r'^(أولاً|ثانياً|ثالثاً|رابعاً|خامساً|سادساً|سابعاً|ثامناً|تاسعاً|عاشراً|الحادي عشر|الثاني عشر|الثالث عشر|الرابع عشر|الخامس عشر|السادس عشر|السابع عشر|الثامن عشر|التاسع عشر|العشرون)\s*:.*$',
    multiLine: true,
  );
  return re
      .allMatches(raw.replaceAll('**', ''))
      .map((m) => m.group(0)!.trim())
      .toList();
}

/// Automatically extracts English-Arabic medical term pairs from pasted lecture text
/// for interactive Flashcards (supports `Term: معنى` and inline `Superior علوي ...`).
List<Map<String, String>> extractMedicalFlashcards(String raw) {
  final cleaned = raw.replaceAll('**', '');
  final results = <Map<String, String>>[];
  final seen = <String>{};

  // 1) Line pattern: `English Term: Arabic meaning`
  final colonRe = RegExp(
    r'^([A-Za-z][A-Za-z\s\-/()]{1,42})\s*[:\-–]\s*([\u0600-\u06FF].{2,90})$',
    multiLine: true,
  );
  for (final m in colonRe.allMatches(cleaned)) {
    final en = m.group(1)!.trim();
    final ar = m.group(2)!.trim();
    final key = en.toLowerCase();
    if (seen.add(key)) {
      results.add({'en': en, 'ar': ar});
    }
  }

  // 2) Inline table pattern: `Superior علوي Inferior سفلي ...`
  final inlineRe = RegExp(
    r'([A-Z][a-zA-Z]+(?:\s+[A-Z][a-zA-Z]+)?)\s+([\u0600-\u06FF][\u0600-\u06FF\s]{1,28}?)(?=\s+[A-Z][a-zA-Z]+|\n|$)',
  );
  for (final line in cleaned.split('\n')) {
    if (line.contains('المصطلح') && line.contains('المعنى')) {
      for (final m in inlineRe.allMatches(line)) {
        final en = m.group(1)!.trim();
        final ar = m.group(2)!.trim();
        final key = en.toLowerCase();
        if (en.length >= 3 && ar.length >= 2 && seen.add(key)) {
          results.add({'en': en, 'ar': ar});
        }
      }
    }
  }
  return results;
}

/// Automatically extracts embedded MCQ questions (`1. ... A. ... B. ... C. ... D. ...`)
/// from pasted lecture text into interactive quiz items!
List<Map<String, dynamic>> extractEmbeddedMcqs(String raw) {
  final cleaned = raw.replaceAll('**', '').replaceAll('\r\n', '\n');
  final results = <Map<String, dynamic>>[];
  final qRe = RegExp(
    r'(?:^|\n)\s*(\d+)\.\s*([^\n]+)\n+\s*A\.\s*([^\n]+)\n\s*B\.\s*([^\n]+)\n\s*C\.\s*([^\n]+)\n\s*D\.\s*([^\n]+)',
  );
  for (final m in qRe.allMatches(cleaned)) {
    final qText = m.group(2)!.trim();
    final opts = [
      m.group(3)!.trim(),
      m.group(4)!.trim(),
      m.group(5)!.trim(),
      m.group(6)!.trim(),
    ];
    results.add({'question': qText, 'options': opts});
  }
  return results;
}

/// Interactive Embedded Self-Assessment Quiz Dialog for pasted lecture MCQs.
Future<void> showEmbeddedQuizDialog(
  BuildContext context,
  String unitTitle,
  List<Map<String, dynamic>> questions,
) async {
  if (questions.isEmpty) return;
  int idx = 0;
  final answers = <int, int>{};
  bool finished = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        final q = questions[idx];
        final opts = (q['options'] as List).cast<String>();
        final picked = answers[idx];

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFD4AF37), width: 1.6),
              ),
              child: finished
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified_rounded,
                            color: Color(0xFF059669), size: 52),
                        const SizedBox(height: 10),
                        const Text(
                          'أحسنت! أتممت الاختبار التقويمي للوحدة',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: Color(0xFF071327),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'أجبت على ${answers.length} من ${questions.length} سؤالاً تفاعلياً من نص المحاضرة.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 12.5, color: Color(0xFF475569)),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF071327),
                              foregroundColor: const Color(0xFFF3E5AB),
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('إغلاق',
                                style: TextStyle(fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.quiz_rounded,
                                color: Color(0xFF071327)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'الاختبار التقويمي (${idx + 1} / ${questions.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14.5,
                                  color: Color(0xFF071327),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                        LinearProgressIndicator(
                          value: (idx + 1) / questions.length,
                          backgroundColor: const Color(0xFFE2E8F0),
                          color: const Color(0xFFD4AF37),
                          minHeight: 5,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          q['question'].toString(),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14.5,
                            color: Color(0xFF071327),
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(opts.length, (i) {
                          final sel = picked == i;
                          return InkWell(
                            onTap: () => setS(() => answers[idx] = i),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: sel
                                    ? const Color(0xFF071327)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: sel
                                      ? const Color(0xFFD4AF37)
                                      : const Color(0xFFE2E8F0),
                                  width: sel ? 1.6 : 1,
                                ),
                              ),
                              child: Text(
                                opts[i],
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: sel
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (idx > 0)
                              OutlinedButton(
                                onPressed: () => setS(() => idx--),
                                child: const Text('السابق'),
                              ),
                            const Spacer(),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF071327),
                                foregroundColor: const Color(0xFFF3E5AB),
                              ),
                              onPressed: picked == null
                                  ? null
                                  : () {
                                      if (idx < questions.length - 1) {
                                        setS(() => idx++);
                                      } else {
                                        setS(() => finished = true);
                                      }
                                    },
                              child: Text(
                                idx < questions.length - 1
                                    ? 'السؤال التالي'
                                    : 'إنهاء الاختبار',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    ),
  );
}

/// Interactive Royal Medical Flashcards Deck Dialog.
Future<void> showMedicalFlashcardsDialog(
  BuildContext context,
  String unitTitle,
  List<Map<String, String>> cards,
) async {
  if (cards.isEmpty) return;
  int index = 0;
  bool flipped = false;
  int known = 0;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        final card = cards[index];
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFD4AF37), width: 1.6),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.style_rounded,
                          color: Color(0xFF0A1931)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'بطاقات الحفظ الذكية (${index + 1} / ${cards.length})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: Color(0xFF0A1931),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: (index + 1) / cards.length,
                    backgroundColor: const Color(0xFFE2E8F0),
                    color: const Color(0xFFD4AF37),
                    minHeight: 5,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => setS(() => flipped = !flipped),
                    borderRadius: BorderRadius.circular(20),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 165),
                      padding: const EdgeInsets.all(22),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: flipped
                              ? const [Color(0xFF065F46), Color(0xFF059669)]
                              : const [Color(0xFF071327), Color(0xFF173B6C)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFD4AF37),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            flipped ? 'المعنى بالعربية' : 'المصطلح الطبي (اضغط للقلب)',
                            style: const TextStyle(
                              color: Color(0xFFF3E5AB),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            flipped ? card['ar']! : card['en']!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: index > 0
                              ? () => setS(() {
                                    index--;
                                    flipped = false;
                                  })
                              : null,
                          icon: const Icon(Icons.chevron_right_rounded),
                          label: const Text('السابق'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0A1931),
                            foregroundColor: const Color(0xFFF3E5AB),
                          ),
                          onPressed: () {
                            if (index < cards.length - 1) {
                              setS(() {
                                known++;
                                index++;
                                flipped = false;
                              });
                            } else {
                              Navigator.pop(ctx);
                            }
                          },
                          icon: const Icon(Icons.check_circle_rounded, size: 18),
                          label: Text(
                            index < cards.length - 1 ? 'أعرفها • التالي' : 'إنهاء ($known)',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Interactive Smart Lecture Action Bar: TOC + Flashcards + Mark Unit Complete.
class SmartLectureActionBar extends StatefulWidget {
  final String subjectId;
  final String unitId;
  final String unitTitle;
  final String rawContent;
  final bool initiallyCompleted;
  final ValueChanged<bool>? onCompletionChanged;

  const SmartLectureActionBar({
    super.key,
    required this.subjectId,
    required this.unitId,
    required this.unitTitle,
    required this.rawContent,
    this.initiallyCompleted = false,
    this.onCompletionChanged,
  });

  @override
  State<SmartLectureActionBar> createState() => _SmartLectureActionBarState();
}

class _SmartLectureActionBarState extends State<SmartLectureActionBar> {
  late bool _completed;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _completed = widget.initiallyCompleted;
    _loadCompletionState();
  }

  Future<void> _loadCompletionState() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final row = await Supabase.instance.client
          .from('academic_student_unit_progress')
          .select('id')
          .eq('user_id', uid)
          .eq('unit_id', widget.unitId)
          .maybeSingle();
      if (mounted && row != null) {
        setState(() => _completed = true);
      }
    } catch (_) {}
  }

  Future<void> _toggleComplete() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تسجيل الدخول لحفظ تقدمك')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final client = Supabase.instance.client;
      if (_completed) {
        await client
            .from('academic_student_unit_progress')
            .delete()
            .eq('user_id', uid)
            .eq('unit_id', widget.unitId);
        _completed = false;
      } else {
        await client.from('academic_student_unit_progress').upsert(
          {
            'user_id': uid,
            'subject_id': widget.subjectId,
            'unit_id': widget.unitId,
          },
          onConflict: 'user_id,unit_id',
        );
        _completed = true;
      }
      widget.onCompletionChanged?.call(_completed);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: _completed
                ? const Color(0xFF059669)
                : const Color(0xFF475569),
            content: Text(_completed
                ? 'تم تسجيل إتمام الوحدة في سجلك الأكاديمي ✅'
                : 'تم إلغاء تحديد الوحدة كمكتملة'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حفظ حالة الوحدة: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final headings = extractLectureHeadings(widget.rawContent);
    final flashcards = extractMedicalFlashcards(widget.rawContent);
    final embeddedMcqs = extractEmbeddedMcqs(widget.rawContent);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (embeddedMcqs.isNotEmpty)
          ActionChip(
            avatar: const Icon(Icons.quiz_rounded,
                size: 16, color: Color(0xFF312E81)),
            label: Text('اختبر نفسك (${embeddedMcqs.length} سؤال)',
                style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                    color: Color(0xFF312E81))),
            backgroundColor: const Color(0xFFEEF2FF),
            onPressed: () => showEmbeddedQuizDialog(
              context,
              widget.unitTitle,
              embeddedMcqs,
            ),
          ),
        if (headings.isNotEmpty)
          ActionChip(
            avatar: const Icon(Icons.list_alt_rounded,
                size: 16, color: Color(0xFF0A1931)),
            label: Text('فهرس المحاضرة (${headings.length})',
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                    color: Color(0xFF0A1931))),
            backgroundColor: const Color(0xFFF1F5F9),
            onPressed: () {
              showModalBottomSheet<void>(
                context: context,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                ),
                builder: (ctx) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: headings.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) => ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 13,
                        backgroundColor: const Color(0xFF0A1931),
                        child: Text('${i + 1}',
                            style: const TextStyle(
                                color: Color(0xFFF3E5AB),
                                fontSize: 11,
                                fontWeight: FontWeight.w900)),
                      ),
                      title: Text(headings[i],
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 13)),
                      onTap: () => Navigator.pop(ctx),
                    ),
                  ),
                ),
              );
            },
          ),
        if (flashcards.isNotEmpty)
          ActionChip(
            avatar: const Icon(Icons.style_rounded,
                size: 16, color: Color(0xFF92400E)),
            label: Text('بطاقات الحفظ (${flashcards.length})',
                style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                    color: Color(0xFF92400E))),
            backgroundColor: const Color(0xFFFFFBEB),
            onPressed: () => showMedicalFlashcardsDialog(
              context,
              widget.unitTitle,
              flashcards,
            ),
          ),
        ActionChip(
          avatar: const Icon(Icons.edit_note_rounded,
              size: 16, color: Color(0xFF1D4ED8)),
          label: const Text('ملاحظاتي',
              style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 11.5,
                  color: Color(0xFF1D4ED8))),
          backgroundColor: const Color(0xFFEFF6FF),
          onPressed: () => showUnitPersonalNoteDialog(
            context: context,
            subjectId: widget.subjectId,
            unitId: widget.unitId,
            unitTitle: widget.unitTitle,
          ),
        ),
        ActionChip(
          avatar: _saving
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(
                  _completed
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 16,
                  color: _completed
                      ? const Color(0xFF059669)
                      : const Color(0xFF475569),
                ),
          label: Text(
            _completed ? 'تم إتمام الوحدة ✅' : 'تحديد كمكتملة',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 11.5,
              color: _completed
                  ? const Color(0xFF065F46)
                  : const Color(0xFF334155),
            ),
          ),
          backgroundColor:
              _completed ? const Color(0xFFECFDF5) : const Color(0xFFF8FAFC),
          onPressed: _saving ? null : _toggleComplete,
        ),
      ],
    );
  }
}
