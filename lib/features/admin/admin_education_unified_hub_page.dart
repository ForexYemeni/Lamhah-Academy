import 'package:flutter/material.dart';
import '../courses/courses_pages.dart';
import '../interactive_courses/admin_page_entry.dart';
import '../simulations/lamhah_simulation_platform_page.dart' deferred as sim_admin_lib;
import '../career_tracks/career_tracks_admin_page.dart';

/// Royal Luxury Unified Education Command Center for Admin:
/// Tab 1: الدورات والدروس والمحتوى
/// Tab 2: الدورات التفاعلية
/// Tab 3: المحاكاة السريرية
/// Tab 4: الدبلومات ومسارات التخصص
class AdminEducationUnifiedHubPage extends StatefulWidget {
  final int initialTab;
  const AdminEducationUnifiedHubPage({super.key, this.initialTab = 0});

  @override
  State<AdminEducationUnifiedHubPage> createState() =>
      _AdminEducationUnifiedHubPageState();
}

class _AdminEducationUnifiedHubPageState
    extends State<AdminEducationUnifiedHubPage>
    with SingleTickerProviderStateMixin {
  static const _navyDark = Color(0xFF07162B);
  static const _navy = Color(0xFF0F2A43);
  static const _blue = Color(0xFF173B5E);
  static const _gold = Color(0xFFD4AF37);
  static const _goldLight = Color(0xFFF5D76E);

  late final TabController _tabCtrl;

  // Perf: the simulation-management admin tab (and its whole page chain) is
  // downloaded as a deferred chunk only when an admin opens that tab.
  Future<Widget>? _simAdminTabFuture;
  Future<Widget> _ensureSimAdminTab() {
    return _simAdminTabFuture ??= () async {
      await sim_admin_lib.loadLibrary();
      return sim_admin_lib.LamhahSimulationManagementPage(embedded: true);
    }();
  }

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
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
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'مركز إدارة المحتوى التعليمي الشامل',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16.5,
                                ),
                              ),
                              Text(
                                'تحكم كلي: الدورات والدروس • الدورات التفاعلية • المحاكاة السريرية',
                                style: TextStyle(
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
                    controller: _tabCtrl,
                    indicatorColor: _goldLight,
                    indicatorWeight: 3,
                    labelColor: _goldLight,
                    unselectedLabelColor: Colors.white70,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                    ),
                    tabs: const [
                      Tab(
                        icon: Icon(Icons.ondemand_video_rounded, size: 18),
                        text: 'الدورات والدروس',
                      ),
                      Tab(
                        icon: Icon(Icons.auto_awesome_rounded, size: 18),
                        text: 'الدورات التفاعلية',
                      ),
                      Tab(
                        icon: Icon(Icons.monitor_heart_rounded, size: 18),
                        text: 'المحاكاة السريرية',
                      ),
                      Tab(
                        icon: Icon(Icons.workspace_premium_rounded, size: 18),
                        text: 'الدبلومات',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            ManageCoursesPage(isAdmin: true),
            DeferredAdminPageLoader(factory: buildManagerPage),
            FutureBuilder<Widget>(
              future: _ensureSimAdminTab(),
              builder: (ctx, snap) => snap.hasData
                  ? snap.data!
                  : const SizedBox(
                      height: 320,
                      child: Center(
                        child: CircularProgressIndicator(color: Color(0xFFD4AF37)),
                      ),
                    ),
            ),
            CareerTracksAdminPage(embedded: true),
          ],
        ),
      ),
    );
  }
}
