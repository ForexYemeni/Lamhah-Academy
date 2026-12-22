import 'package:flutter/material.dart';

class RoyalHubTab {
  final String label;
  final IconData icon;
  final Widget page;

  const RoyalHubTab({
    required this.label,
    required this.icon,
    required this.page,
  });
}

/// Reusable Royal Navy & Gold Luxury Tabbed Hub used across Admin, Student, and Instructor panels.
class RoyalLuxuryTabbedHubPage extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<RoyalHubTab> tabs;
  final int initialTab;

  const RoyalLuxuryTabbedHubPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.tabs,
    this.initialTab = 0,
  });

  @override
  State<RoyalLuxuryTabbedHubPage> createState() =>
      _RoyalLuxuryTabbedHubPageState();
}

class _RoyalLuxuryTabbedHubPageState extends State<RoyalLuxuryTabbedHubPage>
    with SingleTickerProviderStateMixin {
  static const _navyDark = Color(0xFF07162B);
  static const _navy = Color(0xFF0F2A43);
  static const _blue = Color(0xFF173B5E);
  static const _goldLight = Color(0xFFF5D76E);

  late final TabController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TabController(
      length: widget.tabs.length,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, widget.tabs.length - 1),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(124),
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_navyDark, _navy, _blue],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x3307162B),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: Row(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(context).maybePop(),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _goldLight.withValues(alpha: 0.55),
                                width: 1.1,
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: _goldLight,
                              size: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                widget.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _goldLight,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  TabBar(
                    controller: _ctrl,
                    isScrollable: widget.tabs.length > 3,
                    indicatorColor: _goldLight,
                    indicatorWeight: 3,
                    labelColor: _goldLight,
                    unselectedLabelColor: Colors.white70,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                    tabs: [
                      for (final t in widget.tabs)
                        Tab(
                          icon: Icon(t.icon, size: 17),
                          text: t.label,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          controller: _ctrl,
          children: [for (final t in widget.tabs) t.page],
        ),
      ),
    );
  }
}
