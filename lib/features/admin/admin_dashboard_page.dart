import 'package:flutter/material.dart';

import '../../core/app_core.dart';
import '../staff/staff_pages.dart' show StaffAdminPage;
import '../ai/ai_pages.dart' show AiAdminPage;
import '../payments/payments_and_wallet_page.dart' show AdminWalletsSection, AdminAnnouncementsSection;
import 'super_admin_page.dart'
    show AdminOverviewTab, SystemTogglesTab, GeneralSettingsTab, AuditLogTab, SystemContentHub, SiteManagementTab;
import 'user_management_page.dart' show UserManagementPage;

// ======================================================
// ADMIN DASHBOARD — unified admin panel
// ------------------------------------------------------
// One premium, fully-integrated admin surface with ALL
// tabs pulled out of the legacy "لوحة الإدارة الكاملة"
// (full admin) and merged with the legacy
// "الأعضاء والمحافظ والإعلانات" (users/wallets/announcements)
// panels. All sections reuse the exact same implementations
// and Supabase calls as before — no features are lost or
// duplicated.
// ======================================================

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _SectionDef {
  final String id;
  final String label;
  final IconData icon;
  final String subtitle;
  final Widget Function(bool isActive) build;

  const _SectionDef({
    required this.id,
    required this.label,
    required this.icon,
    required this.subtitle,
    required this.build,
  });
}

class _GroupDef {
  final String title;
  final List<_SectionDef> sections;

  const _GroupDef({required this.title, required this.sections});
}

class _AdminDashboardPageState extends State<AdminDashboardPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  static final _groups = <_GroupDef>[
    _GroupDef(
      title: 'الرئيسية',
      sections: [
        _SectionDef(
          id: 'overview',
          label: 'نظرة عامة',
          icon: Icons.dashboard_rounded,
          subtitle: 'نظرة عامة على أداء الأكاديمية وأهم المؤشرات',
          build: (active) => AdminOverviewTab(isActive: active),
        ),
      ],
    ),
    _GroupDef(
      title: 'إدارة الأعضاء',
      sections: [
        _SectionDef(
          id: 'members',
          label: 'المستخدمون',
          icon: Icons.groups_rounded,
          subtitle: 'إدارة حسابات الأعضاء والطلاب والمدرّبين والمديرين',
          build: (_) => const UserManagementPage(),
        ),
        _SectionDef(
          id: 'wallets',
          label: 'المحافظ والأرصدة',
          icon: Icons.account_balance_wallet_rounded,
          subtitle: 'محافظ أرباح المدرّبين وطلبات السحب',
          build: (_) => const AdminWalletsSection(),
        ),
        _SectionDef(
          id: 'announcements',
          label: 'الإعلانات',
          icon: Icons.campaign_rounded,
          subtitle: 'نشر وإدارة الإعلانات العامة',
          build: (_) => const AdminAnnouncementsSection(),
        ),
      ],
    ),
    _GroupDef(
      title: 'إدارة الأنظمة',
      sections: [
        _SectionDef(
          id: 'staff',
          label: 'الموظفون',
          icon: Icons.badge_rounded,
          subtitle: 'إدارة الموظفات والموظفين والأدوار والرواتب',
          build: (_) => const StaffAdminPage(embedded: true),
        ),
        _SectionDef(
          id: 'ai',
          label: 'الذكاء الاصطناعي',
          icon: Icons.smart_toy_rounded,
          subtitle: 'إعدادات الذكاء الاصطناعي وباقاته وسجل استخدامه',
          build: (_) => const AiAdminPage(embedded: true),
        ),
        _SectionDef(
          id: 'systems',
          label: 'الأنظمة',
          icon: Icons.apps_rounded,
          subtitle: 'محتوى الأنظمة — المجتمع، البث المباشر، المكتبة، الحالات الطبية، الأطلس',
          build: (_) => const SystemContentHub(),
        ),
        _SectionDef(
          id: 'toggles',
          label: 'مفاتيح التشغيل',
          icon: Icons.tune_rounded,
          subtitle: 'مفاتيح التشغيل والتحكم بنظم الأكاديمية',
          build: (_) => const SystemTogglesTab(),
        ),
        _SectionDef(
          id: 'settings',
          label: 'الإعدادات العامة',
          icon: Icons.settings_rounded,
          subtitle: 'الإعدادات العامة للأكاديمية وهويتها المؤسسية',
          build: (_) => const GeneralSettingsTab(),
        ),
        _SectionDef(
          id: 'audit',
          label: 'السجل الدقيق',
          icon: Icons.fact_check_rounded,
          subtitle: 'سجل العمليات الإدارية ومراجعة الاعتمادات',
          build: (_) => const AuditLogTab(),
        ),
        _SectionDef(
          id: 'site',
          label: 'إدارة الموقع',
          icon: Icons.web_rounded,
          subtitle: 'إدارة هوية الموقع والتواصل والصفحات الثابتة',
          build: (_) => const SiteManagementTab(includeAnnouncements: false),
        ),
      ],
    ),
  ];

  List<_SectionDef> get _sections => [for (final g in _groups) ...g.sections];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _sections.length, vsync: this);
    _tab.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tab.removeListener(_onTabChanged);
    _tab.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    // Rebuild so the overview section sees its isActive change and
    // refreshes its stats when the user returns to it.
    if (!_tab.indexIsChanging) setState(() {});
  }

  _SectionDef get _activeSection => _sections[_tab.index];

  String get _activeGroupTitle {
    final activeId = _activeSection.id;
    for (final g in _groups) {
      if (g.sections.any((s) => s.id == activeId)) return g.title;
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: LamhahColors.royalDark,
        elevation: 0,
        toolbarHeight: 72,
        titleSpacing: 18,
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [LamhahColors.gold, LamhahColors.goldDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: LamhahColors.gold.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(Icons.admin_panel_settings_rounded,
                color: LamhahColors.royalDark, size: 24),
          ),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text(
              'لوحة الإدارة',
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _activeGroupTitle,
              style: TextStyle(
                color: LamhahColors.gold.withValues(alpha: 0.92),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ]),
        ]),
        actions: const [CurrencySelectorAction(darkBackground: true), SizedBox(width: 6)],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: TabBar(
            controller: _tab,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: LamhahColors.gold,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            indicatorSize: TabBarIndicatorSize.tab,
            splashFactory: InkRipple.splashFactory,
            tabs: [
              for (final section in _sections)
                Tab(icon: Icon(section.icon, size: 19), text: section.label),
            ],
          ),
        ),
      ),
      body: _contentArea(),
    );
  }

  // ─────────── shared content area ───────────
  // Full-height centered column; scrollable sections
  // (overview, wallets, announcements, lists) keep their
  // own bounded scroll views.
  Widget _contentArea() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Expanded(child: SizedBox()),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: SizedBox(
            width: double.infinity,
            child: IndexedStack(
              index: _tab.index,
              children: [
                for (var i = 0; i < _sections.length; i++)
                  _sections[i].build(i == 0),
              ],
            ),
          ),
        ),
        const Expanded(child: SizedBox()),
      ],
    );
  }
}
