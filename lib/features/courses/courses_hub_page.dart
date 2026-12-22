import 'package:flutter/material.dart';
import '../../core/app_core.dart';
import '../clinical_cases/clinical_cases_simulator_page.dart';
import '../emergency_center/emergency_center_page.dart';
import '../icu_simulation/icu_simulation_center_page.dart';
import '../interactive_courses/ecg_mastery_page.dart';
import '../interactive_courses/interactive_courses_admin_page.dart';
import '../virtual_hospital/lamhah_virtual_hospital_page.dart';
import 'courses_pages.dart';

/// Luxury 3-Tab Courses Hub:
/// 1) الدورات العادية فقط (مع تصفية بالأقسام الطبية)
/// 2) الدورات التفاعلية فقط (مع تصفية بالأقسام الطبية + شارة التخصص على كل بطاقة)
/// 3) المحاكاة السريرية (تفتح وتعمل مباشرة داخل نفس الصفحة بشكل فاخر)
class CoursesHubPage extends StatefulWidget {
  const CoursesHubPage({super.key});

  @override
  State<CoursesHubPage> createState() => _CoursesHubPageState();
}

class _CoursesHubPageState extends State<CoursesHubPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool loadingInteractive = true;
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> interactiveCourses = [];
  String? selectedInteractiveCatId;
  int selectedSimIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadInteractive();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInteractive() async {
    try {
      final cats = await supabase
          .from('categories')
          .select('id, name, slug')
          .order('name', ascending: true);
      final ic = await supabase
          .from('interactive_courses')
          .select('*, categories(name)')
          .eq('is_published', true)
          .order('created_at', ascending: true);
      if (!mounted) return;
      setState(() {
        categories = List<Map<String, dynamic>>.from(cats as List);
        interactiveCourses = List<Map<String, dynamic>>.from(ic as List);
        loadingInteractive = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loadingInteractive = false);
    }
  }

  Widget _specialtyPill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? LamhahColors.navy : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected
                  ? const Color(0xFFD4AF37)
                  : LamhahColors.navy.withValues(alpha: 0.22),
              width: selected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: LamhahColors.navy.withValues(alpha: selected ? 0.18 : 0.05),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFFF5D76E) : LamhahColors.navy,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInteractiveTab() {
    if (loadingInteractive) {
      return const Center(
        child: CircularProgressIndicator(color: LamhahColors.navy),
      );
    }
    final filtered = selectedInteractiveCatId == null
        ? interactiveCourses
        : interactiveCourses
            .where((c) => c['category_id']?.toString() == selectedInteractiveCatId)
            .toList();

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          decoration: BoxDecoration(
            color: LamhahColors.scaffoldBg,
            border: Border(
              bottom: BorderSide(
                color: LamhahColors.navy.withValues(alpha: 0.08),
              ),
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _specialtyPill(
                  label: 'الكل (${interactiveCourses.length})',
                  selected: selectedInteractiveCatId == null,
                  onTap: () => setState(() => selectedInteractiveCatId = null),
                ),
                ...categories.map((cat) {
                  final cid = cat['id'].toString();
                  final count = interactiveCourses
                      .where((c) => c['category_id']?.toString() == cid)
                      .length;
                  if (count == 0) return const SizedBox.shrink();
                  return _specialtyPill(
                    label: '${cat['name']} ($count)',
                    selected: selectedInteractiveCatId == cid,
                    onTap: () => setState(() => selectedInteractiveCatId = cid),
                  );
                }),
              ],
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'لا توجد دورات تفاعلية في هذا القسم حالياً',
                    style: TextStyle(color: Colors.black54, fontSize: 14),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: filtered.length,
                  itemBuilder: (_, idx) {
                    final ic = filtered[idx];
                    final title = (ic['title'] ?? '').toString();
                    final subtitle = (ic['subtitle'] ?? '').toString();
                    final price = (ic['price_usd'] as num?)?.toDouble() ?? 0;
                    final catName =
                        ((ic['categories'] as Map?)?['name'] ?? 'تخصص طبي')
                            .toString();
                    return Card(
                      elevation: 3,
                      shadowColor: LamhahColors.navy.withValues(alpha: 0.12),
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: const Color(0xFFD4AF37).withValues(alpha: 0.5),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          final builtIn = (ic['built_in_key'] ?? '').toString();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => builtIn == 'ecg_mastery'
                                  ? const EcgMasteryInteractivePage()
                                  : DynamicInteractiveCoursePage(course: ic),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF0A1D3D), Color(0xFF1A3A73)],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFD4AF37)
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Color(0xFFD4AF37),
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 3,
                                      ),
                                      margin: const EdgeInsets.only(bottom: 6),
                                      decoration: BoxDecoration(
                                        color: LamhahColors.navy
                                            .withValues(alpha: 0.09),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        catName,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: LamhahColors.navy,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14.5,
                                        color: LamhahColors.navy,
                                      ),
                                    ),
                                    if (subtitle.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        subtitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD4AF37)
                                      .withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  price <= 0
                                      ? 'مجاني'
                                      : '\$${price.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: LamhahColors.navy,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSimulationsTab() {
    final sims = [
      (
        label: 'المستشفى الافتراضي',
        icon: Icons.local_hospital_rounded,
        accent: const Color(0xFF0A1D3D),
        page: const LamhahVirtualHospitalPage(),
      ),
      (
        label: 'مركز الطوارئ',
        icon: Icons.emergency_rounded,
        accent: const Color(0xFF991B1B),
        page: const LamhahEmergencyCenterPage(),
      ),
      (
        label: 'العناية المركزة ICU',
        icon: Icons.monitor_heart_rounded,
        accent: const Color(0xFF0F766E),
        page: const LamhahIcuSimulationCenterPage(),
      ),
      (
        label: 'بنك الحالات السريرية',
        icon: Icons.biotech_rounded,
        accent: const Color(0xFF4338CA),
        page: const ClinicalCasesSimulatorPage(),
      ),
    ];

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF07152E), Color(0xFF0F274D)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            border: Border(
              bottom: BorderSide(color: Color(0xFFD4AF37), width: 1.4),
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(sims.length, (i) {
                final s = sims[i];
                final isSel = selectedSimIndex == i;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => setState(() => selectedSimIndex = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: isSel
                            ? const Color(0xFFD4AF37)
                            : Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: isSel
                              ? const Color(0xFFF5D76E)
                              : Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            s.icon,
                            size: 16,
                            color: isSel
                                ? const Color(0xFF07152E)
                                : const Color(0xFFF5D76E),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            s.label,
                            style: TextStyle(
                              color: isSel
                                  ? const Color(0xFF07152E)
                                  : Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        Expanded(
          child: sims[selectedSimIndex].page,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الدورات والمحاكاة السريرية'),
          bottom: TabBar(
            controller: _tabCtrl,
            indicatorColor: const Color(0xFFD4AF37),
            indicatorWeight: 3,
            labelColor: const Color(0xFFF5D76E),
            unselectedLabelColor: Colors.white,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
            tabs: const [
              Tab(text: 'الدورات العادية'),
              Tab(text: 'الدورات التفاعلية'),
              Tab(text: 'المحاكاة السريرية'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            const CoursesCatalogPage(embeddedInHub: true),
            _buildInteractiveTab(),
            _buildSimulationsTab(),
          ],
        ),
      ),
    );
  }
}
