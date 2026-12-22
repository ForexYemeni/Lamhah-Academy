import 'package:flutter/material.dart';
import '../../core/app_core.dart';
import '../clinical_cases/clinical_cases_simulator_page.dart';
import '../emergency_center/emergency_center_page.dart';
import '../icu_simulation/icu_simulation_center_page.dart';
import '../interactive_courses/ecg_mastery_page.dart';
import '../virtual_hospital/lamhah_virtual_hospital_page.dart';
import 'courses_pages.dart';

/// Luxury 3-Tab Courses Hub:
/// 1) الدورات العادية (مع تصفية بالأقسام الطبية)
/// 2) الدورات التفاعلية (مستقلة مع تصفية بالأقسام الطبية)
/// 3) المحاكاة السريرية (مستقلة: المستشفى الافتراضي، الطوارئ، العناية، بنك الحالات)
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
          .select('id, slug, title, description, price_usd, category_id')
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

  Widget _buildInteractiveTab() {
    if (loadingInteractive) {
      return const Center(child: CircularProgressIndicator());
    }
    final filtered = selectedInteractiveCatId == null
        ? interactiveCourses
        : interactiveCourses
            .where((c) => c['category_id']?.toString() == selectedInteractiveCatId)
            .toList();

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: Text('الكل (${interactiveCourses.length})'),
                  selected: selectedInteractiveCatId == null,
                  selectedColor: LamhahColors.navy,
                  labelStyle: TextStyle(
                    color: selectedInteractiveCatId == null ? Colors.white : LamhahColors.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => selectedInteractiveCatId = null),
                ),
              ),
              ...categories.map((cat) {
                final cid = cat['id'].toString();
                final count = interactiveCourses
                    .where((c) => c['category_id']?.toString() == cid)
                    .length;
                if (count == 0) return const SizedBox.shrink();
                final isSel = selectedInteractiveCatId == cid;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text('${cat['name']} ($count)'),
                    selected: isSel,
                    selectedColor: LamhahColors.navy,
                    labelStyle: TextStyle(
                      color: isSel ? Colors.white : LamhahColors.navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => selectedInteractiveCatId = cid),
                  ),
                );
              }),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'لا توجد دورات تفاعلية في هذا القسم حالياً',
                    style: TextStyle(color: Colors.black54),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: filtered.length,
                  itemBuilder: (_, idx) {
                    final ic = filtered[idx];
                    final slug = (ic['slug'] ?? '').toString();
                    final title = (ic['title'] ?? '').toString();
                    final desc = (ic['description'] ?? '').toString();
                    final price = (ic['price_usd'] as num?)?.toDouble() ?? 0;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: const Color(0xFFD4AF37).withOpacity(0.4),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const EcgMasteryInteractivePage(),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF0A1D3D), Color(0xFF1A3A73)],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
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
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14.5,
                                        color: LamhahColors.navy,
                                      ),
                                    ),
                                    if (desc.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        desc,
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
                                  color: const Color(0xFFD4AF37).withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  price <= 0 ? 'مجاني' : '\$${price.toStringAsFixed(0)}',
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
        title: 'المستشفى الافتراضي — Lamhah Virtual Hospital',
        subtitle: 'استقبال الحالات الحية، الفرز السريري، الفحوصات، التشخيص والعلاج التفاعلي',
        icon: Icons.local_hospital_rounded,
        accent: const Color(0xFF0A1D3D),
        page: const LamhahVirtualHospitalPage(),
      ),
      (
        title: 'مركز الطوارئ والإنعاش — Lamhah Emergency Center',
        subtitle: 'محاكاة حية لحالات الطوارئ والإنعاش القلبي الرئوي واتخاذ القرار السريع',
        icon: Icons.emergency_rounded,
        accent: const Color(0xFF991B1B),
        page: const LamhahEmergencyCenterPage(),
      ),
      (
        title: 'مركز محاكاة العناية المركزة — ICU Simulation Center',
        subtitle: 'إدارة مرضى العناية المركزة، الشاشات الحيوية، المضخات والتنفس الصناعي',
        icon: Icons.monitor_heart_rounded,
        accent: const Color(0xFF0F766E),
        page: const LamhahIcuSimulationCenterPage(),
      ),
      (
        title: 'بنك الحالات السريرية التفاعلية (50 حالة)',
        subtitle: 'تحديات سريرية حقيقية متعددة التخصصات مع تقييم فوري وشرح أكاديمي',
        icon: Icons.biotech_rounded,
        accent: const Color(0xFF4338CA),
        page: const ClinicalCasesSimulatorPage(),
      ),
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: sims.length,
      itemBuilder: (_, idx) {
        final s = sims[idx];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [s.accent, s.accent.withOpacity(0.82)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFD4AF37).withOpacity(0.65),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: s.accent.withOpacity(0.22),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => s.page),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFD4AF37).withOpacity(0.6),
                      ),
                    ),
                    child: Icon(s.icon, color: const Color(0xFFF5D76E), size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.subtitle,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.86),
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Color(0xFFF5D76E),
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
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
            const CoursesCatalogPage(),
            _buildInteractiveTab(),
            _buildSimulationsTab(),
          ],
        ),
      ),
    );
  }
}
