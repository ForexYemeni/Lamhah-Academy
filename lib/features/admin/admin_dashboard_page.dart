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
// Single, fully-integrated admin surface. Merges the
// former "لوحة الإدارة الكاملة" (full admin) with the
// former "الأعضاء والمحافظ والإعلانات" (users/wallets/
// announcements) into ONE panel. All sections reuse the
// exact same implementations and Supabase calls as before —
// no features are lost or duplicated.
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
  final IconData icon;
  final List<_SectionDef> sections;

  const _GroupDef({required this.title, required this.icon, required this.sections});
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  late _SectionDef _selected;

  static const _sidebarWide = 1024.0;

  static final _groups = <_GroupDef>[
    _GroupDef(
      title: 'الرئيسية',
      icon: Icons.dashboard_rounded,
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
      icon: Icons.groups_rounded,
      sections: [
        _SectionDef(
          id: 'members',
          label: 'أعضاء المنصة',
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
      icon: Icons.apps_rounded,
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
    _selected = _sections.first;
  }

  void _select(_SectionDef section) {
    if (_selected.id == section.id) return;
    setState(() => _selected = section);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _sidebarWide;
        if (wide) return _buildWide(context);
        return _buildCompact(context);
      },
    );
  }

  // ─────────── Wide layout: sidebar (right, RTL) + content ───────────
  Widget _buildWide(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      body: Row(
        children: [
          // ── sidebar (right side in RTL layout) ──
          _buildSidebar(context),
          // ── content (left side in RTL layout) ──
          Expanded(
            child: Column(
              children: [
                _buildWideHeader(context),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: KeyedSubtree(
                      key: ValueKey(_selected.id),
                      child: _contentArea(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(BuildContext context) {
    final selectedId = _selected.id;

    return Container(
      width: 300,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [LamhahColors.royalDark, LamhahColors.navy, LamhahColors.royalDark],
        ),
        border: Border(left: BorderSide(color: Color(0x26E7C77A), width: 1)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // ── brand area ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              child: Row(children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [LamhahColors.gold, LamhahColors.goldDeep],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: LamhahColors.gold.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 5))],
                  ),
                  child: const Icon(Icons.admin_panel_settings_rounded, color: LamhahColors.royalDark, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'لوحة الإدارة',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'مركز التحكم المركزي',
                        style: TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ]),
            ),
            Container(height: 1, color: Colors.white10),
            // ── nav ──
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
                children: [
                  for (final group in _groups) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 14, 6),
                      child: Row(children: [
                        Icon(group.icon, size: 15, color: LamhahColors.gold.withValues(alpha: 0.85)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            group.title,
                            style: TextStyle(
                              color: LamhahColors.gold.withValues(alpha: 0.85),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        Container(width: 28, height: 1, color: LamhahColors.gold.withValues(alpha: 0.35)),
                      ]),
                    ),
                    for (final section in group.sections)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            color: selectedId == section.id ? LamhahColors.gold.withValues(alpha: 0.16) : Colors.transparent,
                            borderRadius: BorderRadius.circular(13),
                            border: selectedId == section.id
                                ? Border.all(color: LamhahColors.gold.withValues(alpha: 0.55), width: 1)
                                : null,
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(13),
                              onTap: () => _select(section),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11.5),
                                child: Row(children: [
                                  Icon(
                                    section.icon,
                                    size: 20,
                                    color: selectedId == section.id ? LamhahColors.gold : Colors.white70,
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Text(
                                      section.label,
                                      style: TextStyle(
                                        color: selectedId == section.id ? Colors.white : Colors.white70,
                                        fontSize: 14,
                                        fontWeight: selectedId == section.id ? FontWeight.w700 : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (selectedId == section.id)
                                    const Icon(Icons.chevron_left_rounded, size: 19, color: LamhahColors.gold),
                                ]),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            // ── footer ──
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.22),
                border: const Border(top: BorderSide(color: Color(0x26FFFFFF))),
              ),
              child: Row(children: [
                Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: LamhahColors.gold.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.55), width: 1.2),
                  ),
                  child: const Icon(Icons.circle_notifications_rounded, color: LamhahColors.gold, size: 19),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Text(
                    'مركز القيادة المركزي\nللإدارة العليا',
                    style: TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.45, fontWeight: FontWeight.w500),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWideHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(26, 20, 26, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(bottom: BorderSide(color: Color(0x14123670))),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: LamhahColors.gold.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.45), width: 1),
          ),
          child: const Icon(Icons.all_inclusive_rounded, color: LamhahColors.goldDeep, size: 22),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _selected.label,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: LamhahColors.navy, letterSpacing: -0.3),
              ),
              const SizedBox(height: 2),
              Text(
                _selected.subtitle,
                style: const TextStyle(fontSize: 12.5, color: Colors.black54),
              ),
            ],
          ),
        ),
        const CurrencySelectorAction(),
      ]),
    );
  }

  // ─────────── Compact layout (mobile/tablet) ───────────
  Widget _buildCompact(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: LamhahColors.royalDark,
        elevation: 0,
        toolbarHeight: 68,
        titleSpacing: 18,
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [LamhahColors.gold, LamhahColors.goldDeep]),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.admin_panel_settings_rounded, color: LamhahColors.royalDark, size: 21),
          ),
          const SizedBox(width: 11),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text(
              'لوحة الإدارة',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.2),
            ),
            Text(
              'مركز التحكم المركزي',
              style: TextStyle(color: Colors.white60, fontSize: 10.5, fontWeight: FontWeight.w500),
            ),
          ]),
        ]),
        actions: const [CurrencySelectorAction()],
      ),
      body: Column(
        children: [
          // ── section chips ──
          Container(
            color: LamhahColors.royalDark,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final section in _sections)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          color: _selected.id == section.id
                              ? LamhahColors.gold.withValues(alpha: 0.18)
                              : Colors.white10,
                          borderRadius: BorderRadius.circular(22),
                          border: _selected.id == section.id
                              ? Border.all(color: LamhahColors.gold.withValues(alpha: 0.6), width: 1)
                              : null,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () => _select(section),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(section.icon,
                                    size: 16,
                                    color: _selected.id == section.id ? LamhahColors.gold : Colors.white70),
                                const SizedBox(width: 6),
                                Text(section.label,
                                    style: TextStyle(
                                      color: _selected.id == section.id ? Colors.white : Colors.white70,
                                      fontSize: 12.5,
                                      fontWeight: _selected.id == section.id ? FontWeight.w700 : FontWeight.w500,
                                    )),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // ── content ──
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: KeyedSubtree(
                key: ValueKey(_selected.id),
                child: _contentArea(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────── shared content area ───────────
  Widget _contentArea() {
    // Full height, centered with a max-width column. Scrollable sections
    // (wallets, announcements, lists) keep their own bounded scroll views.
    return Container(
      color: LamhahColors.scaffoldBg,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Expanded(child: SizedBox()),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: SizedBox(
              width: double.infinity,
              child: _selected.build(_selected.id == 'overview'),
            ),
          ),
          const Expanded(child: SizedBox()),
        ],
      ),
    );
  }
}
