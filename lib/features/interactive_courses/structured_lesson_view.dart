import 'package:flutter/material.dart';

/// Displays clinical lesson text as clean, structured, line-by-line items
/// instead of dense wall-of-text paragraphs.
class StructuredLessonView extends StatelessWidget {
  final String text;
  final Color textColor;
  final Color bulletColor;
  final double fontSize;

  const StructuredLessonView({
    super.key,
    required this.text,
    this.textColor = const Color(0xFF061326),
    this.bulletColor = const Color(0xFFD4AF37),
    this.fontSize = 12.6,
  });

  List<String> _splitLines(String raw) {
    final normalized = raw
        .replaceAll(RegExp(r'\s+(\d+\))'), '\n\$1')
        .replaceAll('؛ ', '\n')
        .replaceAll('. ', '.\n')
        .replaceAll('! ', '!\n');
    return normalized
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final lines = _splitLines(text);
    if (lines.length <= 1) {
      return Text(
        text.trim(),
        style: TextStyle(fontSize: fontSize, height: 1.65, color: textColor),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(lines.length, (i) {
        return Padding(
          padding: EdgeInsets.only(bottom: i == lines.length - 1 ? 0 : 7),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 7),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: bulletColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  lines[i],
                  style: TextStyle(
                    fontSize: fontSize,
                    height: 1.55,
                    color: textColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
