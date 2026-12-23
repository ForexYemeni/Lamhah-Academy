import 'package:flutter/material.dart';
import 'anesthesia_pharmacology_mastery_page.dart' deferred as _anesthesia;
import 'cpr_mastery_page.dart' deferred as _cpr;
import 'antibiotics_mastery_page.dart' deferred as _antibiotics;
import 'nursing_mastery_page.dart' deferred as _nursing_mastery;
import 'nursing_courses_data.dart' deferred as _nursing_data;
import 'nursing_daily_practice_page.dart' deferred as _nursing_daily;
import 'medication_admin_mastery_page.dart' deferred as _med_admin;
import 'iv_therapy_mastery_page.dart' deferred as _iv_therapy;
import 'patient_assessment_mastery_page.dart' deferred as _patient_assess;
import 'emergency_nursing_mastery_page.dart' deferred as _emerg_nursing;
import 'icu_ventilation_mastery_page.dart' deferred as _icu_vent;
import 'clinical_midwifery_mastery_page.dart' deferred as _midwifery;
import 'infectious_diseases_mastery_page.dart' deferred as _infectious;
import 'drug_interactions_mastery_page.dart' deferred as _drug_inter;
import 'clinical_toxicology_mastery_page.dart' deferred as _toxicology;
import 'community_pharmacy_mastery_page.dart' deferred as _comm_pharm;
import 'ecg_mastery_page.dart' deferred as _ecg;
import 'interactive_courses_admin_page.dart' deferred as _dynamic_course;

/// Central deferred-loading router for all interactive courses.
/// Splits the 18 built-in interactive course pages into separate JS chunks
/// (.part.js) on Web so they are only downloaded when a student opens a course.
Widget buildDeferredInteractiveCoursePage(Map<String, dynamic> ic) {
  final builtIn = (ic['built_in_key'] ?? '').toString();
  final title = (ic['title'] ?? 'جاري تحميل الدورة...').toString();

  if (builtIn == 'ecg_mastery') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _ecg.loadLibrary(),
      builder: () => _ecg.EcgMasteryInteractivePage(),
    );
  }
  if (builtIn == 'anesthesia_pharmacology_mastery') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _anesthesia.loadLibrary(),
      builder: () => _anesthesia.AnesthesiaPharmacologyMasteryPage(course: ic),
    );
  }
  if (builtIn == 'cpr_mastery') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _cpr.loadLibrary(),
      builder: () => _cpr.CprMasteryInteractivePage(course: ic),
    );
  }
  if (builtIn == 'antibiotics_mastery') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _antibiotics.loadLibrary(),
      builder: () => _antibiotics.AntibioticsMasteryInteractivePage(course: ic),
    );
  }
  if (builtIn == 'nursing_daily_practice') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _nursing_daily.loadLibrary(),
      builder: () => _nursing_daily.NursingDailyPracticeMasteryPage(course: ic),
    );
  }
  if (builtIn == 'medication_administration') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _med_admin.loadLibrary(),
      builder: () => _med_admin.MedicationAdminMasteryPage(course: ic),
    );
  }
  if (builtIn == 'iv_therapy_mastery') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _iv_therapy.loadLibrary(),
      builder: () => _iv_therapy.IvTherapyMasteryPage(course: ic),
    );
  }
  if (builtIn == 'patient_assessment') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _patient_assess.loadLibrary(),
      builder: () => _patient_assess.PatientAssessmentMasteryPage(course: ic),
    );
  }
  if (builtIn == 'nursing_emergency_response') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _emerg_nursing.loadLibrary(),
      builder: () => _emerg_nursing.EmergencyNursingMasteryPage(course: ic),
    );
  }
  if (builtIn == 'icu_nursing_monitoring_ventilation') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _icu_vent.loadLibrary(),
      builder: () => _icu_vent.IcuVentilationMasteryPage(course: ic),
    );
  }
  if (builtIn == 'clinical_midwifery_mastery') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _midwifery.loadLibrary(),
      builder: () => _midwifery.ClinicalMidwiferyMasteryPage(course: ic),
    );
  }
  if (builtIn == 'clinical_infectious_diseases_mastery') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _infectious.loadLibrary(),
      builder: () => _infectious.InfectiousDiseasesMasteryPage(course: ic),
    );
  }
  if (builtIn == 'clinical_drug_interactions_mastery') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _drug_inter.loadLibrary(),
      builder: () => _drug_inter.DrugInteractionsMasteryPage(course: ic),
    );
  }
  if (builtIn == 'clinical_toxicology_mastery') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _toxicology.loadLibrary(),
      builder: () => _toxicology.ClinicalToxicologyMasteryPage(course: ic),
    );
  }
  if (builtIn == 'community_pharmacy_mastery') {
    return _DeferredCourseLoader(
      title: title,
      loader: () => _comm_pharm.loadLibrary(),
      builder: () => _comm_pharm.CommunityPharmacyMasteryPage(course: ic),
    );
  }

  return _DeferredCourseLoader(
    title: title,
    loader: () async {
      await _nursing_data.loadLibrary();
      if (_nursing_data.isNursingBuiltInCourse(builtIn)) {
        await _nursing_mastery.loadLibrary();
      } else {
        await _dynamic_course.loadLibrary();
      }
    },
    builder: () {
      if (_nursing_data.isNursingBuiltInCourse(builtIn)) {
        return _nursing_mastery.NursingMasteryInteractivePage(course: ic);
      }
      return _dynamic_course.DynamicInteractiveCoursePage(course: ic);
    },
  );
}

class _DeferredCourseLoader extends StatefulWidget {
  final String title;
  final Future<void> Function() loader;
  final Widget Function() builder;

  const _DeferredCourseLoader({
    required this.title,
    required this.loader,
    required this.builder,
  });

  @override
  State<_DeferredCourseLoader> createState() => _DeferredCourseLoaderState();
}

class _DeferredCourseLoaderState extends State<_DeferredCourseLoader> {
  late Future<void> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.loader();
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
            backgroundColor: const Color(0xFF0B1120),
            appBar: AppBar(
              title: Text(widget.title),
              backgroundColor: const Color(0xFF0F172A),
              foregroundColor: Colors.white,
            ),
            body: Center(
              child: snap.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.wifi_off_rounded,
                            color: Color(0xFFF59E0B), size: 42),
                        const SizedBox(height: 12),
                        const Text(
                          'تعذّر تحميل محتوى الدورة — تحقق من الاتصال',
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: () =>
                              setState(() => _future = widget.loader()),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('إعادة المحاولة'),
                        ),
                      ],
                    )
                  : const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: Color(0xFF22D3EE)),
                        SizedBox(height: 16),
                        Text(
                          'جاري تجهيز محتوى الدورة التفاعلية...',
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
