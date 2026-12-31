import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../interactive_exam_widget.dart';
import 'ecg_v2_assessments_data.dart';
import 'ecg_v2_atlas_data.dart';
import 'ecg_v2_curriculum_data.dart';
import 'ecg_v2_live_lab.dart';
import 'ecg_v2_models.dart';

/// ============================================================================
/// LAMHAH ACADEMY — ECG MASTERY V2
/// Royal Navy (#0A1628) + Gold (#D4AF37) + White | 100% Arabic RTL
/// Fully integrated with InteractiveExamWidget (Exam + Retry Fees + Certificate)
/// and persistent lesson progress saving.
/// ============================================================================
class EcgMasteryV2PreviewPage extends StatefulWidget {
  final Map<String, dynamic>? course;
  const EcgMasteryV2PreviewPage({super.key, this.course});

  @override
  State<EcgMasteryV2PreviewPage> createState() => _EcgMasteryV2PreviewPageState();
}

class _EcgMasteryV2PreviewPageState extends State<EcgMasteryV2PreviewPage>
    with SingleTickerProviderStateMixin {
  static const Color _navy = Color(0xFF0A1628);
  static const Color _navySoft = Color(0xFF13294B);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _bg = Color(0xFFF8FAFC);

  late final TabController _tabController;

  // Dynamic modules loaded from Supabase `modules_json` (with built-in fallback)
  List<EcgV2Module> _modules = ecgV2Modules;

  // Interactive states
  final Set<int> _completedLessons = <int>{};
  final Set<int> _revealedCases = <int>{};
  int _flashcardIndex = 0;
  bool _flashcardFlipped = false;

  // Quiz states
  int _selectedQuizModule = 1; // 1..12 = Unit Quiz
  final Map<String, int> _selectedAnswers = <String, int>{};

  late Map<String, dynamic> _courseData;
  late final List<Map<String, dynamic>> _officialFinalExam;

  String get _progressPrefsKey {
    final uid = Supabase.instance.client.auth.currentUser?.id ?? 'guest';
    return 'ecg_v2_completed_lessons_$uid';
  }

  @override
  void initState() {
    super.initState();
    _courseData = Map<String, dynamic>.from(
      widget.course ??
          <String, dynamic>{
            'id': '709c1eee-e849-4e19-a50c-1cc901131f13',
            'built_in_key': 'ecg_mastery_v2',
            'title': 'إتقان تفسير تخطيط القلب السريري — الإصدار المتقدم (V2)',
          },
    );
    _officialFinalExam = ecgV2FinalExamQuestions
        .map(
          (q) => <String, dynamic>{
            'question': q.questionAr,
            'options': q.optionsAr,
            'correct_index': q.correctIndex,
            'explanation': q.rationaleAr,
          },
        )
        .toList(growable: false);
    _tabController = TabController(length: 7, vsync: this);
    _loadRemoteModulesAndCourse();
    _loadSavedProgress();
  }

  Future<void> _loadSavedProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_progressPrefsKey) ?? const <String>[];
      final nums = saved.map(int.tryParse).whereType<int>().toSet();
      if (nums.isNotEmpty && mounted) {
        setState(() => _completedLessons.addAll(nums));
      }
    } catch (_) {}
  }

  Future<void> _saveProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _progressPrefsKey,
        _completedLessons.map((e) => e.toString()).toList(),
      );
    } catch (_) {}
  }

  Future<void> _loadRemoteModulesAndCourse() async {
    try {
      final row = await Supabase.instance.client
          .from('interactive_courses')
          .select('*')
          .eq('built_in_key', 'ecg_mastery_v2')
          .maybeSingle();
      if (row != null && mounted) {
        setState(() {
          _courseData = <String, dynamic>{...row, ..._courseData};
        });
      }
      final raw = row?['modules_json'];
      if (raw is List && raw.isNotEmpty) {
        final parsed = <EcgV2Module>[];
        for (final m in raw) {
          if (m is! Map) continue;
          final rawLessons = m['lessons'];
          final lessons = <EcgV2Lesson>[];
          if (rawLessons is List) {
            for (final l in rawLessons) {
              if (l is! Map) continue;
              final pearls = (l['clinicalPearlsAr'] is List)
                  ? (l['clinicalPearlsAr'] as List).map((e) => e.toString()).toList()
                  : const <String>[];
              final img = l['linkedImageAsset']?.toString().trim();
              lessons.add(EcgV2Lesson(
                lessonNumber: (l['lessonNumber'] as num?)?.toInt() ?? (lessons.length + 1),
                titleAr: (l['titleAr'] ?? '').toString(),
                summaryAr: (l['summaryAr'] ?? '').toString(),
                deepContentAr: (l['deepContentAr'] ?? '').toString(),
                clinicalPearlsAr: pearls,
                linkedImageAsset: (img != null && img.isNotEmpty) ? img : null,
              ));
            }
          }
          if (lessons.isNotEmpty) {
            parsed.add(EcgV2Module(
              moduleNumber: (m['moduleNumber'] as num?)?.toInt() ?? (parsed.length + 1),
              titleAr: (m['titleAr'] ?? '').toString(),
              subtitleAr: (m['subtitleAr'] ?? '').toString(),
              iconLabel: (m['iconLabel'] ?? '${parsed.length + 1}'.padLeft(2, '0')).toString(),
              lessons: lessons,
            ));
          }
        }
        if (parsed.isNotEmpty && mounted) {
          setState(() => _modules = parsed);
        }
      }
    } catch (_) {
      // Safe fallback to built-in ecgV2Modules
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.of(context).size.width < 430;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        body: Column(
          children: [
            // ==================== ROYAL RESPONSIVE HEADER (SafeArea) ====================
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0A1628), Color(0xFF13294B), Color(0xFF0A1628)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 12, 4),
                      child: Row(
                        children: [
                          // Royal back button
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.07),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                            ),
                            child: IconButton(
                              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                              padding: EdgeInsets.zero,
                              onPressed: () => Navigator.of(context).maybePop(),
                              icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 15),
                            ),
                          ),
                          const SizedBox(width: 9),
                          // Royal golden medallion (double ring, responsive)
                          Container(
                            width: isCompact ? 40 : 46,
                            height: isCompact ? 40 : 46,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: _gold.withValues(alpha: 0.65), width: 1.5),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFF0D98C), Color(0xFFE8C766), _gold, Color(0xFFB8962E)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _gold.withValues(alpha: 0.5),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.monitor_heart_rounded,
                                color: _navy,
                                size: isCompact ? 17 : 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ShaderMask(
                                  shaderCallback: (bounds) => const LinearGradient(
                                    colors: [Color(0xFFF0D98C), Color(0xFFE8C766), _gold, Color(0xFFB8962E)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ).createShader(bounds),
                                  child: Text(
                                    'إتقان تفسير تخطيط القلب السريري',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: isCompact ? 14.5 : 16,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'ECG MASTERY V2',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: isCompact ? 9 : 10,
                                    fontWeight: FontWeight.w800,
                                    color: _gold,
                                    letterSpacing: isCompact ? 1.2 : 1.6,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '12 وحدة  ◆  60 درساً  ◆  13 صورة  ◆  40 حالة  ◆  170 سؤالاً  ◆  Live Lab',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: isCompact ? 9 : 10,
                                    color: _gold.withValues(alpha: 0.9),
                                    fontWeight: FontWeight.w600,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // ==================== GOLDEN PILL TABS (46px) ====================
                    Container(
                      height: 46,
                      margin: const EdgeInsets.fromLTRB(10, 4, 10, 7),
                      child: TabBar(
                        controller: _tabController,
                        isScrollable: true,
                        labelPadding: const EdgeInsets.symmetric(horizontal: 13),
                        indicator: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF0D98C), Color(0xFFE8C766), _gold, Color(0xFFB8962E)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(23),
                          boxShadow: [
                            BoxShadow(
                              color: _gold.withValues(alpha: 0.45),
                              blurRadius: 12,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        labelColor: _navy,
                        unselectedLabelColor: Colors.white70,
                        labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                        tabs: const [
                          Tab(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.school_rounded, size: 15),
                                SizedBox(width: 5),
                                Text('المنهج'),
                              ],
                            ),
                          ),
                          Tab(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.photo_library_rounded, size: 15),
                                SizedBox(width: 5),
                                Text('أطلس ECG (13)'),
                              ],
                            ),
                          ),
                          Tab(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.monitor_heart_rounded, size: 15),
                                SizedBox(width: 5),
                                Text('LIVE ECG LAB'),
                              ],
                            ),
                          ),
                          Tab(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.medical_services_rounded, size: 15),
                                SizedBox(width: 5),
                                Text('الحالات (40)'),
                              ],
                            ),
                          ),
                          Tab(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.style_rounded, size: 15),
                                SizedBox(width: 5),
                                Text('البطاقات (40)'),
                              ],
                            ),
                          ),
                          Tab(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.quiz_rounded, size: 15),
                                SizedBox(width: 5),
                                Text('اختبارات الوحدات (120)'),
                              ],
                            ),
                          ),
                          Tab(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.workspace_premium_rounded, size: 15),
                                SizedBox(width: 5),
                                Text('الامتحان والشهادة'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Golden luxury divider
                    Container(
                      height: 2,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.transparent, _gold, Colors.transparent],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildCurriculumTab(),
                  _buildAtlasTab(),
                  const LamhahLiveEcgLabWidget(),
                  _buildCasesTab(),
                  _buildFlashcardsTab(),
                  _buildQuizTab(),
                  InteractiveExamWidget(
                    course: _courseData,
                    exam: _officialFinalExam,
                    certificateNote:
                        'شهادة إتمام معتمدة في إتقان تفسير تخطيط القلب السريري (V2) — أكاديمية لمحة الطبية',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== TAB 1: 12 MODULES / 60 LESSONS ====================
  Widget _buildCurriculumTab() {
    final totalLessons = ecgV2Modules.fold<int>(0, (sum, m) => sum + m.lessons.length);
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _modules.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          final lessonsDone = _completedLessons.length;
          final percent = totalLessons == 0 ? 0 : (lessonsDone * 100 / totalLessons).round();
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_navy, _navySoft]),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _gold.withValues(alpha: 0.5)),
              boxShadow: [
                BoxShadow(
                  color: _navy.withValues(alpha: 0.35),
                  blurRadius: 16,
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
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF0D98C), Color(0xFFE8C766), _gold, Color(0xFFB8962E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _gold.withValues(alpha: 0.45),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.school_rounded, color: _navy, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'المنهج السريري الموسّع لإتقان تخطيط القلب',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'أنجزت $lessonsDone من $totalLessons درساً سريرياً عبر ${_modules.length} وحدة معتمدة.',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Golden percentage medallion
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFFF0D98C), Color(0xFFE8C766), _gold]),
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: _gold.withValues(alpha: 0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        '$percent%',
                        style: const TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                // Golden gradient progress bar (fills RTL)
                Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FractionallySizedBox(
                      widthFactor: ((percent / 100).clamp(0.0, 1.0)).toDouble(),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFB8962E), _gold, Color(0xFFE8C766), Color(0xFFF0D98C)],
                          ),
                          borderRadius: BorderRadius.circular(99),
                          boxShadow: [
                            BoxShadow(
                              color: _gold.withValues(alpha: 0.5),
                              blurRadius: 7,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Text(
                      '$percent% مكتمل',
                      style: const TextStyle(color: _gold, fontWeight: FontWeight.w900, fontSize: 11.5),
                    ),
                    const Spacer(),
                    Text(
                      '$lessonsDone / $totalLessons درس',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontWeight: FontWeight.w700, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          );
        }
        final module = _modules[index - 1];
        final moduleDone = module.lessons.where((l) => _completedLessons.contains(l.lessonNumber)).length;
        final moduleComplete = moduleDone == module.lessons.length;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: moduleComplete ? _gold.withValues(alpha: 0.55) : _navy.withValues(alpha: 0.1),
            ),
            boxShadow: [
              BoxShadow(
                color: _navy.withValues(alpha: moduleComplete ? 0.18 : 0.1),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: CircleAvatar(
              backgroundColor: moduleComplete ? _gold : _navy,
              child: Text(
                module.iconLabel,
                style: TextStyle(
                  color: moduleComplete ? _navy : _gold,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    module.titleAr,
                    style: const TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                ),
                const SizedBox(width: 8),
                // Achievement badge x/5
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: moduleComplete
                        ? const LinearGradient(colors: [Color(0xFFF0D98C), Color(0xFFE8C766), _gold])
                        : null,
                    color: moduleComplete ? null : _navy.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: moduleComplete ? Colors.transparent : _gold.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    '$moduleDone/${module.lessons.length}',
                    style: TextStyle(
                      color: moduleComplete ? _navy : _navy.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            subtitle: Text(
              '${module.subtitleAr} (${module.lessons.length} دروس)',
              style: const TextStyle(color: Color(0xFF475569), fontSize: 12),
            ),
            children: module.lessons.map((lesson) {
              final done = _completedLessons.contains(lesson.lessonNumber);
              return ListTile(
                onTap: () => _openLessonSheet(lesson),
                leading: Icon(
                  done ? Icons.check_circle_rounded : Icons.play_circle_outline_rounded,
                  color: done ? const Color(0xFF10B981) : _gold,
                ),
                title: Text(
                  'الدرس ${lesson.lessonNumber}: ${lesson.titleAr}',
                  style: const TextStyle(color: _navy, fontWeight: FontWeight.w800, fontSize: 13),
                ),
                subtitle: Text(
                  lesson.summaryAr,
                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 11.5),
                ),
                trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: _navy),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildEcgImage(
    String src, {
    double? width,
    double? height,
    int? cacheWidth,
  }) {
    final err = (_, __, ___) => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.broken_image_outlined, color: Color(0xFF94A3B8), size: 36),
              SizedBox(height: 6),
              Text('تعذر تحميل الصورة', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
            ],
          ),
        );
    if (src.startsWith('http://') || src.startsWith('https://')) {
      return Image.network(
        src,
        width: width,
        height: height,
        cacheWidth: cacheWidth,
        fit: BoxFit.contain,
        errorBuilder: err,
      );
    }
    return Image.asset(
      src,
      width: width,
      height: height,
      cacheWidth: cacheWidth,
      fit: BoxFit.contain,
      errorBuilder: err,
    );
  }

  Widget _buildInteractiveImageCard({
    required String assetPath,
    required String caption,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold.withValues(alpha: 0.45), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: () => _openZoomableImage(assetPath, caption),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 340.0;
                      final h = (w * 9 / 16).clamp(180.0, 320.0);
                      return Container(
                        width: w,
                        height: h,
                        color: const Color(0xFFF8FAFC),
                        child: _buildEcgImage(
                          assetPath,
                          width: w,
                          height: h,
                          cacheWidth: 1024,
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _navy.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _gold.withValues(alpha: 0.7)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.zoom_in_rounded, color: _gold, size: 15),
                        SizedBox(width: 4),
                        Text(
                          'تكبير الصورة',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: _navy.withValues(alpha: 0.04),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(15)),
            ),
            child: Text(
              caption,
              style: const TextStyle(
                color: Color(0xFF334155),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openZoomableImage(String assetPath, String caption) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: Colors.white,
            title: Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 5.0,
              child: _buildEcgImage(assetPath),
            ),
          ),
        ),
      ),
    );
  }

  List<({String title, String body})> _parseLessonPoints(String raw) {
    final lines = raw
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final items = <({String title, String body})>[];
    for (final line in lines) {
      final clean = line.startsWith('•') ? line.substring(1).trim() : line;
      final colonIdx = clean.indexOf(':');
      if (colonIdx > 2 && colonIdx < 95) {
        final t = clean.substring(0, colonIdx).trim();
        final b = clean.substring(colonIdx + 1).trim();
        if (b.isNotEmpty) {
          items.add((title: t, body: b));
          continue;
        }
      }
      items.add((title: 'محور سريري', body: clean));
    }
    return items;
  }

  Widget _buildLessonReferenceTable(List<({String title, String body})> points) {
    if (points.length < 2) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold.withValues(alpha: 0.45), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: _navy,
              borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: const Row(
              children: [
                Icon(Icons.table_chart_rounded, color: _gold, size: 18),
                SizedBox(width: 8),
                Text(
                  'الجدول المرجعي السريري السريع (Quick Clinical Reference)',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          Table(
            columnWidths: const {
              0: FlexColumnWidth(1.15),
              1: FlexColumnWidth(2.15),
            },
            border: TableBorder(
              horizontalInside: BorderSide(color: _navy.withValues(alpha: 0.08)),
              verticalInside: BorderSide(color: _navy.withValues(alpha: 0.08)),
            ),
            children: [
              TableRow(
                decoration: BoxDecoration(color: _gold.withValues(alpha: 0.14)),
                children: const [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Text(
                      'المحور / المعيار',
                      style: TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 12),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Text(
                      'الدلالة الكهربائية والقرار السريري',
                      style: TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 12),
                    ),
                  ),
                ],
              ),
              ...points.asMap().entries.map((entry) {
                final i = entry.key;
                final pt = entry.value;
                return TableRow(
                  decoration: BoxDecoration(
                    color: i.isEven ? Colors.white : const Color(0xFFF8FAFC),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      child: Text(
                        pt.title,
                        style: const TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      child: Text(
                        pt.body,
                        style: const TextStyle(
                          color: Color(0xFF334155),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  void _openLessonSheet(EcgV2Lesson lesson) {
    final points = _parseLessonPoints(lesson.deepContentAr);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.55,
          maxChildSize: 0.96,
          expand: false,
          builder: (_, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 44,
                  height: 4.5,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: _navy.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              // Royal Navy + Gold Lesson Header Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_navy, _navySoft],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _gold.withValues(alpha: 0.55), width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _gold.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _gold.withValues(alpha: 0.7)),
                          ),
                          child: Text(
                            'الدرس ${lesson.lessonNumber} من 60',
                            style: const TextStyle(
                              color: _gold,
                              fontWeight: FontWeight.w900,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (_completedLessons.contains(lesson.lessonNumber))
                          const Row(
                            children: [
                              Icon(Icons.verified_rounded, color: Color(0xFF4ADE80), size: 17),
                              SizedBox(width: 4),
                              Text(
                                'مكتمل',
                                style: TextStyle(
                                  color: Color(0xFF4ADE80),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      lesson.titleAr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16.5,
                        height: 1.4,
                      ),
                    ),
                    if (lesson.summaryAr.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        lesson.summaryAr,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.86),
                          fontSize: 12.8,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Linked Medical Illustration Card
              if (lesson.linkedImageAsset != null) ...[
                _buildInteractiveImageCard(
                  assetPath: lesson.linkedImageAsset!,
                  caption:
                      'اللوحة الطبية المرتبطة بالدرس ${lesson.lessonNumber}: ${lesson.titleAr} — اضغط للتكبير ومطابقة الموجات مع الشرح أدناه',
                ),
                const SizedBox(height: 16),
              ],
              // Structured Concept Cards
              const Row(
                children: [
                  Icon(Icons.auto_stories_rounded, color: _navy, size: 19),
                  SizedBox(width: 7),
                  Text(
                    'الشرح العلمي المعمّق (بطاقات المحاور)',
                    style: TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...points.asMap().entries.map((entry) {
                final idx = entry.key + 1;
                final pt = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: _navy.withValues(alpha: 0.1)),
                    boxShadow: [
                      BoxShadow(
                        color: _navy.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _navy,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              idx.toString().padLeft(2, '0'),
                              style: const TextStyle(
                                color: _gold,
                                fontWeight: FontWeight.w900,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              pt.title,
                              style: const TextStyle(
                                color: _navy,
                                fontWeight: FontWeight.w900,
                                fontSize: 13.8,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        pt.body,
                        style: const TextStyle(
                          color: Color(0xFF1E293B),
                          fontSize: 13.4,
                          height: 1.72,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              // Quick Clinical Reference Table
              _buildLessonReferenceTable(points),
              // Clinical Pearls Section
              if (lesson.clinicalPearlsAr.isNotEmpty) ...[
                const Row(
                  children: [
                    Icon(Icons.lightbulb_rounded, color: _gold, size: 20),
                    SizedBox(width: 6),
                    Text(
                      'لآلئ سريرية وإنذارات حرجة (Clinical Pearls)',
                      style: TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...lesson.clinicalPearlsAr.map(
                  (p) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: _gold.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: _gold.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.star_rounded, color: _gold, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            p,
                            style: const TextStyle(
                              color: _navy,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              height: 1.55,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: _gold,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  setState(() => _completedLessons.add(lesson.lessonNumber));
                  _saveProgress();
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text(
                  'تحديد الدرس كمكتمل',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== TAB 2: 13-IMAGE EDUCATIONAL ATLAS ====================
  Widget _buildAtlasTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: ecgV2AtlasImages.length,
      itemBuilder: (context, idx) {
        final item = ecgV2AtlasImages[idx];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _navy.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: _gold,
                      child: Text(
                        '${item.index}',
                        style: const TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.titleAr,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: InteractiveViewer(
                        maxScale: 4,
                        child: Image.asset(
                          item.assetPath,
                          height: 240,
                          width: double.infinity,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.scientificExplanationAr,
                      style: const TextStyle(color: Color(0xFF1E293B), fontSize: 13.5, height: 1.65),
                    ),
                    const SizedBox(height: 8),
                    ...item.keyMeasurementsAr.map(
                      (m) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '• $m',
                          style: const TextStyle(color: _navy, fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _gold.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _gold.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        item.accuracyReviewNoteAr,
                        style: const TextStyle(color: _navy, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ==================== TAB 4: 40 CLINICAL CASES ====================
  Widget _buildCasesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: ecgV2ClinicalCases.length,
      itemBuilder: (context, index) {
        final c = ecgV2ClinicalCases[index];
        final revealed = _revealedCases.contains(c.caseNumber);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _navy.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      'حالة ${c.caseNumber}',
                      style: const TextStyle(color: _gold, fontWeight: FontWeight.w900, fontSize: 11.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      c.titleAr,
                      style: const TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('العرض السريري: ${c.presentationAr}', style: const TextStyle(fontSize: 13, height: 1.5)),
              const SizedBox(height: 4),
              Text('موجودات ECG: ${c.ecgFindingsAr}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _navySoft)),
              const SizedBox(height: 10),
              if (!revealed)
                OutlinedButton.icon(
                  onPressed: () => setState(() => _revealedCases.add(c.caseNumber)),
                  icon: const Icon(Icons.visibility_rounded, size: 18),
                  label: const Text('إظهار التشخيص والتدبير الإسعافي'),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF10B981)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('التشخيص: ${c.diagnosisAr}', style: const TextStyle(fontWeight: FontWeight.w900, color: _navy)),
                      const SizedBox(height: 4),
                      Text('التدبير الفوري: ${c.immediateActionAr}', style: const TextStyle(fontSize: 12.5, height: 1.5)),
                      const SizedBox(height: 4),
                      Text('★ ${c.clinicalPearlAr}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF065F46))),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ==================== TAB 5: 40 FLASHCARDS ====================
  Widget _buildFlashcardsTab() {
    final card = ecgV2Flashcards[_flashcardIndex];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            'البطاقة ${_flashcardIndex + 1} من ${ecgV2Flashcards.length} • ${card.categoryAr}',
            style: const TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 14),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _flashcardFlipped = !_flashcardFlipped),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _flashcardFlipped ? const [Color(0xFF0F2942), _navy] : const [_navy, _navySoft],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _gold, width: 1.8),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _flashcardFlipped ? 'الإجابة العلمية' : 'السؤال السريري (اضغط للقلب)',
                      style: const TextStyle(color: _gold, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _flashcardFlipped ? card.backAr : card.frontAr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, height: 1.65),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: _navy, foregroundColor: _gold),
                onPressed: _flashcardIndex > 0
                    ? () => setState(() {
                          _flashcardIndex--;
                          _flashcardFlipped = false;
                        })
                    : null,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('السابقة'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: _navy, foregroundColor: _gold),
                onPressed: _flashcardIndex < ecgV2Flashcards.length - 1
                    ? () => setState(() {
                          _flashcardIndex++;
                          _flashcardFlipped = false;
                        })
                    : null,
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('التالية'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== TAB 6: 120 UNIT MCQS + 50 FINAL EXAM ====================
  Widget _buildQuizTab() {
    final questions = _selectedQuizModule == 0
        ? ecgV2FinalExamQuestions
        : ecgV2UnitQuestions.where((q) => q.moduleNumber == _selectedQuizModule).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('الاختبار النهائي (50 سؤالاً)'),
                selected: _selectedQuizModule == 0,
                selectedColor: _gold.withValues(alpha: 0.35),
                onSelected: (_) => setState(() => _selectedQuizModule = 0),
              ),
              const SizedBox(width: 8),
              ...List.generate(12, (i) {
                final mod = i + 1;
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text('الوحدة $mod (10)'),
                    selected: _selectedQuizModule == mod,
                    selectedColor: _gold.withValues(alpha: 0.35),
                    onSelected: (_) => setState(() => _selectedQuizModule = mod),
                  ),
                );
              }),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: questions.length,
            itemBuilder: (context, idx) {
              final q = questions[idx];
              final key = '${_selectedQuizModule}_${q.id}';
              final chosen = _selectedAnswers[key];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _navy.withValues(alpha: 0.12)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'س${idx + 1}: ${q.questionAr}',
                      style: const TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 13.5),
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(q.optionsAr.length, (optIdx) {
                      final isChosen = chosen == optIdx;
                      final isCorrect = optIdx == q.correctIndex;
                      Color border = _navy.withValues(alpha: 0.15);
                      Color fill = Colors.white;
                      if (chosen != null) {
                        if (isCorrect) {
                          border = const Color(0xFF10B981);
                          fill = const Color(0xFFECFDF5);
                        } else if (isChosen) {
                          border = const Color(0xFFEF4444);
                          fill = const Color(0xFFFEF2F2);
                        }
                      }
                      return InkWell(
                        onTap: () => setState(() => _selectedAnswers[key] = optIdx),
                        child: Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: fill,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: border),
                          ),
                          child: Text(q.optionsAr[optIdx], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        ),
                      );
                    }),
                    if (chosen != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'التعليل العلمي: ${q.rationaleAr}',
                        style: const TextStyle(color: Color(0xFF065F46), fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
