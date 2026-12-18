import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../../core/perf_cache.dart';

// Asset maps shared across atlas pages
const Map<String, String> kAtlasSystemImages = {
  'skeletal': 'assets/atlas/skeletal_system.jpg',
  'muscular': 'assets/atlas/muscular_system.jpg',
  'nervous': 'assets/atlas/nervous_system.jpg',
  'cardiovascular': 'assets/atlas/cardiovascular_system.jpg',
  'respiratory': 'assets/atlas/respiratory_system.jpg',
  'digestive': 'assets/atlas/digestive_system.jpg',
  'urinary': 'assets/atlas/urinary_system.jpg',
  'reproductive': 'assets/atlas/reproductive_system.jpg',
  'endocrine': 'assets/atlas/endocrine_system.jpg',
  'lymphatic': 'assets/atlas/lymphatic_system.jpg',
  'skin_senses': 'assets/atlas/skin_senses_system.jpg',
};

const Map<String, String> kAtlasOrganImages = {
  'brain': 'assets/atlas/organs/brain.jpg',
  'heart': 'assets/atlas/organs/heart.jpg',
  'lungs': 'assets/atlas/organs/lungs.jpg',
  'liver': 'assets/atlas/organs/liver.jpg',
  'kidney': 'assets/atlas/organs/kidney.jpg',
  'stomach': 'assets/atlas/organs/stomach.jpg',
  'eye': 'assets/atlas/organs/eye.jpg',
  'skull': 'assets/atlas/organs/skull.jpg',
  'spinal-cord': 'assets/atlas/organs/spinal_cord.jpg',
  'femur': 'assets/atlas/organs/femur.jpg',
  // Batch 2 (10 more)
  'skin': 'assets/atlas/organs/skin.jpg',
  'diaphragm': 'assets/atlas/organs/diaphragm.jpg',
  'spleen': 'assets/atlas/organs/spleen.jpg',
  'pancreas': 'assets/atlas/organs/pancreas.jpg',
  'small-intestine': 'assets/atlas/organs/small_intestine.jpg',
  'large-intestine': 'assets/atlas/organs/large_intestine.jpg',
  'bladder': 'assets/atlas/organs/bladder.jpg',
  'trachea': 'assets/atlas/organs/trachea.jpg',
  'thyroid': 'assets/atlas/organs/thyroid.jpg',
  'cerebellum': 'assets/atlas/organs/cerebellum.jpg',
};

// ======================================================
// LAMHAH MEDICAL ATLAS — Real anatomical atlas
// 11 body systems, ~42 organs with verified Arabic
// anatomical descriptions + educational illustrations.
// Global search across all organs lets users find any
// body part instantly and see its detailed, clinically
// accurate explanation.
// ======================================================

class MedicalAtlasPage extends StatefulWidget {
  const MedicalAtlasPage({super.key});

  @override
  State<MedicalAtlasPage> createState() => _MedicalAtlasPageState();
}

class _MedicalAtlasPageState extends State<MedicalAtlasPage> {
  bool loading = true;
  List<Map<String, dynamic>> systems = [];
  List<Map<String, dynamic>> allOrgans = [];
  Map<String, int> organCounts = {};
  String searchQuery = '';

  static String? systemImageFor(String slug) => kAtlasSystemImages[slug];
  static String? organImageFor(String slug) => kAtlasOrganImages[slug];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final uid = supabase.auth.currentUser?.id;
    LamhahPerfCache.instance.ensureAuthBound(supabase);
    final cached = LamhahPerfCache.instance.get<Map<String, dynamic>>('medical_atlas', uid: uid);
    if (cached != null) {
      setState(() {
        systems = List<Map<String, dynamic>>.from(cached['systems'] as List);
        allOrgans = List<Map<String, dynamic>>.from(cached['organs'] as List);
        organCounts = Map<String, int>.from(cached['counts'] as Map);
        loading = false;
      });
    } else {
      setState(() => loading = true);
    }

    try {
      List<Map<String, dynamic>> sysList = [];
      List<Map<String, dynamic>> orgList = [];
      await Future.wait([
        () async {
          final sysRows = await supabase.from('atlas_systems').select('id, slug, name_ar, name_en, description, icon').eq('is_active', true).order('sort_order');
          sysList = List<Map<String, dynamic>>.from(sysRows);
        }(),
        () async {
          final orgRows = await supabase.from('atlas_organs').select('*').eq('is_active', true).order('sort_order');
          orgList = List<Map<String, dynamic>>.from(orgRows);
        }(),
      ]);
      final counts = <String, int>{};
      for (final o in orgList) {
        final sid = o['system_id'].toString();
        counts[sid] = (counts[sid] ?? 0) + 1;
      }
      LamhahPerfCache.instance.set(
        'medical_atlas',
        {'systems': sysList, 'organs': orgList, 'counts': counts},
        uid: uid,
      );
      if (!mounted) return;
      setState(() {
        systems = sysList;
        allOrgans = orgList;
        organCounts = counts;
        loading = false;
      });
    } catch (_) { if (mounted) setState(() => loading = false); }
  }

  List<Map<String, dynamic>> _matchingOrgans(String q) {
    if (q.trim().isEmpty) return const [];
    final ql = q.toLowerCase();
    return allOrgans.where((o) {
      final ar = (o['name_ar'] ?? '').toString();
      final en = (o['name_en'] ?? '').toString().toLowerCase();
      final mt = (o['medical_term'] ?? '').toString().toLowerCase();
      final fn = (o['function'] ?? '').toString();
      final loc = (o['location'] ?? '').toString();
      final dis = (o['related_conditions'] ?? '').toString();
      return ar.contains(q) || en.contains(ql) || mt.contains(ql) ||
             fn.contains(q) || loc.contains(q) || dis.contains(q);
    }).toList();
  }

  String _systemNameFor(String systemId) {
    for (final s in systems) {
      if (s['id'].toString() == systemId.toString()) return s['name_ar'].toString();
    }
    return '';
  }

  IconData _systemIcon(String slug) => switch (slug) {
        'skeletal' => Icons.accessibility_new_rounded,
        'muscular' => Icons.fitness_center_rounded,
        'nervous' => Icons.psychology_rounded,
        'cardiovascular' => Icons.favorite_rounded,
        'respiratory' => Icons.air_rounded,
        'digestive' => Icons.restaurant_rounded,
        'urinary' => Icons.water_drop_rounded,
        'reproductive' => Icons.family_restroom_rounded,
        'endocrine' => Icons.bubble_chart_rounded,
        'lymphatic' => Icons.shield_outlined,
        'skin_senses' => Icons.visibility_outlined,
        _ => Icons.science_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final filteredSystems = searchQuery.trim().isEmpty
        ? systems
        : systems.where((s) => s['name_ar'].toString().contains(searchQuery) ||
                               s['name_en'].toString().toLowerCase().contains(searchQuery.toLowerCase()) ||
                               s['description'].toString().contains(searchQuery)).toList();
    final matchedOrgans = _matchingOrgans(searchQuery);

    return Scaffold(
      appBar: AppBar(title: const Text('أطلس لمحة الطبي')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF4F46E5)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: LamhahColors.gold.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(Icons.personal_injury_rounded, color: LamhahColors.gold, size: 32),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('أطلس لمحة الطبي', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                              SizedBox(height: 4),
                              Text('مرجع تشريحي دقيق: ابحث عن أي عضو واحصل على شرح مفصَّل للموقع والوظيفة والتركيب والأهمية السريرية.',
                                  style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.5)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text('إجمالي الأعضاء في الأطلس: ${allOrgans.length} عضو عبر ${systems.length} أجهزة',
                        style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
                    child: TextField(
                      onChanged: (v) => setState(() => searchQuery = v),
                      decoration: InputDecoration(
                        hintText: 'ابحث عن عضو أو جهاز أو مرض...',
                        prefixIcon: const Icon(Icons.search_rounded, color: LamhahColors.navy),
                        suffixIcon: searchQuery.isNotEmpty ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => setState(() => searchQuery = ''),
                        ) : null,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Global organ search results
                  if (matchedOrgans.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        Icon(Icons.search_rounded, color: LamhahColors.emerald, size: 18),
                        SizedBox(width: 6),
                        Text('نتائج البحث في الأعضاء', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                      ]),
                    ),
                    ...matchedOrgans.take(20).map((o) => Card(
                          margin: const EdgeInsets.only(bottom: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: LamhahColors.softBlue,
                              child: const Icon(Icons.medical_services_rounded, color: LamhahColors.navy, size: 18),
                            ),
                            title: Text(o['name_ar'].toString(), style: const TextStyle(fontWeight: FontWeight.bold, color: LamhahColors.navy, fontSize: 13.5)),
                            subtitle: Text('${_systemNameFor(o['system_id'].toString())}  •  ${o['medical_term'].toString().isNotEmpty ? o['medical_term'] : o['name_en']}',
                                style: const TextStyle(fontSize: 11, color: Colors.black54)),
                            trailing: const Icon(Icons.chevron_left_rounded, color: Colors.black45),
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AtlasOrganPage(organ: o))),
                          ),
                        )),
                    if (matchedOrgans.length > 20)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Center(child: Text('... و${matchedOrgans.length - 20} نتيجة إضافية', style: const TextStyle(fontSize: 12, color: Colors.black45))),
                      ),
                    const SizedBox(height: 14),
                  ],

                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('أجهزة الجسم', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                  ),
                  if (filteredSystems.isEmpty && matchedOrgans.isEmpty)
                    const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد نتائج مطابقة.')))),
                  ...filteredSystems.asMap().entries.map((e) {
                    final idx = e.key;
                    final s = e.value;
                    final count = organCounts[s['id'].toString()] ?? 0;
                    final palettes = [
                      [const Color(0xFFDC2626), const Color(0xFF991B1B)],
                      [const Color(0xFF2563EB), const Color(0xFF1E3A8A)],
                      [const Color(0xFF059669), const Color(0xFF064E3B)],
                      [const Color(0xFFD97706), const Color(0xFF78350F)],
                      [const Color(0xFF7C3AED), const Color(0xFF4C1D95)],
                      [const Color(0xFFDB2777), const Color(0xFF831843)],
                      [const Color(0xFF0891B2), const Color(0xFF164E63)],
                      [const Color(0xFFEA580C), const Color(0xFF7C2D12)],
                      [const Color(0xFF65A30D), const Color(0xFF365314)],
                      [const Color(0xFF0F766E), const Color(0xFF134E4A)],
                      [const Color(0xFF4F46E5), const Color(0xFF312E81)],
                    ];
                    final c1 = palettes[idx % palettes.length][0];
                    final c2 = palettes[idx % palettes.length][1];
                    final imgPath = kAtlasSystemImages[s['slug'].toString()];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      child: InkWell(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AtlasSystemPage(system: s))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (imgPath != null)
                              SizedBox(
                                height: 140,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      imgPath,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(colors: [c2, c1], begin: Alignment.centerRight, end: Alignment.centerLeft),
                                        ),
                                        child: Center(child: Icon(_systemIcon(s['slug'].toString()), color: Colors.white, size: 56)),
                                      ),
                                    ),
                                    Container(decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [Colors.black.withValues(alpha: 0.15), Colors.black.withValues(alpha: 0.55)],
                                      ),
                                    )),
                                    Positioned(
                                      bottom: 10, right: 14,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(20)),
                                        child: Text('$count عضو', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                                      ),
                                    ),
                                    Positioned(
                                      top: 12, left: 12,
                                      child: Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(14)),
                                        child: Icon(_systemIcon(s['slug'].toString()), color: Colors.white, size: 24),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [c2, c1], begin: Alignment.centerRight, end: Alignment.centerLeft),
                                ),
                                child: Row(children: [
                                  Container(
                                    width: 56, height: 56,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Icon(_systemIcon(s['slug'].toString()), color: Colors.white, size: 28),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(s['name_ar'].toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.18),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text('$count عضو', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ]),
                              ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Expanded(
                                      child: Text(s['name_ar'].toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: LamhahColors.navy)),
                                    ),
                                    const Icon(Icons.chevron_left_rounded, color: Colors.black45),
                                  ]),
                                  const SizedBox(height: 4),
                                  Text(s['description'].toString(),
                                      maxLines: 2, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.5)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }
}

// ---- System → Organs list ----

class AtlasSystemPage extends StatefulWidget {
  final Map<String, dynamic> system;
  const AtlasSystemPage({super.key, required this.system});

  @override
  State<AtlasSystemPage> createState() => _AtlasSystemPageState();
}

class _AtlasSystemPageState extends State<AtlasSystemPage> {
  bool loading = true;
  List<Map<String, dynamic>> organs = [];
  String search = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final rows = await supabase.from('atlas_organs').select('*').eq('system_id', widget.system['id'].toString()).eq('is_active', true).order('sort_order');
      if (!mounted) return;
      setState(() { organs = List<Map<String, dynamic>>.from(rows); loading = false; });
    } catch (_) { if (mounted) setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = search.trim().isEmpty
        ? organs
        : organs.where((o) => o['name_ar'].toString().contains(search) ||
                               o['name_en'].toString().toLowerCase().contains(search.toLowerCase()) ||
                               (o['function'] ?? '').toString().contains(search) ||
                               (o['related_conditions'] ?? '').toString().contains(search)).toList();
    final img = kAtlasSystemImages[widget.system['slug'].toString()];
    return Scaffold(
      appBar: AppBar(title: Text(widget.system['name_ar'].toString())),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  if (img != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        height: 180,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              img,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: LamhahColors.navy,
                                child: const Center(child: Icon(Icons.science_rounded, color: Colors.white, size: 64)),
                              ),
                            ),
                            Container(decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black.withValues(alpha: 0.7)],
                              ),
                            )),
                            Positioned(
                              left: 16, right: 16, bottom: 14,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(widget.system['name_ar'].toString(),
                                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 2),
                                  Text('${organs.length} عضو', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  if (widget.system['description'].toString().isNotEmpty)
                    Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(widget.system['description'].toString(), style: const TextStyle(height: 1.7, fontSize: 13.5, color: Colors.black87)))),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
                    child: TextField(
                      onChanged: (v) => setState(() => search = v),
                      decoration: InputDecoration(
                        hintText: 'ابحث داخل هذا الجهاز...',
                        prefixIcon: const Icon(Icons.search_rounded, color: LamhahColors.navy),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (filtered.isEmpty)
                    const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد نتائج مطابقة.')))),
                  ...filtered.map((o) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: LamhahColors.softBlue,
                            child: Icon(Icons.circle_outlined, color: LamhahColors.navy, size: 20),
                          ),
                          title: Text(o['name_ar'].toString(), style: const TextStyle(fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                          subtitle: Text(o['medical_term'].toString().isNotEmpty ? o['medical_term'].toString() : o['name_en'].toString(), style: const TextStyle(fontSize: 12, color: Colors.black54)),
                          trailing: const Icon(Icons.chevron_left_rounded, color: Colors.black45),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AtlasOrganPage(organ: o))),
                        ),
                      )),
                ],
              ),
            ),
    );
  }
}

// ---- Organ detail page ----

class AtlasOrganPage extends StatefulWidget {
  final Map<String, dynamic> organ;
  const AtlasOrganPage({super.key, required this.organ});

  @override
  State<AtlasOrganPage> createState() => _AtlasOrganPageState();
}

class _AtlasOrganPageState extends State<AtlasOrganPage> {
  bool loadingQuiz = true;
  List<Map<String, dynamic>> questions = [];
  Map<int, int> answers = {};
  bool submitted = false;
  // Lamhah 2.0: server-graded results (answer keys are private server-side).
  int _serverScore = 0;
  int _serverTotal = 0;
  Map<String, bool> _correctById = {};

  @override
  void initState() {
    super.initState();
    loadQuiz();
  }

  Future<void> loadQuiz() async {
    try {
      final rows = await supabase.from('atlas_quiz_questions').select('*').eq('organ_id', widget.organ['id'].toString()).order('sort_order');
      if (!mounted) return;
      setState(() { questions = List<Map<String, dynamic>>.from(rows); loadingQuiz = false; });
    } catch (_) { if (mounted) setState(() => loadingQuiz = false); }
  }

  Future<void> submitQuiz() async {
    try {
      // Lamhah 2.0: grading happens on the server; attempts keep their full
      // history (append-only). Answers are keyed by question id.
      final answersById = <String, dynamic>{
        for (final e in answers.entries)
          questions[e.key]['id'].toString(): e.value,
      };
      final res = await supabase.rpc('submit_atlas_quiz', params: {
        'p_organ_id': widget.organ['id'].toString(),
        'p_answers': answersById,
      });
      final map = Map<String, dynamic>.from(res as Map);
      _serverScore = (map['score'] as num?)?.toInt() ?? 0;
      _serverTotal = (map['total'] as num?)?.toInt() ?? questions.length;
      _correctById = {
        for (final e in (map['per_question'] as List? ?? []))
          ((e as Map)['id'] as String): (e)['correct'] == true,
      };
    } catch (_) {}
    if (!mounted) return;
    setState(() => submitted = true);
  }

  Widget _section(String title, String body, IconData icon, {Color color = LamhahColors.navy}) {
    if (body.trim().isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
            ]),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(fontSize: 13.5, height: 1.8, color: Colors.black87)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.organ;
    final slug = o['slug'].toString();
    final dbImage = (o['image_url'] ?? '').toString();
    final assetImage = kAtlasOrganImages[slug];
    final imageUrl = dbImage.isNotEmpty ? dbImage : (assetImage ?? '');
    final hasImage = imageUrl.isNotEmpty && (imageUrl.startsWith('http') || imageUrl.startsWith('/') || imageUrl.startsWith('assets/'));

    return Scaffold(
      appBar: AppBar(title: Text(o['name_ar'].toString())),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // Hero card
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF312E81), Color(0xFF4F46E5)], begin: Alignment.topRight, end: Alignment.bottomLeft),
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasImage)
                  Container(
                    width: double.infinity,
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: imageUrl.startsWith('http')
                        ? Image.network(imageUrl, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox.shrink())
                        : Image.asset(imageUrl, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o['name_ar'].toString(), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(o['name_en'].toString(), style: const TextStyle(color: LamhahColors.gold, fontSize: 14, fontWeight: FontWeight.w600)),
                      if (o['medical_term'].toString().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Text('المصطلح الطبي: ${o['medical_term']}', style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          _section('📍 الموقع التشريحي', o['location'].toString(), Icons.place_outlined, color: const Color(0xFF0C274C)),
          _section('⚙️ الوظيفة', o['function'].toString(), Icons.play_circle_outline_rounded, color: const Color(0xFF0D9488)),
          _section('🔬 التركيب', o['structure'].toString(), Icons.widgets_outlined, color: const Color(0xFF7C3AED)),
          _section('🔗 العلاقات التشريحية', o['relations'].toString(), Icons.hub_outlined, color: const Color(0xFF475569)),
          _section('🩸 التروية الدموية', o['blood_supply'].toString(), Icons.bloodtype_outlined, color: const Color(0xFFDC2626)),
          _section('⚡ التعصيب', o['innervation'].toString(), Icons.monitor_heart_outlined, color: const Color(0xFFD97706)),
          _section('🏥 الأهمية السريرية', o['clinical_significance'].toString(), Icons.local_hospital_outlined, color: const Color(0xFFEA580C)),
          _section('🦠 الأمراض والحالات المرتبطة', o['related_conditions'].toString(), Icons.healing_outlined, color: const Color(0xFFDB2777)),

          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: LamhahColors.softBlue.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: LamhahColors.navy.withValues(alpha: 0.15)),
            ),
            child: Row(children: const [
              Icon(Icons.info_outline_rounded, size: 18, color: LamhahColors.navy),
              SizedBox(width: 10),
              Expanded(child: Text(
                'المعلومات الواردة هنا هي لأغراض تعليمية فقط ولا تُغني عن استشارة الطبيب المختص.',
                style: TextStyle(fontSize: 11.5, color: Colors.black54, height: 1.5),
              )),
            ]),
          ),

          const SizedBox(height: 18),
          const Text('اختبار سريع', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
          const SizedBox(height: 6),
          Text('اختبر معلوماتك عن ${o['name_ar']}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 10),
          if (loadingQuiz) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
          if (!loadingQuiz && questions.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(20), child: Center(child: Text('لا توجد أسئلة اختبار لهذا العضو بعد.', style: TextStyle(color: Colors.black54))))),
          if (!loadingQuiz && questions.isNotEmpty) ...[
            for (int i = 0; i < questions.length; i++) ...[
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. ${questions[i]['question']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                      const SizedBox(height: 8),
                      ...((questions[i]['choices'] as List).asMap().entries.map((e) {
                        final idx = e.key;
                        final correct = _correctById[questions[i]['id'].toString()] == true;
                        final selected = answers[i] == idx;
                        Color? bg;
                        if (submitted) {
                          if (correct) bg = Colors.green.withValues(alpha: 0.15);
                          else if (selected) bg = Colors.red.withValues(alpha: 0.15);
                        } else if (selected) {
                          bg = LamhahColors.softBlue;
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: submitted ? null : () => setState(() => answers[i] = idx),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: bg ?? Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.black12)),
                              child: Row(children: [
                                Icon(submitted
                                      ? (correct ? Icons.check_circle : (selected ? Icons.cancel : Icons.radio_button_off))
                                      : (selected ? Icons.radio_button_checked : Icons.radio_button_off),
                                    size: 18,
                                    color: submitted
                                        ? (correct ? Colors.green : (selected ? Colors.red : Colors.black45))
                                        : (selected ? LamhahColors.blue : Colors.black45)),
                                const SizedBox(width: 8),
                                Expanded(child: Text(e.value.toString(), style: const TextStyle(fontSize: 13.5))),
                              ]),
                            ),
                          ),
                        );
                      })),
                      if (submitted && (questions[i]['explanation'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(8)),
                          child: Text('💡 ${questions[i]['explanation']}', style: const TextStyle(fontSize: 12, height: 1.5)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            SizedBox(
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                onPressed: submitted ? null : () {
                  if (answers.length != questions.length) {
                    showMessage(context, 'أجب عن جميع الأسئلة أولاً', isError: true);
                    return;
                  }
                  submitQuiz();
                },
                child: Text(submitted ? 'تم تسجيل النتيجة ✓' : 'إرسال الإجابات'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
