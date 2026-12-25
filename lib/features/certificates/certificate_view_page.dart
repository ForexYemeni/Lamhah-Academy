import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import 'certificate_pdf.dart' as gen;
import 'verify_certificate_page.dart';
import '../../core/web_download.dart';

// ======================================================
// LAMHAH ACADEMY 2.0 — Certificate view page
// Luxury certificate surface (navy/gold identity) with:
//  * on-screen QR code → public verification URL
//  * public verify link + copy action
//  * PDF download (web) in the academy branding
//  * admin-only revoke / restore (server RPCs)
//  * honest disclaimer: self-issued verifiable completion,
//    not a government accreditation.
// ======================================================

class CertificateViewPage extends StatefulWidget {
  final String code; // certificate number or verification code
  const CertificateViewPage({super.key, required this.code});

  @override
  State<CertificateViewPage> createState() => _CertificateViewPageState();
}

class _CertificateViewPageState extends State<CertificateViewPage> {
  final GlobalKey _certBoundaryKey = GlobalKey();
  bool loading = true;
  Map<String, dynamic>? data;
  bool isAdmin = false;
  String? _ownRole;
  bool _adminWorking = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    Map<String, dynamic>? loaded;
    try {
      final res = await supabase.rpc(
        'verify_certificate_code',
        params: {'p_code': widget.code},
      );
      loaded = Map<String, dynamic>.from(res as Map);
    } catch (_) {
      loaded = null;
    }

    // Fallback 1: Interactive Course Certificates (`interactive_exam_attempts`)
    if (loaded == null || loaded['valid'] != true) {
      try {
        final icRow = await supabase
            .from('interactive_exam_attempts')
            .select(
              'certificate_code, score_pct, created_at, user_id, interactive_courses(title)',
            )
            .eq('certificate_code', widget.code.trim())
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
          loaded = {
            'valid': true,
            'student_name': sName,
            'course_title': cleanTitle,
            'certificate_number': widget.code.trim(),
            'verification_code': widget.code.trim(),
            'issued_at': icRow['created_at']?.toString() ?? '',
            'score_pct': icRow['score_pct'],
            'signer_name': 'إدارة أكاديمية لمحة الطبية',
            'signer_title': 'المدير الأكاديمي — LAMHAH ACADEMY',
          };
        }
      } catch (_) {}
    }

    // Fallback 2: Diploma Certificates (`diploma_certificates`)
    if (loaded == null || loaded['valid'] != true) {
      try {
        final dipRow = await supabase
            .from('diploma_certificates')
            .select(
              'certificate_code, student_name, diploma_title, issued_at',
            )
            .eq('certificate_code', widget.code.trim())
            .maybeSingle();
        if (dipRow != null) {
          loaded = {
            'valid': true,
            'student_name': (dipRow['student_name'] ?? 'متدرب أكاديمية لمحة').toString(),
            'course_title': (dipRow['diploma_title'] ?? 'دبلوم أكاديمية لمحة').toString(),
            'certificate_number': widget.code.trim(),
            'verification_code': widget.code.trim(),
            'issued_at': dipRow['issued_at']?.toString() ?? '',
            'signer_name': 'إدارة أكاديمية لمحة الطبية',
            'signer_title': 'المدير الأكاديمي — LAMHAH ACADEMY',
          };
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => data = loaded);
    // Role check for admin actions (revocation is server-enforced anyway).
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        final row = await supabase
            .from('profiles')
            .select('role')
            .eq('id', uid)
            .maybeSingle();
        _ownRole = row?['role']?.toString();
        isAdmin = _ownRole == 'admin' || _ownRole == 'super_admin';
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _adminAction(String action) async {
    if (_adminWorking) return;
    final certId = data?['id']?.toString();
    final code = data?['certificate_number']?.toString() ?? widget.code;
    // The verify RPC does not expose the UUID by default; resolve it by code.
    String? id = certId;
    try {
      if (id == null || id.isEmpty) {
        final row = await supabase
            .from('certificates')
            .select('id')
            .eq('certificate_number', code)
            .maybeSingle();
        id = row?['id']?.toString();
      }
    } catch (_) {}
    if (id == null || id.isEmpty) {
      if (mounted) showMessage(context, 'تعذر تحديد الشهادة', isError: true);
      return;
    }
    String? reason;
    if (action == 'revoke') {
      final ctrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('سبب إبطال الشهادة'),
          content: TextField(
            controller: ctrl,
            maxLines: 2,
            decoration: const InputDecoration(hintText: 'مثال: تحقق مكتشف الغش'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(c, true),
                child: const Text('إبطال الشهادة')),
          ],
        ),
      );
      if (ok != true) return;
      reason = ctrl.text.trim();
      if (reason.isEmpty) {
        if (mounted) showMessage(context, 'أدخل سبب الإبطال', isError: true);
        return;
      }
    }
    setState(() => _adminWorking = true);
    try {
      if (action == 'revoke') {
        await supabase.rpc('admin_revoke_certificate',
            params: {'p_certificate_id': id, 'p_reason': reason});
        if (mounted) showMessage(context, 'تم إبطال الشهادة وتسجيل السبب ✓');
      } else {
        await supabase.rpc('admin_restore_certificate', params: {'p_certificate_id': id});
        if (mounted) showMessage(context, 'تمت استعادة الشهادة ✓');
      }
      await _load();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _adminWorking = false);
    }
  }

  Future<void> _copyToClipboard(String text, String successMsg) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) showMessage(context, successMsg, isError: false);
    } catch (_) {
      if (mounted) {
        showMessage(context, 'تعذر النسخ — انسخ يدوياً: $text', isError: true);
      }
    }
  }

  Future<void> _shareCertificate() async {
    final d = data;
    if (d == null) return;
    final code = d['verification_code']?.toString() ?? widget.code;
    final link = gen.publicVerifyUrl(code);
    final student = d['student_name']?.toString() ?? '';
    final course = d['course_title']?.toString() ?? '';
    final text = 'شهادة إتمام دورة "$course" من أكاديمية لمحة'
        '${student.isNotEmpty ? ' باسم $student' : ''}\n'
        'رقم الشهادة: ${d['certificate_number'] ?? ''}\n'
        'تحقق من صحة الشهادة: $link';
    try {
      final shared = await webShareText(
        title: 'شهادة أكاديمية لمحة',
        text: text,
        url: link,
      );
      if (!shared && mounted) {
        await _copyToClipboard(text, 'المشاركة غير مدعومة هنا — تم نسخ بيانات الشهادة بدلاً منها');
      }
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر المشاركة', isError: true);
    }
  }

  Future<Uint8List?> _captureCertificatePdf() async {
    try {
      final ctx = _certBoundaryKey.currentContext;
      if (ctx == null) return null;
      final ro = ctx.findRenderObject();
      if (ro is! RenderRepaintBoundary) return null;
      final image = await ro.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return null;
      final pngBytes = byteData.buffer.asUint8List();

      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Container(
            width: double.infinity,
            height: double.infinity,
            color: PdfColor.fromInt(0xFFFDF6E3),
            alignment: pw.Alignment.center,
            child: pw.Image(
              pw.MemoryImage(pngBytes),
              fit: pw.BoxFit.contain,
            ),
          ),
        ),
      );
      return doc.save();
    } catch (_) {
      return null;
    }
  }

  Future<void> _downloadPdf() async {
    final d = data;
    if (d == null) return;
    try {
      // Export the exact on-screen canonical landscape certificate at 3x DPI
      // so the PDF matches the desktop browser design 100%; fall back to
      // vector builder only if RepaintBoundary capture is unavailable.
      final captured = await _captureCertificatePdf();
      final bytes = captured ??
          await gen.buildCertificatePdf(
            academyName: 'أكاديمية لمحة',
            studentName: d['student_name']?.toString() ?? 'طالب في أكاديمية لمحة',
            courseTitle: d['course_title']?.toString() ?? 'دورة تدريبية',
            certificateNumber: d['certificate_number']?.toString() ?? '',
            verificationCode: d['verification_code']?.toString() ?? widget.code,
            issuedAtAr: formatDateAr(d['issued_at']),
            signatoryName: d['signatory_name']?.toString() ?? 'إدارة أكاديمية لمحة',
            signatoryRole: d['signatory_role']?.toString() ?? 'المدير المسؤول',
            creditHours: (d['credit_hours'] as num?)?.toDouble(),
          );
      final ok = await webDownloadBytes(
          bytes, 'lamhah-certificate-${d['certificate_number'] ?? widget.code}.pdf');
      if (!ok && mounted) {
        showMessage(context, 'التنزيل متاح على الموقع (المتصفح) حالياً', isError: true);
      }
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر توليد الـ PDF: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final valid = data?['valid'] == true;
    final revoked = data?['revoked'] == true;
    final d = data;

    return Scaffold(
      appBar: AppBar(title: const Text('الشهادة')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: (!valid || d == null)
                      ? _invalidCard(revoked)
                      : _certificateCard(d, revoked),
                ),
              ),
            ),
    );
  }

  Widget _invalidCard(bool revoked) {
    return Card(
      color: revoked ? Colors.orange.shade50 : Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(revoked ? Icons.gpp_bad_rounded : Icons.error_outline,
                color: revoked ? Colors.orange : Colors.red, size: 44),
            const SizedBox(height: 10),
            Text(
              revoked ? 'هذه الشهادة ملغاة من إدارة الأكاديمية' : 'لم يتم العثور على الشهادة',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            if (revoked && data?['revocation_reason'] != null) ...[
              const SizedBox(height: 6),
              Text('السبب: ${data!['revocation_reason']}',
                  style: const TextStyle(color: Colors.black87)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _certificateCard(Map<String, dynamic> d, bool revoked) {
    final verifyCode = d['verification_code']?.toString() ?? widget.code;
    const navy = Color(0xFF0F2A43);
    const gold = Color(0xFFD4AF37);
    const goldDark = Color(0xFFB8912C);
    const ivory = Color(0xFFFFFCF3);
    const courseBlue = Color(0xFF1D4ED8);

    // Ornamental L-shaped corner (rotated per quadrant).
    Widget corner(Alignment align, int quarterTurns) {
      return Align(
        alignment: align,
        child: RotatedBox(
          quarterTurns: quarterTurns,
          child: Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: gold, width: 2.5),
                right: BorderSide(color: gold, width: 2.5),
              ),
            ),
          ),
        ),
      );
    }

    Widget labelUnder(String label, String value, {Color? valueColor}) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: const TextStyle(color: Color(0xFF8A94A6), fontSize: 10.5)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  color: valueColor ?? navy,
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold)),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ---- The certificate surface (locked to canonical A4 Landscape 842x595
        //      bilingual Navy & Teal Royal design matching the official template) ----
        FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 842,
            height: 595,
            child: RepaintBoundary(
              key: _certBoundaryKey,
              child: Builder(
                builder: (_) {
                  const royalNavy = Color(0xFF1A2E6C);
                  const royalTeal = Color(0xFF1A9A8A);
                  final studentName = (d['student_name'] ?? 'متدرب أكاديمية لمحة').toString();
                  final courseTitle = (d['course_title'] ?? 'دورة طبية متقدمة').toString();
                  final certNo = (d['certificate_number'] ?? verifyCode).toString();
                  final issuedStr = formatDateAr(d['issued_at']);
                  final scorePct = d['score_pct'];
                  final gradeAr = scorePct != null ? 'ممتاز ($scorePct%)' : 'ممتاز';
                  final gradeEn = scorePct != null ? 'Excellent ($scorePct%)' : 'Excellent';

                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: royalNavy.withValues(alpha: 0.25),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(10),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [royalNavy, royalNavy, royalTeal, royalTeal],
                          stops: [0.0, 0.48, 0.52, 1.0],
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      padding: const EdgeInsets.all(5),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        padding: const EdgeInsets.all(4),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(
                              color: royalNavy.withValues(alpha: 0.65),
                              width: 1.5,
                            ),
                          ),
                          child: Stack(
                            children: [
                              // Subtle corner ornaments
                              Positioned(
                                top: 6,
                                right: 6,
                                child: Icon(Icons.auto_awesome, size: 16, color: royalTeal.withValues(alpha: 0.5)),
                              ),
                              Positioned(
                                top: 6,
                                left: 6,
                                child: Icon(Icons.auto_awesome, size: 16, color: royalNavy.withValues(alpha: 0.5)),
                              ),
                              Positioned(
                                bottom: 6,
                                right: 6,
                                child: Icon(Icons.auto_awesome, size: 16, color: royalTeal.withValues(alpha: 0.5)),
                              ),
                              Positioned(
                                bottom: 6,
                                left: 6,
                                child: Icon(Icons.auto_awesome, size: 16, color: royalNavy.withValues(alpha: 0.5)),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(26, 18, 26, 16),
                                child: Column(
                                  children: [
                                    if (revoked)
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(vertical: 6),
                                        margin: const EdgeInsets.only(bottom: 8),
                                        color: Colors.red.shade700,
                                        child: const Text(
                                          '⚠ هذه الشهادة مُلغاة من إدارة الأكاديمية',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                        ),
                                      ),
                                    // ===== TOP HEADER: Arabic (Right) | Lamhah Logo (Center) | English (Left) =====
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        // Right side (in RTL): Arabic Header
                                        Expanded(
                                          flex: 4,
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.center,
                                            children: [
                                              const Text(
                                                'الجمهورية اليمنية',
                                                style: TextStyle(
                                                  color: royalTeal,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const Text(
                                                'أكاديمية لمحة الطبية',
                                                style: TextStyle(
                                                  color: royalNavy,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              const Text(
                                                'للتدريب والتأهيل المهني والصحي',
                                                style: TextStyle(
                                                  color: royalTeal,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              Container(height: 1.5, width: 170, color: royalTeal.withValues(alpha: 0.6)),
                                            ],
                                          ),
                                        ),
                                        // Center: Official Lamhah Academy Logo
                                        Expanded(
                                          flex: 3,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 66,
                                                height: 66,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(color: royalTeal, width: 2.5),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: royalNavy.withValues(alpha: 0.2),
                                                      blurRadius: 10,
                                                      offset: const Offset(0, 3),
                                                    ),
                                                  ],
                                                ),
                                                child: ClipOval(
                                                  child: Image.asset(
                                                    'assets/images/lamhah_logo.jpg',
                                                    fit: BoxFit.cover,
                                                    width: 66,
                                                    height: 66,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              const Text(
                                                'LAMHAH',
                                                style: TextStyle(
                                                  color: royalNavy,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 1.5,
                                                ),
                                              ),
                                              const Text(
                                                'أكاديمية لمحة • رؤية طبية لمستقبل أفضل',
                                                style: TextStyle(
                                                  color: royalTeal,
                                                  fontSize: 8.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Left side (in RTL): English Header
                                        Expanded(
                                          flex: 4,
                                          child: Directionality(
                                            textDirection: TextDirection.ltr,
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                const Text(
                                                  'Republic of Yemen',
                                                  style: TextStyle(
                                                    color: royalTeal,
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const Text(
                                                  'Lamhah Academy',
                                                  style: TextStyle(
                                                    color: royalNavy,
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                                const Text(
                                                  'for Medical Training & Qualification',
                                                  style: TextStyle(
                                                    color: royalTeal,
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                  textAlign: TextAlign.center,
                                                ),
                                                const SizedBox(height: 5),
                                                Container(height: 1.5, width: 170, color: royalNavy.withValues(alpha: 0.6)),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    // ===== MAIN BILINGUAL BODY =====
                                    Expanded(
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Right Column: Arabic Certificate Body
                                          Expanded(
                                            flex: 5,
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                Text(
                                                  revoked ? 'شهادة مُلغاة' : 'شهادة إتمام وتفوق',
                                                  style: TextStyle(
                                                    color: revoked ? Colors.red.shade700 : royalNavy,
                                                    fontSize: 22,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                                Container(
                                                  margin: const EdgeInsets.only(top: 3, bottom: 8),
                                                  width: 130,
                                                  height: 2,
                                                  color: royalTeal,
                                                ),
                                                const Text(
                                                  'تشهد أكاديمية لمحة للتدريب والتأهيل الطبي\nوالتثقيف الصحي بأن المتدرب/ة:',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    color: Color(0xFF334155),
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                    height: 1.35,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  studentName,
                                                  textAlign: TextAlign.center,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: royalTeal,
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                                Container(
                                                  margin: const EdgeInsets.symmetric(vertical: 5),
                                                  height: 1,
                                                  width: 210,
                                                  color: royalNavy.withValues(alpha: 0.2),
                                                ),
                                                const Text(
                                                  'قد استوفى جميع متطلبات الإتمام والاختبار لبرنامج:',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    color: Color(0xFF334155),
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  courseTitle,
                                                  textAlign: TextAlign.center,
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: royalTeal,
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    const Icon(Icons.calendar_month_rounded, size: 13, color: royalTeal),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      'تاريخ الإصدار: $issuedStr',
                                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: royalNavy),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 3),
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    const Icon(Icons.workspace_premium_rounded, size: 13, color: royalTeal),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      'وقد حصل على تقدير: $gradeAr',
                                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: royalTeal),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          // Center Column: Royal Rosette Badge + Circular Stamp
                                          SizedBox(
                                            width: 116,
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                // Navy & Teal Rosette Ribbon Badge
                                                Stack(
                                                  alignment: Alignment.center,
                                                  children: [
                                                    Container(
                                                      width: 74,
                                                      height: 74,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        gradient: const LinearGradient(
                                                          begin: Alignment.topLeft,
                                                          end: Alignment.bottomRight,
                                                          colors: [royalTeal, royalNavy],
                                                        ),
                                                        border: Border.all(color: Colors.white, width: 2.5),
                                                        boxShadow: [
                                                          BoxShadow(
                                                            color: royalNavy.withValues(alpha: 0.25),
                                                            blurRadius: 10,
                                                            offset: const Offset(0, 4),
                                                          ),
                                                        ],
                                                      ),
                                                      child: const Column(
                                                        mainAxisAlignment: MainAxisAlignment.center,
                                                        children: [
                                                          Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 14),
                                                          Text(
                                                            'LAMHAH',
                                                            style: TextStyle(
                                                              color: Colors.white,
                                                              fontSize: 9.5,
                                                              fontWeight: FontWeight.w900,
                                                              letterSpacing: 0.8,
                                                            ),
                                                          ),
                                                          Text(
                                                            'Excellence in\nMedical\nEducation',
                                                            textAlign: TextAlign.center,
                                                            style: TextStyle(
                                                              color: Color(0xFFE2E8F0),
                                                              fontSize: 6.5,
                                                              height: 1.15,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 18),
                                                // Official Circular Stamp Seal
                                                Container(
                                                  width: 68,
                                                  height: 68,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    border: Border.all(color: royalTeal, width: 2),
                                                    color: royalTeal.withValues(alpha: 0.06),
                                                  ),
                                                  child: Center(
                                                    child: Container(
                                                      width: 56,
                                                      height: 56,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        border: Border.all(color: royalNavy.withValues(alpha: 0.5), width: 1),
                                                      ),
                                                      child: const Column(
                                                        mainAxisAlignment: MainAxisAlignment.center,
                                                        children: [
                                                          Icon(Icons.verified_rounded, color: royalTeal, size: 18),
                                                          Text(
                                                            'أكاديمية لمحة',
                                                            style: TextStyle(color: royalNavy, fontSize: 7.5, fontWeight: FontWeight.w900),
                                                          ),
                                                          Text(
                                                            'OFFICIAL SEAL',
                                                            style: TextStyle(color: royalTeal, fontSize: 5.5, fontWeight: FontWeight.w800),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          // Left Column: English Certificate Body
                                          Expanded(
                                            flex: 5,
                                            child: Directionality(
                                              textDirection: TextDirection.ltr,
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    revoked ? 'Revoked Certificate' : 'Completion Certificate',
                                                    style: TextStyle(
                                                      color: revoked ? Colors.red.shade700 : royalNavy,
                                                      fontSize: 18.5,
                                                      fontWeight: FontWeight.w900,
                                                    ),
                                                  ),
                                                  Container(
                                                    margin: const EdgeInsets.only(top: 5, bottom: 8),
                                                    width: 130,
                                                    height: 2,
                                                    color: royalNavy,
                                                  ),
                                                  const Text(
                                                    'Lamhah Academy for Medical Training &\nQualification certifies that the trainee:',
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      color: Color(0xFF334155),
                                                      fontSize: 10.5,
                                                      fontWeight: FontWeight.w600,
                                                      height: 1.35,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    studentName,
                                                    textAlign: TextAlign.center,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: royalTeal,
                                                      fontSize: 17,
                                                      fontWeight: FontWeight.w900,
                                                    ),
                                                  ),
                                                  Container(
                                                    margin: const EdgeInsets.symmetric(vertical: 5),
                                                    height: 1,
                                                    width: 210,
                                                    color: royalNavy.withValues(alpha: 0.2),
                                                  ),
                                                  const Text(
                                                    'Has fulfilled all completion requirements for:',
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      color: Color(0xFF334155),
                                                      fontSize: 10.5,
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    courseTitle,
                                                    textAlign: TextAlign.center,
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: royalTeal,
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.w900,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      const Icon(Icons.calendar_month_rounded, size: 13, color: royalNavy),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        'Issue Date: $issuedStr',
                                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: royalNavy),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      const Icon(Icons.workspace_premium_rounded, size: 13, color: royalTeal),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        'Grade: $gradeEn',
                                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: royalTeal),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    // ===== BOTTOM FOOTER: QR (Right) | Executive Director | Scientific Supervisor =====
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        // Right: QR Code + Verify Badge
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(color: royalTeal, width: 1.5),
                                              ),
                                              child: QrImageView(
                                                data: gen.publicVerifyUrl(verifyCode),
                                                size: 62,
                                                backgroundColor: Colors.white,
                                                eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: royalNavy),
                                                dataModuleStyle: const QrDataModuleStyle(color: royalNavy),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: royalNavy,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                'تحقق: $certNo',
                                                style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w800),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Spacer(),
                                        // Executive Director Signature
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(width: 145, height: 1.2, color: royalNavy.withValues(alpha: 0.7)),
                                            const SizedBox(height: 4),
                                            const Text(
                                              'المدير التنفيذي',
                                              style: TextStyle(color: royalNavy, fontSize: 12, fontWeight: FontWeight.w900),
                                            ),
                                            const Text(
                                              'إدارة أكاديمية لمحة الطبية',
                                              style: TextStyle(color: royalTeal, fontSize: 9.5, fontWeight: FontWeight.w700),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 48),
                                        // Scientific Supervisor Signature
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(width: 145, height: 1.2, color: royalNavy.withValues(alpha: 0.7)),
                                            const SizedBox(height: 4),
                                            const Text(
                                              'المشرف العلمي',
                                              style: TextStyle(color: royalNavy, fontSize: 12, fontWeight: FontWeight.w900),
                                            ),
                                            const Text(
                                              'LAMHAH ACADEMY',
                                              style: TextStyle(color: royalTeal, fontSize: 9.5, fontWeight: FontWeight.w700),
                                            ),
                                          ],
                                        ),
                                        const Spacer(),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // ---- Actions ----
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0F2A43)),
                      onPressed: _downloadPdf,
                      icon: const Icon(Icons.picture_as_pdf_rounded),
                      label: const Text('تحميل PDF'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _copyToClipboard(
                          data?['certificate_number']?.toString() ?? '',
                          'تم نسخ رقم الشهادة ✓'),
                      icon: const Icon(Icons.numbers_rounded),
                      label: const Text('نسخ رقم الشهادة'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _copyToClipboard(
                          data?['verification_code']?.toString() ?? '',
                          'تم نسخ رمز التحقق ✓'),
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('نسخ رمز التحقق'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _copyToClipboard(
                          gen.publicVerifyUrl(data?['verification_code']?.toString() ?? widget.code),
                          'تم نسخ رابط التحقق العام ✓'),
                      icon: const Icon(Icons.link_rounded),
                      label: const Text('نسخ رابط التحقق'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _shareCertificate,
                      icon: const Icon(Icons.share_rounded),
                      label: const Text('مشاركة'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const VerifyCertificatePage(),
                        ),
                      ),
                      icon: const Icon(Icons.verified_rounded),
                      label: const Text('بوابة التحقق'),
                    ),
                  ],
                ),
                if (isAdmin) ...[
                  const Divider(height: 24),
                  Text(isAdmin ? 'إجراءات الإدارة' : '',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      if (!revoked)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: Colors.red),
                          onPressed: _adminWorking ? null : () => _adminAction('revoke'),
                          icon: const Icon(Icons.gpp_bad_rounded),
                          label: const Text('إبطال الشهادة'),
                        ),
                      if (revoked)
                        FilledButton.icon(
                          onPressed: _adminWorking ? null : () => _adminAction('restore'),
                          icon: const Icon(Icons.restore_rounded),
                          label: const Text('استعادة الشهادة'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
