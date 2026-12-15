import 'package:flutter_test/flutter_test.dart';

import 'package:lamhah_academy/features/certificates/certificate_pdf.dart';

// ======================================================
// LAMHAH ACADEMY 2.0 — unit tests for the certificate
// PDF/QR generator (pure Dart, no Supabase, no widgets).
// ======================================================

void main() {
  group('publicVerifyUrl', () {
    test('points at the official public verification route', () {
      final url = publicVerifyUrl('LMH-2026-ABC123');
      expect(url, startsWith('https://lamhaacademy.web.app/verify?code='));
      expect(url, contains('LMH-2026-ABC123'));
    });

    test('URL-encodes special characters in codes', () {
      final url = publicVerifyUrl('LMH-2026-AB/C+1');
      // '/' and '+' must appear percent-encoded inside the query value
      expect(url.contains('AB/C'), isFalse);
      expect(url.contains('%2B'), isTrue);
      expect(url.contains('%2F'), isTrue);
    });
  });

  group('buildQrMatrix', () {
    test('produces a square matrix of valid size', () {
      final m = buildQrMatrix(publicVerifyUrl('LMH-2026-TEST'));
      expect(m, isNotEmpty);
      final n = m.length;
      expect(n, greaterThanOrEqualTo(21)); // QR v1 minimum is 21x21
      for (final row in m) {
        expect(row.length, n);
      }
    });

    test('matrix is not empty and not fully dark', () {
      final m = buildQrMatrix(publicVerifyUrl('LMH-2026-TEST'));
      final dark = m.expand((r) => r).where((b) => b).length;
      final total = m.expand((r) => r).length;
      expect(dark, greaterThan(0));
      expect(dark, lessThan(total)); // QR always has light modules
    });

    test('deterministic for the same input', () {
      final a = buildQrMatrix(publicVerifyUrl('LMH-2026-DET'));
      final b = buildQrMatrix(publicVerifyUrl('LMH-2026-DET'));
      expect(a.toString(), b.toString());
    });
  });

  group('fmtHours', () {
    test('renders whole hours without decimals', () {
      expect(fmtHours(10.0), '10');
    });
    test('renders fractional hours with one decimal', () {
      expect(fmtHours(7.5), '7.5');
    });
  });
}
