import 'package:flutter/material.dart';
import 'anesthesia_pharmacology_mastery_page.dart';
import 'cpr_mastery_page.dart';
import 'antibiotics_mastery_page.dart';
import 'nursing_mastery_page.dart';
import 'nursing_courses_data.dart';
import 'nursing_daily_practice_page.dart';
import 'medication_admin_mastery_page.dart';
import 'iv_therapy_mastery_page.dart';
import 'patient_assessment_mastery_page.dart';
import 'emergency_nursing_mastery_page.dart';
import 'icu_ventilation_mastery_page.dart';
import 'clinical_midwifery_mastery_page.dart';
import 'infectious_diseases_mastery_page.dart';
import 'drug_interactions_mastery_page.dart';
import 'clinical_toxicology_mastery_page.dart';
import 'community_pharmacy_mastery_page.dart';
import 'ecg_mastery_page.dart';
import 'ecg_mastery_v2/ecg_mastery_v2_page.dart';
import 'clinical_cases_encyclopedia_page.dart';
import 'yemeni_street_pharmacy_page.dart';
import 'nursing_night_shift_page.dart';
import 'rural_birth_rescue_page.dart';
import 'lab_diagnostic_mastery_page.dart';
import 'interactive_courses_admin_page.dart';

/// Central instant router for all interactive courses (0ms navigation delay).
Widget buildDeferredInteractiveCoursePage(Map<String, dynamic> ic) {
  final builtIn = (ic['built_in_key'] ?? '').toString();
  if (builtIn == 'lab_diagnostic_mastery') {
    return LabDiagnosticMasteryPage(course: ic);
  }
  if (builtIn == 'rural_birth_rescue_simulator') {
    return RuralBirthRescuePage(course: ic);
  }
  if (builtIn == 'nursing_night_shift_simulator') {
    return NursingNightShiftPage(course: ic);
  }
  if (builtIn == 'yemeni_street_pharmacy_simulator') {
    return YemeniStreetPharmacyPage(course: ic);
  }
  if (builtIn == 'clinical_cases_encyclopedia') {
    return ClinicalCasesEncyclopediaPage(course: ic);
  }
  if (builtIn == 'ecg_mastery') return const EcgMasteryInteractivePage();
  if (builtIn == 'ecg_mastery_v2' || builtIn == 'ecg_mastery_v2_preview') {
    return const EcgMasteryV2PreviewPage();
  }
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
