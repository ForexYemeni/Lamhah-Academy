import 'package:flutter/material.dart';

enum ErDifficulty { beginner, intermediate, advanced, expert }

extension ErDifficultyX on ErDifficulty {
  String get labelAr {
    switch (this) {
      case ErDifficulty.beginner:
        return 'مبتدئ';
      case ErDifficulty.intermediate:
        return 'متوسط';
      case ErDifficulty.advanced:
        return 'متقدم';
      case ErDifficulty.expert:
        return 'خبير';
    }
  }

  Color get color {
    switch (this) {
      case ErDifficulty.beginner:
        return const Color(0xFF059669);
      case ErDifficulty.intermediate:
        return const Color(0xFF2475B9);
      case ErDifficulty.advanced:
        return const Color(0xFFD97706);
      case ErDifficulty.expert:
        return const Color(0xFFDC2626);
    }
  }
}

class ErVitals {
  final int hr;
  final int sbp;
  final int dbp;
  final int spo2;
  final int rr;
  final double temp;
  final int gcs;
  final String rhythm;

  const ErVitals({
    required this.hr,
    required this.sbp,
    required this.dbp,
    required this.spo2,
    required this.rr,
    required this.temp,
    required this.gcs,
    required this.rhythm,
  });

  String get bpText => '$sbp/$dbp';
  int get map => ((sbp + 2 * dbp) / 3).round();
}

class ErLabTest {
  final String name;
  final String value;
  final String referenceRange;
  final bool isAbnormal;
  final String interpretation;

  const ErLabTest({
    required this.name,
    required this.value,
    required this.referenceRange,
    required this.isAbnormal,
    required this.interpretation,
  });
}

class ErImagingStudy {
  final String modality; // CXR, CT Brain, CT Chest, EFAST, Ultrasound
  final String title;
  final String findings;
  final String clinicalMeaning;
  final String? assetImage;

  const ErImagingStudy({
    required this.modality,
    required this.title,
    required this.findings,
    required this.clinicalMeaning,
    this.assetImage,
  });
}

class ErDecision {
  final String id;
  final String label;
  final bool isCorrect;
  final String explanation;
  final String consequence;
  final ErVitals nextVitals;
  final int pointsDelta;

  const ErDecision({
    required this.id,
    required this.label,
    required this.isCorrect,
    required this.explanation,
    required this.consequence,
    required this.nextVitals,
    required this.pointsDelta,
  });
}

class ErCase {
  final String id;
  final int number;
  final String groupName;
  final String titleAr;
  final String titleEn;
  final ErDifficulty difficulty;
  final String patientName;
  final int age;
  final String gender;
  final double weightKg;
  final String chiefComplaint;
  final String history;
  final String allergies;
  final String meds;
  final String arrivalTime;
  final ErVitals initialVitals;
  final Map<String, String> abcde;
  final List<ErLabTest> labs;
  final String ecgSummary;
  final String ecgDetails;
  final List<ErImagingStudy> imaging;
  final List<ErDecision> step1Decisions;
  final List<ErDecision> step2Decisions;
  final String finalDiagnosis;
  final String scientificPath;
  final List<String> references;
  final String reviewedAt;

  const ErCase({
    required this.id,
    required this.number,
    required this.groupName,
    required this.titleAr,
    required this.titleEn,
    required this.difficulty,
    required this.patientName,
    required this.age,
    required this.gender,
    required this.weightKg,
    required this.chiefComplaint,
    required this.history,
    required this.allergies,
    required this.meds,
    required this.arrivalTime,
    required this.initialVitals,
    required this.abcde,
    required this.labs,
    required this.ecgSummary,
    required this.ecgDetails,
    required this.imaging,
    required this.step1Decisions,
    required this.step2Decisions,
    required this.finalDiagnosis,
    required this.scientificPath,
    required this.references,
    required this.reviewedAt,
  });
}
