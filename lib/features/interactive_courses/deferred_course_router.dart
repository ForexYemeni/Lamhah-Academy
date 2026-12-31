import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_core.dart';
import 'web_reload_helper_stub.dart'
    if (dart.library.js_interop) 'web_reload_helper_web.dart' as web_reload;
import 'anesthesia_pharmacology_mastery_page.dart' deferred as anesthesia_lib;
import 'cpr_mastery_page.dart' deferred as cpr_lib;
import 'cpr_mastery_v2/cpr_mastery_v2_page.dart' deferred as cpr_v2_lib;
import 'antibiotics_mastery_page.dart' deferred as antibiotics_lib;
import 'nursing_mastery_page.dart' deferred as nursing_lib;
import 'nursing_courses_data.dart';
import 'nursing_daily_practice_page.dart' deferred as nursing_daily_lib;
import 'medication_admin_mastery_page.dart' deferred as med_admin_lib;
import 'iv_therapy_mastery_page.dart' deferred as iv_therapy_lib;
import 'patient_assessment_mastery_page.dart' deferred as patient_assess_lib;
import 'emergency_nursing_mastery_page.dart' deferred as emergency_nurs_lib;
import 'icu_ventilation_mastery_page.dart' deferred as icu_vent_lib;
import 'clinical_midwifery_mastery_page.dart' deferred as midwifery_lib;
import 'infectious_diseases_mastery_page.dart' deferred as infectious_lib;
import 'drug_interactions_mastery_page.dart' deferred as drug_interactions_lib;
import 'clinical_toxicology_mastery_page.dart' deferred as toxicology_lib;
import 'community_pharmacy_mastery_page.dart' deferred as community_pharm_lib;
import 'ecg_mastery_page.dart' deferred as ecg_v1_lib;
import 'ecg_mastery_v2/ecg_mastery_v2_page.dart' deferred as ecg_v2_lib;
import 'clinical_cases_encyclopedia_page.dart' deferred as cases_enc_lib;
import 'yemeni_street_pharmacy_page.dart' deferred as yemeni_pharm_lib;
import 'nursing_night_shift_page.dart' deferred as night_shift_lib;
import 'rural_birth_rescue_page.dart' deferred as rural_birth_lib;
import 'lab_diagnostic_mastery_page.dart' deferred as lab_diag_lib;
import 'admin_page_entry.dart';

/// Central lazy-loading router for all interactive courses.
/// Keeps main.dart.js ultra-light by loading each course bundle only when opened.
Widget buildDeferredInteractiveCoursePage(Map<String, dynamic> ic) {
  final builtIn = (ic['built_in_key'] ?? '').toString();
  if (builtIn == 'lab_diagnostic_mastery') {
    return _DeferredCourseLoader(
      loader: lab_diag_lib.loadLibrary,
      builder: () => lab_diag_lib.LabDiagnosticMasteryPage(course: ic),
    );
  }
  if (builtIn == 'rural_birth_rescue_simulator') {
    return _DeferredCourseLoader(
      loader: rural_birth_lib.loadLibrary,
      builder: () => rural_birth_lib.RuralBirthRescuePage(course: ic),
    );
  }
  if (builtIn == 'nursing_night_shift_simulator') {
    return _DeferredCourseLoader(
      loader: night_shift_lib.loadLibrary,
      builder: () => night_shift_lib.NursingNightShiftPage(course: ic),
    );
  }
  if (builtIn == 'yemeni_street_pharmacy_simulator') {
    return _DeferredCourseLoader(
      loader: yemeni_pharm_lib.loadLibrary,
      builder: () => yemeni_pharm_lib.YemeniStreetPharmacyPage(course: ic),
    );
  }
  if (builtIn == 'clinical_cases_encyclopedia') {
    return _DeferredCourseLoader(
      loader: cases_enc_lib.loadLibrary,
      builder: () => cases_enc_lib.ClinicalCasesEncyclopediaPage(course: ic),
    );
  }
  if (builtIn == 'ecg_mastery') {
    return _DeferredCourseLoader(
      loader: ecg_v1_lib.loadLibrary,
      builder: () => ecg_v1_lib.EcgMasteryInteractivePage(),
    );
  }
  if (builtIn == 'ecg_mastery_v2' || builtIn == 'ecg_mastery_v2_preview') {
    return _DeferredCourseLoader(
      loader: ecg_v2_lib.loadLibrary,
      builder: () => ecg_v2_lib.EcgMasteryV2PreviewPage(course: ic),
    );
  }
  if (builtIn == 'anesthesia_pharmacology_mastery') {
    return _DeferredCourseLoader(
      loader: anesthesia_lib.loadLibrary,
      builder: () => anesthesia_lib.AnesthesiaPharmacologyMasteryPage(course: ic),
    );
  }
  if (builtIn == 'cpr_mastery') {
    return _DeferredCourseLoader(
      loader: cpr_lib.loadLibrary,
      builder: () => cpr_lib.CprMasteryInteractivePage(course: ic),
    );
  }
  if (builtIn == 'cpr_mastery_v2' || builtIn == 'cpr_mastery_v2_preview') {
    return _DeferredCourseLoader(
      loader: cpr_v2_lib.loadLibrary,
      builder: () => cpr_v2_lib.CprMasteryV2PreviewPage(course: ic),
    );
  }
  if (builtIn == 'antibiotics_mastery') {
    return _DeferredCourseLoader(
      loader: antibiotics_lib.loadLibrary,
      builder: () => antibiotics_lib.AntibioticsMasteryInteractivePage(course: ic),
    );
  }
  if (builtIn == 'nursing_daily_practice') {
    return _DeferredCourseLoader(
      loader: nursing_daily_lib.loadLibrary,
      builder: () => nursing_daily_lib.NursingDailyPracticeMasteryPage(course: ic),
    );
  }
  if (builtIn == 'medication_administration') {
    return _DeferredCourseLoader(
      loader: med_admin_lib.loadLibrary,
      builder: () => med_admin_lib.MedicationAdminMasteryPage(course: ic),
    );
  }
  if (builtIn == 'iv_therapy_mastery') {
    return _DeferredCourseLoader(
      loader: iv_therapy_lib.loadLibrary,
      builder: () => iv_therapy_lib.IvTherapyMasteryPage(course: ic),
    );
  }
  if (builtIn == 'patient_assessment') {
    return _DeferredCourseLoader(
      loader: patient_assess_lib.loadLibrary,
      builder: () => patient_assess_lib.PatientAssessmentMasteryPage(course: ic),
    );
  }
  if (builtIn == 'nursing_emergency_response') {
    return _DeferredCourseLoader(
      loader: emergency_nurs_lib.loadLibrary,
      builder: () => emergency_nurs_lib.EmergencyNursingMasteryPage(course: ic),
    );
  }
  if (builtIn == 'icu_nursing_monitoring_ventilation') {
    return _DeferredCourseLoader(
      loader: icu_vent_lib.loadLibrary,
      builder: () => icu_vent_lib.IcuVentilationMasteryPage(course: ic),
    );
  }
  if (builtIn == 'clinical_midwifery_mastery') {
    return _DeferredCourseLoader(
      loader: midwifery_lib.loadLibrary,
      builder: () => midwifery_lib.ClinicalMidwiferyMasteryPage(course: ic),
    );
  }
  if (builtIn == 'clinical_infectious_diseases_mastery') {
    return _DeferredCourseLoader(
      loader: infectious_lib.loadLibrary,
      builder: () => infectious_lib.InfectiousDiseasesMasteryPage(course: ic),
    );
  }
  if (builtIn == 'clinical_drug_interactions_mastery') {
    return _DeferredCourseLoader(
      loader: drug_interactions_lib.loadLibrary,
      builder: () => drug_interactions_lib.DrugInteractionsMasteryPage(course: ic),
    );
  }
  if (builtIn == 'clinical_toxicology_mastery') {
    return _DeferredCourseLoader(
      loader: toxicology_lib.loadLibrary,
      builder: () => toxicology_lib.ClinicalToxicologyMasteryPage(course: ic),
    );
  }
  if (builtIn == 'community_pharmacy_mastery') {
    return _DeferredCourseLoader(
      loader: community_pharm_lib.loadLibrary,
      builder: () => community_pharm_lib.CommunityPharmacyMasteryPage(course: ic),
    );
  }
  if (isNursingBuiltInCourse(builtIn)) {
    return _DeferredCourseLoader(
      loader: nursing_lib.loadLibrary,
      builder: () => nursing_lib.NursingMasteryInteractivePage(course: ic),
    );
  }
  // Dynamic viewer (custom admin-created courses): it needs the full row
  // (modules_json / exam_json …) which the light hub list intentionally does
  // not carry — fetch it on demand for just this course.
  return DeferredAdminPageLoader(
    factory: () async {
      Map<String, dynamic> full = ic;
      final cid = (ic['id'] ?? '').toString();
      if (cid.isNotEmpty) {
        try {
          final row = await supabase
              .from('interactive_courses')
              .select('*')
              .eq('id', cid)
              .maybeSingle();
          if (row != null) full = Map<String, dynamic>.from(row as Map);
        } catch (_) {}
      }
      return buildDynamicCoursePage(full);
    },
  );
}

/// Fire-and-forget pre-downloading of a course's deferred bundle (called on
/// intent signals like hover/popular-course warm-up) so opening the course
/// later needs zero download time. Safe to call repeatedly — the deferred
/// loader caches after the first call.
void preloadInteractiveCourse(String builtIn) {
  final loader = _courseBundlePreloaders[builtIn];
  if (loader != null) {
    loader().catchError((Object _) {});
  }
}

final Map<String, Future<void> Function()> _courseBundlePreloaders = {
  'lab_diagnostic_mastery': lab_diag_lib.loadLibrary,
  'rural_birth_rescue_simulator': rural_birth_lib.loadLibrary,
  'nursing_night_shift_simulator': night_shift_lib.loadLibrary,
  'yemeni_street_pharmacy_simulator': yemeni_pharm_lib.loadLibrary,
  'clinical_cases_encyclopedia': cases_enc_lib.loadLibrary,
  'ecg_mastery': ecg_v1_lib.loadLibrary,
  'ecg_mastery_v2': ecg_v2_lib.loadLibrary,
  'ecg_mastery_v2_preview': ecg_v2_lib.loadLibrary,
  'anesthesia_pharmacology_mastery': anesthesia_lib.loadLibrary,
  'cpr_mastery': cpr_lib.loadLibrary,
  'cpr_mastery_v2': cpr_v2_lib.loadLibrary,
  'cpr_mastery_v2_preview': cpr_v2_lib.loadLibrary,
  'antibiotics_mastery': antibiotics_lib.loadLibrary,
  'nursing_daily_practice': nursing_daily_lib.loadLibrary,
  'medication_administration': med_admin_lib.loadLibrary,
  'iv_therapy_mastery': iv_therapy_lib.loadLibrary,
  'patient_assessment': patient_assess_lib.loadLibrary,
  'nursing_emergency_response': emergency_nurs_lib.loadLibrary,
  'icu_nursing_monitoring_ventilation': icu_vent_lib.loadLibrary,
  'clinical_midwifery_mastery': midwifery_lib.loadLibrary,
  'clinical_infectious_diseases_mastery': infectious_lib.loadLibrary,
  'clinical_drug_interactions_mastery': drug_interactions_lib.loadLibrary,
  'clinical_toxicology_mastery': toxicology_lib.loadLibrary,
  'community_pharmacy_mastery': community_pharm_lib.loadLibrary,
};

class _DeferredCourseLoader extends StatefulWidget {
  final Future<void> Function() loader;
  final Widget Function() builder;
  const _DeferredCourseLoader({required this.loader, required this.builder});

  @override
  State<_DeferredCourseLoader> createState() => _DeferredCourseLoaderState();
}

class _DeferredCourseLoaderState extends State<_DeferredCourseLoader> {
  late Future<void> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadWithRecovery();
  }

  Future<void> _loadWithRecovery() async {
    try {
      await widget.loader();
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      try {
        await widget.loader();
      } catch (err) {
        if (kIsWeb && web_reload.tryAutoReloadOnceForDeferredChunk()) {
          // Page is reloading to fetch fresh main.dart.js + deferred part chunks
          await Future<void>.delayed(const Duration(seconds: 5));
        }
        rethrow;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.done && !snap.hasError) {
          return widget.builder();
        }
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: const Color(0xFF0A1628),
            appBar: snap.hasError
                ? AppBar(
                    backgroundColor: const Color(0xFF0A1628),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    title: const Text('تحميل الدورة التفاعلية'),
                  )
                : null,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!snap.hasError)
                      const CircularProgressIndicator(color: Color(0xFFD4AF37))
                    else
                      const Icon(
                        Icons.refresh_rounded,
                        color: Color(0xFFD4AF37),
                        size: 46,
                      ),
                    const SizedBox(height: 16),
                    Text(
                      snap.hasError
                          ? 'تم تحديث المنصة بنسخة جديدة — يرجى تحديث الصفحة لفتح الدورة'
                          : 'جاري تجهيز الدورة التفاعلية...',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (snap.hasError) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          if (kIsWeb)
                            ElevatedButton.icon(
                              onPressed: web_reload.forceReloadPage,
                              icon: const Icon(Icons.sync_rounded, size: 18),
                              label: const Text('تحديث الصفحة'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD4AF37),
                                foregroundColor: const Color(0xFF0A1628),
                              ),
                            ),
                          OutlinedButton(
                            onPressed: () =>
                                setState(() => _future = _loadWithRecovery()),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Color(0xFFD4AF37)),
                            ),
                            child: const Text('إعادة المحاولة'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
