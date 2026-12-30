// ============================================================================
// LAMHAH ROYAL LUXURY — ECG MASTERY V2 PREMIUM PRESENTATION LAYER
// Visual-only components. Data sources are NOT modified here.
// Palette: #07162B, #0F2A43, #173B5E, #D4AF37, #F5D76E, #FFFFFF, #F5F7FA
// Card colors: navy, gold, medical blue, dark green, mauve, white-gold.
// ============================================================================
import 'package:flutter/material.dart';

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

String _stripLoose(String s) => s.replaceAll('**', '').replaceAll('__', '');

/// Converts lesson Markdown into premium widgets without showing raw markers
/// (##, ###, **, -, >, |). Every paragraph and list item is kept.
List<Widget> ecgV2MarkdownToWidgets(String markdown) {
  final out = <Widget>[];
  final lines = markdown.replaceAll('\r\n', '\n').split('\n');
  final body = TextStyle(
    color: EcgV2Palette.ink,
    fontSize: 15,
    height: 1.9,
    fontWeight: FontWeight.w500,
  );

  var paragraph = <String>[];
  void flushParagraph() {
    if (paragraph.isEmpty) return;
    final text = paragraph.join(' ').trim();
    paragraph = [];
    if (text.isEmpty) return;
    out.add(Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RichText(
        textDirection: TextDirection.rtl,
        text: TextSpan(children: ecgV2InlineSpans(text, body)),
      ),
    ));
  }

  for (final raw in lines) {
    final line = raw.trimRight();
    final t = line.trim();
    if (t.isEmpty) {
      flushParagraph();
      continue;
    }
    if (t.startsWith('### ')) {
      flushParagraph();
      out.add(_heading(t.substring(4), 16, EcgV2Palette.royalBlue));
    } else if (t.startsWith('## ')) {
      flushParagraph();
      out.add(_heading(t.substring(3), 18, EcgV2Palette.navy));
    } else if (t.startsWith('# ')) {
      flushParagraph();
      out.add(_heading(t.substring(2), 20, EcgV2Palette.midnight));
    } else if (RegExp(r'^[-*•]\s+').hasMatch(t)) {
      flushParagraph();
      final item = t.replaceFirst(RegExp(r'^[-*•]\s+'), '');
      out.add(_bullet(item, body));
    } else if (RegExp(r'^\d+[.)]\s+').hasMatch(t)) {
      flushParagraph();
      final numStr = RegExp(r'^\d+').firstMatch(t)!.group(0)!;
      final item = t.replaceFirst(RegExp(r'^\d+[.)]\s+'), '');
      out.add(_bullet(item, body, marker: '$numStr.'));
    } else if (t.startsWith('>')) {
      flushParagraph();
      out.add(_callout(t.replaceFirst(RegExp(r'^>\s?'), ''), body));
    } else if (t.startsWith('|')) {
      flushParagraph();
      final cells = t.split('|').map((c) => c.trim()).where((c) => c.isNotEmpty && !RegExp(r'^:?-{2,}:?$').hasMatch(c)).toList();
      if (cells.isNotEmpty) out.add(_tableRow(cells, body));
    } else {
      paragraph.add(t);
    }
  }
  flushParagraph();
  return out;
}

Widget _heading(String text, double size, Color color) {
  return Container(
    margin: const EdgeInsets.only(top: 10, bottom: 10),
    padding: const EdgeInsets.only(right: 12),
    decoration: const BoxDecoration(
      border: Border(right: BorderSide(color: EcgV2Palette.gold, width: 3)),
    ),
    child: Text(
      _stripLoose(text).replaceAll(RegExp(r'^#+\s*'), ''),
      textDirection: TextDirection.rtl,
      style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900, height: 1.5),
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
      color: EcgV2Palette.gold.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: EcgV2Palette.gold.withValues(alpha: 0.5)),
    ),
    child: RichText(
      textDirection: TextDirection.rtl,
      text: TextSpan(children: ecgV2InlineSpans(text, body.copyWith(color: EcgV2Palette.navy))),
    ),
  );
}

Widget _tableRow(List<String> cells, TextStyle body) {
  return Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: EcgV2Palette.mist,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: EcgV2Palette.navy.withValues(alpha: 0.12)),
    ),
    child: Wrap(
      spacing: 10,
      runSpacing: 6,
      children: cells
          .map((c) => Text(_stripLoose(c), textDirection: TextDirection.rtl, style: body.copyWith(fontSize: 13.5)))
          .toList(),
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
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: EcgV2Palette.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: EcgV2Palette.gold.withValues(alpha: 0.35)),
        boxShadow: [BoxShadow(color: EcgV2Palette.navy.withValues(alpha: 0.08), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.right,
            style: const TextStyle(color: EcgV2Palette.navy, fontWeight: FontWeight.w900, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Container(height: 2, width: 56, color: EcgV2Palette.gold),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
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

class PremiumComparisonTable extends StatelessWidget {
  final List<String> headers;
  final List<List<String>> rows;
  const PremiumComparisonTable({super.key, required this.headers, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EcgV2Palette.gold.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: EcgV2Palette.navy,
            padding: const EdgeInsets.all(10),
            child: Row(
              children: headers
                  .map((h) => Expanded(
                        child: Text(h, textAlign: TextAlign.center,
                            style: const TextStyle(color: EcgV2Palette.goldBright, fontWeight: FontWeight.w900, fontSize: 12.5)),
                      ))
                  .toList(),
            ),
          ),
          for (var i = 0; i < rows.length; i++)
            Container(
              color: i.isEven ? EcgV2Palette.white : EcgV2Palette.mist,
              padding: const EdgeInsets.all(10),
              child: Row(
                children: rows[i]
                    .map((c) => Expanded(
                          child: Text(_stripLoose(c), textAlign: TextAlign.center,
                              style: const TextStyle(color: EcgV2Palette.ink, fontSize: 12.5, height: 1.5)),
                        ))
                    .toList(),
              ),
            ),
        ],
      ),
    );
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
    return PremiumLessonSection(title: title, children: [child]);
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
