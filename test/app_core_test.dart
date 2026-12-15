import 'package:flutter_test/flutter_test.dart';

import 'package:lamhah_academy/core/app_core.dart';

// ======================================================
// LAMHAH ACADEMY 2.0 — pure helper tests (app_core).
// These functions format certificate dates, course levels
// and statuses shown across student-facing screens.
// ======================================================

void main() {
  group('formatDateAr', () {
    test('formats an ISO timestamp as yyyy-MM-dd', () {
      final out = formatDateAr('2026-12-15T03:03:32Z');
      // Local timezone shifts the day only at boundaries; check shape first.
      expect(out, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      expect(out.startsWith('2026'), isTrue);
    });

    test('returns empty string for null', () {
      expect(formatDateAr(null), '');
    });

    test('falls back to the raw string for unparseable input', () {
      expect(formatDateAr('not-a-date'), 'not-a-date');
    });
  });

  group('levelLabelAr', () {
    test('maps known levels', () {
      expect(levelLabelAr('beginner'), 'مبتدئ');
      expect(levelLabelAr('intermediate'), 'متوسط');
      expect(levelLabelAr('advanced'), 'متقدم');
    });

    test('defaults unknown levels to مبتدئ', () {
      expect(levelLabelAr('unknown'), 'مبتدئ');
      expect(levelLabelAr(null), 'مبتدئ');
    });
  });

  group('courseStatusLabelAr', () {
    test('maps published status', () {
      expect(courseStatusLabelAr('published'), 'منشورة');
    });
  });
}
