// Built-in course defaults. Deferred-loaded (see built_in_course_content_registry.dart)
// so the large clinical datasets are NOT part of the initial web bundle.
import 'clinical_cases_encyclopedia_data_1.dart';
import 'clinical_cases_encyclopedia_data_2.dart';
import 'clinical_cases_encyclopedia_data_3.dart';
import 'clinical_cases_encyclopedia_data_4.dart';
import 'clinical_cases_encyclopedia_data_5.dart';
import 'clinical_cases_encyclopedia_data_6.dart';
import 'clinical_cases_encyclopedia_exam_data.dart';
import 'icu_ventilation_data.dart';
import 'icu_ventilation_assessments_data.dart';
import 'clinical_midwifery_data.dart';
import 'clinical_midwifery_assessments_data.dart';
import 'infectious_diseases_data.dart';
import 'infectious_diseases_assessments_data.dart';
import 'drug_interactions_modules_data.dart';
import 'drug_interactions_assessments_data.dart';
import 'clinical_toxicology_modules_data.dart';
import 'clinical_toxicology_assessments_data.dart';
import 'community_pharmacy_modules_data.dart';
import 'community_pharmacy_assessments_data.dart';

List<Map<String, dynamic>> _clone(List<Map<String, dynamic>> src) {
  return src.map((e) => Map<String, dynamic>.from(e)).toList();
}

Map<String, List<Map<String, dynamic>>> builtInCourseDefaultsFor(String builtInKey) {
  switch (builtInKey.trim()) {
    case 'clinical_cases_encyclopedia':
      final allCases = <Map<String, dynamic>>[];
      final parts = [
        kClinicalCasesEncyclopediaPart1,
        kClinicalCasesEncyclopediaPart2,
        kClinicalCasesEncyclopediaPart3,
        kClinicalCasesEncyclopediaPart4,
        kClinicalCasesEncyclopediaPart5,
        kClinicalCasesEncyclopediaPart6,
      ];
      for (final part in parts) {
        for (final entry in part.entries) {
          for (final c in entry.value) {
            allCases.add({...c, 'specialty': entry.key});
          }
        }
      }
      return {
        'modules': <Map<String, dynamic>>[],
        'cases': allCases,
        'flashcards': <Map<String, dynamic>>[],
        'exam': _clone(kClinicalCasesEncyclopediaFinalExam),
      };

    case 'icu_nursing_monitoring_ventilation':
      return {
        'modules': _clone(kIcuVentModules),
        'cases': _clone(kIcuClinicalCases),
        'flashcards': _clone(kIcuFlashcards),
        'exam': _clone(kIcuFinalExam),
      };

    case 'clinical_midwifery_mastery':
      return {
        'modules': _clone(kMidwiferyModules),
        'cases': _clone(kMidwiferyClinicalCases),
        'flashcards': _clone(kMidwiferyFlashcards),
        'exam': _clone(kMidwiferyFinalExam),
      };

    case 'clinical_infectious_diseases_mastery':
      return {
        'modules': _clone(kInfectiousModules),
        'cases': _clone(kInfectiousClinicalCases),
        'flashcards': _clone(kInfectiousFlashcards),
        'exam': _clone(kInfectiousFinalExam),
      };

    case 'clinical_drug_interactions_mastery':
      return {
        'modules': _clone(kDrugInteractionsModules),
        'cases': _clone(kDrugInteractionsCases),
        'flashcards': _clone(kDrugInteractionsFlashcards),
        'exam': _clone(kDrugInteractionsFinalExam),
      };

    case 'clinical_toxicology_mastery':
      return {
        'modules': _clone(kClinicalToxicologyModules),
        'cases': _clone(kClinicalToxicologyCases),
        'flashcards': _clone(kClinicalToxicologyFlashcards),
        'exam': _clone(kClinicalToxicologyFinalExam),
      };

    case 'community_pharmacy_mastery':
      return {
        'modules': _clone(kCommunityPharmacyDeepUnits),
        'cases': _clone(kCommunityPharmacyCases),
        'flashcards': _clone(kCommunityPharmacyFlashcards),
        'exam': _clone(kCommunityPharmacyExamQuestions),
      };

    default:
      return {
        'modules': <Map<String, dynamic>>[],
        'cases': <Map<String, dynamic>>[],
        'flashcards': <Map<String, dynamic>>[],
        'exam': <Map<String, dynamic>>[],
      };
  }
}
