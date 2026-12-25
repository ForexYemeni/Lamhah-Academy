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
  String _directorName = 'إدارة أكاديمية لمحة الطبية';
  String? _directorSigUrl;
  String _instructorName = 'المدرب المعتمد';
  String? _instructorSigUrl;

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
    // Load Academy Director's real name & signature from Supabase
    try {
      final adminRows = await supabase
          .from('profiles')
          .select('full_name, signature_url, role')
          .inFilter('role', ['super_admin', 'admin'])
          .limit(5);
      final list = List<Map<String, dynamic>>.from(adminRows as List);
      final withSig = list.where((r) => (r['signature_url'] ?? '').toString().trim().isNotEmpty).toList();
      final chosen = withSig.isNotEmpty ? withSig.first : (list.isNotEmpty ? list.first : null);
      if (chosen != null) {
        final fn = (chosen['full_name'] ?? '').toString().trim();
        if (fn.isNotEmpty) _directorName = fn;
        final sig = (chosen['signature_url'] ?? '').toString().trim();
        if (sig.isNotEmpty) _directorSigUrl = sig;
      }
    } catch (_) {}

    // Load Course Instructor's real name & signature if available
    try {
      final instRows = await supabase
          .from('profiles')
          .select('full_name, signature_url')
          .eq('role', 'instructor')
          .not('signature_url', 'is', null)
          .limit(1);
      final iList = List<Map<String, dynamic>>.from(instRows as List);
      if (iList.isNotEmpty) {
        final fn = (iList.first['full_name'] ?? '').toString().trim();
        if (fn.isNotEmpty) _instructorName = fn;
        final sig = (iList.first['signature_url'] ?? '').toString().trim();
        if (sig.isNotEmpty) _instructorSigUrl = sig;
      }
    } catch (_) {}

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
      final image = await ro.toImage(pixelRatio: 4.0);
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
            color: PdfColor.fromInt(0xFF11131C),
            alignment: pw.Alignment.center,
            child: pw.Image(
              pw.MemoryImage(pngBytes),
              fit: pw.BoxFit.cover,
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

  Future<void> _downloadPng() async {
    final d = data;
    if (d == null) return;
    try {
      final ctx = _certBoundaryKey.currentContext;
      if (ctx == null) return;
      final ro = ctx.findRenderObject();
      if (ro is! RenderRepaintBoundary) return;
      final image = await ro.toImage(pixelRatio: 4.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final pngBytes = byteData.buffer.asUint8List();
      final ok = await webDownloadBytes(
        pngBytes,
        'lamhah-certificate-${d['certificate_number'] ?? widget.code}.png',
      );
      if (!ok && mounted) {
        showMessage(context, 'التنزيل متاح على الموقع (المتصفح) حالياً', isError: true);
      }
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر تنزيل الصورة: $e', isError: true);
    }
  }

  static String _extractArabicTitle(String raw) {
    final trimmed = raw.trim();
    if (trimmed.contains('|')) {
      final parts = trimmed.split('|').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      final ar = parts.where((p) => RegExp(r'[\u0600-\u06FF]').hasMatch(p)).toList();
      if (ar.isNotEmpty) return ar.first;
    }
    // Remove trailing parenthetical English e.g. "(ECG Mastery)"
    final cleaned = trimmed.replaceAll(RegExp(r'\s*\([A-Za-z0-9\s&\-\+]+\)\s*'), ' ').trim();
    return cleaned.isNotEmpty ? cleaned : trimmed;
  }

  static String _extractEnglishTitle(String raw) {
    final trimmed = raw.trim();
    if (trimmed.contains('|')) {
      final parts = trimmed.split('|').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      final en = parts.where((p) => !RegExp(r'[\u0600-\u06FF]').hasMatch(p)).toList();
      if (en.isNotEmpty) return en.first;
    }
    final parenMatch = RegExp(r'\(([A-Za-z][A-Za-z0-9\s&\-\+]+)\)').firstMatch(trimmed);
    if (parenMatch != null) return parenMatch.group(1)!.trim();
    if (!RegExp(r'[\u0600-\u06FF]').hasMatch(trimmed)) return trimmed;
    return 'Advanced Clinical Medical Training Program';
  }

  static String _toEnglishName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Lamhah Academy Trainee';
    if (!RegExp(r'[\u0600-\u06FF]').hasMatch(trimmed)) return trimmed;

    const common = <String, String>{
      'محمد': 'Mohammed',
      'أحمد': 'Ahmed',
      'احمد': 'Ahmed',
      'علي': 'Ali',
      'عبدالله': 'Abdullah',
      'عبد الله': 'Abdullah',
      'عبدالرحمن': 'Abdulrahman',
      'خالد': 'Khaled',
      'عمر': 'Omar',
      'يوسف': 'Youssef',
      'إبراهيم': 'Ibrahim',
      'ابراهيم': 'Ibrahim',
      'حسين': 'Hussein',
      'حسن': 'Hassan',
      'سالم': 'Salem',
      'صالح': 'Saleh',
      'مراد': 'Murad',
      'فاطمة': 'Fatima',
      'عائشة': 'Aisha',
      'مريم': 'Maryam',
      'سارة': 'Sarah',
      'نور': 'Noor',
      'تجريبي': 'Tajribi',
      'الشامل': 'Al-Shamil',
      'الطالب': 'Student',
    };

    const charMap = <String, String>{
      'أ': 'A', 'إ': 'E', 'آ': 'A', 'ا': 'a', 'ب': 'b', 'ت': 't', 'ث': 'th',
      'ج': 'j', 'ح': 'h', 'خ': 'kh', 'د': 'd', 'ذ': 'dh', 'ر': 'r', 'ز': 'z',
      'س': 's', 'ش': 'sh', 'ص': 's', 'ض': 'd', 'ط': 't', 'ظ': 'z', 'ع': 'a',
      'غ': 'gh', 'ف': 'f', 'ق': 'q', 'ك': 'k', 'ل': 'l', 'م': 'm', 'ن': 'n',
      'ه': 'h', 'ة': 'a', 'و': 'w', 'ي': 'y', 'ى': 'a', 'ئ': 'e', 'ؤ': 'o', 'ء': '',
    };

    final words = trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final out = <String>[];
    for (final w in words) {
      if (common.containsKey(w)) {
        out.add(common[w]!);
        continue;
      }
      final buf = StringBuffer();
      for (int i = 0; i < w.length; i++) {
        buf.write(charMap[w[i]] ?? '');
      }
      final s = buf.toString();
      if (s.isNotEmpty) {
        out.add(s[0].toUpperCase() + s.substring(1));
      }
    }
    return out.isEmpty ? 'Lamhah Academy Trainee' : out.join(' ');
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
        // ---- The certificate surface (Royal Burgundy & 24K Gold Curved-Ribbon
        //      Template A4 Landscape 842x595 — 100% matching the official master design.
        //      Previous Imperial Obsidian version is preserved in git commit f0d4ba5.) ----
        FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 842,
            height: 595,
            child: RepaintBoundary(
              key: _certBoundaryKey,
              child: Builder(
                builder: (_) {
                  const burgundy = Color(0xFF6E0D19);
                  const burgundyDark = Color(0xFF4A0710);
                  const goldBright = Color(0xFFE7C467);
                  const goldMid = Color(0xFFC59B38);
                  const goldDeep = Color(0xFF8F6B1E);
                  const creamPill = Color(0xFFF6E7C1);
                  const obsidian = Color(0xFF1A1614);
                  const parchmentTop = Color(0xFFFFFDF7);
                  const parchmentBot = Color(0xFFF9F2E2);

                  final rawStudent = (d['student_name'] ?? 'متدرب أكاديمية لمحة').toString();
                  final studentAr = rawStudent;
                  final studentEn = _toEnglishName(rawStudent);

                  final rawCourse = (d['course_title'] ?? 'دورة طبية متقدمة').toString();
                  final courseAr = _extractArabicTitle(rawCourse);
                  final courseEn = _extractEnglishTitle(rawCourse);

                  final certNo = (d['certificate_number'] ?? verifyCode).toString();
                  final issuedStr = formatDateAr(d['issued_at']);
                  final scorePct = d['score_pct'];
                  final gradeAr = scorePct != null ? 'ممتاز ($scorePct%)' : 'ممتاز';
                  final gradeEn = scorePct != null ? 'Excellent ($scorePct%)' : 'Excellent';
                  final hoursNum = (d['credit_hours'] as num?)?.toInt();
                  final hoursAr = (hoursNum != null && hoursNum > 0) ? '$hoursNum ساعة' : 'معتمد';
                  final hoursEn = (hoursNum != null && hoursNum > 0) ? '$hoursNum Hours' : 'Certified';

                  Widget goldDivider(double w) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: w / 2 - 6, height: 1.2, color: goldMid),
                          Transform.rotate(
                            angle: 0.7854,
                            child: Container(width: 6, height: 6, color: goldMid),
                          ),
                          Container(width: w / 2 - 6, height: 1.2, color: goldMid),
                        ],
                      );

                  return Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [parchmentTop, parchmentBot],
                      ),
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Stack(
                        children: [
                          // Curved Royal Burgundy & 24K Gold Corner Sweeps + Outer Gold Frame
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _RoyalBurgundySweepPainter(),
                            ),
                          ),
                          // Subtle inner gold border frame
                          Positioned.fill(
                            child: Container(
                              margin: const EdgeInsets.fromLTRB(12, 12, 12, 34),
                              decoration: BoxDecoration(
                                border: Border.all(color: goldMid, width: 1.6),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          // Bottom Imperial Burgundy Footer Bar
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 30,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [burgundyDark, burgundy, burgundyDark],
                                ),
                                border: Border(
                                  top: BorderSide(color: goldBright, width: 1.5),
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 28),
                              child: const Directionality(
                                textDirection: TextDirection.ltr,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.language_rounded, color: goldBright, size: 13),
                                        SizedBox(width: 5),
                                        Text('www.lamhaacademy.web.app', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.email_outlined, color: goldBright, size: 13),
                                        SizedBox(width: 5),
                                        Text('info@lamhah-academy.com', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.verified_user_rounded, color: goldBright, size: 13),
                                        SizedBox(width: 5),
                                        Text('Trusted  •  Verified  •  Professional', style: TextStyle(color: goldBright, fontSize: 10, fontWeight: FontWeight.w700)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // ===== MAIN CERTIFICATE CONTENT =====
                          Padding(
                            padding: const EdgeInsets.fromLTRB(22, 12, 22, 34),
                            child: Column(
                              children: [
                                if (revoked)
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    margin: const EdgeInsets.only(bottom: 4),
                                    color: Colors.red.shade800,
                                    child: const Text(
                                      '⚠ هذه الشهادة مُلغاة من إدارة الأكاديمية — REVOKED CERTIFICATE',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                                    ),
                                  ),
                                // ===== TOP HEADER: Arabic (Right) | Big Emblem + Wide Gold Wings (Center) | English (Left) =====
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    // Right (Arabic Header)
                                    Expanded(
                                      flex: 4,
                                      child: Column(
                                        children: [
                                          const Text(
                                            'الجمهورية اليمنية',
                                            style: TextStyle(color: burgundy, fontSize: 15.5, fontWeight: FontWeight.w900),
                                          ),
                                          const Text(
                                            'أكاديمية لمحة الطبية',
                                            style: TextStyle(color: obsidian, fontSize: 21, fontWeight: FontWeight.w900, height: 1.15),
                                          ),
                                          const Text(
                                            'للتدريب الطبي والاستشارات المتقدمة',
                                            style: TextStyle(color: goldDeep, fontSize: 12, fontWeight: FontWeight.w800),
                                          ),
                                          const SizedBox(height: 5),
                                          goldDivider(210),
                                        ],
                                      ),
                                    ),
                                    // Center: Big Official Lamhah Emblem + Wide Gold Ribbon Wings + Burgundy Banner
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              Container(
                                                width: 176,
                                                height: 36,
                                                decoration: BoxDecoration(
                                                  gradient: const LinearGradient(
                                                    colors: [goldMid, goldBright, Color(0xFFFFF0B8), goldBright, goldMid],
                                                  ),
                                                  borderRadius: BorderRadius.circular(5),
                                                  border: Border.all(color: goldDeep, width: 1.2),
                                                ),
                                              ),
                                              Container(
                                                width: 86,
                                                height: 86,
                                                padding: const EdgeInsets.all(3.5),
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  gradient: const LinearGradient(colors: [goldDeep, goldBright, goldDeep]),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: burgundy.withValues(alpha: 0.35),
                                                      blurRadius: 12,
                                                      offset: const Offset(0, 4),
                                                    ),
                                                  ],
                                                ),
                                                child: ClipOval(
                                                  child: Image.asset(
                                                    'assets/images/lamhah_logo.jpg',
                                                    fit: BoxFit.cover,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Transform.translate(
                                            offset: const Offset(0, -6),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 3.5),
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(colors: [burgundyDark, burgundy, burgundyDark]),
                                                borderRadius: BorderRadius.circular(16),
                                                border: Border.all(color: goldBright, width: 1.4),
                                              ),
                                              child: const Text(
                                                'LAMHAH ACADEMY',
                                                style: TextStyle(
                                                  color: goldBright,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 1.4,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Left (English Header — 100% Pure English)
                                    Expanded(
                                      flex: 4,
                                      child: Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Column(
                                          children: [
                                            const Text(
                                              'REPUBLIC OF YEMEN',
                                              style: TextStyle(color: burgundy, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 0.9),
                                            ),
                                            const Text(
                                              'Lamhah Medical Academy',
                                              style: TextStyle(color: obsidian, fontSize: 19, fontWeight: FontWeight.w900, height: 1.15),
                                            ),
                                            const Text(
                                              'Advanced Medical Training & Consultation',
                                              style: TextStyle(color: goldDeep, fontSize: 11, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic),
                                              textAlign: TextAlign.center,
                                            ),
                                            const SizedBox(height: 5),
                                            goldDivider(210),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                // ===== MAIN BILINGUAL BODY =====
                                Expanded(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      // RIGHT COLUMN: 100% PURE ARABIC
                                      Expanded(
                                        flex: 5,
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(3),
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(28),
                                                border: Border.all(color: goldMid, width: 1.8),
                                              ),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 7),
                                                decoration: BoxDecoration(
                                                  gradient: const LinearGradient(colors: [burgundyDark, burgundy, burgundyDark]),
                                                  borderRadius: BorderRadius.circular(24),
                                                ),
                                                child: Text(
                                                  revoked ? 'شهادة مُلغاة' : 'شهادة إتمام برنامج تدريبي',
                                                  style: const TextStyle(color: Colors.white, fontSize: 18.5, fontWeight: FontWeight.w900),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            const Text(
                                              'تشهد إدارة أكاديمية لمحة الطبية بأن المتدرب/ة:',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(color: obsidian, fontSize: 14, fontWeight: FontWeight.w800),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              studentAr,
                                              textAlign: TextAlign.center,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(color: burgundy, fontSize: 31, fontWeight: FontWeight.w900, height: 1.15),
                                            ),
                                            const SizedBox(height: 4),
                                            goldDivider(240),
                                            const SizedBox(height: 6),
                                            const Text(
                                              'قد أتمّ بنجاح متطلبات واجتاز الاختبار الرسمي لبرنامج:',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(color: obsidian, fontSize: 13.5, fontWeight: FontWeight.w800),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              courseAr,
                                              textAlign: TextAlign.center,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(color: obsidian, fontSize: 18.5, fontWeight: FontWeight.w900, height: 1.2),
                                            ),
                                            const SizedBox(height: 10),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                  decoration: BoxDecoration(
                                                    color: creamPill.withValues(alpha: 0.72),
                                                    borderRadius: BorderRadius.circular(10),
                                                    border: Border.all(color: goldMid, width: 1.3),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      const Icon(Icons.calendar_month_rounded, size: 15, color: burgundy),
                                                      const SizedBox(width: 5),
                                                      Text('تاريخ الإصدار: $issuedStr', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: obsidian)),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                  decoration: BoxDecoration(
                                                    color: creamPill.withValues(alpha: 0.72),
                                                    borderRadius: BorderRadius.circular(10),
                                                    border: Border.all(color: goldMid, width: 1.3),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      const Icon(Icons.schedule_rounded, size: 15, color: burgundy),
                                                      const SizedBox(width: 5),
                                                      Text('الساعات: $hoursAr', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: obsidian)),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 9),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 6),
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(colors: [Color(0xFFF9EBC8), Color(0xFFF1D89A)]),
                                                borderRadius: BorderRadius.circular(18),
                                                border: Border.all(color: goldMid, width: 1.5),
                                              ),
                                              child: Text(
                                                'التقدير: $gradeAr',
                                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: burgundy),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // CENTER COLUMN: MASSIVE 3D Gold & Burgundy Verified Rosette Seal + Twin Ribbons
                                      SizedBox(
                                        width: 132,
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Container(width: 1.5, height: 18, color: goldMid),
                                            const SizedBox(height: 6),
                                            Stack(
                                              clipBehavior: Clip.none,
                                              alignment: Alignment.topCenter,
                                              children: [
                                                Positioned(
                                                  top: 88,
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Transform.rotate(
                                                        angle: 0.22,
                                                        child: Container(
                                                          width: 30,
                                                          height: 58,
                                                          decoration: BoxDecoration(
                                                            gradient: const LinearGradient(colors: [burgundyDark, burgundy]),
                                                            border: Border.all(color: goldBright, width: 1.6),
                                                            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(5)),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 10),
                                                      Transform.rotate(
                                                        angle: -0.22,
                                                        child: Container(
                                                          width: 30,
                                                          height: 58,
                                                          decoration: BoxDecoration(
                                                            gradient: const LinearGradient(colors: [burgundy, burgundyDark]),
                                                            border: Border.all(color: goldBright, width: 1.6),
                                                            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(5)),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Container(
                                                  width: 116,
                                                  height: 116,
                                                  padding: const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    gradient: const LinearGradient(
                                                      begin: Alignment.topLeft,
                                                      end: Alignment.bottomRight,
                                                      colors: [goldBright, goldMid, goldDeep],
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: burgundy.withValues(alpha: 0.38),
                                                        blurRadius: 16,
                                                        offset: const Offset(0, 5),
                                                      ),
                                                    ],
                                                  ),
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      gradient: const RadialGradient(
                                                        colors: [Color(0xFF8B1422), burgundy, burgundyDark],
                                                      ),
                                                      border: Border.all(color: goldBright, width: 2.2),
                                                    ),
                                                    child: const Column(
                                                      mainAxisAlignment: MainAxisAlignment.center,
                                                      children: [
                                                        Icon(Icons.check_circle_outline_rounded, color: goldBright, size: 28),
                                                        Text(
                                                          'VERIFIED',
                                                          style: TextStyle(color: goldBright, fontSize: 12.5, fontWeight: FontWeight.w900, letterSpacing: 1.1),
                                                        ),
                                                        Text(
                                                          'LAMHAH\nACADEMY',
                                                          textAlign: TextAlign.center,
                                                          style: TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w800, height: 1.1),
                                                        ),
                                                        SizedBox(height: 2),
                                                        Text('★ ★ ★', style: TextStyle(color: goldBright, fontSize: 9)),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 50),
                                            Container(width: 1.5, height: 22, color: goldMid),
                                          ],
                                        ),
                                      ),
                                      // LEFT COLUMN: 100% PURE ENGLISH
                                      Expanded(
                                        flex: 5,
                                        child: Directionality(
                                          textDirection: TextDirection.ltr,
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(3),
                                                decoration: BoxDecoration(
                                                  borderRadius: BorderRadius.circular(28),
                                                  border: Border.all(color: goldMid, width: 1.8),
                                                ),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 7),
                                                  decoration: BoxDecoration(
                                                    gradient: const LinearGradient(colors: [burgundyDark, burgundy, burgundyDark]),
                                                    borderRadius: BorderRadius.circular(24),
                                                  ),
                                                  child: Text(
                                                    revoked ? 'REVOKED CERTIFICATE' : 'CERTIFICATE OF EXCELLENCE',
                                                    style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w900, letterSpacing: 0.7),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 10),
                                              const Text(
                                                'Lamhah Medical Academy hereby certifies that:',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(color: obsidian, fontSize: 13, fontWeight: FontWeight.w800),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                studentEn,
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(color: burgundy, fontSize: 28, fontWeight: FontWeight.w900, height: 1.15),
                                              ),
                                              const SizedBox(height: 4),
                                              goldDivider(240),
                                              const SizedBox(height: 6),
                                              const Text(
                                                'Has successfully completed and passed the official exam of:',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(color: obsidian, fontSize: 12.5, fontWeight: FontWeight.w800),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                courseEn,
                                                textAlign: TextAlign.center,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(color: obsidian, fontSize: 18, fontWeight: FontWeight.w900, height: 1.2),
                                              ),
                                              const SizedBox(height: 10),
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                    decoration: BoxDecoration(
                                                      color: creamPill.withValues(alpha: 0.72),
                                                      borderRadius: BorderRadius.circular(10),
                                                      border: Border.all(color: goldMid, width: 1.3),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        const Icon(Icons.calendar_month_rounded, size: 15, color: burgundy),
                                                        const SizedBox(width: 5),
                                                        Text('Date: $issuedStr', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: obsidian)),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                    decoration: BoxDecoration(
                                                      color: creamPill.withValues(alpha: 0.72),
                                                      borderRadius: BorderRadius.circular(10),
                                                      border: Border.all(color: goldMid, width: 1.3),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        const Icon(Icons.schedule_rounded, size: 15, color: burgundy),
                                                        const SizedBox(width: 5),
                                                        Text('Hours: $hoursEn', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: obsidian)),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 9),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 6),
                                                decoration: BoxDecoration(
                                                  gradient: const LinearGradient(colors: [Color(0xFFF9EBC8), Color(0xFFF1D89A)]),
                                                  borderRadius: BorderRadius.circular(18),
                                                  border: Border.all(color: goldMid, width: 1.5),
                                                ),
                                                child: Text(
                                                  '★  Grade: $gradeEn',
                                                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: burgundy),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // ===== BOTTOM SIGNATURES + SLOGAN + LARGE QR =====
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10, left: 48, right: 2),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      // Bottom-Right: Large QR Verification Card + SN Pill
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(5),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: goldMid, width: 1.8),
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                QrImageView(
                                                  data: gen.publicVerifyUrl(verifyCode),
                                                  size: 72,
                                                  backgroundColor: Colors.white,
                                                  eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: obsidian),
                                                  dataModuleStyle: const QrDataModuleStyle(color: obsidian),
                                                ),
                                                const SizedBox(height: 3),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                                                  decoration: BoxDecoration(
                                                    color: burgundy,
                                                    borderRadius: BorderRadius.circular(4),
                                                  ),
                                                  child: const Text(
                                                    'للتحقق • Verify',
                                                    style: TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: creamPill,
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: goldMid, width: 1),
                                            ),
                                            child: Text(
                                              'SN: $certNo',
                                              style: const TextStyle(color: obsidian, fontSize: 9, fontWeight: FontWeight.w900),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 24),
                                      // Right-Center: Course Instructor Signature
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(bottom: 10),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if ((_instructorSigUrl ?? '').isNotEmpty)
                                                SizedBox(
                                                  height: 44,
                                                  width: 140,
                                                  child: Image.network(
                                                    _instructorSigUrl!,
                                                    fit: BoxFit.contain,
                                                    errorBuilder: (_, __, ___) => const SizedBox(height: 44),
                                                  ),
                                                )
                                              else
                                                const SizedBox(height: 30),
                                              Container(width: 148, height: 1.5, color: goldDeep),
                                              const SizedBox(height: 4),
                                              Text(
                                                _instructorName,
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(color: obsidian, fontSize: 13.5, fontWeight: FontWeight.w900),
                                              ),
                                              const Text(
                                                'المدرب • Course Instructor',
                                                style: TextStyle(color: burgundy, fontSize: 10, fontWeight: FontWeight.w800),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      // Center Slogan (dead-center under VERIFIED seal)
                                      const Padding(
                                        padding: EdgeInsets.only(bottom: 18, left: 10, right: 10),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '— معاً .. نحو تعليم طبي متميز —',
                                              style: TextStyle(color: burgundy, fontSize: 13, fontWeight: FontWeight.w900),
                                            ),
                                            Text(
                                              'Together .. for Excellence in Medical Education',
                                              style: TextStyle(color: obsidian, fontSize: 10, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Left-Center: Academy Director Signature (safely inside ivory parchment, far from corner curve)
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(bottom: 10),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if ((_directorSigUrl ?? '').isNotEmpty)
                                                SizedBox(
                                                  height: 44,
                                                  width: 140,
                                                  child: Image.network(
                                                    _directorSigUrl!,
                                                    fit: BoxFit.contain,
                                                    errorBuilder: (_, __, ___) => const SizedBox(height: 44),
                                                  ),
                                                )
                                              else
                                                const SizedBox(height: 30),
                                              Container(width: 148, height: 1.5, color: goldDeep),
                                              const SizedBox(height: 4),
                                              Text(
                                                _directorName,
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(color: obsidian, fontSize: 13.5, fontWeight: FontWeight.w900),
                                              ),
                                              const Text(
                                                'مدير الأكاديمية • Academy Director',
                                                style: TextStyle(color: burgundy, fontSize: 10, fontWeight: FontWeight.w800),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF6E0D19)),
                      onPressed: _downloadPng,
                      icon: const Icon(Icons.image_rounded),
                      label: const Text('تحميل كصورة (PNG)'),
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

/// Paints the iconic Royal Burgundy & 24K Gold curved corner sweeps on the
/// top-left and bottom-left corners matching the master certificate design.
class _RoyalBurgundySweepPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final burgundyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF8B1422), Color(0xFF6E0D19), Color(0xFF4A0710)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFF3D67B), Color(0xFFC59B38), Color(0xFF8F6B1E)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    // Top-Left Curved Gold Accent Sweep
    final topLeftGold = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.23, 0)
      ..quadraticBezierTo(w * 0.08, h * 0.08, 0, h * 0.28)
      ..close();
    canvas.drawPath(topLeftGold, goldPaint);

    // Top-Left Curved Burgundy Primary Sweep
    final topLeftBurgundy = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.19, 0)
      ..quadraticBezierTo(w * 0.06, h * 0.07, 0, h * 0.23)
      ..close();
    canvas.drawPath(topLeftBurgundy, burgundyPaint);

    // Bottom-Left Curved Gold Accent Sweep
    final botLeftGold = Path()
      ..moveTo(0, h - 30)
      ..lineTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.07, h * 0.90, w * 0.26, h - 30)
      ..close();
    canvas.drawPath(botLeftGold, goldPaint);

    // Bottom-Left Curved Burgundy Primary Sweep
    final botLeftBurgundy = Path()
      ..moveTo(0, h - 30)
      ..lineTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.06, h * 0.92, w * 0.21, h - 30)
      ..close();
    canvas.drawPath(botLeftBurgundy, burgundyPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

