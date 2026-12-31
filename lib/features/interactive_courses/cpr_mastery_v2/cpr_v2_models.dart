// ============================================================================
// LAMHAH ACADEMY — CPR MASTERY V2 (SEPARATE FROM PROD cpr_mastery)
// Strongly-typed models for 10 Modules, 50 Lessons, 12 Atlas Images,
// 40 Clinical Cases, 100 Unit MCQs, 50 Final Exam MCQs, and 40 Flashcards.
// ============================================================================

class CprV2AtlasImage {
  final int index;
  final String assetPath;
  final String supabaseTargetPath;
  final String titleAr;
  final String categoryAr;
  final int moduleNumber;
  final String scientificExplanationAr;
  final List<String> keyMeasurementsAr;
  final String accuracyReviewNoteAr;

  const CprV2AtlasImage({
    required this.index,
    required this.assetPath,
    required this.supabaseTargetPath,
    required this.titleAr,
    required this.categoryAr,
    required this.moduleNumber,
    required this.scientificExplanationAr,
    required this.keyMeasurementsAr,
    required this.accuracyReviewNoteAr,
  });
}

class CprV2Lesson {
  final int lessonNumber;
  final String titleAr;
  final String summaryAr;
  final String deepContentAr;
  final List<String> clinicalPearlsAr;
  final String? linkedImageAsset;

  const CprV2Lesson({
    required this.lessonNumber,
    required this.titleAr,
    required this.summaryAr,
    required this.deepContentAr,
    required this.clinicalPearlsAr,
    this.linkedImageAsset,
  });
}

class CprV2Module {
  final int moduleNumber;
  final String titleAr;
  final String subtitleAr;
  final String iconLabel;
  final List<CprV2Lesson> lessons;

  const CprV2Module({
    required this.moduleNumber,
    required this.titleAr,
    required this.subtitleAr,
    required this.iconLabel,
    required this.lessons,
  });
}

class CprV2Case {
  final int caseNumber;
  final String titleAr;
  final String presentationAr;
  final String findingsAr;
  final String diagnosisAr;
  final String immediateActionAr;
  final String clinicalPearlAr;

  const CprV2Case({
    required this.caseNumber,
    required this.titleAr,
    required this.presentationAr,
    required this.findingsAr,
    required this.diagnosisAr,
    required this.immediateActionAr,
    required this.clinicalPearlAr,
  });
}

class CprV2Flashcard {
  final String frontAr;
  final String backAr;
  final String categoryAr;

  const CprV2Flashcard({
    required this.frontAr,
    required this.backAr,
    required this.categoryAr,
  });
}

class CprV2Question {
  final int id;
  final int moduleNumber;
  final String questionAr;
  final List<String> optionsAr;
  final int correctIndex;
  final String rationaleAr;

  const CprV2Question({
    required this.id,
    required this.moduleNumber,
    required this.questionAr,
    required this.optionsAr,
    required this.correctIndex,
    required this.rationaleAr,
  });
}
