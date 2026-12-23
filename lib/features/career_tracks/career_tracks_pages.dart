import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_core.dart';
import '../../core/web_download.dart';
import '../certificates/certificate_pdf.dart' as cert_pdf;
import '../interactive_courses/ecg_mastery_page.dart';
import '../interactive_courses/interactive_exam_widget.dart';
import '../interactive_courses/anesthesia_pharmacology_mastery_page.dart';
import '../interactive_courses/cpr_mastery_page.dart';
import '../interactive_courses/antibiotics_mastery_page.dart';
import '../interactive_courses/nursing_mastery_page.dart';
import '../interactive_courses/nursing_courses_data.dart';
import '../interactive_courses/nursing_daily_practice_page.dart';
import '../interactive_courses/medication_admin_mastery_page.dart';
import '../interactive_courses/iv_therapy_mastery_page.dart';
import '../interactive_courses/patient_assessment_mastery_page.dart';
import '../interactive_courses/emergency_nursing_mastery_page.dart';
import '../interactive_courses/icu_ventilation_mastery_page.dart';
import '../interactive_courses/clinical_midwifery_mastery_page.dart';
import '../interactive_courses/infectious_diseases_mastery_page.dart';
import '../interactive_courses/drug_interactions_mastery_page.dart';
import '../interactive_courses/clinical_toxicology_mastery_page.dart';
import '../interactive_courses/community_pharmacy_mastery_page.dart';
import '../interactive_courses/interactive_courses_admin_page.dart';

Widget _buildDirectCoursePage(Map<String, dynamic> ic) {
  final builtIn = (ic['built_in_key'] ?? '').toString();
  if (builtIn == 'ecg_mastery') return const EcgMasteryInteractivePage();
  if (builtIn == 'anesthesia_pharmacology_mastery') {
    return AnesthesiaPharmacologyMasteryPage(course: ic);
  }
  if (builtIn == 'cpr_mastery') return CprMasteryInteractivePage(course: ic);
  if (builtIn == 'antibiotics_mastery') {
    return AntibioticsMasteryInteractivePage(course: ic);
  }
  if (builtIn == 'nursing_daily_practice') {
    return NursingDailyPracticeMasteryPage(course: ic);
  }
  if (builtIn == 'medication_administration') {
    return MedicationAdminMasteryPage(course: ic);
  }
  if (builtIn == 'iv_therapy_mastery') return IvTherapyMasteryPage(course: ic);
  if (builtIn == 'patient_assessment') {
    return PatientAssessmentMasteryPage(course: ic);
  }
  if (builtIn == 'nursing_emergency_response') {
    return EmergencyNursingMasteryPage(course: ic);
  }
  if (builtIn == 'icu_nursing_monitoring_ventilation') {
    return IcuVentilationMasteryPage(course: ic);
  }
  if (builtIn == 'clinical_midwifery_mastery') {
    return ClinicalMidwiferyMasteryPage(course: ic);
  }
  if (builtIn == 'clinical_infectious_diseases_mastery') {
    return InfectiousDiseasesMasteryPage(course: ic);
  }
  if (builtIn == 'clinical_drug_interactions_mastery') {
    return DrugInteractionsMasteryPage(course: ic);
  }
  if (builtIn == 'clinical_toxicology_mastery') {
    return ClinicalToxicologyMasteryPage(course: ic);
  }
  if (builtIn == 'community_pharmacy_mastery') {
    return CommunityPharmacyMasteryPage(course: ic);
  }
  if (isNursingBuiltInCourse(builtIn)) {
    return NursingMasteryInteractivePage(course: ic);
  }
  return DynamicInteractiveCoursePage(course: ic);
}

Color _parseHexColor(String? hex, {Color fallback = const Color(0xFF22D3EE)}) {
  if (hex == null || hex.isEmpty) return fallback;
  final clean = hex.replaceAll('#', '').trim();
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  }
  return fallback;
}

/// Standalone luxury catalog page for Career Tracks / Diplomas
class CareerTracksCatalogPage extends StatefulWidget {
  const CareerTracksCatalogPage({super.key});

  @override
  State<CareerTracksCatalogPage> createState() => _CareerTracksCatalogPageState();
}

class _CareerTracksCatalogPageState extends State<CareerTracksCatalogPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _tracks = [];
  Map<String, int> _courseCounts = {};
  Map<String, String> _enrollmentStatus = {}; // track_id -> pending/approved/rejected
  Map<String, int> _completedCounts = {}; // track_id -> completed courses count

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final tracksRes = await supabase
          .from('career_tracks')
          .select('*')
          .eq('is_published', true)
          .order('sort_order', ascending: true);
      final tracks = List<Map<String, dynamic>>.from(tracksRes);

      final linksRes = await supabase
          .from('career_track_courses')
          .select('track_id, course_id');
      final links = List<Map<String, dynamic>>.from(linksRes);

      final counts = <String, int>{};
      final trackCourseIds = <String, List<String>>{};
      for (final l in links) {
        final tid = l['track_id']?.toString() ?? '';
        final cid = l['course_id']?.toString() ?? '';
        if (tid.isEmpty || cid.isEmpty) continue;
        counts[tid] = (counts[tid] ?? 0) + 1;
        trackCourseIds.putIfAbsent(tid, () => []).add(cid);
      }

      final statuses = <String, String>{};
      final completed = <String, int>{};
      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        try {
          final enrRes = await supabase
              .from('career_track_enrollments')
              .select('track_id, status')
              .eq('user_id', uid);
          for (final e in List<Map<String, dynamic>>.from(enrRes)) {
            statuses[e['track_id'].toString()] = e['status'].toString();
          }
        } catch (_) {}

        try {
          final passedRes = await supabase
              .from('interactive_exam_attempts')
              .select('course_id, passed')
              .eq('user_id', uid)
              .eq('passed', true);
          final passedSet = <String>{};
          for (final p in List<Map<String, dynamic>>.from(passedRes)) {
            passedSet.add(p['course_id'].toString());
          }
          for (final entry in trackCourseIds.entries) {
            completed[entry.key] = entry.value.where(passedSet.contains).length;
          }
        } catch (_) {}
      }

      if (mounted) {
        setState(() {
          _tracks = tracks;
          _courseCounts = counts;
          _enrollmentStatus = statuses;
          _completedCounts = completed;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1120),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B1120),
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text(
            'مسارات التخصص والدبلومات المعتمدة',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF22D3EE)))
            : RefreshIndicator(
                onRefresh: _load,
                color: const Color(0xFF22D3EE),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    _buildHeroBanner(),
                    const SizedBox(height: 18),
                    if (_tracks.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF111827),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: const Text(
                          'لا توجد دبلومات منشورة حالياً.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70),
                        ),
                      )
                    else
                      ..._tracks.map((t) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _buildTrackCard(t),
                          )),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1B4B), Color(0xFF0F172A), Color(0xFF083344)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF22D3EE).withOpacity(0.35)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF22D3EE).withOpacity(0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF22D3EE).withOpacity(0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF22D3EE).withOpacity(0.5)),
            ),
            child: const Text(
              '🎓 CAREER TRACKS • DIPLOMAS',
              style: TextStyle(
                color: Color(0xFF22D3EE),
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'دبلومات التخصص المهني المعتمدة',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'اشترك في مسار متكامل يجمع أهم الدورات التفاعلية بخصم يصل إلى 36%، مع فتح تلقائي لجميع دورات المسار وإصدار شهادة دبلوم مجمّعة برقم تحقق QR.',
            style: TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.55),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackCard(Map<String, dynamic> t) {
    final id = t['id'].toString();
    final accent = _parseHexColor(t['accent_hex']?.toString());
    final totalCourses = _courseCounts[id] ?? 0;
    final doneCourses = _completedCounts[id] ?? 0;
    final status = _enrollmentStatus[id];
    final priceYer = (t['price_yer'] as num?)?.toInt() ?? 0;
    final origYer = (t['original_price_yer'] as num?)?.toInt() ?? 0;
    final hours = (t['hours_count'] as num?)?.toInt() ?? 40;
    final progress = totalCourses > 0 ? (doneCourses / totalCourses).clamp(0.0, 1.0) : 0.0;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CareerTrackDetailPage(trackId: id)),
        );
        _load();
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withOpacity(0.4), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(0.1),
              blurRadius: 18,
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
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    (t['badge_label'] ?? 'دبلوم معتمد 🎓').toString(),
                    style: TextStyle(color: accent, fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                ),
                const Spacer(),
                if ((t['discount_label'] ?? '').toString().isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      t['discount_label'].toString(),
                      style: const TextStyle(
                        color: Color(0xFF34D399),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              (t['title'] ?? '').toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            if ((t['subtitle'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                t['subtitle'].toString(),
                style: TextStyle(color: accent.withOpacity(0.9), fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              (t['description'] ?? '').toString(),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _chip(Icons.menu_book_rounded, '$totalCourses دورات تفاعلية', Colors.white70),
                _chip(Icons.schedule_rounded, '$hours ساعة تدريبية', Colors.white70),
                _chip(Icons.workspace_premium_rounded, 'شهادة دبلوم مجمّعة', accent),
              ],
            ),
            if (doneCourses > 0) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'تقدمك: $doneCourses من $totalCourses دورات',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const Spacer(),
                  Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(color: accent, fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: Colors.white12,
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
            ],
            const SizedBox(height: 14),
            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                if (status == 'approved')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF10B981)),
                    ),
                    child: const Text(
                      '✅ مشترك ومفعّل',
                      style: TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.w800, fontSize: 12.5),
                    ),
                  )
                else if (status == 'pending')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.amber),
                    ),
                    child: const Text(
                      '⏳ قيد مراجعة الدفع',
                      style: TextStyle(color: Colors.amber, fontWeight: FontWeight.w800, fontSize: 12.5),
                    ),
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$priceYer ريال',
                        style: TextStyle(color: accent, fontSize: 19, fontWeight: FontWeight.w900),
                      ),
                      if (origYer > priceYer) ...[
                        const SizedBox(width: 8),
                        Text(
                          '$origYer',
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 13,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => CareerTrackDetailPage(trackId: id)),
                    );
                    _load();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: const Color(0xFF0B1120),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: Text(
                    status == 'approved' ? 'متابعة الدبلوم' : 'عرض المسار',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Detailed Roadmap, Payment Sheet & Aggregated Diploma Certificate Page
class CareerTrackDetailPage extends StatefulWidget {
  final String trackId;
  const CareerTrackDetailPage({super.key, required this.trackId});

  @override
  State<CareerTrackDetailPage> createState() => _CareerTrackDetailPageState();
}

class _CareerTrackDetailPageState extends State<CareerTrackDetailPage> {
  bool _loading = true;
  Map<String, dynamic>? _track;
  List<Map<String, dynamic>> _courses = [];
  Map<String, dynamic>? _enrollment;
  Map<String, double> _bestScores = {}; // course_id -> best score %
  Set<String> _unlockedCourses = {};
  Map<String, dynamic>? _diplomaCert;
  bool _issuingCert = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final track = await supabase
          .from('career_tracks')
          .select('*')
          .eq('id', widget.trackId)
          .single();

      final links = await supabase
          .from('career_track_courses')
          .select('step_order, interactive_courses(*)')
          .eq('track_id', widget.trackId)
          .order('step_order', ascending: true);

      final courses = <Map<String, dynamic>>[];
      for (final row in List<Map<String, dynamic>>.from(links)) {
        final c = row['interactive_courses'];
        if (c is Map<String, dynamic>) {
          courses.add({...c, 'step_order': row['step_order']});
        }
      }

      Map<String, dynamic>? enrollment;
      final bestScores = <String, double>{};
      final unlocked = <String>{};
      Map<String, dynamic>? cert;

      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        try {
          final enr = await supabase
              .from('career_track_enrollments')
              .select('*')
              .eq('user_id', uid)
              .eq('track_id', widget.trackId)
              .maybeSingle();
          enrollment = enr;
        } catch (_) {}

        try {
          final ice = await supabase
              .from('interactive_course_enrollments')
              .select('course_id, status')
              .eq('user_id', uid)
              .eq('status', 'approved');
          for (final r in List<Map<String, dynamic>>.from(ice)) {
            unlocked.add(r['course_id'].toString());
          }
        } catch (_) {}

        try {
          final attempts = await supabase
              .from('interactive_exam_attempts')
              .select('course_id, score_pct, passed')
              .eq('user_id', uid)
              .eq('passed', true);
          for (final a in List<Map<String, dynamic>>.from(attempts)) {
            final cid = a['course_id'].toString();
            final pct = (a['score_pct'] as num?)?.toDouble() ?? 0;
            if (!bestScores.containsKey(cid) || pct > bestScores[cid]!) {
              bestScores[cid] = pct;
            }
          }
        } catch (_) {}

        try {
          cert = await supabase
              .from('diploma_certificates')
              .select('*')
              .eq('user_id', uid)
              .eq('track_id', widget.trackId)
              .maybeSingle();
        } catch (_) {}
      }

      if (mounted) {
        setState(() {
          _track = track;
          _courses = courses;
          _enrollment = enrollment;
          _bestScores = bestScores;
          _unlockedCourses = unlocked;
          _diplomaCert = cert;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showRoyalDiplomaCertificateDialog() async {
    if (_diplomaCert == null) return;
    final code = (_diplomaCert!['certificate_code'] ?? '').toString();
    final verifyUrl = 'https://lamhaacademy.web.app/#/verify?code=$code';
    final qrUrl =
        'https://api.qrserver.com/v1/create-qr-code/?size=160x160&data=${Uri.encodeComponent(verifyUrl)}';
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF07162B), Color(0xFF0F2A43), Color(0xFF172554)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF22D3EE), width: 2),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.workspace_premium_rounded, color: Color(0xFF22D3EE), size: 46),
                const SizedBox(height: 6),
                const Text(
                  'أكاديمية لمحة الطبية — LAMHAH ACADEMY',
                  style: TextStyle(color: Color(0xFF22D3EE), fontWeight: FontWeight.w800, fontSize: 12),
                ),
                const SizedBox(height: 6),
                const Text(
                  'شهادة دبلوم تخصصي معتمد',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19),
                ),
                const Divider(color: Colors.white24, height: 22),
                Text(
                  (_diplomaCert!['student_name'] ?? '').toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.w900, fontSize: 18),
                ),
                const SizedBox(height: 6),
                Text(
                  (_diplomaCert!['track_title'] ?? '').toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Text(
                  'المعدل التراكمي: ${_diplomaCert!['average_score']}% • ${_diplomaCert!['completed_courses_count']} دورات • ${_diplomaCert!['hours_count']} ساعة تدريبية',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Image.network(qrUrl, width: 130, height: 130, fit: BoxFit.contain),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  code,
                  style: const TextStyle(color: Color(0xFF22D3EE), fontWeight: FontWeight.w900, fontSize: 13),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      try {
                        final bytes = await cert_pdf.buildCertificatePdf(
                          academyName: 'أكاديمية لمحة الطبية',
                          studentName: (_diplomaCert!['student_name'] ?? 'طالب أكاديمية لمحة').toString(),
                          courseTitle: (_diplomaCert!['track_title'] ?? 'دبلوم تخصصي معتمد').toString(),
                          certificateNumber: code,
                          verificationCode: code,
                          issuedAtAr: (_diplomaCert!['issued_at'] ?? '').toString().split('T').first,
                          signatoryName: 'إدارة أكاديمية لمحة الطبية',
                          signatoryRole: 'المدير العام',
                          creditHours: (_diplomaCert!['hours_count'] as num?)?.toDouble(),
                        );
                        await webDownloadBytes(bytes, 'lamhah-diploma-$code.pdf');
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('📄 تم تحميل شهادة الدبلوم PDF بنجاح!')),
                          );
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('تعذر توليد PDF: $e')),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                    label: const Text(
                      '📄 تحميل الشهادة PDF للطباعة',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: verifyUrl));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('تم نسخ رابط التحقق الرسمي ✅')),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF22D3EE),
                          side: const BorderSide(color: Color(0xFF22D3EE)),
                        ),
                        icon: const Icon(Icons.link_rounded, size: 16),
                        label: const Text('نسخ رابط التحقق'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF06B6D4),
                        foregroundColor: const Color(0xFF0B1120),
                      ),
                      child: const Text('إغلاق', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openDiplomaCapstoneExam() async {
    final targetCount = ((_track?['capstone_question_count'] as num?)?.toInt() ?? 25).clamp(1, 100);
    final passPct = ((_track?['capstone_pass_percentage'] as num?)?.toInt() ?? 75).clamp(50, 100);
    final durationMins = ((_track?['capstone_duration_minutes'] as num?)?.toInt() ?? 30).clamp(5, 180);
    final retakeFee = ((_track?['capstone_retake_fee_yer'] as num?)?.toInt() ?? 1000).clamp(0, 100000);

    // 1. Admin custom Capstone questions (True/False + MCQ)
    final List<Map<String, dynamic>> selected = [];
    final customQs = (_track?['capstone_questions_json'] as List?) ?? const [];
    for (final item in customQs) {
      if (item is Map) {
        selected.add(Map<String, dynamic>.from(item));
      }
    }

    // 2. Round-robin balanced pull from every course inside the diploma
    final rng = Random();
    final List<List<Map<String, dynamic>>> perCoursePools = [];
    for (final c in _courses) {
      final ex = (c['exam_json'] as List?) ?? const [];
      final courseList = <Map<String, dynamic>>[];
      for (final item in ex) {
        if (item is Map) {
          courseList.add(Map<String, dynamic>.from(item));
        }
      }
      if (courseList.isNotEmpty) {
        courseList.shuffle(rng);
        perCoursePools.add(courseList);
      }
    }
    int round = 0;
    while (selected.length < targetCount && perCoursePools.isNotEmpty) {
      bool addedAny = false;
      for (final pool in perCoursePools) {
        if (round < pool.length && selected.length < targetCount) {
          selected.add(pool[round]);
          addedAny = true;
        }
      }
      if (!addedAny) break;
      round++;
    }

    if (selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الاختبار الشامل جاهز — يمكنك إصدار الشهادة مباشرة الآن!')),
      );
      return;
    }

    selected.shuffle(rng);
    final finalQuestions = selected.take(targetCount).toList();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: const Color(0xFF0B1120),
          appBar: AppBar(
            backgroundColor: const Color(0xFF0B1120),
            foregroundColor: Colors.white,
            title: Text('الاختبار الشامل — ${_track?['title'] ?? 'الدبلوم'}'),
          ),
          body: InteractiveExamWidget(
            course: {
              'id': '',
              'title': '${_track?['title'] ?? 'الدبلوم'} (الاختبار الشامل)',
              'pass_percentage': passPct,
              'exam_duration_minutes': durationMins,
              'retake_fee_yer': retakeFee,
            },
            exam: finalQuestions,
            onExamPassed: (scorePct) async {
              try {
                await supabase.rpc(
                  'submit_diploma_capstone',
                  params: {'p_track_id': widget.trackId, 'p_score_pct': scorePct},
                );
              } catch (_) {}
            },
          ),
        ),
      ),
    );
    await _load();
  }

  Future<void> _issueDiplomaCertificate() async {
    final user = supabase.auth.currentUser;
    if (user == null || _track == null) return;
    setState(() => _issuingCert = true);
    try {
      final res = await supabase.rpc(
        'issue_diploma_certificate',
        params: {'p_track_id': widget.trackId},
      );
      final issued = Map<String, dynamic>.from(res as Map);
      if (mounted) {
        setState(() {
          _diplomaCert = issued;
          _issuingCert = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 تم إصدار شهادة الدبلوم المجمّعة الموثّقة من السيرفر بنجاح!'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _issuingCert = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إصدار الشهادة: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _openEnrollSheet() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تسجيل الدخول أولاً للاشتراك في الدبلوم.')),
      );
      return;
    }
    if (_track == null) return;

    List<Map<String, dynamic>> methods = [];
    try {
      final res = await supabase.from('payment_methods').select('*').eq('is_active', true);
      methods = List<Map<String, dynamic>>.from(res);
    } catch (_) {}

    if (!mounted) return;
    Map<String, dynamic>? selectedMethod = methods.isNotEmpty ? methods.first : null;
    final receiptNoteCtrl = TextEditingController();
    String? uploadedReceiptUrl;
    bool submitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.workspace_premium_rounded, color: Color(0xFF22D3EE)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'الاشتراك في ${_track!['title']}',
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF22D3EE).withOpacity(0.35)),
                    ),
                    child: Row(
                      children: [
                        const Text('سعر الباقة المخفّض:', style: TextStyle(color: Colors.white70)),
                        const Spacer(),
                        Text(
                          '${_track!['price_yer']} ريال',
                          style: const TextStyle(color: Color(0xFF22D3EE), fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (methods.isNotEmpty) ...[
                    const Text('اختر وسيلة الدفع:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    ...methods.map((m) {
                      final isSel = selectedMethod?['id'] == m['id'];
                      final acc = (m['account_details'] ?? m['account_number'] ?? m['details'] ?? '').toString().trim();
                      final owner = (m['instructions'] ?? m['account_name'] ?? '').toString().trim();
                      return GestureDetector(
                        onTap: () => setSheet(() => selectedMethod = m),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSel ? const Color(0xFF22D3EE).withOpacity(0.14) : const Color(0xFF1F2937),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isSel ? const Color(0xFF22D3EE) : Colors.white12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSel ? Icons.radio_button_checked : Icons.radio_button_off,
                                color: const Color(0xFF22D3EE),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (m['name'] ?? m['title'] ?? 'تحويل بنكي').toString(),
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                                    ),
                                    if (owner.isNotEmpty)
                                      Text(
                                        'باسم: $owner',
                                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                                      ),
                                    if (acc.isNotEmpty)
                                      Text(
                                        'رقم الحساب: $acc',
                                        style: const TextStyle(
                                          color: Color(0xFF22D3EE),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (acc.isNotEmpty)
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF22D3EE),
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  ),
                                  icon: const Icon(Icons.copy_rounded, size: 16),
                                  label: const Text('نسخ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: acc));
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(content: Text('تم نسخ رقم الحساب ($acc) ✅')),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await FilePicker.platform.pickFiles(
                              type: FileType.image,
                              withData: true,
                            );
                            if (picked == null || picked.files.isEmpty) return;
                            final bytes = picked.files.first.bytes;
                            if (bytes == null) return;
                            try {
                              final fileName = 'diploma_receipts/${user.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
                              await supabase.storage.from('receipts').uploadBinary(
                                    fileName,
                                    bytes,
                                    fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
                                  );
                              final url = supabase.storage.from('receipts').getPublicUrl(fileName);
                              setSheet(() => uploadedReceiptUrl = url);
                            } catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text('تعذر رفع الصورة: $e')),
                                );
                              }
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: uploadedReceiptUrl != null
                                ? const Color(0xFF34D399)
                                : const Color(0xFF22D3EE),
                            side: BorderSide(
                              color: uploadedReceiptUrl != null
                                  ? const Color(0xFF34D399)
                                  : const Color(0xFF22D3EE),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: Icon(uploadedReceiptUrl != null
                              ? Icons.check_circle_rounded
                              : Icons.upload_file_rounded),
                          label: Text(uploadedReceiptUrl != null
                              ? 'تم رفع صورة الإيصال بنجاح ✅ (اضغط للتغيير)'
                              : 'رفع صورة إيصال التحويل'),
                        ),
                      ),
                    ],
                  ),
                  if (uploadedReceiptUrl != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF064E3B).withOpacity(0.35),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF34D399).withOpacity(0.6)),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              uploadedReceiptUrl!,
                              width: 54,
                              height: 54,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '✅ تم إرفاق صورة إثبات الدفع',
                                  style: TextStyle(
                                    color: Color(0xFF34D399),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'جاهزة للإرسال للمراجعة في قسم المدفوعات',
                                  style: TextStyle(color: Colors.white70, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: receiptNoteCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'رقم الحوالة أو ملاحظة (اختياري)',
                      labelStyle: const TextStyle(color: Colors.white60),
                      filled: true,
                      fillColor: const Color(0xFF1F2937),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: submitting
                          ? null
                          : () async {
                              setSheet(() => submitting = true);
                              try {
                                await supabase.from('career_track_enrollments').upsert({
                                  'user_id': user.id,
                                  'track_id': widget.trackId,
                                  'amount_usd': (_track!['price_usd'] as num?)?.toDouble() ?? 0,
                                  'amount_yer': (_track!['price_yer'] as num?)?.toInt() ?? 0,
                                  'payment_method_name':
                                      (selectedMethod?['name'] ?? selectedMethod?['title'] ?? 'تحويل بنكي').toString(),
                                  'receipt_url': uploadedReceiptUrl ?? receiptNoteCtrl.text.trim(),
                                  'status': 'pending',
                                }, onConflict: 'user_id,track_id');
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('✅ تم إرسال طلب اشتراك الدبلوم للإدارة! سيتم فتح جميع الدورات فور الموافقة.'),
                                      backgroundColor: Color(0xFF10B981),
                                    ),
                                  );
                                  _load();
                                }
                              } catch (e) {
                                setSheet(() => submitting = false);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.redAccent),
                                  );
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF22D3EE),
                        foregroundColor: const Color(0xFF0B1120),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: submitting
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('تأكيد وإرسال طلب الاشتراك', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = _parseHexColor(_track?['accent_hex']?.toString());
    final completedCount = _courses.where((c) => _bestScores.containsKey(c['id'].toString())).length;
    final allCompleted = _courses.isNotEmpty && completedCount == _courses.length;
    final status = _enrollment?['status']?.toString();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1120),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B1120),
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            (_track?['title'] ?? 'تفاصيل الدبلوم').toString(),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        body: _loading || _track == null
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF22D3EE)))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [accent.withOpacity(0.22), const Color(0xFF111827)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: accent.withOpacity(0.45)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _track!['title'].toString(),
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          (_track!['description'] ?? '').toString(),
                          style: const TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.55),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Text(
                              'التقدم في الدبلوم: $completedCount / ${_courses.length} دورات',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            const Spacer(),
                            Text(
                              '${_courses.isEmpty ? 0 : ((completedCount / _courses.length) * 100).round()}%',
                              style: TextStyle(color: accent, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: _courses.isEmpty ? 0 : completedCount / _courses.length,
                            minHeight: 8,
                            backgroundColor: Colors.white12,
                            valueColor: AlwaysStoppedAnimation<Color>(accent),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (status == 'approved')
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withOpacity(0.16),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFF10B981)),
                            ),
                            child: const Text(
                              '✅ اشتراكك في الدبلوم مفعّل وجميع الدورات مفتوحة لك!',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.w800),
                            ),
                          )
                        else if (status == 'pending')
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.amber),
                            ),
                            child: const Text(
                              '⏳ طلب اشتراكك قيد المراجعة في قسم المدفوعات. ستصلك إشعار فور التفعيل!',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.amber, fontWeight: FontWeight.w800),
                            ),
                          )
                        else
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _openEnrollSheet,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: const Color(0xFF0B1120),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              icon: const Icon(Icons.bolt_rounded),
                              label: Text(
                                'اشترك في الدبلوم الآن (${_track!['price_yer']} ريال • ${_track!['discount_label']})',
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Diploma Certificate Section
                  if (_diplomaCert != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF064E3B), Color(0xFF0F172A)],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFF34D399)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '🎓 شهادة الدبلوم المجمّعة المعتمدة',
                            style: TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.w900, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          Text('الاسم: ${_diplomaCert!['student_name']}', style: const TextStyle(color: Colors.white)),
                          Text('المعدل التراكمي: ${_diplomaCert!['average_score']}% • ${_diplomaCert!['hours_count']} ساعة',
                              style: const TextStyle(color: Colors.white70)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              SelectableText(
                                'كود التحقق: ${_diplomaCert!['certificate_code']}',
                                style: const TextStyle(color: Color(0xFF22D3EE), fontWeight: FontWeight.w800),
                              ),
                              const Spacer(),
                              IconButton(
                                icon: const Icon(Icons.copy_rounded, color: Color(0xFF22D3EE), size: 18),
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: _diplomaCert!['certificate_code'].toString()));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('تم نسخ كود الشهادة ✅')),
                                  );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _showRoyalDiplomaCertificateDialog(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                              label: const Text(
                                'عرض الشهادة الملكية الرسمية + باركود QR',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (allCompleted)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_enrollment?['capstone_passed'] != true) ...[
                            ElevatedButton.icon(
                              onPressed: _openDiplomaCapstoneExam,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF6366F1),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              icon: const Icon(Icons.verified_user_rounded),
                              label: const Text(
                                '📝 خوض الاختبار الشامل النهائي للدبلوم (Capstone)',
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          ElevatedButton.icon(
                            onPressed: _issuingCert ? null : _issueDiplomaCertificate,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.workspace_premium_rounded),
                            label: Text(
                              _issuingCert ? 'جاري إصدار الشهادة...' : '🎓 إصدار شهادة الدبلوم المجمّعة الآن',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Text(
                    'خارطة طريق دورات الدبلوم (بالترتيب)',
                    style: TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  ..._courses.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final c = entry.value;
                    final cid = c['id'].toString();
                    final passedScore = _bestScores[cid];
                    final isPaid = c['is_paid'] == true;
                    final isUnlocked = !isPaid || _unlockedCourses.contains(cid) || status == 'approved';

                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () async {
                        if (isUnlocked) {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _buildDirectCoursePage(c),
                            ),
                          );
                          _load();
                        } else {
                          _openEnrollSheet();
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF111827),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: passedScore != null
                                ? const Color(0xFF10B981).withOpacity(0.6)
                                : isUnlocked
                                    ? accent.withOpacity(0.35)
                                    : Colors.white12,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: passedScore != null
                                  ? const Color(0xFF10B981)
                                  : isUnlocked
                                      ? accent.withOpacity(0.2)
                                      : Colors.white10,
                              child: passedScore != null
                                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                                  : Text(
                                      '$idx',
                                      style: TextStyle(
                                        color: isUnlocked ? accent : Colors.white54,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (c['title'] ?? '').toString(),
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    passedScore != null
                                        ? 'مكتملة بنجاح ✅ (الدرجة: ${passedScore.toStringAsFixed(0)}%)'
                                        : isUnlocked
                                            ? 'مفتوحة لك 🔓 — اضغط للدخول والبدء الآن'
                                            : 'مقفلة 🔒 — اضغط للاشتراك في الدبلوم وفتحها',
                                    style: TextStyle(
                                      color: passedScore != null
                                          ? const Color(0xFF34D399)
                                          : isUnlocked
                                              ? accent
                                              : Colors.white54,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isUnlocked ? Icons.play_circle_fill_rounded : Icons.lock_rounded,
                              color: isUnlocked ? accent : Colors.white38,
                              size: 22,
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
