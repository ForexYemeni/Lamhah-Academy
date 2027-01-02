import 'package:flutter/material.dart';

/// Royal Luxury Visual Medical Curriculum Renderer for Lamhah Academy.
/// Automatically transforms structured & semi-structured clinical Arabic/English
/// lesson content into:
/// - Clinical Pearls Gold Callout Boxes
/// - Red Flags / Critical Warnings Crimson Boxes
/// - Nursing / Clinical Responsibilities Emerald Checklists
/// - Step-by-Step Numbered Clinical Timelines / Flowcharts
/// - Responsive Horizontal Medical Comparison Tables
/// - Academic Citation Badges
class RichMedicalLessonRenderer extends StatelessWidget {
  final String rawContent;
  final List<Map<String, dynamic>>? comparisonTable;
  final Color accentColor;

  const RichMedicalLessonRenderer({
    super.key,
    required this.rawContent,
    this.comparisonTable,
    this.accentColor = const Color(0xFF0F2A43),
  });

  static const Color _navy = Color(0xFF07162B);
  static const Color _gold = Color(0xFFD4AF37);

  @override
  Widget build(BuildContext context) {
    final cleaned = rawContent
        .replaceAll('**', '')
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n');
    final blocks = cleaned
        .split(RegExp(r'\n\s*\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final widgets = <Widget>[];
    for (final block in blocks) {
      widgets.add(_buildBlock(block));
      widgets.add(const SizedBox(height: 12));
    }

    if (comparisonTable != null && comparisonTable!.isNotEmpty) {
      widgets.add(_buildJsonTable(comparisonTable!));
      widgets.add(const SizedBox(height: 12));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widgets,
    );
  }

  static final _arabicOrdinalRe = RegExp(
    r'^(أولاً|ثانياً|ثالثاً|رابعاً|خامساً|سادساً|سابعاً|ثامناً|تاسعاً|عاشراً|الحادي عشر|الثاني عشر|الثالث عشر|الرابع عشر|الخامس عشر|السادس عشر|السابع عشر|الثامن عشر|التاسع عشر|العشرون)\s*:',
  );

  Widget _buildBlock(String block) {
    final firstLine = block.split('\n').first.trim();

    // 0. Royal Arabic Ordinal Section Banner (أولاً: ... السابع عشر: ...)
    if (_arabicOrdinalRe.hasMatch(firstLine) && block.split('\n').length <= 2) {
      return Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_navy, Color(0xFF173B6C)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(14),
          border: const Border(
            right: BorderSide(color: _gold, width: 4),
          ),
          boxShadow: [
            BoxShadow(
              color: _navy.withValues(alpha: 0.14),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.auto_stories_rounded,
                color: Color(0xFFF3E5AB), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                block,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 14.5,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // 0.5 Auto-Table Parser for inline English-Arabic terminology tables
    if (firstLine.contains('المصطلح') && firstLine.contains('المعنى')) {
      final pairRe = RegExp(
        r'([A-Z][a-zA-Z]+(?:\s+[A-Z][a-zA-Z]+)?)\s+([\u0600-\u06FF][\u0600-\u06FF\s]{1,32}?)(?=\s+[A-Z][a-zA-Z]+|\n|$)',
      );
      final pairs = pairRe
          .allMatches(block)
          .map((m) => {'المصطلح الإنجليزي': m.group(1)!.trim(), 'المعنى العربي': m.group(2)!.trim()})
          .toList();
      if (pairs.length >= 2) {
        return _buildJsonTable(pairs);
      }
    }

    // 1. Red Flags / Critical Warnings / Common Mistakes Box
    if (firstLine.contains('🚨') ||
        firstLine.contains('تحذير') ||
        firstLine.contains('علامات الخطر') ||
        firstLine.contains('Red Flags') ||
        firstLine.contains('الأخطاء القاتلة') ||
        firstLine.contains('أخطاء شائعة')) {
      return _calloutBox(
        block: block,
        bg: const Color(0xFFFEF2F2),
        border: const Color(0xFFDC2626),
        titleColor: const Color(0xFF991B1B),
        icon: Icons.warning_amber_rounded,
      );
    }

    // 2. Clinical Pearls & Lecture Summary Gold Box
    if (firstLine.contains('💎') ||
        firstLine.contains('النقاط الذهبية') ||
        firstLine.contains('القاعدة الذهبية') ||
        firstLine.contains('Clinical Pearls') ||
        firstLine.contains('ملخص المحاضرة') ||
        firstLine.startsWith('الحالة ')) {
      return _calloutBox(
        block: block,
        bg: const Color(0xFFFFFBEB),
        border: _gold,
        titleColor: const Color(0xFF92400E),
        icon: Icons.auto_awesome_rounded,
      );
    }

    // 3. Nursing / Clinical Responsibilities & Applications Emerald Box
    if (firstLine.contains('👩‍⚕️') ||
        firstLine.contains('مسؤوليات الممرض') ||
        firstLine.contains('المسؤولية المهنية') ||
        firstLine.contains('التدخلات التمريضية') ||
        firstLine.contains('التطبيق التمريضي') ||
        firstLine.contains('التطبيق السريري') ||
        firstLine.contains('الأهمية التمريضية')) {
      return _calloutBox(
        block: block,
        bg: const Color(0xFFECFDF5),
        border: const Color(0xFF10B981),
        titleColor: const Color(0xFF065F46),
        icon: Icons.medical_services_rounded,
      );
    }

    // 4. Objectives / Learning Goals Royal Navy Box
    if (firstLine.contains('🎯') || firstLine.contains('الأهداف التعليمية')) {
      return _calloutBox(
        block: block,
        bg: const Color(0xFFF0F4F8),
        border: accentColor,
        titleColor: _navy,
        icon: Icons.flag_rounded,
      );
    }

    // 5. Quick Check / Self-Assessment Quiz Card
    if (firstLine.contains('✅') ||
        firstLine.contains('سؤال التحقق') ||
        firstLine.startsWith('السؤال ') ||
        firstLine.contains('الاختبار التقويمي')) {
      return _calloutBox(
        block: block,
        bg: const Color(0xFFEEF2FF),
        border: const Color(0xFF4F46E5),
        titleColor: const Color(0xFF312E81),
        icon: Icons.quiz_rounded,
      );
    }

    // 6. Academic Reference Pill
    if (firstLine.startsWith('المرجع') ||
        firstLine.startsWith('المراجع') ||
        firstLine.startsWith('المعيار الأكاديمي') ||
        firstLine.startsWith('تنبيه تعليمي')) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blueGrey.shade200),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.menu_book_rounded, size: 17, color: Color(0xFF475569)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                block,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.55,
                  color: Color(0xFF475569),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // 7. Numbered Step-by-Step Clinical Timeline / Flowchart
    final lines = block.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final numberedCount = lines.where((l) => RegExp(r'^\d+[\.\)]\s+').hasMatch(l)).length;
    if (numberedCount >= 2) {
      return _buildTimelineCard(lines);
    }

    // 8. Structured Bullet Information Card (Luxury Colorful Royal Card)
    final bulletCount = lines.where((l) => l.startsWith('•') || l.startsWith('- ')).length;
    if (bulletCount >= 2) {
      final hash = block.hashCode.abs() % 4;
      final (Color bg, Color borderCol, Color titleCol) = switch (hash) {
        0 => (const Color(0xFFF0F7FF), const Color(0xFF2563EB), const Color(0xFF1E3A8A)),
        1 => (const Color(0xFFECFDF5), const Color(0xFF059669), const Color(0xFF065F46)),
        2 => (const Color(0xFFFAF5FF), const Color(0xFF7C3AED), const Color(0xFF4C1D95)),
        _ => (const Color(0xFFFFFBEB), const Color(0xFFD97706), const Color(0xFF92400E)),
      };
      return Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderCol.withValues(alpha: 0.45), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: borderCol.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: lines.map((l) {
            final isBullet = l.startsWith('•') || l.startsWith('- ');
            if (!isBullet) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: borderCol.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  l,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: titleCol,
                  ),
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 7, left: 8),
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: _gold,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      l.replaceFirst(RegExp(r'^[•\-]\s*'), ''),
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.65,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      );
    }

    // 9. Standard Clean Medical Information Paragraph
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Text(
        block,
        style: const TextStyle(
          fontSize: 13.8,
          height: 1.72,
          color: Color(0xFF1E293B),
        ),
      ),
    );
  }

  Widget _calloutBox({
    required String block,
    required Color bg,
    required Color border,
    required Color titleColor,
    required IconData icon,
  }) {
    final lines = block.split('\n');
    final header = lines.first.trim();
    final body = lines.skip(1).join('\n').trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border.withOpacity(0.65), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: titleColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  header,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: titleColor,
                  ),
                ),
              ),
            ],
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(
                fontSize: 13.4,
                height: 1.68,
                color: Color(0xFF1E293B),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimelineCard(List<String> lines) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _gold.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines.map((l) {
          final match = RegExp(r'^(\d+)[\.\)]\s+(.*)$').firstMatch(l);
          if (match == null) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                l,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  color: accentColor,
                ),
              ),
            );
          }
          final numStr = match.group(1) ?? '';
          final text = match.group(2) ?? l;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(left: 10, top: 2),
                  decoration: BoxDecoration(
                    color: accentColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: _gold, width: 1.3),
                  ),
                  child: Text(
                    numStr,
                    style: const TextStyle(
                      color: Color(0xFFF5D76E),
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.65,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildJsonTable(List<Map<String, dynamic>> rows) {
    final keys = rows.first.keys.toList();
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _gold.withOpacity(0.5)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: MaterialStateProperty.all(_navy),
          headingTextStyle: const TextStyle(
            color: Color(0xFFF5D76E),
            fontWeight: FontWeight.w900,
            fontSize: 12.5,
          ),
          dataTextStyle: const TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 12.5,
          ),
          columns: keys.map((k) => DataColumn(label: Text(k))).toList(),
          rows: rows
              .map(
                (r) => DataRow(
                  cells: keys
                      .map((k) => DataCell(Text('${r[k] ?? ''}')))
                      .toList(),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
