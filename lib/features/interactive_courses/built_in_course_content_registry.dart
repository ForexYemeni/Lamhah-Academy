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
import 'yemeni_street_pharmacy_data.dart';
import 'nursing_night_shift_data.dart';
import 'rural_birth_rescue_data.dart';

/// Unified registry for loading built-in interactive course content into the
/// Admin Content Editor and resolving live admin overrides from Supabase.
class BuiltInCourseContentRegistry {
  static List<Map<String, dynamic>> _cloneList(List<Map<String, dynamic>> src) {
    return src.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// Returns true if [builtInKey] has registered built-in defaults for
  /// auto-population & 1-tap restore in the Admin Content Editor.
  static bool hasDefaults(String builtInKey) {
    switch (builtInKey.trim()) {
      case 'rural_birth_rescue_simulator':
      case 'nursing_night_shift_simulator':
      case 'yemeni_street_pharmacy_simulator':
      case 'clinical_cases_encyclopedia':
      case 'icu_nursing_monitoring_ventilation':
      case 'clinical_midwifery_mastery':
      case 'clinical_infectious_diseases_mastery':
      case 'clinical_drug_interactions_mastery':
      case 'clinical_toxicology_mastery':
      case 'community_pharmacy_mastery':
        return true;
      default:
        return false;
    }
  }

  /// Loads a fresh mutable copy of the built-in content for [builtInKey].
  static Map<String, List<Map<String, dynamic>>> loadDefaults(String builtInKey) {
    switch (builtInKey.trim()) {
      case 'rural_birth_rescue_simulator':
        return {
          'modules_json': _cloneList(ruralBirthRescueModules),
          'cases_json': <Map<String, dynamic>>[],
          'flashcards_json': <Map<String, dynamic>>[],
          'exam_json': _cloneList(ruralBirthRescueExam),
        };
      case 'nursing_night_shift_simulator':
        return {
          'modules_json': _cloneList(nursingNightShiftModules),
          'cases_json': <Map<String, dynamic>>[],
          'flashcards_json': <Map<String, dynamic>>[],
          'exam_json': _cloneList(nursingNightShiftExam),
        };
      case 'yemeni_street_pharmacy_simulator':
        return {
          'modules_json': _cloneList(yemeniPharmacyModules),
          'cases_json': <Map<String, dynamic>>[],
          'flashcards_json': <Map<String, dynamic>>[],
          'exam_json': _cloneList(yemeniPharmacyExam),
        };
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
          'exam': _cloneList(kClinicalCasesEncyclopediaFinalExam),
        };

      case 'icu_nursing_monitoring_ventilation':
        return {
          'modules': _cloneList(kIcuVentModules),
          'cases': _cloneList(kIcuClinicalCases),
          'flashcards': _cloneList(kIcuFlashcards),
          'exam': _cloneList(kIcuFinalExam),
        };

      case 'clinical_midwifery_mastery':
        return {
          'modules': _cloneList(kMidwiferyModules),
          'cases': _cloneList(kMidwiferyClinicalCases),
          'flashcards': _cloneList(kMidwiferyFlashcards),
          'exam': _cloneList(kMidwiferyFinalExam),
        };

      case 'clinical_infectious_diseases_mastery':
        return {
          'modules': _cloneList(kInfectiousModules),
          'cases': _cloneList(kInfectiousClinicalCases),
          'flashcards': _cloneList(kInfectiousFlashcards),
          'exam': _cloneList(kInfectiousFinalExam),
        };

      case 'clinical_drug_interactions_mastery':
        return {
          'modules': _cloneList(kDrugInteractionsModules),
          'cases': _cloneList(kDrugInteractionsCases),
          'flashcards': _cloneList(kDrugInteractionsFlashcards),
          'exam': _cloneList(kDrugInteractionsFinalExam),
        };

      case 'clinical_toxicology_mastery':
        return {
          'modules': _cloneList(kClinicalToxicologyModules),
          'cases': _cloneList(kClinicalToxicologyCases),
          'flashcards': _cloneList(kClinicalToxicologyFlashcards),
          'exam': _cloneList(kClinicalToxicologyFinalExam),
        };

      case 'community_pharmacy_mastery':
        return {
          'modules': _cloneList(kCommunityPharmacyDeepUnits),
          'cases': _cloneList(kCommunityPharmacyCases),
          'flashcards': _cloneList(kCommunityPharmacyFlashcards),
          'exam': _cloneList(kCommunityPharmacyExamQuestions),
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

  /// Resolves live admin-edited content from Supabase [course][jsonField] if
  /// non-empty, otherwise falls back to [fallback].
  static List<Map<String, dynamic>> resolveList(
    Map<String, dynamic> course,
    String jsonField,
    List<Map<String, dynamic>> fallback,
  ) {
    final raw = course[jsonField];
    if (raw is List && raw.isNotEmpty) {
      final parsed = raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (parsed.isNotEmpty) return parsed;
    }
    return fallback;
  }
}
