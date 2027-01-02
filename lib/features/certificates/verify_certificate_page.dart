import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_core.dart';
import '../../core/translation_and_settings_service.dart';
import 'certificate_view_page.dart';
import '../academic_curricula/lamhah_college_certificate_page.dart';

class VerifyCertificatePage extends StatefulWidget {
  final String? initialCode;

  const VerifyCertificatePage({super.key, this.initialCode});

  @override
  State<VerifyCertificatePage> createState() => _VerifyCertificatePageState();
}

class _VerifyCertificatePageState extends State<VerifyCertificatePage> {
  late final TextEditingController codeController;
  bool checking = false;
  Map<String, dynamic>? verificationResult;

  @override
  void initState() {
    super.initState();
    codeController = TextEditingController(text: widget.initialCode ?? '');
    if ((widget.initialCode ?? '').isNotEmpty) {
      verifyCode();
    }
  }

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  Future<void> verifyCode() async {
    final code = codeController.text.trim();
    if (code.isEmpty) {
      showMessage(context, academyUi('أدخل رقم الشهادة أو رمز التحقق'), isError: true);
      return;
    }

    setState(() {
      checking = true;
      verificationResult = null;
    });

    try {
      final res = await supabase.rpc(
        'verify_certificate_code',
        params: {'p_code': code},
      );
      Map<String, dynamic> resultMap =
          Map<String, dynamic>.from(res as Map);

      if (resultMap['valid'] != true) {
        try {
          final icRow = await supabase
              .from('interactive_exam_attempts')
              .select(
                'certificate_code, score_pct, created_at, user_id, interactive_courses(title)',
              )
              .eq('certificate_code', code)
              .eq('passed', true)
              .maybeSingle();
          if (icRow != null) {
            String sName = 'متدرب أكاديمية لمحة';
            try {
              final prof = await supabase
                  .from('profiles')
                  .select('full_name')
                  .eq('id', icRow['user_id'].toString())
                  .maybeSingle();
              if (prof != null &&
                  (prof['full_name'] ?? '').toString().trim().isNotEmpty) {
                sName = prof['full_name'].toString().trim();
              }
            } catch (_) {}
            final rawTitle =
                ((icRow['interactive_courses'] as Map?)?['title'] ??
                        'دورة طبية متقدمة')
                    .toString();
            final cleanTitle = rawTitle
                .replaceAll('دورة تفاعلية', '')
                .replaceAll('التفاعلية', '')
                .replaceAll('التفاعلي', '')
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim();
            resultMap = {
              'valid': true,
              'student_name': sName,
              'course_title': cleanTitle,
              'certificate_number': code,
              'verification_code': code,
              'issued_at': icRow['created_at']?.toString() ?? '',
              'score_pct': icRow['score_pct'],
              'signer_name': 'إدارة أكاديمية لمحة الطبية',
              'signer_title': 'المدير الأكاديمي — LAMHAH ACADEMY',
            };
          }
        } catch (_) {}
      }

      if (resultMap['valid'] != true) {
        try {
          final dipRow = await supabase
              .from('diploma_certificates')
              .select('certificate_code, student_name, track_title, average_score, issued_at, hours_count')
              .eq('certificate_code', code)
              .maybeSingle();
          if (dipRow != null) {
            resultMap = {
              'valid': true,
              'student_name': dipRow['student_name']?.toString() ?? 'متدرب أكاديمية لمحة',
              'course_title': '🎓 ${dipRow['track_title'] ?? 'دبلوم مهني معتمد'} (${dipRow['hours_count'] ?? 40} ساعة)',
              'certificate_number': code,
              'verification_code': code,
              'issued_at': dipRow['issued_at']?.toString() ?? '',
              'score_pct': dipRow['average_score'],
            };
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        verificationResult = resultMap;
      });
    } catch (_) {
      if (mounted) {
        showMessage(context, academyUi('تعذر التحقق من الشهادة حالياً'), isError: true);
      }
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  @override
  Widget build(BuildContext context) => AcademyLocaleBuilder(builder: _buildPage);

  Widget _buildPage(BuildContext context) {
    final valid = verificationResult?['valid'] == true;

    return Scaffold(
      appBar: AppBar(title: Text(academyUi('التحقق من الشهادات'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                buildGradientBanner(
                  title: academyUi('بوابة التحقق من الشهادات'),
                  subtitle: academyUi(
                      'أدخل رقم الشهادة أو رمز التحقق للتأكد من صحتها واعتمادها في أكاديمية لمحة.'),
                  trailing: const Icon(
                    Icons.verified_rounded,
                    color: LamhahColors.gold,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: codeController,
                          onSubmitted: (_) => verifyCode(),
                          decoration: appInput(
                            academyUi('رقم الشهادة أو رمز التحقق'),
                            Icons.qr_code_scanner,
                            hint: academyUi('مثال: LMH-2026-XXXXXXXX'),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 48,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: LamhahColors.navy,
                            ),
                            onPressed: checking ? null : verifyCode,
                            icon: const Icon(Icons.search),
                            label: Text(academyUi(checking ? 'جاري التحقق...' : 'تحقق الآن')),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (verificationResult != null) ...[
                  const SizedBox(height: 18),
                  Card(
                    color: valid ? Colors.green.shade50 : Colors.red.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: valid
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.verified,
                                      color: Colors.green,
                                      size: 30,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      academyUi('شهادة صحيحة ومعتمدة'),
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),
                                _row('اسم المتدرب', verificationResult!['student_name']),
                                _row('عنوان الدورة', verificationResult!['course_title']),
                                _row('رقم الشهادة', verificationResult!['certificate_number']),
                                _row('رمز التحقق', verificationResult!['verification_code']),
                                _row(
                                  'تاريخ الإصدار',
                                  formatDateAr(verificationResult!['issued_at']),
                                ),
                                _row('التوقيع — الاسم', verificationResult!['signatory_name']),
                                _row('التوقيع — الصفة', verificationResult!['signatory_role']),
                                if (verificationResult!['credit_hours'] != null)
                                  _row('الساعات التدريبية الموثقة', verificationResult!['credit_hours']),
                                const SizedBox(height: 6),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => CertificateViewPage(
                                          code: (verificationResult!['verification_code'] ??
                                                  verificationResult!['certificate_number'] ??
                                                  codeController.text)
                                              .toString(),
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(Icons.workspace_premium_rounded),
                                    label: Text(academyUi('عرض الشهادة الكاملة (QR + PDF)')),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      verificationResult?['revoked'] == true
                                          ? Icons.gpp_bad_rounded
                                          : Icons.error_outline,
                                      color: verificationResult?['revoked'] == true
                                          ? Colors.orange
                                          : Colors.red,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        academyUi(verificationResult?['revoked'] == true
                                            ? 'هذه الشهادة ملغاة من إدارة الأكاديمية.'
                                            : 'لم يتم العثور على شهادة مطابقة لهذا الرمز. يرجى التأكد من الرقم والمحاولة مجدداً.'),
                                        style: TextStyle(
                                          color: verificationResult?['revoked'] == true
                                              ? Colors.orange.shade800
                                              : Colors.red,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (verificationResult?['revocation_reason'] != null) ...[
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      academyUi('سبب الإبطال: ${verificationResult!['revocation_reason']}'),
                                      style: const TextStyle(color: Colors.black87, fontSize: 13),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              '${academyUi(label)}:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: LamhahColors.navy,
              ),
            ),
          ),
          Expanded(child: SelectableText(academyUi((value ?? '').toString()))),
        ],
      ),
    );
  }
}

class StudentCertificatesPage extends StatefulWidget {
  const StudentCertificatesPage({super.key});

  @override
  State<StudentCertificatesPage> createState() =>
      _StudentCertificatesPageState();
}

class _StudentCertificatesPageState extends State<StudentCertificatesPage> {
  bool loading = true;
  List<Map<String, dynamic>> certificates = [];
  String studentName = '';

  @override
  void initState() {
    super.initState();
    loadCertificates();
  }

  Future<void> loadCertificates() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      final profile = await supabase
          .from('profiles')
          .select('full_name')
          .eq('id', uid)
          .maybeSingle();
      studentName = (profile?['full_name'] ?? '').toString();

      final rows = await supabase
          .from('certificates')
          .select('*, courses(title)')
          .eq('student_id', uid)
          .order('issued_at', ascending: false);

      final combined = List<Map<String, dynamic>>.from(rows);

      // Also load passed Interactive Course certificates from interactive_exam_attempts
      try {
        final icRows = await supabase
            .from('interactive_exam_attempts')
            .select(
              'id, score_pct, certificate_code, created_at, interactive_courses(title)',
            )
            .eq('user_id', uid)
            .eq('passed', true)
            .order('created_at', ascending: false);

        final seenCodes = <String>{};
        for (final r in List<Map<String, dynamic>>.from(icRows as List)) {
          final code = (r['certificate_code'] ?? '').toString().trim();
          if (code.isEmpty || seenCodes.contains(code)) continue;
          seenCodes.add(code);
          final rawTitle =
              ((r['interactive_courses'] as Map?)?['title'] ?? 'دورة طبية')
                  .toString();
          final cleanTitle = rawTitle
              .replaceAll('دورة تفاعلية', '')
              .replaceAll('التفاعلية', '')
              .replaceAll('التفاعلي', '')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          combined.add({
            'id': r['id'],
            'certificate_number': code,
            'verification_code': code,
            'issued_at': r['created_at'],
            'score_pct': r['score_pct'],
            'is_interactive': true,
            'courses': {'title': cleanTitle},
          });
        }
      } catch (_) {}

      // Also load passed University Semester Certificates (`academic_semester_exam_attempts`)
      try {
        final semRows = await supabase
            .from('academic_semester_exam_attempts')
            .select(
              'id, certificate_code, certificate_title, score_pct, level_number, semester_number, created_at',
            )
            .eq('user_id', uid)
            .eq('passed', true)
            .not('certificate_code', 'is', null)
            .order('created_at', ascending: false);

        final seenSem = <String>{};
        for (final r in List<Map<String, dynamic>>.from(semRows as List)) {
          final code = (r['certificate_code'] ?? '').toString().trim();
          if (code.isEmpty || seenSem.contains(code)) continue;
          seenSem.add(code);
          final lvl = r['level_number'] ?? 1;
          final sem = r['semester_number'] ?? 1;
          final semLabel = sem == 1 ? 'الترم الأول' : 'الترم الثاني';
          final rawTitle = (r['certificate_title'] ?? '').toString().trim();
          final title = rawTitle.isNotEmpty
              ? rawTitle
              : 'إتمام $semLabel — المستوى $lvl (المناهج الجامعية)';
          combined.add({
            'id': r['id'],
            'certificate_number': code,
            'verification_code': code,
            'issued_at': r['created_at'],
            'score_pct': r['score_pct'],
            'is_interactive': true,
            'courses': {'title': '🎓 $title'},
          });
        }
      } catch (_) {}

      combined.sort((a, b) {
        final da = (a['issued_at'] ?? '').toString();
        final db = (b['issued_at'] ?? '').toString();
        return db.compareTo(da);
      });

      if (!mounted) return;
      setState(() {
        certificates = combined;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, academyUi('تعذر تحميل الشهادات'), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) => AcademyLocaleBuilder(builder: _buildPage);

  Widget _buildPage(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(academyUi('شهاداتي')),
        actions: [
          IconButton(
            tooltip: academyUi('التحقق من شهادة'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const VerifyCertificatePage(),
                ),
              );
            },
            icon: const Icon(Icons.verified_outlined),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadCertificates,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  buildGradientBanner(
                    title: academyUi('شهاداتي وإنجازاتي'),
                    subtitle: academyUi(
                        'تُصدر الشهادة فور إكمال جميع دروس الدورة واجتياز اختباراتها المنشورة.'),
                    badge: academyUi('إجمالي الشهادات: ${certificates.length}'),
                    trailing: const Icon(
                      Icons.workspace_premium,
                      color: LamhahColors.gold,
                      size: 46,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (certificates.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.workspace_premium_outlined,
                              size: 48,
                              color: Colors.black38,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              academyUi('لا توجد شهادات مصدرة بعد.\nأكمل دروس دورتك واطلب إصدار الشهادة من صفحة الدورة.'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ...certificates.map((cert) {
                    final courseMap = cert['courses'] as Map?;
                    final courseTitle =
                        (courseMap?['title'] ?? 'دورة تدريبية').toString();
                    final certNumber = cert['certificate_number'].toString();
                    final verifCode = cert['verification_code'].toString();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: LamhahColors.gold,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: LamhahColors.navy.withValues(alpha: 0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.workspace_premium,
                            color: LamhahColors.gold,
                            size: 52,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            academyUi('شهادة إتمام دورة تدريبية'),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: LamhahColors.navy,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            academyUi('أكاديمية لمحة التعليمية'),
                            style: const TextStyle(color: Colors.black54),
                          ),
                          const Divider(height: 24),
                          Text(
                            academyUi('تشهد أكاديمية لمحة بأن المتدرب/ـة:'),
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            studentName.isEmpty ? academyUi('طالب الأكاديمية') : studentName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: LamhahColors.blue,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(academyUi('قد أتم بنجاح متطلبات دورة:')),
                          const SizedBox(height: 6),
                          Text(
                            academyUi(courseTitle),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: LamhahColors.navy,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: [
                              Chip(
                                label: Text(academyUi('رقم الشهادة: $certNumber')),
                              ),
                              Chip(
                                label: Text(academyUi('رمز التحقق: $verifCode')),
                              ),
                              Chip(
                                label: Text(
                                  academyUi('الإصدار: ${formatDateAr(cert['issued_at'])}'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: verifCode));
                                  showMessage(context, academyUi('تم نسخ رمز التحقق'));
                                },
                                icon: const Icon(Icons.copy, size: 18),
                                label: Text(academyUi('نسخ رمز التحقق')),
                              ),
                              // Lamhah 2.1: open the full luxury certificate
                              // surface (QR + PDF + copy + share) without
                              // changing this page's design.
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: LamhahColors.navy,
                                ),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => cert['is_college_cert'] == true &&
                                            cert['college_cert_data'] is Map
                                        ? LamhahCollegeCertificateViewPage(
                                            certificate: Map<String, dynamic>.from(
                                                cert['college_cert_data'] as Map),
                                          )
                                        : CertificateViewPage(code: verifCode),
                                  ),
                                ),
                                icon: const Icon(Icons.workspace_premium_rounded),
                                label: Text(academyUi('عرض الشهادة الكاملة (QR + PDF)')),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }
}
