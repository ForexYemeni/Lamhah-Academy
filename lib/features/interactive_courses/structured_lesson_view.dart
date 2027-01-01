import 'dart:async';
import 'package:flutter/material.dart';

/// Displays clinical lesson text as modern luxury structured cards & items,
/// automatically highlighting 19-axis headings, Red Flags, Clinical Pearls,
/// and Clinical Case Examples for effortless reading across all courses.
class StructuredLessonView extends StatefulWidget {
  final String text;
  final Color textColor;
  final Color bulletColor;
  final double fontSize;

  const StructuredLessonView({
    super.key,
    required this.text,
    this.textColor = const Color(0xFF0F172A),
    this.bulletColor = const Color(0xFF06B6D4),
    this.fontSize = 13.0,
  });

  @override
  State<StructuredLessonView> createState() => _StructuredLessonViewState();
}

class _StructuredLessonViewState extends State<StructuredLessonView> {
  double _fontDelta = 0.0;
  Timer? _readTimer;
  int _readSeconds = 0;
  bool _lessonVerified = false;
  static const int _minReadSeconds = 30;

  @override
  void initState() {
    super.initState();
    _readTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_readSeconds < _minReadSeconds) {
        setState(() => _readSeconds++);
      } else {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _readTimer?.cancel();
    super.dispose();
  }
  bool _darkRead = false;

  List<String> _splitLines(String raw) {
    final normalized = raw
        // Split inline bullets • onto their own lines
        .replaceAll(RegExp(r'\s*•\s*'), '\n')
        // Split pipe-separated lists (e.g. A | B | C) onto separate lines
        .replaceAll(RegExp(r'\s+\|\s+'), '\n')
        // Split ABCDE / lettered chains like "A (...) ← B (...) ← C (...)" onto separate lines
        .replaceAll(RegExp(r'\s*←\s*(?=[A-Z]\s*\(|\([A-Z]\)|\d+\)|\(\d+\))'), '\n')
        // Split inline lettered items "(A) ...، (B) ...، (C) ..." onto separate lines
        .replaceAll(RegExp(r'[،,\s]+\(([A-Z])\)'), '\n(\$1)')
        // Split inline numbered items "(1) ...، (2) ..." and "1) ... 2) ..." onto separate lines
        .replaceAll(RegExp(r'[،,\s]+\((\d+)\)'), '\n(\$1)')
        .replaceAll(RegExp(r'\s+(\d+\))'), '\n\$1')
        // Split semicolon and sentence boundaries cleanly
        .replaceAll('؛ ', '\n')
        .replaceAll('. ', '.\n')
        .replaceAll('! ', '!\n');
    return normalized
        .split('\n')
        .map((e) => e.replaceFirst(RegExp(r'^[•\-\*]+\s*'), '').trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  List<({String? heading, String body})> _parseSections(String raw) {
    final regex = RegExp(r'【([^】]+)】');
    final matches = regex.allMatches(raw).toList();
    if (matches.isEmpty) {
      return [(heading: null, body: raw)];
    }
    final sections = <({String? heading, String body})>[];
    if (matches.first.start > 0) {
      final lead = raw.substring(0, matches.first.start).trim();
      if (lead.isNotEmpty) sections.add((heading: null, body: lead));
    }
    for (int i = 0; i < matches.length; i++) {
      final m = matches[i];
      final h = m.group(1)?.trim() ?? '';
      final start = m.end;
      final end = (i + 1 < matches.length) ? matches[i + 1].start : raw.length;
      final b = raw.substring(start, end).trim();
      if (h.isNotEmpty || b.isNotEmpty) {
        sections.add((heading: h, body: b));
      }
    }
    return sections;
  }

  ({Color bg, Color border, Color accent, IconData icon}) _sectionStyle(
    String heading,
    bool dark,
  ) {
    final h = heading.toLowerCase();
    if (h.contains('red flag') ||
        h.contains('الخطر') ||
        h.contains('المضاعفات') ||
        h.contains('الأخطاء')) {
      return (
        bg: dark ? const Color(0xFF2B1218) : const Color(0xFFFFF1F2),
        border: const Color(0xFFF43F5E).withValues(alpha: dark ? 0.55 : 0.35),
        accent: const Color(0xFFF43F5E),
        icon: Icons.warning_amber_rounded,
      );
    }
    if (h.contains('pearl') || h.contains('نصائح') || h.contains('الملخص')) {
      return (
        bg: dark ? const Color(0xFF0E2623) : const Color(0xFFECFDF5),
        border: const Color(0xFF10B981).withValues(alpha: dark ? 0.55 : 0.35),
        accent: const Color(0xFF10B981),
        icon: Icons.auto_awesome_rounded,
      );
    }
    if (h.contains('مثال سريري') || h.contains('حالة')) {
      return (
        bg: dark ? const Color(0xFF171A38) : const Color(0xFFEEF2FF),
        border: const Color(0xFF6366F1).withValues(alpha: dark ? 0.55 : 0.35),
        accent: const Color(0xFF6366F1),
        icon: Icons.assignment_ind_rounded,
      );
    }
    return (
      bg: dark ? const Color(0xFF111827) : const Color(0xFFF8FAFC),
      border: const Color(0xFF06B6D4).withValues(alpha: dark ? 0.35 : 0.22),
      accent: const Color(0xFF0891B2),
      icon: Icons.bookmark_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sections = _parseSections(widget.text);
    final effectiveSize = (widget.fontSize + _fontDelta).clamp(11.0, 18.0);
    final effectiveText = _darkRead ? const Color(0xFFE2E8F0) : widget.textColor;

    // Simple non-sectioned short text
    if (sections.length == 1 && sections.first.heading == null) {
      return _buildBulletList(
        sections.first.body,
        effectiveSize,
        effectiveText,
        widget.bulletColor,
      );
    }

    return Container(
      padding: _darkRead ? const EdgeInsets.all(12) : EdgeInsets.zero,
      decoration: _darkRead
          ? BoxDecoration(
              color: const Color(0xFF0B1120),
              borderRadius: BorderRadius.circular(16),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (_darkRead ? Colors.white : const Color(0xFF6366F1))
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'أدوات القراءة الفاخرة',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: _darkRead
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF4F46E5),
                  ),
                ),
              ),
              const Spacer(),
              _miniToolBtn('A-', () => setState(() => _fontDelta -= 1.0)),
              const SizedBox(width: 5),
              _miniToolBtn('A+', () => setState(() => _fontDelta += 1.0)),
              const SizedBox(width: 5),
              _miniToolBtn(
                _darkRead ? '☀️' : '🌙',
                () => setState(() => _darkRead = !_darkRead),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...sections.map((sec) {
            if (sec.heading == null) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildBulletList(
                  sec.body,
                  effectiveSize,
                  effectiveText,
                  widget.bulletColor,
                ),
              );
            }
            final st = _sectionStyle(sec.heading!, _darkRead);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: st.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: st.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(st.icon, size: 16, color: st.accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          sec.heading!,
                          style: TextStyle(
                            fontSize: effectiveSize + 0.3,
                            fontWeight: FontWeight.w900,
                            color: st.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (sec.body.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _buildBulletList(
                      sec.body,
                      effectiveSize,
                      effectiveText,
                      st.accent,
                    ),
                  ],
                ],
              ),
            );
          }),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _lessonVerified
                  ? const Color(0xFF064E3B).withValues(alpha: _darkRead ? 0.45 : 0.12)
                  : (_darkRead ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _lessonVerified
                    ? const Color(0xFF10B981)
                    : const Color(0xFF06B6D4).withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _lessonVerified
                      ? Icons.verified_rounded
                      : Icons.menu_book_rounded,
                  color: _lessonVerified
                      ? const Color(0xFF10B981)
                      : const Color(0xFF06B6D4),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _lessonVerified
                        ? '✅ تم توثيق قراءة وإتمام هذا الدرس بنجاح'
                        : (_readSeconds < _minReadSeconds
                            ? '⏱ قراءة نشطة: متبقي ${_minReadSeconds - _readSeconds} ثانية لتوثيق إتمام الدرس'
                            : 'اكتمل وقت القراءة النشطة — اضغط لتوثيق إتمام الدرس'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _darkRead ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ),
                if (!_lessonVerified && _readSeconds >= _minReadSeconds)
                  ElevatedButton(
                    onPressed: () => setState(() => _lessonVerified = true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      minimumSize: Size.zero,
                    ),
                    child: const Text('توثيق ✅', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniToolBtn(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _darkRead ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _darkRead
                ? Colors.white.withValues(alpha: 0.15)
                : const Color(0xFFCBD5E1),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: _darkRead ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
      ),
    );
  }

  Widget _buildBulletList(
    String raw,
    double size,
    Color textColor,
    Color dotColor,
  ) {
    final lines = _splitLines(raw);
    if (lines.length <= 1) {
      return Text(
        raw.trim(),
        style: TextStyle(fontSize: size, height: 1.65, color: textColor),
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
                padding: const EdgeInsets.only(top: 6, left: 7),
                child: Container(
                  width: 6.5,
                  height: 6.5,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  lines[i],
                  style: TextStyle(
                    fontSize: size,
                    height: 1.6,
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
