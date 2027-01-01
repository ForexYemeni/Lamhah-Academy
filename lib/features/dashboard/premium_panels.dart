// =====================================================================
// PREMIUM ROLE PANELS — shared premium primitives for the Instructor
// and Student dashboards. These mirror the admin surface identity
// (royal navy / white / gold, glassy cards, gradients, soft shadows,
// RTL, responsive) without duplicating the admin implementation.
// =====================================================================
import 'package:flutter/material.dart';

import '../../core/app_core.dart';
import '../../core/translation_and_settings_service.dart';

// ─── Data ─────────────────────────────────────────────────────────────

class PremiumSectionData {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final String? countLabel;
  final String statusText;
  final Color? highlightColor; // if set, the card gets a warm "action needed" edge
  final VoidCallback onTap;

  const PremiumSectionData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    this.countLabel,
    this.statusText = 'نشط',
    this.highlightColor,
    required this.onTap,
  });
}

class PremiumGroupData {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color deep;
  final List<PremiumSectionData> sections;

  const PremiumGroupData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.deep,
    required this.sections,
  });
}

// ─── Section header (title + subtitle) ────────────────────────────────

class PremiumSectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final int? badge; // optional count pill for the section

  const PremiumSectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                academyUi(title),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0C274C),
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                academyUi(subtitle),
                style: const TextStyle(fontSize: 13, color: Colors.black54, height: 1.4),
              ),
            ],
          ),
        ),
        if (badge != null && badge! > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEA580C), Color(0xFFD97706)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFEA580C).withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              '$badge',
              style: const TextStyle(
                  color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
      ],
    );
  }
}

// ─── Premium KPI strip ────────────────────────────────────────────────

class GlassKpiItem {
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;
  final Color accent;
  final int? badge;

  const GlassKpiItem(
    this.label,
    this.value,
    this.icon, {
    this.highlight = false,
    this.accent = const Color(0xFFE7C77A),
    this.badge,
  });
}

class PremiumKpiStrip extends StatelessWidget {
  final List<GlassKpiItem> items;

  const PremiumKpiStrip({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 620;
        final cols = isWide ? 4 : 2;
        final width = cols == 4
            ? (constraints.maxWidth - 36) / 4
            : (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items.map((k) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: width,
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                  decoration: BoxDecoration(
                    color: k.highlight
                        ? k.accent.withValues(alpha: 0.22)
                        : Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: k.highlight
                          ? k.accent.withValues(alpha: 0.65)
                          : Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7.5),
                        decoration: BoxDecoration(
                          color: k.highlight
                              ? k.accent.withValues(alpha: 0.22)
                              : Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          k.icon,
                          color: k.badge != null && k.highlight
                              ? const Color(0xFFFFB199)
                              : k.accent,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              academyUi(k.value),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: k.badge != null && k.highlight
                                    ? const Color(0xFFFFE1D5)
                                    : Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              academyUi(k.label),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: k.badge != null && k.highlight
                                    ? const Color(0xFFFFD3C0)
                                    : Colors.white70,
                                fontSize: 10.5,
                                fontWeight: k.badge != null && k.highlight
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (k.badge != null && k.badge! > 0)
                  Positioned(
                    top: -7,
                    right: -5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: const [
                          BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2)),
                        ],
                      ),
                      child: Text(
                        '${k.badge}',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            );
          }).toList(),
        );
      },
    );
  }
}

// ─── Premium group container ──────────────────────────────────────────

class PremiumGroupShell extends StatelessWidget {
  final PremiumGroupData group;
  final void Function(PremiumSectionData section) onSectionTap;
  final bool gridMode;

  const PremiumGroupShell({
    super.key,
    required this.group,
    required this.onSectionTap,
    this.gridMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF0C274C).withValues(alpha: 0.07)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0C274C).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 47,
                height: 47,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [group.accent, group.deep],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: group.accent.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(group.icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      academyUi(group.title),
                      style: const TextStyle(
                        fontSize: 18.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0C274C),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      academyUi(group.subtitle),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.4),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: LamhahColors.gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.4)),
                ),
                child: Text(
                  academyUi('${group.sections.length} أقسام'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF8A6D1D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          if (gridMode)
            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final cols = w >= 980 ? 4 : (w >= 620 ? 3 : 2);
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: group.sections.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: w >= 620 ? 1.02 : 0.94,
                  ),
                  itemBuilder: (_, idx) {
                    final section = group.sections[idx];
                    return PremiumLuxurySquareTile(
                      section: section,
                      onTap: () => onSectionTap(section),
                    );
                  },
                );
              },
            )
          else
            for (final section in group.sections) ...[
              PremiumSectionCard(
                section: section,
                onTap: () => onSectionTap(section),
              ),
              if (section != group.sections.last) const SizedBox(height: 11),
            ],
        ],
      ),
    );
  }
}

// ─── Luxury square grid tile ─────────────────────────────────────────

class PremiumLuxurySquareTile extends StatelessWidget {
  final PremiumSectionData section;
  final VoidCallback onTap;

  const PremiumLuxurySquareTile({
    super.key,
    required this.section,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final highlight = section.highlightColor != null;
    final badgeColor = section.highlightColor ?? section.accent;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFF8FAFE)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: highlight
              ? section.highlightColor!.withValues(alpha: 0.45)
              : LamhahColors.gold.withValues(alpha: 0.35),
          width: highlight ? 1.4 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0C274C).withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Top luxury gradient icon emblem
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        section.accent,
                        const Color(0xFF0C274C),
                      ],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: section.accent.withValues(alpha: 0.32),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(section.icon, color: Colors.white, size: 26),
                ),
                const SizedBox(height: 8),
                // Title
                Text(
                  academyUi(section.title),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0C274C),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                // Bottom count / status pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: badgeColor.withValues(alpha: 0.25)),
                  ),
                  child: Text(
                    academyUi(section.countLabel ?? section.statusText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Premium vertical section card ───────────────────────────────────

class PremiumSectionCard extends StatelessWidget {
  final PremiumSectionData section;
  final VoidCallback onTap;

  const PremiumSectionCard({
    super.key,
    required this.section,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final highlight = section.highlightColor != null;
    final pending = highlight;
    final pillColor = section.highlightColor ??
        (section.statusText == 'نشط' ? const Color(0xFF059669) : const Color(0xFF2563EB));
    final pillBg = section.highlightColor != null
        ? const Color(0xFFFFF7ED)
        : (highlight ? const Color(0xFFFFF7ED) : const Color(0xFFECFDF5));

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: pending
              ? section.highlightColor!.withValues(alpha: 0.30)
              : const Color(0xFF0C274C).withValues(alpha: 0.07),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0C274C).withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      section.accent.withValues(alpha: 0.18),
                      section.accent.withValues(alpha: 0.06),
                    ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: section.accent.withValues(alpha: 0.22)),
                ),
                child: Icon(section.icon, color: section.accent, size: 27),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      academyUi(section.title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0C274C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      academyUi(section.subtitle),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.black54,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _statusPill(
                          academyUi(section.statusText),
                          pillColor,
                          pillBg,
                        ),
                        if (section.countLabel != null) ...[
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: LamhahColors.gold.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              academyUi(section.countLabel!),
                              style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF8A6D1D)),
                            ),
                          ),
                        ],
                        const Spacer(),
                        _enterButton(),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusPill(String text, Color dotColor, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: dotColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: dotColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _enterButton() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0C274C), Color(0xFF1D5D9B)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x140C274C), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(academyUi('ادخل'), style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold)),
          const SizedBox(width: 5),
          const Icon(Icons.chevron_left_rounded, color: Color(0xFFD4AF37), size: 17),
        ],
      ),
    );
  }
}
