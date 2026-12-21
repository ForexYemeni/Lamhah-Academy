import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/app_core.dart';

class ClinicalCasesSimulatorPage extends StatefulWidget {
  const ClinicalCasesSimulatorPage({super.key});

  @override
  State<ClinicalCasesSimulatorPage> createState() =>
      _ClinicalCasesSimulatorPageState();
}

class _ClinicalCasesSimulatorPageState
    extends State<ClinicalCasesSimulatorPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _allCases = [];
  String _selectedSpecialty = 'الكل';
  String _search = '';
  int _activeIndex = 0;
  final Map<int, int> _answers = {}; // case_number -> picked index

  final List<String> _specialties = const [
    'الكل',
    'الطوارئ والعناية المركزة',
    'القلب وECG',
    'المختبرات وABG',
    'الصيدلة السريرية',
    'المضادات الحيوية',
    'الباطنية',
    'الأطفال',
    'النساء والولادة',
    'الجراحة',
    'الأعصاب',
  ];

  @override
  void initState() {
    super.initState();
    _loadCases();
  }

  Future<void> _loadCases() async {
    try {
      final rows = await supabase
          .from('clinical_cases_bank')
          .select()
          .order('case_number', ascending: true)
          .range(0, 599);
      _allCases = List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  List<Map<String, dynamic>> get _filtered {
    return _allCases.where((c) {
      if (_selectedSpecialty != 'الكل' && c['specialty'] != _selectedSpecialty) {
        return false;
      }
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        final hay =
            '${c['title']} ${c['diagnosis']} ${c['medications']} ${c['specialty']} ${c['patient_info']}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    if (_activeIndex >= list.length && list.isNotEmpty) {
      _activeIndex = 0;
    }
    final correctCount = _answers.entries.where((e) {
      final match = _allCases.where((c) => c['case_number'] == e.key);
      return match.isNotEmpty && match.first['correct_index'] == e.value;
    }).length;

    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('محاكي 500 حالة سريرية'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'حالة عشوائية سريعة',
            icon: const Icon(Icons.shuffle_rounded, color: LamhahColors.gold),
            onPressed: list.isEmpty
                ? null
                : () {
                    setState(() {
                      _activeIndex = Random().nextInt(list.length);
                    });
                  },
          ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : Column(
              children: [
                // Stats & Search Header
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  color: LamhahColors.navy,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _statPill('🏥 الإجمالي: ${_allCases.length} حالة', LamhahColors.gold),
                          const SizedBox(width: 8),
                          _statPill('✅ المحلولة: ${_answers.length}', const Color(0xFF34D399)),
                          const SizedBox(width: 8),
                          _statPill(
                            '🏆 الدقة: ${_answers.isEmpty ? 0 : ((correctCount / _answers.length) * 100).round()}%',
                            Colors.white,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        onChanged: (v) => setState(() {
                          _search = v;
                          _activeIndex = 0;
                        }),
                        style: const TextStyle(color: Colors.white, fontSize: 13.5),
                        decoration: InputDecoration(
                          hintText: 'ابحث بالتشخيص، الدواء، أو التخصص...',
                          hintStyle: const TextStyle(color: Colors.white60, fontSize: 13),
                          prefixIcon: const Icon(Icons.search_rounded, color: LamhahColors.gold),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.1),
                          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 34,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _specialties.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 6),
                          itemBuilder: (_, i) {
                            final sp = _specialties[i];
                            final active = sp == _selectedSpecialty;
                            return ChoiceChip(
                              label: Text(
                                sp,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: active ? LamhahColors.navy : Colors.white,
                                ),
                              ),
                              selected: active,
                              selectedColor: LamhahColors.gold,
                              backgroundColor: Colors.white.withValues(alpha: 0.12),
                              onSelected: (_) => setState(() {
                                _selectedSpecialty = sp;
                                _activeIndex = 0;
                              }),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // Active Case Simulator Body
                Expanded(
                  child: list.isEmpty
                      ? const Center(child: Text('لا توجد حالات مطابقة للبحث.'))
                      : _buildCaseSimulatorCard(list[_activeIndex], list.length),
                ),
              ],
            ),
    );
  }

  Widget _statPill(String text, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 11),
        ),
      ),
    );
  }

  Widget _buildCaseSimulatorCard(Map<String, dynamic> c, int totalFiltered) {
    final cnum = (c['case_number'] as int?) ?? 1;
    final isCrit = c['is_critical'] == true;
    final vitals = Map<String, dynamic>.from((c['vitals_json'] as Map?) ?? {});
    final opts = List<String>.from((c['options_json'] as List?) ?? []);
    final correct = (c['correct_index'] as int?) ?? 0;
    final sel = _answers[cnum];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF040D1A), Color(0xFF0A1D36), Color(0xFF0F2A43)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LamhahColors.gold, width: 1.6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badges
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isCrit
                          ? const Color(0xFFDC2626).withValues(alpha: 0.25)
                          : const Color(0xFF10B981).withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: isCrit ? const Color(0xFFF87171) : const Color(0xFF34D399)),
                    ),
                    child: Text(
                      '${isCrit ? '🚨 حرجة' : '⚡ سريرية'} • حالة #$cnum (${_activeIndex + 1}/$totalFiltered)',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: LamhahColors.gold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${c['specialty'] ?? ''}',
                      style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Title & Patient Info
              Text(
                '${c['title'] ?? ''}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, height: 1.4),
              ),
              const SizedBox(height: 8),
              Text(
                '${c['patient_info'] ?? ''}',
                style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 13.5, height: 1.65),
              ),
              const SizedBox(height: 12),

              // Telemetry Grid
              if (vitals.isNotEmpty) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: vitals.entries.map((e) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.45)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(e.key, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5, fontWeight: FontWeight.w700)),
                          Text('${e.value}', style: const TextStyle(color: Color(0xFF34D399), fontSize: 13, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
              ],

              // Clinical Question
              Text(
                '🎯 ${c['question'] ?? ''}',
                style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 10),

              // 4 Interactive Options
              for (int k = 0; k < opts.length; k++)
                GestureDetector(
                  onTap: sel != null ? null : () => setState(() => _answers[cnum] = k),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    decoration: BoxDecoration(
                      color: sel == null
                          ? Colors.white.withValues(alpha: 0.08)
                          : k == correct
                              ? const Color(0xFF065F46)
                              : k == sel
                                  ? const Color(0xFF991B1B)
                                  : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: sel == null
                            ? Colors.white24
                            : k == correct
                                ? const Color(0xFF34D399)
                                : k == sel
                                    ? const Color(0xFFF87171)
                                    : Colors.white12,
                      ),
                    ),
                    child: Text(
                      opts[k],
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.2, height: 1.45),
                    ),
                  ),
                ),

              // Diagnosis + Medications + Explanation after answering
              if (sel != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF064E3B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF34D399), width: 1.4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🩺 التشخيص المؤكد: ${c['diagnosis'] ?? ''}',
                        style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 13.8),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '💊 الأدوية والجرعات العالمية:\n${c['medications'] ?? ''}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13, height: 1.6),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '✅ التفسير السريري:\n${c['explanation'] ?? ''}',
                        style: const TextStyle(color: Color(0xFFD1FAE5), fontSize: 12.8, height: 1.6),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Navigation Bar
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _activeIndex = (_activeIndex - 1 + totalFiltered) % totalFiltered),
                style: OutlinedButton.styleFrom(
                  foregroundColor: LamhahColors.navy,
                  side: const BorderSide(color: LamhahColors.navy),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.chevron_right_rounded),
                label: const Text('الحالة السابقة', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => setState(() => _activeIndex = (_activeIndex + 1) % totalFiltered),
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.chevron_left_rounded, color: LamhahColors.gold),
                label: const Text('الحالة التالية', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
