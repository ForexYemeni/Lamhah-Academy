import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../../core/perf_cache.dart';
import '../../core/translation_and_settings_service.dart';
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
  String _instructorName = 'أكاديمية لمحة الطبية';
  String? _instructorSigUrl;
  String? _translatedCourseEn;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = supabase.auth.currentUser?.id;
    final cacheKey = 'cert_view_v1_${widget.code}';
    final cached = LamhahPerfCache.instance.get<Map>(cacheKey, uid: uid);
    if (cached != null && cached.isNotEmpty) {
      final cachedData = cached['data'];
      if (cachedData is Map) {
        data = Map<String, dynamic>.from(cachedData);
        _directorName = (cached['director_name'] ?? _directorName).toString();
        _directorSigUrl = cached['director_sig']?.toString();
        _instructorName = (cached['instructor_name'] ?? _instructorName).toString();
        _instructorSigUrl = cached['instructor_sig']?.toString();
        _translatedCourseEn = cached['course_en']?.toString();
        loading = false;
        if (mounted) setState(() {});
      }
    } else {
      setState(() => loading = true);
    }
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
            'certificate_type': 'diploma',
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

    // Fallback 3: University Semester Certificates (`academic_semester_exam_attempts`)
    if (loaded == null || loaded['valid'] != true) {
      try {
        final semRow = await supabase
            .from('academic_semester_exam_attempts')
            .select(
              'certificate_code, student_name, certificate_title, score_pct, level_number, semester_number, created_at',
            )
            .eq('certificate_code', widget.code.trim())
            .eq('passed', true)
            .maybeSingle();
        if (semRow != null) {
          final lvl = semRow['level_number'] ?? 1;
          final sem = semRow['semester_number'] ?? 1;
          final semLabel = sem == 1 ? 'الترم الأول' : 'الترم الثاني';
          final rawTitle = (semRow['certificate_title'] ?? '').toString().trim();
          final title = rawTitle.isNotEmpty
              ? rawTitle
              : 'إتمام $semLabel — المستوى $lvl (المناهج الجامعية)';
          final pct = semRow['score_pct'];
          loaded = {
            'valid': true,
            'certificate_type': 'curriculum',
            'student_name': (semRow['student_name'] ?? 'طالب أكاديمية لمحة').toString(),
            'course_title': title,
            if (pct != null) 'score_pct': pct,
            'certificate_number': widget.code.trim(),
            'verification_code': widget.code.trim(),
            'issued_at': semRow['created_at']?.toString() ?? '',
            'signer_name': 'إدارة أكاديمية لمحة الطبية',
            'signer_title': 'المدير الأكاديمي — LAMHAH ACADEMY',
          };
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => data = loaded);
    // Refresh Admin certificate customization & auto-translate course title 100%
    await AcademyTranslationService.instance.refreshSettings();
    final rawCourse = (loaded?['course_title'] ?? '').toString().trim();
    if (rawCourse.isNotEmpty) {
      _translatedCourseEn = await AcademyTranslationService.instance
          .translateCourseToEnglish(rawCourse);
    }

    // Load Academy Director & Course Instructor real names & signatures via SECURITY DEFINER RPC
    // (works for all students, guests, and admins without RLS blocks)
    try {
      final sigRes = await supabase.rpc('get_certificate_signatories');
      if (sigRes is Map) {
        final dName = (sigRes['director_name'] ?? '').toString().trim();
        final dSig = (sigRes['director_signature_url'] ?? '').toString().trim();
        final iName = (sigRes['instructor_name'] ?? '').toString().trim();
        final iSig = (sigRes['instructor_signature_url'] ?? '').toString().trim();
        if (dName.isNotEmpty) _directorName = dName;
        if (dSig.isNotEmpty) _directorSigUrl = dSig;
        if (iName.isNotEmpty) _instructorName = iName;
        if (iSig.isNotEmpty) _instructorSigUrl = iSig;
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
    if (loaded != null) {
      LamhahPerfCache.instance.set(
        cacheKey,
        {
          'data': loaded,
          'director_name': _directorName,
          'director_sig': _directorSigUrl,
          'instructor_name': _instructorName,
          'instructor_sig': _instructorSigUrl,
          'course_en': _translatedCourseEn,
        },
        uid: uid,
      );
    }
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
                  final courseEn = (_translatedCourseEn != null && _translatedCourseEn!.isNotEmpty)
                      ? _translatedCourseEn!
                      : _extractEnglishTitle(rawCourse);
                  final certCfg = AcademyTranslationService.instance.certificateConfig.value;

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
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Stack(
                          children: [
                            // 100% Master Luxury Royal Burgundy & 24K Gold Template (4K WebP — 91% smaller!)
                            Positioned.fill(
                              child: Image.asset(
                                'assets/images/certificate_royal_template_v5.webp',
                                fit: BoxFit.fill,
                              ),
                            ),
                            // ---- TRANSPARENT LIVE HEADER (ARABIC RIGHT + AUTO-EN LEFT) ----
                            Positioned(
                              right: 48,
                              top: 28,
                              width: 295,
                              height: 74,
                              child: Directionality(
                                textDirection: TextDirection.rtl,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      certCfg['country_ar'] ?? 'الجمهورية اليمنية',
                                      style: const TextStyle(color: burgundy, fontSize: 15, fontWeight: FontWeight.w900),
                                    ),
                                    Text(
                                      certCfg['academy_name_ar'] ?? 'أكاديمية لمحة الطبية',
                                      style: const TextStyle(color: obsidian, fontSize: 21, fontWeight: FontWeight.w900, height: 1.15),
                                    ),
                                    Text(
                                      certCfg['academy_subtitle_ar'] ?? 'للتدريب الطبي والاستشارات المتقدمة',
                                      style: const TextStyle(color: goldDeep, fontSize: 11.5, fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 66,
                              top: 28,
                              width: 278,
                              height: 74,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    (certCfg['country_en'] ?? 'REPUBLIC OF YEMEN').toUpperCase(),
                                    style: const TextStyle(color: burgundy, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 0.8),
                                  ),
                                  Text(
                                    certCfg['academy_name_en'] ?? 'Lamhah Medical Academy',
                                    style: const TextStyle(color: obsidian, fontSize: 18, fontWeight: FontWeight.w900, height: 1.15),
                                    textAlign: TextAlign.center,
                                  ),
                                  Text(
                                    certCfg['academy_subtitle_en'] ?? 'Advanced Medical Training & Consultation',
                                    style: const TextStyle(color: goldDeep, fontSize: 10.5, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                            // ---- DYNAMIC CERTIFICATE TYPE (Course vs Diploma vs University Curriculum) ----
                            ...() {
                              final rawType = (data?['certificate_type'] ?? '').toString();
                              final isCurriculum = rawType == 'curriculum' ||
                                  courseAr.contains('الترم') ||
                                  courseAr.contains('المستوى') ||
                                  courseAr.contains('منهج');
                              final isDiploma = rawType == 'diploma' ||
                                  (!isCurriculum && courseAr.contains('دبلوم'));

                              final bannerAr = isCurriculum
                                  ? 'شهادة إتمام منهج جامعي معتمد'
                                  : isDiploma
                                      ? 'شهادة دبلوم مهني معتمد'
                                      : (certCfg['cert_title_ar'] ?? 'شهادة إتمام دورة تدريبية');
                              final bannerEn = isCurriculum
                                  ? 'UNIVERSITY CURRICULUM CERTIFICATE'
                                  : isDiploma
                                      ? 'ACCREDITED PROFESSIONAL DIPLOMA'
                                      : (certCfg['cert_title_en'] ?? 'CERTIFICATE OF COURSE COMPLETION').toUpperCase();

                              final introAr = isCurriculum
                                  ? 'تشهد إدارة أكاديمية لمحة الطبية بأن الطالب/ة:'
                                  : isDiploma
                                      ? 'تشهد إدارة أكاديمية لمحة الطبية بأن الخريج/ة:'
                                      : 'تشهد إدارة أكاديمية لمحة الطبية بأن المتدرب/ة:';
                              const introEn = 'Lamhah Medical Academy hereby certifies that:';

                              final compAr = isCurriculum
                                  ? 'قد أتمّ بنجاح متطلبات واجتاز الاختبار الشامل للمنهج الجامعي:'
                                  : isDiploma
                                      ? 'قد أتمّ بنجاح متطلبات واجتاز الاختبار الرسمي للدبلوم المهني:'
                                      : 'قد أتمّ بنجاح متطلبات واجتاز الاختبار الرسمي للدورة التدريبية:';
                              final compEn = isCurriculum
                                  ? 'Has successfully completed and passed the comprehensive university exam of:'
                                  : isDiploma
                                      ? 'Has successfully completed and passed the official diploma exam of:'
                                      : 'Has successfully completed and passed the official exam of:';

                              return <Widget>[
                                // ---- TRANSPARENT LIVE BURGUNDY PILL BANNERS (AR RIGHT + AUTO-EN LEFT) ----
                                Positioned(
                                  right: 58,
                                  top: 133,
                                  width: 274,
                                  height: 36,
                                  child: Center(
                                    child: Directionality(
                                      textDirection: TextDirection.rtl,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          bannerAr,
                                          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 58,
                                  top: 133,
                                  width: 274,
                                  height: 36,
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        bannerEn,
                                        style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                                      ),
                                    ),
                                  ),
                                ),
                                // ---- NATIVE CRISP VECTOR INTRO LINES (Zero overlay mask) ----
                                Positioned(
                                  right: 34,
                                  top: 181,
                                  width: 326,
                                  height: 24,
                                  child: Center(
                                    child: Directionality(
                                      textDirection: TextDirection.rtl,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          introAr,
                                          style: const TextStyle(
                                            color: obsidian,
                                            fontSize: 12.6,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 34,
                                  top: 181,
                                  width: 326,
                                  height: 24,
                                  child: const Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        introEn,
                                        style: TextStyle(
                                          color: obsidian,
                                          fontSize: 11.8,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // ---- NATIVE CRISP VECTOR COMPLETION LINES (Zero overlay mask) ----
                                Positioned(
                                  right: 34,
                                  top: 254,
                                  width: 326,
                                  height: 24,
                                  child: Center(
                                    child: Directionality(
                                      textDirection: TextDirection.rtl,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          compAr,
                                          style: const TextStyle(
                                            color: obsidian,
                                            fontSize: 12.2,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 34,
                                  top: 254,
                                  width: 326,
                                  height: 24,
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        compEn,
                                        style: const TextStyle(
                                          color: obsidian,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ];
                            }(),
                            // ---- TRANSPARENT LIVE CENTER SLOGAN (AR + AUTO-EN) ----
                            Positioned(
                              left: 265,
                              bottom: 92,
                              width: 312,
                              height: 44,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    certCfg['slogan_ar'] ?? '— معاً .. نحو تعليم طبي متميز —',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: burgundy, fontSize: 13, fontWeight: FontWeight.w900),
                                  ),
                                  Text(
                                    certCfg['slogan_en'] ?? 'Together .. for Excellence in Medical Education',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: obsidian, fontSize: 10, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic),
                                  ),
                                ],
                              ),
                            ),
                            // ---- TRANSPARENT LIVE BOTTOM BURGUNDY FOOTER BAR ----
                            Positioned(
                              left: 72,
                              right: 72,
                              bottom: 13,
                              height: 28,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.language_rounded, color: goldBright, size: 13),
                                        const SizedBox(width: 5),
                                        Text(
                                          certCfg['footer_website'] ?? 'www.lamhaacademy.web.app',
                                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.email_outlined, color: goldBright, size: 13),
                                        const SizedBox(width: 5),
                                        Text(
                                          certCfg['footer_email'] ?? 'info@lamhah-academy.com',
                                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.verified_user_rounded, color: goldBright, size: 13),
                                        const SizedBox(width: 5),
                                        Text(
                                          certCfg['footer_trust'] ?? 'Trusted • Verified • Professional',
                                          style: const TextStyle(color: goldBright, fontSize: 10, fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // ---- 100% OFFICIAL LAMHAH ACADEMY CIRCULAR EMBLEM (Top Center) ----
                            Positioned(
                              left: 366,
                              top: 9,
                              width: 110,
                              height: 110,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [goldDeep, goldBright, goldDeep],
                                  ),
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/lamhah_logo.jpg',
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Image.network(
                                      '/lamhah_logo.jpg',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: const Color(0xFF0A1D37),
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.local_hospital_rounded,
                                          color: Color(0xFFD4AF37),
                                          size: 36,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // ---- ENGLISH STUDENT NAME (Left) ----
                            Positioned(
                              left: 38,
                              top: 204,
                              width: 318,
                              height: 44,
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    studentEn,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: burgundy,
                                      fontSize: 27,
                                      fontWeight: FontWeight.w900,
                                      height: 1.1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // ---- ARABIC STUDENT NAME (Right) ----
                            Positioned(
                              right: 38,
                              top: 202,
                              width: 318,
                              height: 46,
                              child: Directionality(
                                textDirection: TextDirection.rtl,
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      studentAr,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: burgundy,
                                        fontSize: 29,
                                        fontWeight: FontWeight.w900,
                                        height: 1.1,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // ---- ENGLISH COURSE TITLE (Left) ----
                            Positioned(
                              left: 34,
                              top: 278,
                              width: 328,
                              height: 42,
                              child: Center(
                                child: Text(
                                  courseEn,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: obsidian,
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w900,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                            ),
                            // ---- ARABIC COURSE TITLE (Right) ----
                            Positioned(
                              right: 34,
                              top: 276,
                              width: 328,
                              height: 44,
                              child: Directionality(
                                textDirection: TextDirection.rtl,
                                child: Center(
                                  child: Text(
                                    courseAr,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: obsidian,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      height: 1.15,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // ---- ENGLISH HOURS VALUE (Inside Training Hours Pill) ----
                            // ---- ENGLISH HOURS (Crisp Vector Label + Value) ----
                            Positioned(
                              left: 68,
                              top: 327,
                              width: 96,
                              height: 36,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Training Hours',
                                    style: TextStyle(
                                      color: obsidian,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1.1,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    hoursEn,
                                    style: const TextStyle(
                                      color: burgundy,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // ---- ENGLISH DATE (Crisp Vector Label + Value) ----
                            Positioned(
                              left: 206,
                              top: 327,
                              width: 148,
                              height: 36,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Program Period',
                                    style: TextStyle(
                                      color: obsidian,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1.1,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    issuedStr,
                                    style: const TextStyle(
                                      color: burgundy,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // ---- ARABIC HOURS (Crisp Vector Label + Value) ----
                            Positioned(
                              right: 240,
                              top: 327,
                              width: 112,
                              height: 36,
                              child: Directionality(
                                textDirection: TextDirection.rtl,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'عدد الساعات التدريبية',
                                        style: TextStyle(
                                          color: obsidian,
                                          fontSize: 10.8,
                                          fontWeight: FontWeight.w800,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      hoursAr,
                                      style: const TextStyle(
                                        color: burgundy,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w900,
                                        height: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // ---- ARABIC DATE (Crisp Vector Label + Value) ----
                            Positioned(
                              right: 66,
                              top: 327,
                              width: 130,
                              height: 36,
                              child: Directionality(
                                textDirection: TextDirection.rtl,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text(
                                      'تاريخ البرنامج',
                                      style: TextStyle(
                                        color: obsidian,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        height: 1.1,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      issuedStr,
                                      style: const TextStyle(
                                        color: burgundy,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w900,
                                        height: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // ---- ENGLISH GRADE (Inside Left Gold Grade Pill) ----
                            Positioned(
                              left: 90,
                              top: 374,
                              width: 242,
                              height: 32,
                              child: Center(
                                child: Text(
                                  '★  Grade: $gradeEn',
                                  style: const TextStyle(
                                    color: burgundy,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            // ---- ARABIC GRADE (Inside Right Gold Grade Pill) ----
                            Positioned(
                              right: 90,
                              top: 374,
                              width: 242,
                              height: 32,
                              child: Directionality(
                                textDirection: TextDirection.rtl,
                                child: Center(
                                  child: Text(
                                    'التقدير: $gradeAr',
                                    style: const TextStyle(
                                      color: burgundy,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // ---- LEFT SIGNATURE: ACADEMY DIRECTOR (محمد شائع) ----
                            Positioned(
                              left: 92,
                              bottom: 62,
                              width: 190,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if ((_directorSigUrl ?? '').isNotEmpty)
                                    SizedBox(
                                      height: 52,
                                      width: 160,
                                      child: Image.network(
                                        _directorSigUrl!,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => const SizedBox(height: 52),
                                      ),
                                    )
                                  else
                                    const SizedBox(height: 38),
                                  Container(width: 150, height: 1.5, color: goldDeep),
                                  const SizedBox(height: 4),
                                  Text(
                                    _directorName,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: obsidian,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    certCfg['director_title_ar'] ?? 'مدير الأكاديمية',
                                    style: const TextStyle(
                                      color: burgundy,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1.15,
                                    ),
                                  ),
                                  Text(
                                    certCfg['director_title_en'] ?? 'Academy Director',
                                    style: const TextStyle(
                                      color: obsidian,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      height: 1.15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // ---- RIGHT SIGNATURE: COURSE INSTRUCTOR (أكاديمية لمحة الطبية / المدرب) ----
                            Positioned(
                              right: 126,
                              bottom: 62,
                              width: 190,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if ((_instructorSigUrl ?? '').isNotEmpty)
                                    SizedBox(
                                      height: 52,
                                      width: 160,
                                      child: Image.network(
                                        _instructorSigUrl!,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => const SizedBox(height: 52),
                                      ),
                                    )
                                  else
                                    const SizedBox(height: 38),
                                  Container(width: 150, height: 1.5, color: goldDeep),
                                  const SizedBox(height: 4),
                                  Text(
                                    _instructorName,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: obsidian,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    certCfg['instructor_title_ar'] ?? 'المسؤول التدريبي',
                                    style: const TextStyle(
                                      color: burgundy,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1.15,
                                    ),
                                  ),
                                  Text(
                                    certCfg['instructor_title_en'] ?? 'Course Instructor',
                                    style: const TextStyle(
                                      color: obsidian,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      height: 1.15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // ---- REAL SCANNABLE QR CODE (Inside White QR Square) ----
                            Positioned(
                              right: 30,
                              bottom: 109,
                              width: 68,
                              height: 68,
                              child: Center(
                                child: QrImageView(
                                  data: gen.publicVerifyUrl(verifyCode),
                                  size: 66,
                                  backgroundColor: Colors.white,
                                  eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: obsidian),
                                  dataModuleStyle: const QrDataModuleStyle(color: obsidian),
                                ),
                              ),
                            ),
                            // ---- CLEAN MAROON VERIFY BANNER (Covers any baked-in text) ----
                            Positioned(
                              right: 26,
                              bottom: 81,
                              width: 76,
                              height: 24,
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF7A0C1B), Color(0xFF4E0710)],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Text(
                                      'للتحقق من الشهادة',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 7.2,
                                        fontWeight: FontWeight.w800,
                                        height: 1.1,
                                      ),
                                    ),
                                    Text(
                                      'SCAN TO VERIFY',
                                      style: TextStyle(
                                        color: Color(0xFFF6D98B),
                                        fontSize: 6.2,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.3,
                                        height: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // ---- REAL SERIAL NUMBER (Inside Clean Solid Gold SN Pill) ----
                            Positioned(
                              right: 19,
                              bottom: 56,
                              width: 90,
                              height: 22,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFFBE5A2), Color(0xFFE7BA55)],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: const Color(0xFF9E7422),
                                    width: 1,
                                  ),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'SN: $certNo',
                                    style: const TextStyle(
                                      color: obsidian,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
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

