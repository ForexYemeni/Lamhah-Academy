// ============================================================================
// LAMHAH ACADEMY — ECG MASTERY V2 (DEVELOPMENT PREVIEW — SEPARATE FROM PROD)
// Strongly-typed models for 12 Modules, 60 Lessons, 13 Atlas Images,
// 40 Clinical Cases, 120 Unit MCQs, 50 Final Exam MCQs, and 40 Flashcards.
// ============================================================================

class EcgV2AtlasImage {
  final int index;
  final String assetPath;
  final String supabaseTargetPath;
  final String titleAr;
  final String categoryAr;
  final int moduleNumber;
  final String scientificExplanationAr;
  final List<String> keyMeasurementsAr;
  final String accuracyReviewNoteAr;

  const EcgV2AtlasImage({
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

class EcgV2Lesson {
  final int lessonNumber;
  final String titleAr;
  final String summaryAr;
  final String deepContentAr;
  final List<String> clinicalPearlsAr;
  final String? linkedImageAsset;

  const EcgV2Lesson({
    required this.lessonNumber,
    required this.titleAr,
    required this.summaryAr,
    required this.deepContentAr,
    required this.clinicalPearlsAr,
    this.linkedImageAsset,
  });
}

class EcgV2Module {
  final int moduleNumber;
  final String titleAr;
  final String subtitleAr;
  final String iconLabel;
  final List<EcgV2Lesson> lessons;

  const EcgV2Module({
    required this.moduleNumber,
    required this.titleAr,
    required this.subtitleAr,
    required this.iconLabel,
    required this.lessons,
  });
}

class EcgV2Case {
  final int caseNumber;
  final String titleAr;
  final String categoryAr;
  final String presentationAr;
  final String ecgFindingsAr;
  final String diagnosisAr;
  final String immediateActionAr;
  final String clinicalPearlAr;
  final String? linkedImageAsset;

  const EcgV2Case({
    required this.caseNumber,
    required this.titleAr,
    required this.categoryAr,
    required this.presentationAr,
    required this.ecgFindingsAr,
    required this.diagnosisAr,
    required this.immediateActionAr,
    required this.clinicalPearlAr,
    this.linkedImageAsset,
  });
}

class EcgV2Question {
  final int id;
  final int moduleNumber; // 1..12 for unit MCQs, 0 for final exam
  final String questionAr;
  final List<String> optionsAr;
  final int correctIndex;
  final String rationaleAr;

  const EcgV2Question({
    required this.id,
    required this.moduleNumber,
    required this.questionAr,
    required this.optionsAr,
    required this.correctIndex,
    required this.rationaleAr,
  });
}

class EcgV2Flashcard {
  final int id;
  final String categoryAr;
  final String frontAr;
  final String backAr;

  const EcgV2Flashcard({
    required this.id,
    required this.categoryAr,
    required this.frontAr,
    required this.backAr,
  });
}
