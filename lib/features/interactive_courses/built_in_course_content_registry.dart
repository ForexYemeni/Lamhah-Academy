import 'built_in_course_content_data.dart' deferred as bcd;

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
  /// The heavy datasets are downloaded on first use only (deferred import),
  /// so they never slow down the initial academy load.
  static Future<Map<String, List<Map<String, dynamic>>>> loadDefaults(
    String builtInKey,
  ) async {
    await bcd.loadLibrary();
    return bcd.builtInCourseDefaultsFor(builtInKey);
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
