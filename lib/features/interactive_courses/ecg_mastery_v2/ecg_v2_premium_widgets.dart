// ============================================================================
// LAMHAH ROYAL LUXURY — ECG MASTERY V2 PREMIUM PRESENTATION LAYER
// Visual-only components. Data sources are NOT modified here.
// Palette: #07162B, #0F2A43, #173B5E, #D4AF37, #F5D76E, #FFFFFF, #F5F7FA
// Card colors: navy, gold, medical blue, dark green, mauve, white-gold.
// ============================================================================
import 'package:flutter/material.dart';
import 'ecg_v2_models.dart';

class EcgV2Palette {
  static const Color midnight = Color(0xFF07162B);
  static const Color navy = Color(0xFF0F2A43);
  static const Color royalBlue = Color(0xFF173B5E);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldBright = Color(0xFFF5D76E);
  static const Color white = Color(0xFFFFFFFF);
  static const Color mist = Color(0xFFF5F7FA);
  static const Color medicalBlue = Color(0xFF1F5C8B);
  static const Color darkGreen = Color(0xFF14532D);
  static const Color mauve = Color(0xFF6B3F5E);
  static const Color whiteGold = Color(0xFFFFF8E1);
  static const Color ink = Color(0xFF1E293B);
}

// Section card accents, cycled in order.
const List<Color> _sectionAccents = [
  EcgV2Palette.navy,
  EcgV2Palette.medicalBlue,
  EcgV2Palette.darkGreen,
  EcgV2Palette.mauve,
  EcgV2Palette.royalBlue,
  EcgV2Palette.gold,
];

String _stripLoose(String s) =>
    s.replaceAll('**', '').replaceAll('__', '').replaceAll('`', '');

/// Splits inline `**bold**` markers into styled spans and removes every marker.
/// No text is dropped: only the Markdown delimiters are removed.
List<InlineSpan> ecgV2InlineSpans(String text, TextStyle base) {
  final spans = <InlineSpan>[];
  final bold = RegExp(r'\*\*(.+?)\*\*');
  var cursor = 0;
  for (final m in bold.allMatches(text)) {
    if (m.start > cursor) {
      spans.add(TextSpan(text: _stripLoose(text.substring(cursor, m.start)), style: base));
    }
    spans.add(TextSpan(
      text: m.group(1),
      style: base.copyWith(fontWeight: FontWeight.w900, color: EcgV2Palette.midnight),
    ));
    cursor = m.end;
  }
  if (cursor < text.length) {
    spans.add(TextSpan(text: _stripLoose(text.substring(cursor)), style: base));
  }
  return spans;
}

class _MdSection {
  final String? title;
  final List<Widget> widgets = [];
  _MdSection(this.title);
}

/// Converts lesson Markdown into premium widgets. Each `##` heading becomes a
/// colored section card; real Markdown tables become premium tables; no raw
/// markers (##, **, >, |, -) are shown and no text is dropped.
List<Widget> ecgV2MarkdownToWidgets(String markdown) {
  final sections = <_MdSection>[];
  var cur = _MdSection(null);
  final lines = markdown.replaceAll('\r\n', '\n').split('\n');
  final body = TextStyle(
    color: EcgV2Palette.ink,
    fontSize: 15,
    height: 1.9,
    fontWeight: FontWeight.w500,
  );

  var paragraph = <String>[];
  var tableRows = <List<String>>[];

  void flushParagraph() {
    if (paragraph.isEmpty) return;
    final text = paragraph.join(' ').trim();
    paragraph = [];
    if (text.isEmpty) return;
    cur.widgets.add(Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RichText(
        textDirection: TextDirection.rtl,
        text: TextSpan(children: ecgV2InlineSpans(text, body)),
      ),
    ));
  }

  void flushTable() {
    if (tableRows.isEmpty) return;
    final headers = tableRows.first.map(_stripLoose).toList();
    final rows = tableRows.skip(1).map((r) => r.map(_stripLoose).toList()).toList();
    tableRows = [];
    if (headers.isEmpty) return;
    cur.widgets.add(Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: PremiumComparisonTable(headers: headers, rows: rows),
    ));
  }

  List<String> cells(String t) {
    var s = t;
    if (s.startsWith('|')) s = s.substring(1);
    if (s.endsWith('|')) s = s.substring(0, s.length - 1);
    return s.split('|').map((c) => c.trim()).toList();
  }

  for (final raw in lines) {
    final t = raw.trim();

    if (t.startsWith('|')) {
      flushParagraph();
      // Separator row like |---|:---:| is structural only.
      if (RegExp(r'^\|?\s*:?-{2,}').hasMatch(t)) continue;
      tableRows.add(cells(t));
      continue;
    }
    flushTable();

    if (t.isEmpty) {
      flushParagraph();
      continue;
    }
    if (t.startsWith('## ') || t.startsWith('# ')) {
      flushParagraph();
      sections.add(cur);
      cur = _MdSection(t.replaceFirst(RegExp(r'^#{1,2}\s*'), ''));
    } else if (t.startsWith('### ')) {
      flushParagraph();
      cur.widgets.add(_subheading(t.substring(4)));
    } else if (RegExp(r'^[-*•]\s+').hasMatch(t)) {
      flushParagraph();
      cur.widgets.add(_bullet(t.replaceFirst(RegExp(r'^[-*•]\s+'), ''), body));
    } else if (RegExp(r'^\d+[.)]\s+').hasMatch(t)) {
      flushParagraph();
      final numStr = RegExp(r'^\d+').firstMatch(t)!.group(0)!;
      cur.widgets.add(_bullet(t.replaceFirst(RegExp(r'^\d+[.)]\s+'), ''), body, marker: '$numStr.'));
    } else if (t.startsWith('>')) {
      flushParagraph();
      cur.widgets.add(_callout(t.replaceFirst(RegExp(r'^>\s?'), ''), body));
    } else {
      paragraph.add(t);
    }
  }
  flushParagraph();
  flushTable();
  sections.add(cur);

  final out = <Widget>[];
  var colorIdx = 0;
  for (final s in sections) {
    if (s.widgets.isEmpty) continue;
    if (s.title == null) {
      out.add(_sectionCard('نظرة عامة على الدرس', s.widgets, EcgV2Palette.royalBlue));
      continue;
    }
    final numMatch = RegExp(r'^(\d+)[.)]?\s+').firstMatch(s.title!);
    final title = numMatch == null ? s.title! : s.title!.substring(numMatch.group(0)!.length);
    out.add(_sectionCard(
      _stripLoose(title),
      s.widgets,
      _sectionAccents[colorIdx % _sectionAccents.length],
      number: numMatch?.group(1),
    ));
    colorIdx++;
  }
  return out;
}

Widget _sectionCard(String title, List<Widget> children, Color accent, {String? number}) {
  final onAccent = accent == EcgV2Palette.gold ? EcgV2Palette.midnight : EcgV2Palette.white;
  return Container(
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
      color: EcgV2Palette.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: accent.withValues(alpha: 0.35)),
      boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.12), blurRadius: 14, offset: const Offset(0, 6))],
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [accent, accent.withValues(alpha: 0.82)],
            ),
          ),
          child: Row(
            children: [
              if (number != null) ...[
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: EcgV2Palette.goldBright, shape: BoxShape.circle),
                  child: Text(number,
                      style: const TextStyle(color: EcgV2Palette.midnight, fontWeight: FontWeight.w900, fontSize: 13)),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  title,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(color: onAccent, fontWeight: FontWeight.w900, fontSize: 16, height: 1.45),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ],
    ),
  );
}

Widget _subheading(String text) {
  return Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 8),
    child: Row(
      children: [
        Container(width: 4, height: 18, color: EcgV2Palette.gold),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _stripLoose(text),
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: EcgV2Palette.navy, fontWeight: FontWeight.w900, fontSize: 14.5, height: 1.5),
          ),
        ),
      ],
    ),
  );
}

Widget _bullet(String text, TextStyle body, {String marker = '◆'}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8, right: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(marker, style: const TextStyle(color: EcgV2Palette.gold, fontWeight: FontWeight.w900, fontSize: 13)),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            textDirection: TextDirection.rtl,
            text: TextSpan(children: ecgV2InlineSpans(text, body)),
          ),
        ),
      ],
    ),
  );
}

Widget _callout(String text, TextStyle body) {
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [EcgV2Palette.whiteGold, Color(0xFFFFFFFF)],
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: EcgV2Palette.gold.withValues(alpha: 0.6)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('✦ ', style: TextStyle(color: EcgV2Palette.gold, fontWeight: FontWeight.w900)),
        Expanded(
          child: RichText(
            textDirection: TextDirection.rtl,
            text: TextSpan(children: ecgV2InlineSpans(text, body.copyWith(color: EcgV2Palette.navy, fontSize: 14))),
          ),
        ),
      ],
    ),
  );
}

// ============================================================================
// PREMIUM COMPONENTS
// ============================================================================

class PremiumLessonHeader extends StatelessWidget {
  final int lessonNumber;
  final String title;
  final String summary;
  const PremiumLessonHeader({super.key, required this.lessonNumber, required this.title, required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [EcgV2Palette.midnight, EcgV2Palette.navy, EcgV2Palette.royalBlue],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: EcgV2Palette.gold, width: 1.2),
        boxShadow: [BoxShadow(color: EcgV2Palette.midnight.withValues(alpha: 0.25), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: EcgV2Palette.gold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'الدرس $lessonNumber',
              style: const TextStyle(color: EcgV2Palette.goldBright, fontWeight: FontWeight.w900, fontSize: 12),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.right,
            style: const TextStyle(color: EcgV2Palette.white, fontWeight: FontWeight.w900, fontSize: 19, height: 1.5),
          ),
          if (summary.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _stripLoose(summary),
              textAlign: TextAlign.right,
              style: TextStyle(color: EcgV2Palette.white.withValues(alpha: 0.85), fontSize: 13.5, height: 1.7),
            ),
          ],
        ],
      ),
    );
  }
}

class PremiumLessonSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const PremiumLessonSection({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return _sectionCard(title, children, EcgV2Palette.navy);
  }
}

class PremiumScientificCard extends StatelessWidget {
  final List<Widget> children;
  const PremiumScientificCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) => _tintedCard(EcgV2Palette.royalBlue, EcgV2Palette.medicalBlue, children);
}

class PremiumClinicalCard extends StatelessWidget {
  final String text;
  const PremiumClinicalCard({super.key, required this.text});

  @override
  Widget build(BuildContext context) => _tintedCard(EcgV2Palette.whiteGold, EcgV2Palette.gold, [
        Text(
          _stripLoose(text),
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: EcgV2Palette.navy, fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.7),
        ),
      ]);
}

class PremiumWarningCard extends StatelessWidget {
  final String text;
  const PremiumWarningCard({super.key, required this.text});

  @override
  Widget build(BuildContext context) => _tintedCard(EcgV2Palette.mauve, EcgV2Palette.mauve, [
        Text(
          _stripLoose(text),
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: EcgV2Palette.white, fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.7),
        ),
      ], dark: true);
}

/// Premium table: gold header on navy, striped rows, horizontal scroll on narrow screens.
class PremiumComparisonTable extends StatelessWidget {
  final List<String> headers;
  final List<List<String>> rows;
  const PremiumComparisonTable({super.key, required this.headers, required this.rows});

  @override
  Widget build(BuildContext context) {
    if (headers.isEmpty) return const SizedBox.shrink();
    final cols = headers.length;
    return LayoutBuilder(builder: (context, c) {
      final minWidth = cols * 150.0;
      final tableWidth = minWidth > c.maxWidth ? minWidth : c.maxWidth;
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: EcgV2Palette.gold.withValues(alpha: 0.5)),
          boxShadow: [BoxShadow(color: EcgV2Palette.navy.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [EcgV2Palette.midnight, EcgV2Palette.royalBlue],
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                  child: Row(
                    children: headers
                        .map((h) => Expanded(
                              child: Text(
                                h,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: EcgV2Palette.goldBright, fontWeight: FontWeight.w900, fontSize: 13, height: 1.4),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                for (var i = 0; i < rows.length; i++)
                  Container(
                    color: i.isEven ? EcgV2Palette.white : EcgV2Palette.mist,
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                    child: Row(
                      children: List.generate(cols, (j) {
                        final cell = j < rows[i].length ? rows[i][j] : '';
                        return Expanded(
                          child: Text(
                            cell,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              color: j == 0 ? EcgV2Palette.navy : EcgV2Palette.ink,
                              fontWeight: j == 0 ? FontWeight.w800 : FontWeight.w500,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class PremiumLessonSummary extends StatelessWidget {
  final List<String> points;
  const PremiumLessonSummary({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    return _tintedCard(EcgV2Palette.darkGreen, EcgV2Palette.darkGreen, [
      const Text('الخلاصة السريعة', textAlign: TextAlign.right,
          style: TextStyle(color: EcgV2Palette.goldBright, fontWeight: FontWeight.w900, fontSize: 15)),
      const SizedBox(height: 8),
      ...points.map((p) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('✦ ${_stripLoose(p)}', textDirection: TextDirection.rtl,
                style: const TextStyle(color: EcgV2Palette.white, fontSize: 13.5, height: 1.7)),
          )),
    ], dark: true);
  }
}

class PremiumQuizSection extends StatelessWidget {
  final String title;
  final Widget child;
  const PremiumQuizSection({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return _sectionCard(title, [child], EcgV2Palette.gold);
  }
}

/// Interactive lesson questions. Tapping an option reveals feedback:
/// correct → confirmation + scientific explanation;
/// wrong → the chosen option, the correct answer and the scientific explanation.
/// Retry resets a single question.
class EcgV2InteractiveQuiz extends StatefulWidget {
  final List<EcgV2Question> questions;
  const EcgV2InteractiveQuiz({super.key, required this.questions});

  @override
  State<EcgV2InteractiveQuiz> createState() => _EcgV2InteractiveQuizState();
}

class _EcgV2InteractiveQuizState extends State<EcgV2InteractiveQuiz> {
  final Map<int, int> _chosen = {};

  int get _correctCount {
    var n = 0;
    for (var i = 0; i < widget.questions.length; i++) {
      if (_chosen[i] == widget.questions[i].correctIndex) n++;
    }
    return n;
  }

  @override
  Widget build(BuildContext context) {
    final qs = widget.questions;
    if (qs.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: EcgV2Palette.navy.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'أجبت ${_chosen.length} من ${qs.length} — الإجابات الصحيحة: $_correctCount',
            textAlign: TextAlign.center,
            style: const TextStyle(color: EcgV2Palette.navy, fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ),
        for (var i = 0; i < qs.length; i++) _questionCard(i, qs[i]),
      ],
    );
  }

  Widget _questionCard(int i, EcgV2Question q) {
    final chosen = _chosen[i];
    final answered = chosen != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: EcgV2Palette.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: EcgV2Palette.navy.withValues(alpha: 0.12)),
        boxShadow: [BoxShadow(color: EcgV2Palette.navy.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'سؤال ${i + 1}: ${_stripLoose(q.questionAr)}',
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: EcgV2Palette.navy, fontWeight: FontWeight.w900, fontSize: 15, height: 1.7),
          ),
          const SizedBox(height: 10),
          for (var o = 0; o < q.optionsAr.length; o++) _optionTile(i, q, o),
          if (answered) _feedback(q, chosen),
          if (answered)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => _chosen.remove(i)),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('إعادة المحاولة', style: TextStyle(fontWeight: FontWeight.w800)),
                style: TextButton.styleFrom(foregroundColor: EcgV2Palette.royalBlue),
              ),
            ),
        ],
      ),
    );
  }

  Widget _optionTile(int i, EcgV2Question q, int o) {
    final chosen = _chosen[i];
    final answered = chosen != null;
    final isCorrect = o == q.correctIndex;
    final isChosen = o == chosen;

    var bg = EcgV2Palette.white;
    var border = EcgV2Palette.navy.withValues(alpha: 0.15);
    var fg = EcgV2Palette.ink;
    IconData? icon;
    if (answered && isCorrect) {
      bg = EcgV2Palette.darkGreen.withValues(alpha: 0.12);
      border = EcgV2Palette.darkGreen;
      fg = EcgV2Palette.darkGreen;
      icon = Icons.check_circle_rounded;
    } else if (answered && isChosen) {
      bg = EcgV2Palette.mauve.withValues(alpha: 0.12);
      border = EcgV2Palette.mauve;
      fg = EcgV2Palette.mauve;
      icon = Icons.cancel_rounded;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: answered ? null : () => setState(() => _chosen[i] = o),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border, width: answered && (isCorrect || isChosen) ? 1.6 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: answered && (isCorrect || isChosen) ? border : EcgV2Palette.navy.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  String.fromCharCode(0x41 + o),
                  style: TextStyle(
                    color: answered && (isCorrect || isChosen) ? EcgV2Palette.white : EcgV2Palette.navy,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _stripLoose(q.optionsAr[o]),
                  textDirection: TextDirection.rtl,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.5),
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: 6),
                Icon(icon, color: fg, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _feedback(EcgV2Question q, int chosen) {
    final isRight = chosen == q.correctIndex;
    final color = isRight ? EcgV2Palette.darkGreen : EcgV2Palette.mauve;
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [color, color.withValues(alpha: 0.85)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isRight ? 'إجابة صحيحة ✔' : 'إجابة غير صحيحة ✖',
            textAlign: TextAlign.right,
            style: const TextStyle(color: EcgV2Palette.white, fontWeight: FontWeight.w900, fontSize: 14.5),
          ),
          if (!isRight) ...[
            const SizedBox(height: 8),
            Text(
              'اخترت: ${_stripLoose(q.optionsAr[chosen])}',
              textDirection: TextDirection.rtl,
              style: TextStyle(color: EcgV2Palette.white.withValues(alpha: 0.9), fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 4),
            Text(
              'الإجابة الصحيحة: ${_stripLoose(q.optionsAr[q.correctIndex])}',
              textDirection: TextDirection.rtl,
              style: const TextStyle(color: EcgV2Palette.white, fontWeight: FontWeight.w800, fontSize: 13.5, height: 1.5),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            isRight ? 'لماذا هذه الإجابة صحيحة؟' : 'الشرح العلمي',
            textAlign: TextAlign.right,
            style: const TextStyle(color: EcgV2Palette.goldBright, fontWeight: FontWeight.w900, fontSize: 12.5),
          ),
          const SizedBox(height: 4),
          Text(
            _stripLoose(q.rationaleAr),
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: EcgV2Palette.white, fontSize: 13, height: 1.7),
          ),
        ],
      ),
    );
  }
}

Widget _tintedCard(Color bg, Color border, List<Widget> children, {bool dark = false}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: dark
          ? LinearGradient(colors: [bg, bg.withValues(alpha: 0.85)], begin: Alignment.topRight, end: Alignment.bottomLeft)
          : null,
      color: dark ? null : bg.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: border.withValues(alpha: dark ? 0.6 : 0.45)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
}
