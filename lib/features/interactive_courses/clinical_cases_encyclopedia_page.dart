import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'clinical_cases_encyclopedia_data_1.dart';
import 'clinical_cases_encyclopedia_data_2.dart';
import 'clinical_cases_encyclopedia_data_3.dart';
import 'clinical_cases_encyclopedia_data_4.dart';
import 'clinical_cases_encyclopedia_data_5.dart';
import 'clinical_cases_encyclopedia_data_6.dart';
import 'clinical_cases_encyclopedia_exam_data.dart';
import 'interactive_exam_widget.dart';

class ClinicalCasesEncyclopediaPage extends StatefulWidget {
  final Map<String, dynamic> course;
  const ClinicalCasesEncyclopediaPage({super.key, required this.course});

  @override
  State<ClinicalCasesEncyclopediaPage> createState() =>
      _ClinicalCasesEncyclopediaPageState();
}

class _ClinicalCasesEncyclopediaPageState
    extends State<ClinicalCasesEncyclopediaPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  static const _navy = Color(0xFF0A1628);
  static const _teal = Color(0xFF0D9488);
  static const _gold = Color(0xFFD97706);

  static const List<Map<String, dynamic>> _specialties = [
    {'key': 'icu_nursing', 'label': 'تمريض العناية', 'icon': Icons.monitor_heart_rounded, 'color': Color(0xFF0D9488)},
    {'key': 'ward_nursing', 'label': 'تمريض الرقود', 'icon': Icons.local_hospital_rounded, 'color': Color(0xFF0284C7)},
    {'key': 'er_nursing', 'label': 'تمريض الطوارئ', 'icon': Icons.emergency_rounded, 'color': Color(0xFFDC2626)},
    {'key': 'midwifery', 'label': 'قبالة', 'icon': Icons.pregnant_woman_rounded, 'color': Color(0xFFDB2777)},
    {'key': 'nicu_nursery', 'label': 'حضانة', 'icon': Icons.child_care_rounded, 'color': Color(0xFF7C3AED)},
    {'key': 'anesthesia', 'label': 'تخدير', 'icon': Icons.air_rounded, 'color': Color(0xFF0891B2)},
    {'key': 'medications', 'label': 'الأدوية', 'icon': Icons.medication_rounded, 'color': Color(0xFFD97706)},
    {'key': 'surgery', 'label': 'الجراحة', 'icon': Icons.medical_services_rounded, 'color': Color(0xFF059669)},
    {'key': 'cardiology', 'label': 'القلب والـ ECG', 'icon': Icons.favorite_rounded, 'color': Color(0xFFE11D48)},
    {'key': 'internal_endocrine', 'label': 'الباطنية والغدد', 'icon': Icons.biotech_rounded, 'color': Color(0xFF4F46E5)},
    {'key': 'pediatrics', 'label': 'طب الأطفال', 'icon': Icons.escalator_warning_rounded, 'color': Color(0xFF0EA5E9)},
    {'key': 'infectious_abx', 'label': 'المضادات والعدوى', 'icon': Icons.coronavirus_rounded, 'color': Color(0xFF16A34A)},
    {'key': 'labs_abg', 'label': 'المختبرات والغازات', 'icon': Icons.science_rounded, 'color': Color(0xFF9333EA)},
    {'key': 'radiology', 'label': 'الأشعة والتصوير', 'icon': Icons.document_scanner_rounded, 'color': Color(0xFF334155)},
    {'key': 'neurology', 'label': 'العصبية والسكتة', 'icon': Icons.psychology_rounded, 'color': Color(0xFF6366F1)},
    {'key': 'pulmonology', 'label': 'الصدرية والتنفس', 'icon': Icons.masks_rounded, 'color': Color(0xFF0F766E)},
    {'key': 'nephrology', 'label': 'الكلى والغسيل', 'icon': Icons.water_drop_rounded, 'color': Color(0xFF1D4ED8)},
    {'key': 'orthopedics', 'label': 'العظام والكسور', 'icon': Icons.accessibility_new_rounded, 'color': Color(0xFFB45309)},
    {'key': 'burns_wounds', 'label': 'الحروق والجروح', 'icon': Icons.local_fire_department_rounded, 'color': Color(0xFFEA580C)},
    {'key': 'toxicology', 'label': 'السموم والترياق', 'icon': Icons.warning_amber_rounded, 'color': Color(0xFF991B1B)},
    {'key': 'oncology', 'label': 'الأورام والتلطيفية', 'icon': Icons.health_and_safety_rounded, 'color': Color(0xFFBE185D)},
    {'key': 'psychiatry', 'label': 'الصحة النفسية', 'icon': Icons.self_improvement_rounded, 'color': Color(0xFF6D28D9)},
    {'key': 'ent_ophth', 'label': 'الأنف والأذن والعيون', 'icon': Icons.visibility_rounded, 'color': Color(0xFF0369A1)},
    {'key': 'urology', 'label': 'المسالك البولية', 'icon': Icons.healing_rounded, 'color': Color(0xFF047857)},
  ];

  // Case interaction states
  final Set<String> _revealedLabs = {};
  final Map<String, int> _selectedCaseOption = {};
  final Set<String> _solvedCases = {};
  final Set<String> _wrongCases = {};
  final Map<String, int> _pageBySpec = {};
  final Map<String, String> _filterBySpec = {}; // all | unsolved | solved | wrong | مبتدئ | متوسط | متقدم
  final Map<String, String> _searchBySpec = {};

  // Final exam states
  final Map<String, int> _examAnswers = {};
  int _examPage = 0;
  bool _examSubmitted = false;

  static const int _casesPerPage = 12;
  static const int _examPerPage = 10;
  static const String _prefsKey = 'lamhah_clinical_encyclopedia_progress_v1';

  bool get _isAdminPreview => widget.course['is_admin_preview'] == true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _specialties.length + 1, vsync: this);
    if (!_isAdminPreview) {
      _loadProgress();
    }
  }

  Future<void> _loadProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        final solved = (map['solved'] as List?)?.map((e) => e.toString()) ?? const [];
        final wrong = (map['wrong'] as List?)?.map((e) => e.toString()) ?? const [];
        final selected = (map['selected'] as Map?) ?? const {};
        _solvedCases.addAll(solved);
        _wrongCases.addAll(wrong);
        for (final entry in selected.entries) {
          final v = int.tryParse(entry.value.toString());
          if (v != null) _selectedCaseOption[entry.key.toString()] = v;
        }
      });
    } catch (_) {}
  }

  Future<void> _saveProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'solved': _solvedCases.toList(),
        'wrong': _wrongCases.toList(),
        'selected': _selectedCaseOption,
      });
      await prefs.setString(_prefsKey, payload);
    } catch (_) {}
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _casesFor(String key) {
    final customRaw = widget.course['cases_json'];
    if (customRaw is List && customRaw.isNotEmpty) {
      final filtered = customRaw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((c) =>
              (c['specialty'] ?? '').toString() == key ||
              (c['id'] ?? '').toString().startsWith('${key}_'))
          .toList();
      if (filtered.isNotEmpty) return filtered;
    }
    return kClinicalCasesEncyclopediaPart1[key] ??
        kClinicalCasesEncyclopediaPart2[key] ??
        kClinicalCasesEncyclopediaPart3[key] ??
        kClinicalCasesEncyclopediaPart4[key] ??
        kClinicalCasesEncyclopediaPart5[key] ??
        kClinicalCasesEncyclopediaPart6[key] ??
        const [];
  }

  List<Map<String, dynamic>> get _effectiveExam {
    final customRaw = widget.course['exam_json'];
    if (customRaw is List && customRaw.isNotEmpty) {
      return customRaw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return kClinicalCasesEncyclopediaFinalExam;
  }

  int get _totalCasesCount {
    int sum = 0;
    for (final s in _specialties) {
      sum += _casesFor(s['key'] as String).length;
    }
    return sum;
  }

  int get _examCorrectCount {
    int c = 0;
    for (final q in kClinicalCasesEncyclopediaFinalExam) {
      final id = q['id'].toString();
      if (_examAnswers[id] == q['correct']) c++;
    }
    return c;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FA),
        appBar: AppBar(
          backgroundColor: _navy,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'موسوعة الحالات السريرية',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    Text(
                      _isAdminPreview
                          ? 'وضع معاينة الإدارة • $_totalCasesCount حالة سريرية (الفحوصات والإجابات مكشوفة)'
                          : 'دورة مجانية شاملة • $_totalCasesCount حالة سريرية في 24 تخصصاً',
                      style: const TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _isAdminPreview
                        ? const [Color(0xFFD97706), Color(0xFFB45309)]
                        : const [Color(0xFF0D9488), Color(0xFF0284C7)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _isAdminPreview
                      ? '🛡️ معاينة الإدارة'
                      : '🏆 ${_solvedCases.length} / $_totalCasesCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabCtrl,
            isScrollable: true,
            indicatorColor: const Color(0xFF2DD4BF),
            indicatorWeight: 3,
            labelColor: const Color(0xFF2DD4BF),
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            tabs: [
              for (final s in _specialties)
                Tab(
                  text: '${s['label']} (${_casesFor(s['key'] as String).length})',
                ),
              Tab(
                text: 'الاختبار النهائي (${kClinicalCasesEncyclopediaFinalExam.length})',
              ),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            for (final s in _specialties) _buildSpecialtyTab(s),
            InteractiveExamWidget(
              course: widget.course,
              exam: _effectiveExam,
              certificateNote:
                  'شهادة إتمام تعليمية — LAMHAH ACADEMY • موسوعة الحالات السريرية الشاملة (1,200 حالة)',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialtyTab(Map<String, dynamic> spec) {
    final key = spec['key'] as String;
    final label = spec['label'] as String;
    final color = spec['color'] as Color;
    final icon = spec['icon'] as IconData;
    final allCases = _casesFor(key);

    final filter = _filterBySpec[key] ?? 'all';
    final query = (_searchBySpec[key] ?? '').trim().toLowerCase();

    final filtered = allCases.where((c) {
      final id = c['id'].toString();
      final level = (c['level'] ?? 'متوسط').toString();
      if (filter == 'solved' && !_solvedCases.contains(id)) return false;
      if (filter == 'unsolved' && _solvedCases.contains(id)) return false;
      if (filter == 'wrong' && !_wrongCases.contains(id)) return false;
      if ((filter == 'مبتدئ' || filter == 'متوسط' || filter == 'متقدم') && level != filter) {
        return false;
      }
      if (query.isNotEmpty) {
        final hay =
            '${c['title']} ${c['patient']} ${c['vitals']} ${c['labs']} ${c['question']}'
                .toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

    final solvedInSpec =
        allCases.where((c) => _solvedCases.contains(c['id'].toString())).length;
    final wrongInSpec =
        allCases.where((c) => _wrongCases.contains(c['id'].toString())).length;
    final attemptedInSpec = allCases
        .where((c) =>
            _solvedCases.contains(c['id'].toString()) ||
            _wrongCases.contains(c['id'].toString()))
        .length;
    final cleanFirstTry =
        allCases.where((c) {
          final id = c['id'].toString();
          return _solvedCases.contains(id) && !_wrongCases.contains(id);
        }).length;
    final accuracyPct =
        attemptedInSpec == 0 ? 100 : ((cleanFirstTry * 100) / attemptedInSpec).round();
    final totalPages =
        filtered.isEmpty ? 1 : ((filtered.length - 1) ~/ _casesPerPage) + 1;
    final curPage = (_pageBySpec[key] ?? 0).clamp(0, totalPages - 1);
    final start = curPage * _casesPerPage;
    final end = (start + _casesPerPage).clamp(0, filtered.length);
    final pageItems =
        filtered.isEmpty ? <Map<String, dynamic>>[] : filtered.sublist(start, end);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        // Luxury Specialty Header Banner
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_navy, color.withValues(alpha: 0.88)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.22),
                blurRadius: 14,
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
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'قسم $label',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                        Text(
                          '${allCases.length} حالة سريرية حقيقية مضمونة دون تكرار',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '$solvedInSpec / ${allCases.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'تم حل $solvedInSpec / ${allCases.length} حالة',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    attemptedInSpec == 0
                        ? 'ابدأ التدريب الآن'
                        : 'الدقة من أول محاولة: $accuracyPct%',
                    style: const TextStyle(
                      color: Color(0xFF99F6E4),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: allCases.isEmpty ? 0 : solvedInSpec / allCases.length,
                  minHeight: 7,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF2DD4BF)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Search Bar
        TextField(
          onChanged: (v) => setState(() {
            _searchBySpec[key] = v;
            _pageBySpec[key] = 0;
          }),
          decoration: InputDecoration(
            hintText: 'ابحث بالمرض أو الدواء أو الفحص في $label (مثل DKA، Warfarin)...',
            hintStyle: const TextStyle(fontSize: 12.5),
            prefixIcon: Icon(Icons.search_rounded, color: color, size: 20),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Smart Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final chip in <(String, String)>[
                ('all', 'الكل (${allCases.length})'),
                ('unsolved', 'غير محلولة'),
                ('wrong', 'أخطأت فيها ($wrongInSpec)'),
                ('مبتدئ', 'مبتدئ'),
                ('متوسط', 'متوسط'),
                ('متقدم', 'متقدم'),
                ('solved', 'المحلولة ($solvedInSpec)'),
              ])
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(
                      chip.$2,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: filter == chip.$1 ? Colors.white : _navy,
                      ),
                    ),
                    selected: filter == chip.$1,
                    selectedColor: chip.$1 == 'wrong' ? const Color(0xFFDC2626) : color,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: filter == chip.$1 ? Colors.transparent : Colors.grey.shade300,
                    ),
                    onSelected: (_) => setState(() {
                      _filterBySpec[key] = chip.$1;
                      _pageBySpec[key] = 0;
                    }),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Pagination Top Bar
        _buildPaginationBar(
          curPage: curPage,
          totalPages: totalPages,
          totalItems: filtered.length,
          onPrev: curPage > 0
              ? () => setState(() => _pageBySpec[key] = curPage - 1)
              : null,
          onNext: curPage < totalPages - 1
              ? () => setState(() => _pageBySpec[key] = curPage + 1)
              : null,
        ),
        const SizedBox(height: 12),

        if (pageItems.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text(
                'لا توجد حالات مطابقة للبحث أو الفلتر الحالي.',
                style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w700),
              ),
            ),
          )
        else
          for (final c in pageItems) _buildCaseCard(c, color),

        const SizedBox(height: 8),
        _buildPaginationBar(
          curPage: curPage,
          totalPages: totalPages,
          totalItems: filtered.length,
          onPrev: curPage > 0
              ? () => setState(() => _pageBySpec[key] = curPage - 1)
              : null,
          onNext: curPage < totalPages - 1
              ? () => setState(() => _pageBySpec[key] = curPage + 1)
              : null,
        ),
      ],
    );
  }

  Widget _buildCaseCard(Map<String, dynamic> c, Color accent) {
    final id = c['id'].toString();
    final numIdx = c['num'];
    final level = (c['level'] ?? 'متوسط').toString();
    final labsRevealed = _isAdminPreview || _revealedLabs.contains(id);
    final correct = c['correct'] as int;
    final selected = _isAdminPreview ? correct : _selectedCaseOption[id];
    final isSolved = !_isAdminPreview && _solvedCases.contains(id);
    final options = List<String>.from(c['options'] as List);

    Color levelColor = const Color(0xFF0284C7);
    if (level == 'حرج') levelColor = const Color(0xFFDC2626);
    if (level == 'متقدم') levelColor = const Color(0xFFD97706);
    if (level == 'مبتدئ') levelColor = const Color(0xFF059669);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSolved
              ? const Color(0xFF10B981).withValues(alpha: 0.55)
              : accent.withValues(alpha: 0.28),
          width: isSolved ? 1.6 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'الحالة $numIdx: ${c['title']}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: _navy,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: levelColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  level,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: levelColor,
                  ),
                ),
              ),
              if (isSolved) ...[
                const SizedBox(width: 6),
                const Icon(Icons.verified_rounded, color: Color(0xFF10B981), size: 20),
              ],
            ],
          ),
          const SizedBox(height: 8),

          // Patient
          Text(
            'المريض: ${c['patient']}',
            style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155), height: 1.45),
          ),
          const SizedBox(height: 6),

          // ICU-style Vitals Monitor
          _buildVitalsMonitor(c['vitals'].toString()),
          const SizedBox(height: 10),

          // Reveal Labs Button or Box
          if (!labsRevealed)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _revealedLabs.add(id)),
                icon: Icon(Icons.biotech_rounded, size: 18, color: accent),
                label: const Text(
                  'عرض الفحوصات السريرية',
                  style: TextStyle(fontWeight: FontWeight.w800, color: _navy),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            )
          else ...[
            _buildLuxuryLabsPanel(c['labs'].toString()),
            const SizedBox(height: 12),

            // Clinical Question
            Text(
              c['question'].toString(),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                color: _navy,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),

            // 4 Options
            for (int i = 0; i < options.length; i++) ...[
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  setState(() {
                    _selectedCaseOption[id] = i;
                    if (i == correct) {
                      _solvedCases.add(id);
                    } else {
                      _wrongCases.add(id);
                    }
                  });
                  _saveProgress();
                },
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  decoration: BoxDecoration(
                    color: selected == i
                        ? (i == correct
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFFEF2F2))
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected == i
                          ? (i == correct
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444))
                          : Colors.grey.shade300,
                      width: selected == i ? 1.6 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          options[i],
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: selected == i ? FontWeight.w800 : FontWeight.w600,
                            color: selected == i
                                ? (i == correct
                                    ? const Color(0xFF065F46)
                                    : const Color(0xFF991B1B))
                                : const Color(0xFF1E293B),
                          ),
                        ),
                      ),
                      if (selected == i)
                        Icon(
                          i == correct ? Icons.check_circle_rounded : Icons.cancel_rounded,
                          color: i == correct
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444),
                          size: 20,
                        ),
                    ],
                  ),
                ),
              ),
            ],

            // Feedback Box
            if (selected != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: selected == correct
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected == correct
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selected == correct
                          ? '✅ قرار سريري صحيح — التعليل العلمي:'
                          : '❌ ماذا يحدث سريرياً لو اخترت هذا الخيار؟',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        color: selected == correct
                            ? const Color(0xFF065F46)
                            : const Color(0xFF991B1B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (selected == correct)
                      Text(
                        c['explanation'].toString(),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF064E3B),
                          height: 1.5,
                        ),
                      )
                    else
                      Text(
                        (() {
                          final wr = c['wrong_reasons'];
                          if (wr is List && selected >= 0 && selected < wr.length) {
                            final msg = wr[selected].toString().trim();
                            if (msg.isNotEmpty) return msg;
                          }
                          return 'هذا الخيار غير مناسب سريرياً وقد يؤدي إلى تدهور حالة المريض وتأخر التدبير الصحيح. راجع المعطيات وحاول مجدداً!';
                        })(),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF7F1D1D),
                          height: 1.5,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildVitalsMonitor(String rawVitals) {
    final parts = rawVitals
        .split('•')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    Color tileAccent(String p) {
      final lower = p.toLowerCase();
      final numM = RegExp(r'([0-9]+(?:\.[0-9]+)?)').firstMatch(p);
      final val = numM != null ? double.tryParse(numM.group(1)!) : null;
      if (lower.contains('hr') || lower.contains('نبض')) {
        if (val != null && (val > 100 || val < 60)) return const Color(0xFFF87171);
        return const Color(0xFF4ADE80);
      }
      if (lower.contains('spo2') || lower.contains('أكسج')) {
        if (val != null && val < 94) return const Color(0xFFF87171);
        return const Color(0xFF38BDF8);
      }
      if (lower.contains('bp') || lower.contains('ضغط')) {
        final bpM = RegExp(r'(\d+)\s*/\s*(\d+)').firstMatch(p);
        if (bpM != null) {
          final sys = int.tryParse(bpM.group(1)!) ?? 120;
          if (sys < 95 || sys >= 145) return const Color(0xFFF87171);
        }
        return const Color(0xFFFBBF24);
      }
      if (lower.contains('temp') || lower.contains('حرار')) {
        if (val != null && (val >= 38.0 || val < 36.0)) return const Color(0xFFF87171);
        return const Color(0xFFC084FC);
      }
      if (lower.contains('rr') || lower.contains('تنفس')) {
        if (val != null && (val > 22 || val < 10)) return const Color(0xFFF87171);
        return const Color(0xFF2DD4BF);
      }
      return const Color(0xFF94A3B8);
    }

    IconData tileIcon(String p) {
      final lower = p.toLowerCase();
      if (lower.contains('hr') || lower.contains('نبض')) return Icons.favorite_rounded;
      if (lower.contains('spo2') || lower.contains('أكسج')) return Icons.air_rounded;
      if (lower.contains('bp') || lower.contains('ضغط')) return Icons.speed_rounded;
      if (lower.contains('temp') || lower.contains('حرار')) return Icons.thermostat_rounded;
      if (lower.contains('rr') || lower.contains('تنفس')) return Icons.waves_rounded;
      return Icons.monitor_heart_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1220),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.monitor_heart_rounded, color: Color(0xFF4ADE80), size: 14),
              SizedBox(width: 5),
              Text(
                'شاشة العلامات الحيوية (ICU Monitor)',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in parts)
                Builder(
                  builder: (_) {
                    final accent = tileAccent(p);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: accent.withValues(alpha: 0.45)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(tileIcon(p), size: 13, color: accent),
                          const SizedBox(width: 5),
                          Text(
                            p,
                            style: TextStyle(
                              color: accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  ({String label, String? range, Color bg, Color fg, Color border}) _evaluateLabStatus(String item) {
    final lower = item.toLowerCase();

    ({String label, String? range, Color bg, Color fg, Color border}) mkHigh([String? r]) => (
      label: 'زايد ↑',
      range: r,
      bg: const Color(0xFFFEE2E2),
      fg: const Color(0xFFB91C1C),
      border: const Color(0xFFFCA5A5),
    );
    ({String label, String? range, Color bg, Color fg, Color border}) mkLow([String? r]) => (
      label: 'ناقص ↓',
      range: r,
      bg: const Color(0xFFDBEAFE),
      fg: const Color(0xFF1D4ED8),
      border: const Color(0xFF93C5FD),
    );
    ({String label, String? range, Color bg, Color fg, Color border}) mkNormal([String? r]) => (
      label: 'طبيعي ✓',
      range: r,
      bg: const Color(0xFFDCFCE7),
      fg: const Color(0xFF15803D),
      border: const Color(0xFF86EFAC),
    );
    ({String label, String? range, Color bg, Color fg, Color border}) mkFinding() => (
      label: 'نتيجة سريرية',
      range: null,
      bg: const Color(0xFFFEF3C7),
      fg: const Color(0xFFB45309),
      border: const Color(0xFFFCD34D),
    );

    if (RegExp(r'(طبيعي|سليم|سالب|لا علامات|لا احتشاء|لا انسداد|لا ورم|لا حمى)').hasMatch(item)) {
      return mkNormal();
    }

    final numMatch = RegExp(r'([0-9]+(?:\.[0-9]+)?)\s*(k)?', caseSensitive: false);
    double? extractNum(String pattern) {
      final m = RegExp(pattern, caseSensitive: false).firstMatch(item);
      if (m == null) return null;
      final nm = numMatch.firstMatch(m.group(0)!);
      if (nm == null) return null;
      return double.tryParse(nm.group(1)!);
    }

    final checks = <(String, double, double, String)>[
      (r'\bwbc\b[^0-9]*[0-9]+(?:\.[0-9]+)?k?', 4.0, 11.0, '4.0 – 11.0k /µL'),
      (r'\b(hb|hgb)\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 12.0, 16.5, '12.0 – 16.5 g/dL'),
      (r'\bplt\b[^0-9]*[0-9]+(?:\.[0-9]+)?k?', 150.0, 400.0, '150 – 400k /µL'),
      (r'\banc\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 1500.0, 8000.0, '1500 – 8000 /µL'),
      (r'\b(cr|creatinine)\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 0.6, 1.2, '0.6 – 1.2 mg/dL'),
      (r'\bbun\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 7.0, 20.0, '7 – 20 mg/dL'),
      (r'\begfr\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 60.0, 140.0, '> 60 mL/min'),
      (r'\bna\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 135.0, 145.0, '135 – 145 mEq/L'),
      (r'\bk\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 3.5, 5.1, '3.5 – 5.1 mEq/L'),
      (r'\bcl\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 98.0, 107.0, '98 – 107 mEq/L'),
      (r'\bhco3\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 22.0, 26.0, '22 – 26 mEq/L'),
      (r'\bca\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 8.5, 10.5, '8.5 – 10.5 mg/dL'),
      (r'\bmg\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 1.7, 2.4, '1.7 – 2.4 mg/dL'),
      (r'\bast\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 10.0, 40.0, '10 – 40 U/L'),
      (r'\balt\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 7.0, 45.0, '7 – 45 U/L'),
      (r'\bbilirubin\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 0.2, 1.2, '0.2 – 1.2 mg/dL'),
      (r'\bpt\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 11.0, 13.5, '11.0 – 13.5 sec'),
      (r'\b(aptt|ptt)\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 25.0, 35.0, '25 – 35 sec'),
      (r'\binr\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 0.8, 1.2, '0.8 – 1.2'),
      (r'\bfibrinogen\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 200.0, 400.0, '200 – 400 mg/dL'),
      (r'\blactate\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 0.5, 2.0, '0.5 – 2.0 mmol/L'),
      (r'\bph\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 7.35, 7.45, '7.35 – 7.45'),
      (r'\b(paco2|pco2)\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 35.0, 45.0, '35 – 45 mmHg'),
      (r'\bpao2\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 80.0, 100.0, '80 – 100 mmHg'),
      (r'\bglucose\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 70.0, 140.0, '70 – 140 mg/dL'),
      (r'\bhba1c\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 4.0, 5.7, '< 5.7%'),
      (r'\bammonia\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 15.0, 45.0, '15 – 45 µmol/L'),
      (r'\blithium\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 0.6, 1.2, '0.6 – 1.2 mEq/L'),
      (r'\bferritin\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 30.0, 300.0, '30 – 300 ng/mL'),
      (r'\besr\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 0.0, 20.0, '0 – 20 mm/hr'),
      (r'\bcrp\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 0.0, 5.0, '< 5 mg/L'),
      (r'\bpvr\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 0.0, 100.0, '< 100 mL'),
      (r'\biop\b[^0-9]*[0-9]+(?:\.[0-9]+)?', 10.0, 21.0, '10 – 21 mmHg'),
    ];

    for (final (pat, low, high, rangeText) in checks) {
      if (pat.startsWith(r'\bph\b') && lower.contains('urine')) continue;
      final v = extractNum(pat);
      if (v != null) {
        final adjusted = (pat.contains('wbc') && v > 100) ? v / 1000.0 : v;
        if (adjusted < low) return mkLow(rangeText);
        if (adjusted > high) return mkHigh(rangeText);
        return mkNormal(rangeText);
      }
    }

    if (RegExp(r'(مرتفع|ارتفاع|زيادة|تطاول|>)').hasMatch(item)) return mkHigh();
    if (RegExp(r'(منخفض|نقص|انخفاض|<|غائب)').hasMatch(item)) return mkLow();

    return mkFinding();
  }

  Widget _buildLuxuryLabsPanel(String rawLabs) {
    final items = rawLabs
        .split('•')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCBD5E1)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E3A5F)],
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.biotech_rounded, color: Color(0xFF38BDF8), size: 16),
                SizedBox(width: 6),
                Text(
                  'تقرير الفحوصات المخبرية والسريرية',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          for (int i = 0; i < items.length; i++)
            Builder(
              builder: (_) {
                final st = _evaluateLabStatus(items[i]);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: i.isEven ? Colors.white : const Color(0xFFF8FAFC),
                    border: i < items.length - 1
                        ? const Border(
                            bottom: BorderSide(color: Color(0xFFE2E8F0), width: 0.8),
                          )
                        : null,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              items[i],
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                                height: 1.35,
                              ),
                            ),
                            if (st.range != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  'الطبيعي: ${st.range}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: st.bg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: st.border, width: 0.9),
                        ),
                        child: Text(
                          st.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: st.fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildFinalExamTab() {
    final questions = kClinicalCasesEncyclopediaFinalExam;
    final totalPages = ((questions.length - 1) ~/ _examPerPage) + 1;
    final curPage = _examPage.clamp(0, totalPages - 1);
    final start = curPage * _examPerPage;
    final end = (start + _examPerPage).clamp(0, questions.length);
    final pageQs = questions.sublist(start, end);
    final totalQ = questions.length;
    final passScore = (totalQ * 0.7).ceil();
    final answered = _examAnswers.length;
    final score = _examCorrectCount;
    final pct = totalQ == 0 ? 0 : ((score / totalQ) * 100).round();
    final passed = _examSubmitted && score >= passScore;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
      children: [
        // Luxury Exam Banner
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_navy, Color(0xFF1E3A8A)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '🎓 الاختبار النهائي الشامل — $totalQ سؤال',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'يغطي جميع التخصصات الـ ${_specialties.length} (120 سؤال صح/خطأ + 120 اختيار من متعدد). درجة النجاح والشهادة: $passScore / $totalQ (70%).',
                style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.45),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _examPill('المُجاب: $answered / $totalQ', Colors.white24),
                  const SizedBox(width: 8),
                  if (_examSubmitted)
                    _examPill(
                      'النتيجة: $score / $totalQ ($pct% ${passed ? 'ناجح 🎉' : 'حاول مجدداً'})',
                      passed ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (passed)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _gold, width: 1.8),
            ),
            child: Column(
              children: [
                const Icon(Icons.workspace_premium_rounded, color: _gold, size: 44),
                const SizedBox(height: 8),
                const Text(
                  'مبارك! اجتزت الاختبار النهائي لموسوعة الحالات السريرية',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: _navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'الدرجة النهائية: $score / $totalQ ($pct%) — إتقان سريري شامل لجميع التخصصات الـ 24',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Color(0xFF92400E),
                  ),
                ),
              ],
            ),
          ),

        _buildPaginationBar(
          curPage: curPage,
          totalPages: totalPages,
          totalItems: questions.length,
          onPrev: curPage > 0 ? () => setState(() => _examPage = curPage - 1) : null,
          onNext: curPage < totalPages - 1
              ? () => setState(() => _examPage = curPage + 1)
              : null,
        ),
        const SizedBox(height: 12),

        for (final q in pageQs) _buildExamQuestionCard(q),

        const SizedBox(height: 10),
        _buildPaginationBar(
          curPage: curPage,
          totalPages: totalPages,
          totalItems: questions.length,
          onPrev: curPage > 0 ? () => setState(() => _examPage = curPage - 1) : null,
          onNext: curPage < totalPages - 1
              ? () => setState(() => _examPage = curPage + 1)
              : null,
        ),
        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => setState(() => _examSubmitted = true),
                icon: const Icon(Icons.fact_check_rounded),
                label: const Text(
                  'تصحيح الاختبار وعرض النتيجة',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _teal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            if (_examSubmitted) ...[
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () => setState(() {
                  _examAnswers.clear();
                  _examSubmitted = false;
                  _examPage = 0;
                }),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('إعادة'),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildExamQuestionCard(Map<String, dynamic> q) {
    final id = q['id'].toString();
    final numIdx = q['num'];
    final isTf = q['type'] == 'tf';
    final spec = q['specialty'].toString();
    final selected = _examAnswers[id];
    final correct = q['correct'] as int;
    final options = List<String>.from(q['options'] as List);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isTf ? const Color(0xFF7C3AED) : const Color(0xFF0284C7))
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isTf ? 'صح / خطأ' : 'اختيار من متعدد',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isTf ? const Color(0xFF7C3AED) : const Color(0xFF0284C7),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  spec,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: _teal,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'سؤال $numIdx / ${kClinicalCasesEncyclopediaFinalExam.length}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            q['question'].toString(),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: _navy,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < options.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _examAnswers[id] = i),
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 7),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: _examSubmitted
                      ? (i == correct
                          ? const Color(0xFFECFDF5)
                          : (selected == i
                              ? const Color(0xFFFEF2F2)
                              : Colors.white))
                      : (selected == i
                          ? const Color(0xFFE0F2FE)
                          : Colors.white),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _examSubmitted
                        ? (i == correct
                            ? const Color(0xFF10B981)
                            : (selected == i
                                ? const Color(0xFFEF4444)
                                : Colors.grey.shade300))
                        : (selected == i
                            ? const Color(0xFF0284C7)
                            : Colors.grey.shade300),
                  ),
                ),
                child: Text(
                  options[i],
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          if (_examSubmitted)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(
                'التعليل العلمي: ${q['explanation']}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF334155),
                  height: 1.45,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _examPill(String text, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildPaginationBar({
    required int curPage,
    required int totalPages,
    required int totalItems,
    required VoidCallback? onPrev,
    required VoidCallback? onNext,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton.icon(
            onPressed: onPrev,
            icon: const Icon(Icons.chevron_right_rounded, size: 18),
            label: const Text('السابقة', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          Text(
            'صفحة ${curPage + 1} / $totalPages ($totalItems)',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: _navy,
            ),
          ),
          TextButton.icon(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_left_rounded, size: 18),
            label: const Text('التالية', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
