import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

// ======================================================
// LAMHAH MEDICAL ATLAS — أطلس لمحة الطبي
// 11 body systems (seeded), organs, educational pages,
// quizzes. No fake 3D claims — real images + organized
// educational content, extensible schema.
// ======================================================

class MedicalAtlasPage extends StatefulWidget {
  const MedicalAtlasPage({super.key});

  @override
  State<MedicalAtlasPage> createState() => _MedicalAtlasPageState();
}

class _MedicalAtlasPageState extends State<MedicalAtlasPage> {
  bool loading = true;
  List<Map<String, dynamic>> systems = [];
  Map<String, int> organCounts = {};
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final rows = await supabase.from('atlas_systems').select('id, slug, name_ar, name_en, description, icon').eq('is_active', true).order('sort_order');
      final list = List<Map<String, dynamic>>.from(rows);
      final counts = <String, int>{};
      for (final s in list) {
        try {
          final c = await supabase.from('atlas_organs').select('id').eq('system_id', s['id'].toString()).eq('is_active', true);
          counts[s['id'].toString()] = (c as List).length;
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() { systems = list; organCounts = counts; loading = false; });
    } catch (_) { if (mounted) setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = searchQuery.trim().isEmpty
        ? systems
        : systems.where((s) => s['name_ar'].toString().contains(searchQuery) || s['name_en'].toString().toLowerCase().contains(searchQuery.toLowerCase())).toList();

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
                              Text('مرجع تشريحي تعليمي مُنظَّم حسب أجهزة الجسم مع صفحات تفصيلية واختبارات تفاعلية',
                                  style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.5)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
                    child: TextField(
                      onChanged: (v) => setState(() => searchQuery = v),
                      decoration: InputDecoration(
                        hintText: 'ابحث عن جهاز أو عضو...',
                        prefixIcon: const Icon(Icons.search_rounded, color: LamhahColors.navy),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('أجهزة الجسم', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                  ),
                  if (filtered.isEmpty)
                    const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد نتائج مطابقة.')))),
                  ...filtered.asMap().entries.map((e) {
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
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      child: InkWell(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _AtlasSystemPage(system: s))),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [c2, c1], begin: Alignment.centerRight, end: Alignment.centerLeft),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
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
                                    const SizedBox(height: 2),
                                    Text(s['description'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
                                    const SizedBox(height: 6),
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
                              const Icon(Icons.chevron_left_rounded, color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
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
}

// ---- System → Organs list ----

class _AtlasSystemPage extends StatefulWidget {
  final Map<String, dynamic> system;
  const _AtlasSystemPage({required this.system});

  @override
  State<_AtlasSystemPage> createState() => _AtlasSystemPageState();
}

class _AtlasSystemPageState extends State<_AtlasSystemPage> {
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
        : organs.where((o) => o['name_ar'].toString().contains(search) || o['name_en'].toString().toLowerCase().contains(search.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.system['name_ar'].toString())),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  if (widget.system['description'].toString().isNotEmpty)
                    Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(widget.system['description'].toString(), style: const TextStyle(height: 1.7, fontSize: 14, color: Colors.black87)))),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
                    child: TextField(
                      onChanged: (v) => setState(() => search = v),
                      decoration: InputDecoration(
                        hintText: 'ابحث عن عضو...',
                        prefixIcon: const Icon(Icons.search_rounded, color: LamhahColors.navy),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (filtered.isEmpty)
                    const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد أعضاء مضافة في هذا الجهاز بعد.')))),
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
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _AtlasOrganPage(organ: o))),
                        ),
                      )),
                ],
              ),
            ),
    );
  }
}

// ---- Organ detail page ----

class _AtlasOrganPage extends StatefulWidget {
  final Map<String, dynamic> organ;
  const _AtlasOrganPage({required this.organ});

  @override
  State<_AtlasOrganPage> createState() => _AtlasOrganPageState();
}

class _AtlasOrganPageState extends State<_AtlasOrganPage> {
  bool loadingQuiz = true;
  List<Map<String, dynamic>> questions = [];
  Map<int, int> answers = {};
  bool submitted = false;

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
    int score = 0;
    for (int i = 0; i < questions.length; i++) {
      if (answers[i] == (questions[i]['correct_index'] as num?)?.toInt()) score++;
    }
    final pct = questions.isEmpty ? 0 : ((score / questions.length) * 100).round();
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        await supabase.from('atlas_quiz_attempts').insert({
          'user_id': uid,
          'organ_id': widget.organ['id'].toString(),
          'score': score,
          'total': questions.length,
          'percentage': pct,
        });
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => submitted = true);
  }

  Widget _section(String title, String body, IconData icon) {
    if (body.trim().isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: LamhahColors.navy, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: LamhahColors.navy)),
            ]),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(fontSize: 13.5, height: 1.7)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.organ;
    return Scaffold(
      appBar: AppBar(title: Text(o['name_ar'].toString())),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF312E81), Color(0xFF4F46E5)], begin: Alignment.topRight, end: Alignment.bottomLeft),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(o['name_ar'].toString(), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(o['name_en'].toString(), style: const TextStyle(color: LamhahColors.gold, fontSize: 14, fontWeight: FontWeight.w600)),
                if (o['medical_term'].toString().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('المصطلح الطبي: ${o['medical_term']}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _section('الموقع التشريحي', o['location'].toString(), Icons.place_outlined),
          _section('الوظيفة', o['function'].toString(), Icons.play_circle_outline_rounded),
          _section('التركيب', o['structure'].toString(), Icons.widgets_outlined),
          _section('العلاقات التشريحية', o['relations'].toString(), Icons.hub_outlined),
          _section('التروية الدموية', o['blood_supply'].toString(), Icons.bloodtype_outlined),
          _section('التعصيب', o['innervation'].toString(), Icons.monitor_heart_outlined),
          _section('الأهمية السريرية', o['clinical_significance'].toString(), Icons.local_hospital_outlined),
          _section('الأمراض المرتبطة', o['related_conditions'].toString(), Icons.healing_outlined),
          const SizedBox(height: 12),
          const Text('اختبار سريع', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
          const SizedBox(height: 10),
          if (loadingQuiz) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
          if (!loadingQuiz && questions.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(20), child: Center(child: Text('لا توجد أسئلة اختبار لهذا العضو بعد.')))),
          if (!loadingQuiz && questions.isNotEmpty) ...[
            for (int i = 0; i < questions.length; i++) ...[
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. ${questions[i]['question']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      ...((questions[i]['choices'] as List).asMap().entries.map((e) {
                        final idx = e.key;
                        final correct = (questions[i]['correct_index'] as num).toInt() == idx;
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
