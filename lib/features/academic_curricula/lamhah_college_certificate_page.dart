import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Issues or updates an official Lamhah Medical College Semester Certificate
/// in `academic_college_certificates` (100% isolated from course certificates).
Future<Map<String, dynamic>?> issueCollegeSemesterCertificate({
  required String specialtyId,
  required String specialtyName,
  required String degreeTrack,
  required int levelNumber,
  required int semesterNumber,
  required int scorePercent,
}) async {
  final client = Supabase.instance.client;
  final user = client.auth.currentUser;
  if (user == null) return null;

  String studentName =
      (user.userMetadata?['full_name'] ?? user.userMetadata?['name'] ?? 'طالب كلية لمحة الطبية')
          .toString()
          .trim();
  String academicId = '';
  try {
    final prof = await client
        .from('academic_student_profiles')
        .select('full_name, student_academic_id')
        .eq('user_id', user.id)
        .maybeSingle();
    if (prof != null) {
      final pn = (prof['full_name'] ?? '').toString().trim();
      if (pn.isNotEmpty) studentName = pn;
      academicId = (prof['student_academic_id'] ?? '').toString().trim();
    }
  } catch (_) {}

  final gradeLabel = scorePercent >= 90
      ? 'امتياز مع مرتبة الشرف'
      : scorePercent >= 80
          ? 'جيد جداً'
          : scorePercent >= 70
              ? 'جيد'
              : 'مقبول';

  try {
    final row = await client
        .from('academic_college_certificates')
        .upsert(
          {
            'user_id': user.id,
            'student_name': studentName,
            'student_academic_id': academicId,
            'specialty_id': specialtyId,
            'specialty_name': specialtyName,
            'degree_track': degreeTrack,
            'level_number': levelNumber,
            'semester_number': semesterNumber,
            'score_percent': scorePercent,
            'grade_label': gradeLabel,
            'issued_at': DateTime.now().toIso8601String(),
          },
          onConflict: 'user_id,specialty_id,level_number,semester_number',
        )
        .select()
        .single();
    return Map<String, dynamic>.from(row);
  } catch (_) {
    return null;
  }
}

/// Royal Luxury Certificate View Page for Lamhah Medical College.
class LamhahCollegeCertificateViewPage extends StatelessWidget {
  final Map<String, dynamic> certificate;

  const LamhahCollegeCertificateViewPage({
    super.key,
    required this.certificate,
  });

  static const _navyDark = Color(0xFF071327);
  static const _navy = Color(0xFF132F5C);
  static const _gold = Color(0xFFD4AF37);
  static const _goldSoft = Color(0xFFF3E5AB);

  @override
  Widget build(BuildContext context) {
    final certNo = (certificate['certificate_number'] ?? 'LMC-CERT-2026').toString();
    final studentName = (certificate['student_name'] ?? '').toString();
    final academicId = (certificate['student_academic_id'] ?? '').toString();
    final specName = (certificate['specialty_name'] ?? '').toString();
    final track = (certificate['degree_track'] ?? 'bachelor').toString();
    final lvl = (certificate['level_number'] as num?)?.toInt() ?? 1;
    final sem = (certificate['semester_number'] as num?)?.toInt() ?? 1;
    final score = (certificate['score_percent'] as num?)?.toInt() ?? 0;
    final grade = (certificate['grade_label'] ?? 'ناجح').toString();
    final issuedRaw = (certificate['issued_at'] ?? '').toString();
    final issuedDate = issuedRaw.length >= 10 ? issuedRaw.substring(0, 10) : '';

    final verifyUrl = 'https://lamhah-academy.vercel.app/?verify=$certNo';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1628),
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          title: const Text('🎓 الشهادة المعتمدة — كلية لمحة الطبية',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 620),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_gold, _goldSoft, _gold],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: _gold.withValues(alpha: 0.25),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_navyDark, _navy, _navyDark],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _gold.withValues(alpha: 0.6),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  children: [
                    // Official Lamhah Academy Logo Crest
                    Container(
                      width: 84,
                      height: 84,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [_gold, _goldSoft, _gold],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _gold.withValues(alpha: 0.35),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/lamhah_logo.jpg',
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'كلية لمحة الطبية',
                      style: TextStyle(
                        color: _goldSoft,
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                      ),
                    ),
                    const Text(
                      'LAMHAH MEDICAL COLLEGE • شهادة إتمام فصل دراسي معتمدة',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Divider(color: Colors.white24, height: 26),
                    const Text(
                      'تشهد عمادة كلية لمحة الطبية بأن الطالب / الطالبة:',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      studentName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 23,
                      ),
                    ),
                    if (academicId.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'رقم القيد الجامعي: $academicId',
                        style: const TextStyle(
                          color: _goldSoft,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      'قد اجتاز بنجاح الاختبار الشامل وأتم متطلبات المستوى $lvl — ${sem == 1 ? 'الفصل الدراسي الأول' : 'الفصل الدراسي الثاني'} في قسم $specName (${track == 'diploma' ? 'دبلوم' : 'بكالوريوس'})',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        height: 1.6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _certBox('نسبة النجاح', '$score%'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _certBox('التقدير العام', grade),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: QrImageView(
                            data: verifyUrl,
                            version: QrVersions.auto,
                            size: 74,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'رقم الشهادة: $certNo',
                                style: const TextStyle(
                                  color: _goldSoft,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'تاريخ الإصدار: $issuedDate',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'اعتماد: عمادة كلية لمحة الطبية',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _certBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _gold.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 3),
          Text(value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _goldSoft,
                fontWeight: FontWeight.w900,
                fontSize: 14.5,
              )),
        ],
      ),
    );
  }
}
