import 'package:flutter/material.dart';

enum IcuDifficulty { basic, intermediate, advanced, mastery }

extension IcuDifficultyX on IcuDifficulty {
  String get labelAr {
    switch (this) {
      case IcuDifficulty.basic:
        return 'Basic ICU — الأساسي';
      case IcuDifficulty.intermediate:
        return 'Intermediate ICU — المتوسط';
      case IcuDifficulty.advanced:
        return 'Advanced ICU — المتقدم';
      case IcuDifficulty.mastery:
        return 'Critical Care Mastery — الاحتراف';
    }
  }

  Color get color {
    switch (this) {
      case IcuDifficulty.basic:
        return const Color(0xFF059669);
      case IcuDifficulty.intermediate:
        return const Color(0xFF2475B9);
      case IcuDifficulty.advanced:
        return const Color(0xFFD97706);
      case IcuDifficulty.mastery:
        return const Color(0xFFDC2626);
    }
  }
}

class IcuVitals {
  final int hr;
  final int sbp;
  final int dbp;
  final int spo2;
  final int rr;
  final double temp;
  final String rhythm;

  const IcuVitals({
    required this.hr,
    required this.sbp,
    required this.dbp,
    required this.spo2,
    required this.rr,
    required this.temp,
    required this.rhythm,
  });

  int get map => ((sbp + 2 * dbp) / 3).round();
  String get bpText => '$sbp/$dbp';

  IcuVitals copyWith({
    int? hr,
    int? sbp,
    int? dbp,
    int? spo2,
    int? rr,
    double? temp,
    String? rhythm,
  }) {
    return IcuVitals(
      hr: hr ?? this.hr,
      sbp: sbp ?? this.sbp,
      dbp: dbp ?? this.dbp,
      spo2: spo2 ?? this.spo2,
      rr: rr ?? this.rr,
      temp: temp ?? this.temp,
      rhythm: rhythm ?? this.rhythm,
    );
  }
}

class IcuDecisionOption {
  final String id;
  final String label;
  final String category; // respiratory, fluid, drug, procedure
  final bool isCorrect;
  final String explanation;
  final String physiologicalEffect;
  final IcuVitals resultingVitals;
  final int scoreDelta;

  const IcuDecisionOption({
    required this.id,
    required this.label,
    required this.category,
    required this.isCorrect,
    required this.explanation,
    required this.physiologicalEffect,
    required this.resultingVitals,
    required this.scoreDelta,
  });
}

class IcuPatientProfile {
  final String name;
  final int age;
  final String gender;
  final double weightKg;
  final String admissionReason;
  final String pastHistory;
  final String allergies;
  final String currentMeds;
  final String initialImpression;

  const IcuPatientProfile({
    required this.name,
    required this.age,
    required this.gender,
    required this.weightKg,
    required this.admissionReason,
    required this.pastHistory,
    required this.allergies,
    required this.currentMeds,
    required this.initialImpression,
  });
}

class IcuScenario {
  final String id;
  final int number;
  final String titleAr;
  final String titleEn;
  final IcuDifficulty difficulty;
  final bool isFreeTrial;
  final IcuPatientProfile patient;
  final String story;
  final IcuVitals initialVitals;
  final Map<String, String> abcdeFindings;
  final Map<String, String> availableLabs; // key -> result shown ONLY when ordered
  final List<String> essentialLabKeys;
  final List<IcuDecisionOption> step1Decisions;
  final List<IcuDecisionOption> step2Decisions;
  final String finalStabilizedOutcome;
  final String finalDeterioratedOutcome;
  final String scientificSummary;
  final List<String> references;
  final String lastReviewed;

  const IcuScenario({
    required this.id,
    required this.number,
    required this.titleAr,
    required this.titleEn,
    required this.difficulty,
    required this.isFreeTrial,
    required this.patient,
    required this.story,
    required this.initialVitals,
    required this.abcdeFindings,
    required this.availableLabs,
    required this.essentialLabKeys,
    required this.step1Decisions,
    required this.step2Decisions,
    required this.finalStabilizedOutcome,
    required this.finalDeterioratedOutcome,
    required this.scientificSummary,
    required this.references,
    required this.lastReviewed,
  });
}

class IcuTimelineEvent {
  final String timeLabel;
  final String title;
  final String detail;
  final bool isError;
  final bool isSuccess;

  const IcuTimelineEvent({
    required this.timeLabel,
    required this.title,
    required this.detail,
    this.isError = false,
    this.isSuccess = false,
  });
}
