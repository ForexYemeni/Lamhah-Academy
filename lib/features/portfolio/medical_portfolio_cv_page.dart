import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr/qr.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_core.dart';
import '../../core/web_download.dart';
import '../subscriptions/alt_system_page.dart';
import '../subscriptions/feature_subscriptions_page.dart';

Color _parseHexColor(String hex, [Color fallback = const Color(0xFF0B1D3A)]) {
  try {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      return Color(int.parse('FF$cleaned', radix: 16));
    }
    if (cleaned.length == 8) {
      return Color(int.parse(cleaned, radix: 16));
    }
  } catch (_) {}
  return fallback;
}

PdfColor _parsePdfHexColor(String hex, [PdfColor fallback = PdfColors.blueGrey900]) {
  try {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      return PdfColor.fromHex('#$cleaned');
    }
  } catch (_) {}
  return fallback;
}

double _parseLangRatio(String raw) {
  final m = RegExp(r'(\d{1,3})\s*%').firstMatch(raw);
  if (m != null) {
    final v = int.tryParse(m.group(1) ?? '');
    if (v != null) return (v.clamp(10, 100)) / 100.0;
  }
  return 0.85;
}

Future<Uint8List> _buildMedicalCvPdf({
  required Map<String, dynamic> profile,
  required Map<String, dynamic> template,
  required List<Map<String, dynamic>> lamhahCerts,
  String layoutMode = 'royal_navy',
}) async {
  final doc = pw.Document();
  final fontData = await rootBundle.load('assets/fonts/Cairo.ttf');
  final cairo = pw.Font.ttf(fontData);

  final primary = _parsePdfHexColor((template['primary_color'] ?? '#0B1D3A').toString());
  final accent = _parsePdfHexColor((template['accent_color'] ?? '#D4AF37').toString());
  final style = (template['layout_style'] ?? 'royal_navy').toString();

  final fullName = (profile['full_name'] ?? 'الاسم الكامل').toString().trim();
  final headline = (profile['headline'] ?? '').toString().trim();
  final specialty = (profile['specialty'] ?? '').toString().trim();
  final roleBadge = (profile['role_badge'] ?? 'طالب طبي').toString().trim();
  final phone = (profile['phone'] ?? '').toString().trim();
  final email = (profile['email'] ?? '').toString().trim();
  final city = (profile['city_country'] ?? '').toString().trim();
  final summary = (profile['summary'] ?? '').toString().trim();
  final slug = (profile['slug'] ?? '').toString().trim();
  final isVerified = profile['is_verified_by_admin'] == true;
  final includeCerts = profile['include_lamhah_certs'] != false;

  final education = List<Map<String, dynamic>>.from(
    (profile['education_json'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
  );
  final experience = List<Map<String, dynamic>>.from(
    (profile['experience_json'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
  );
  final skills = List<String>.from(
    (profile['skills_json'] as List? ?? []).map((e) => e.toString()),
  );
  final languages = List<String>.from(
    (profile['languages_json'] as List? ?? []).map((e) => e.toString()),
  );
  final licenses = List<String>.from(
    (profile['licenses_json'] as List? ?? []).map((e) => e.toString()),
  );

  final verifyUrl = slug.isNotEmpty
      ? 'https://lamhaacademy.web.app/#/p/$slug'
      : 'https://lamhaacademy.web.app/';

  // Load real personal avatar image if uploaded
  pw.MemoryImage? avatarImg;
  final avatarUrl = (profile['avatar_url'] ?? '').toString().trim();
  if (avatarUrl.isNotEmpty) {
    try {
      final resp = await http.get(Uri.parse(avatarUrl)).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
        avatarImg = pw.MemoryImage(resp.bodyBytes);
      }
    } catch (_) {}
  }

  pw.Widget qrWidget() => pw.Container(
        padding: const pw.EdgeInsets.all(6),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          children: [
            pw.SizedBox(
              width: 56,
              height: 56,
              child: pw.CustomPaint(
                size: const PdfPoint(56, 56),
                painter: (canvas, size) {
                  final qrCode = QrCode.fromData(
                    data: verifyUrl,
                    errorCorrectLevel: QrErrorCorrectLevel.M,
                  );
                  final qrImg = QrImage(qrCode);
                  final count = qrImg.moduleCount;
                  final cell = size.x / count;
                  canvas.setFillColor(PdfColors.black);
                  for (var y = 0; y < count; y++) {
                    for (var x = 0; x < count; x++) {
                      if (qrImg.isDark(y, x)) {
                        canvas.drawRect(
                          x * cell,
                          size.y - (y + 1) * cell,
                          cell,
                          cell,
                        );
                        canvas.fillPath();
                      }
                    }
                  }
                },
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text('QR موثّق', style: pw.TextStyle(font: cairo, fontSize: 7.5, color: PdfColors.grey800)),
          ],
        ),
      );

  pw.Widget secTitle(String title) {
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(top: 12, bottom: 6),
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: pw.BoxDecoration(
        color: primary,
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          font: cairo,
          fontSize: 11.5,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
      ),
    );
  }

  pw.Widget sideTitle(String title) {
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(top: 10, bottom: 5),
      padding: const pw.EdgeInsets.only(bottom: 3),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: accent, width: 1.4)),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          font: cairo,
          fontSize: 10.5,
          fontWeight: pw.FontWeight.bold,
          color: accent,
        ),
      ),
    );
  }

  final showLamhahBranding = includeCerts && lamhahCerts.isNotEmpty;

  if (layoutMode == 'ats_classic') {
    pw.Widget atsTitle(String t) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12, bottom: 6),
          padding: const pw.EdgeInsets.only(bottom: 3),
          decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: accent, width: 1.5))),
          child: pw.Text(t, style: pw.TextStyle(font: cairo, fontSize: 12.5, fontWeight: pw.FontWeight.bold, color: primary)),
        );
    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          textDirection: pw.TextDirection.rtl,
          theme: pw.ThemeData.withFont(base: cairo, bold: cairo),
        ),
        build: (ctx) => [
          pw.Center(
            child: pw.Column(
              children: [
                if (avatarImg != null) ...[
                  pw.Container(
                    width: 72,
                    height: 72,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      border: pw.Border.all(color: primary, width: 2),
                      image: pw.DecorationImage(image: avatarImg, fit: pw.BoxFit.cover),
                    ),
                  ),
                  pw.SizedBox(height: 8),
                ],
                pw.Text(fullName.isEmpty ? 'السيرة الذاتية' : fullName,
                    style: pw.TextStyle(font: cairo, fontSize: 22, fontWeight: pw.FontWeight.bold, color: primary)),
                if (headline.isNotEmpty)
                  pw.Text(headline, style: pw.TextStyle(font: cairo, fontSize: 13, fontWeight: pw.FontWeight.bold, color: accent)),
                pw.SizedBox(height: 4),
                pw.Text(
                  [if (phone.isNotEmpty) phone, if (email.isNotEmpty) email, if (city.isNotEmpty) city].join('  |  '),
                  style: pw.TextStyle(font: cairo, fontSize: 9.5, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Divider(color: primary, thickness: 1.5),
          if (summary.isNotEmpty) ...[
            secTitle('نبذة مختصرة'),
            pw.Text(summary, style: pw.TextStyle(font: cairo, fontSize: 10.5, lineSpacing: 3)),
          ],
          if (experience.isNotEmpty) ...[
            secTitle('الخبرات السريرية والعملية'),
            ...experience.map((e) => pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 8),
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    border: pw.Border(right: pw.BorderSide(color: primary, width: 3)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(child: pw.Text((e['title'] ?? '').toString(), style: pw.TextStyle(font: cairo, fontSize: 11, fontWeight: pw.FontWeight.bold, color: primary))),
                          pw.Text((e['period'] ?? '').toString(), style: pw.TextStyle(font: cairo, fontSize: 9, color: PdfColors.grey700)),
                        ],
                      ),
                      if ((e['org'] ?? '').toString().isNotEmpty)
                        pw.Text((e['org'] ?? '').toString(), style: pw.TextStyle(font: cairo, fontSize: 9.5)),
                      if ((e['details'] ?? '').toString().isNotEmpty)
                        pw.Text((e['details'] ?? '').toString(), style: pw.TextStyle(font: cairo, fontSize: 9, color: PdfColors.grey700)),
                    ],
                  ),
                )),
          ],
          if (education.isNotEmpty) ...[
            secTitle('التعليم والمؤهلات العلمية'),
            ...education.map((e) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Text('• ${e['degree']} — ${e['institution']} (${e['year']})', style: pw.TextStyle(font: cairo, fontSize: 10)),
                )),
          ],
          if (showLamhahBranding) ...[
            secTitle('الشهادات الموثّقة من أكاديمية لمحة الطبية'),
            ...lamhahCerts.map((c) => pw.Text('✓ ${c['title']} (${c['code']})', style: pw.TextStyle(font: cairo, fontSize: 9.8, color: primary))),
          ],
          if (skills.isNotEmpty) ...[
            secTitle('المهارات السريرية'),
            pw.Wrap(
              spacing: 6,
              runSpacing: 5,
              children: skills
                  .map((s) => pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: pw.BoxDecoration(color: PdfColors.grey200, borderRadius: pw.BorderRadius.circular(4)),
                        child: pw.Text(s, style: pw.TextStyle(font: cairo, fontSize: 9)),
                      ))
                  .toList(),
            ),
          ],
          if (licenses.isNotEmpty) ...[
            secTitle('التراخيص والاعتمادات'),
            pw.Wrap(
              spacing: 6,
              runSpacing: 5,
              children: licenses
                  .map((l) => pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: pw.BoxDecoration(border: pw.Border.all(color: primary, width: 0.8), borderRadius: pw.BorderRadius.circular(4)),
                        child: pw.Text(l, style: pw.TextStyle(font: cairo, fontSize: 9)),
                      ))
                  .toList(),
            ),
          ],
          if (languages.isNotEmpty) ...[
            secTitle('اللغات'),
            pw.Text(languages.join('  •  '), style: pw.TextStyle(font: cairo, fontSize: 10)),
          ],
        ],
      ),
    );
    return doc.save();
  }

  final isLeftSidebar = layoutMode == 'executive_cyan';
  final isGoldFrame = layoutMode == 'academic_gold';

  final sidebarCol = pw.Container(
    width: 195,
    color: primary,
    padding: const pw.EdgeInsets.fromLTRB(16, 24, 16, 20),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (avatarImg != null)
          pw.Center(
            child: pw.Container(
              width: 88,
              height: 88,
              decoration: pw.BoxDecoration(
                shape: pw.BoxShape.circle,
                border: pw.Border.all(color: accent, width: 3),
                image: pw.DecorationImage(image: avatarImg, fit: pw.BoxFit.cover),
              ),
            ),
          ),
        pw.SizedBox(height: 12),
        if (summary.isNotEmpty) ...[
          sideTitle('نبذة عني'),
          pw.Text(summary, style: pw.TextStyle(font: cairo, fontSize: 9.2, color: PdfColors.white, lineSpacing: 2.5)),
        ],
        if (skills.isNotEmpty) ...[
          sideTitle('المهارات السريرية'),
          ...skills.take(8).map((s) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('• $s', style: pw.TextStyle(font: cairo, fontSize: 9, color: PdfColors.white)),
                    pw.SizedBox(height: 2),
                    pw.Container(height: 3.5, width: 135, color: accent),
                  ],
                ),
              )),
        ],
        if (languages.isNotEmpty) ...[
          sideTitle('اللغات'),
          ...languages.map((l) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 3),
                child: pw.Text('• $l', style: pw.TextStyle(font: cairo, fontSize: 9, color: PdfColors.white)),
              )),
        ],
        sideTitle('معلومات التواصل'),
        if (phone.isNotEmpty)
          pw.Text('الهاتف: $phone', style: pw.TextStyle(font: cairo, fontSize: 8.8, color: PdfColors.white)),
        if (email.isNotEmpty)
          pw.Text('البريد: $email', style: pw.TextStyle(font: cairo, fontSize: 8.5, color: PdfColors.white)),
        if (city.isNotEmpty)
          pw.Text('الموقع: $city', style: pw.TextStyle(font: cairo, fontSize: 8.8, color: PdfColors.white)),
        pw.Spacer(),
        if (showLamhahBranding) pw.Center(child: qrWidget()),
      ],
    ),
  );

  final mainCol = pw.Expanded(
    child: pw.Container(
      color: PdfColors.white,
      padding: const pw.EdgeInsets.fromLTRB(22, 24, 22, 18),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            fullName.isEmpty ? 'السيرة الذاتية الطبية' : fullName,
            style: pw.TextStyle(font: cairo, fontSize: 22, fontWeight: pw.FontWeight.bold, color: primary),
          ),
          if (headline.isNotEmpty)
            pw.Text(
              headline,
              style: pw.TextStyle(font: cairo, fontSize: 13, fontWeight: pw.FontWeight.bold, color: accent),
            ),
          if (specialty.isNotEmpty)
            pw.Text(
              specialty,
              style: pw.TextStyle(font: cairo, fontSize: 10, color: PdfColors.grey700),
            ),
          if (showLamhahBranding) ...[
            pw.SizedBox(height: 6),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                border: pw.Border.all(color: primary, width: 0.8),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                '$roleBadge • شهادات موثّقة من أكاديمية لمحة',
                style: pw.TextStyle(font: cairo, fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: primary),
              ),
            ),
          ],

          if (experience.isNotEmpty) ...[
            secTitle('الخبرات السريرية والعملية'),
            ...experience.map((e) => pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 8),
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    border: pw.Border(right: pw.BorderSide(color: accent, width: 3)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(
                            child: pw.Text(
                              (e['title'] ?? '').toString(),
                              style: pw.TextStyle(font: cairo, fontSize: 11, fontWeight: pw.FontWeight.bold, color: primary),
                            ),
                          ),
                          pw.Text(
                            (e['period'] ?? '').toString(),
                            style: pw.TextStyle(font: cairo, fontSize: 8.8, color: PdfColors.grey700),
                          ),
                        ],
                      ),
                      if ((e['org'] ?? '').toString().isNotEmpty)
                        pw.Text((e['org'] ?? '').toString(), style: pw.TextStyle(font: cairo, fontSize: 9.5, color: PdfColors.grey800)),
                      if ((e['details'] ?? '').toString().isNotEmpty)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 2),
                          child: pw.Text((e['details'] ?? '').toString(), style: pw.TextStyle(font: cairo, fontSize: 9)),
                        ),
                    ],
                  ),
                )),
          ],

          if (education.isNotEmpty) ...[
            secTitle('المؤهلات العلمية والأكاديمية'),
            ...education.map((e) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 5),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          '• ${(e['degree'] ?? '').toString()} — ${(e['institution'] ?? '').toString()}',
                          style: pw.TextStyle(font: cairo, fontSize: 10),
                        ),
                      ),
                      pw.Text(
                        (e['year'] ?? '').toString(),
                        style: pw.TextStyle(font: cairo, fontSize: 9, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                )),
          ],

          if (showLamhahBranding) ...[
            secTitle('الشهادات الموثّقة من أكاديمية لمحة الطبية'),
            ...lamhahCerts.map((c) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          '✓ ${(c['title'] ?? 'شهادة معتمدة').toString()}',
                          style: pw.TextStyle(font: cairo, fontSize: 9.8, color: primary),
                        ),
                      ),
                      if ((c['code'] ?? '').toString().isNotEmpty)
                        pw.Text('تحقق: ${c['code']}', style: pw.TextStyle(font: cairo, fontSize: 8.2, color: PdfColors.grey700)),
                    ],
                  ),
                )),
          ],

          if (licenses.isNotEmpty) ...[
            secTitle('التراخيص والاعتمادات المهنية'),
            pw.Wrap(
              spacing: 6,
              runSpacing: 5,
              children: licenses
                  .map((l) => pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: primary, width: 0.8),
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Text(l, style: pw.TextStyle(font: cairo, fontSize: 9)),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    ),
  );

  doc.addPage(
    pw.Page(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: isGoldFrame ? const pw.EdgeInsets.all(14) : pw.EdgeInsets.zero,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: cairo, bold: cairo),
      ),
      build: (ctx) => pw.Container(
        decoration: isGoldFrame ? pw.BoxDecoration(border: pw.Border.all(color: accent, width: 2.5)) : null,
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: isLeftSidebar ? [mainCol, sidebarCol] : [sidebarCol, mainCol],
        ),
      ),
    ),
  );

  return doc.save();
}

/// ═══════════════════════════════════════════════════════════════════════════
/// STUDENT & TRAINER: VERIFIED MEDICAL PORTFOLIO + LUXURY CV BUILDER
/// ═══════════════════════════════════════════════════════════════════════════
class MedicalPortfolioCvHubPage extends StatefulWidget {
  const MedicalPortfolioCvHubPage({super.key});

  @override
  State<MedicalPortfolioCvHubPage> createState() => _MedicalPortfolioCvHubPageState();
}

class _MedicalPortfolioCvHubPageState extends State<MedicalPortfolioCvHubPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool _loading = true;
  bool _saving = false;
  bool _exportingPdf = false;

  List<Map<String, dynamic>> _templates = [];
  List<Map<String, dynamic>> _lamhahCerts = [];
  String? _selectedTemplateId;
  bool _hasPaidAccess = false;
  bool _isVerifiedByAdmin = false;
  bool _isPublic = true;
  bool _includeLamhahCerts = true;
  String _roleBadge = 'طالب طبي';
  String _slug = '';
  String _avatarUrl = '';
  Uint8List? _avatarBytes;
  bool _uploadingAvatar = false;
  List<Map<String, dynamic>> _myCvOrders = [];
  final GlobalKey _cvPreviewKey = GlobalKey();

  final _nameCtrl = TextEditingController();
  final _headlineCtrl = TextEditingController();
  final _specialtyCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();

  List<Map<String, dynamic>> _education = [];
  List<Map<String, dynamic>> _experience = [];
  List<String> _skills = [];
  List<String> _languages = [];
  List<String> _licenses = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _nameCtrl.dispose();
    _headlineCtrl.dispose();
    _specialtyCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _cityCtrl.dispose();
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    final user = supabase.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final results = await Future.wait<dynamic>([
        supabase.from('cv_templates').select().eq('is_active', true).order('sort_order', ascending: true),
        supabase.from('professional_profiles').select().eq('user_id', user.id).maybeSingle(),
        supabase.from('profiles').select('full_name, role').eq('id', user.id).maybeSingle(),
        AltSystemService.checkAccess(),
        FeatureAccessService.load(),
        () async {
          try {
            return await supabase.from('diploma_certificates').select('track_title, certificate_code').eq('user_id', user.id);
          } catch (_) {
            return <Map<String, dynamic>>[];
          }
        }(),
        () async {
          try {
            return await supabase.from('certificates').select('course_title, certificate_code').eq('user_id', user.id);
          } catch (_) {
            return <Map<String, dynamic>>[];
          }
        }(),
        () async {
          try {
            return await supabase
                .from('cv_template_orders')
                .select('*')
                .eq('user_id', user.id)
                .order('created_at', ascending: false);
          } catch (_) {
            return <Map<String, dynamic>>[];
          }
        }(),
      ]);

      final templates = (results[0] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final prof = results[1] as Map<String, dynamic>?;
      final baseUser = results[2] as Map<String, dynamic>?;
      final alt = results[3] as AltAccessResult;
      final feat = results[4] as FeatureAccessState;
      final dipCerts = (results[5] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final crsCerts = (results[6] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

      final certs = <Map<String, dynamic>>[
        ...dipCerts.map((c) => {'title': 'دبلوم: ${c['track_title'] ?? ''}', 'code': (c['certificate_code'] ?? '').toString()}),
        ...crsCerts.map((c) => {'title': (c['course_title'] ?? 'شهادة دورة').toString(), 'code': (c['certificate_code'] ?? '').toString()}),
      ];

      final role = (baseUser?['role'] ?? 'student').toString();
      final defaultBadge = (role == 'admin' || role == 'super_admin' || role == 'trainer' || role == 'instructor')
          ? 'مدرب معتمد'
          : 'طالب طبي';

      if (prof != null) {
        _nameCtrl.text = (prof['full_name'] ?? '').toString();
        _headlineCtrl.text = (prof['headline'] ?? '').toString();
        _specialtyCtrl.text = (prof['specialty'] ?? '').toString();
        _phoneCtrl.text = (prof['phone'] ?? '').toString();
        _emailCtrl.text = (prof['email'] ?? '').toString();
        _cityCtrl.text = (prof['city_country'] ?? '').toString();
        _summaryCtrl.text = (prof['summary'] ?? '').toString();
        _roleBadge = (prof['role_badge'] ?? defaultBadge).toString();
        _slug = (prof['slug'] ?? '').toString();
        _avatarUrl = (prof['avatar_url'] ?? '').toString();
        _isVerifiedByAdmin = prof['is_verified_by_admin'] == true;
        _isPublic = prof['is_public'] != false;
        _includeLamhahCerts = prof['include_lamhah_certs'] != false;
        _selectedTemplateId = prof['selected_template_id']?.toString();
        _education = List<Map<String, dynamic>>.from(
          (prof['education_json'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
        );
        _experience = List<Map<String, dynamic>>.from(
          (prof['experience_json'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
        );
        _skills = List<String>.from((prof['skills_json'] as List? ?? []).map((e) => e.toString()));
        _languages = List<String>.from((prof['languages_json'] as List? ?? []).map((e) => e.toString()));
        _licenses = List<String>.from((prof['licenses_json'] as List? ?? []).map((e) => e.toString()));
      } else {
        _nameCtrl.text = (baseUser?['full_name'] ?? '').toString();
        _emailCtrl.text = (baseUser?['email'] ?? user.email ?? '').toString();
        _roleBadge = defaultBadge;
        _slug = 'lamhah-${user.id.substring(0, 8)}';
      }

      if (_selectedTemplateId == null && templates.isNotEmpty) {
        _selectedTemplateId = templates.first['id'].toString();
      }

      final myOrders = (results[7] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      Uint8List? loadedAvatarBytes;
      if (_avatarUrl.isNotEmpty) {
        try {
          final resp = await http.get(Uri.parse(_avatarUrl)).timeout(const Duration(seconds: 6));
          if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
            loadedAvatarBytes = resp.bodyBytes;
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _templates = templates;
        _lamhahCerts = certs;
        _myCvOrders = myOrders;
        _avatarBytes = loadedAvatarBytes;
        _hasPaidAccess = feat.isAdmin;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showMessage(context, 'تعذر تحميل الملف المهني: $e', isError: true);
      }
    }
  }

  Map<String, dynamic> _currentProfileMap() => {
        'full_name': _nameCtrl.text.trim(),
        'headline': _headlineCtrl.text.trim(),
        'specialty': _specialtyCtrl.text.trim(),
        'role_badge': _roleBadge,
        'phone': _phoneCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'city_country': _cityCtrl.text.trim(),
        'summary': _summaryCtrl.text.trim(),
        'slug': _slug,
        'avatar_url': _avatarUrl,
        'education_json': _education,
        'experience_json': _experience,
        'skills_json': _skills,
        'languages_json': _languages,
        'licenses_json': _licenses,
        'include_lamhah_certs': _includeLamhahCerts,
        'selected_template_id': _selectedTemplateId,
        'is_public': _isPublic,
        'is_verified_by_admin': _isVerifiedByAdmin,
      };

  Future<void> _saveProfile() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      if (_slug.isEmpty) _slug = 'lamhah-${user.id.substring(0, 8)}';
      final payload = {
        'user_id': user.id,
        'slug': _slug,
        'avatar_url': _avatarUrl,
        'role_badge': _roleBadge,
        'full_name': _nameCtrl.text.trim(),
        'headline': _headlineCtrl.text.trim(),
        'specialty': _specialtyCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'city_country': _cityCtrl.text.trim(),
        'summary': _summaryCtrl.text.trim(),
        'education_json': _education,
        'experience_json': _experience,
        'skills_json': _skills,
        'languages_json': _languages,
        'licenses_json': _licenses,
        'include_lamhah_certs': _includeLamhahCerts,
        'selected_template_id': _selectedTemplateId,
        'is_public': _isPublic,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      await supabase.from('professional_profiles').upsert(payload, onConflict: 'user_id');
      if (mounted) showMessage(context, '✅ تم حفظ ملفك المهني وسيرتك الذاتية بنجاح');
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر الحفظ: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Map<String, dynamic>? get _selectedTemplate {
    if (_templates.isEmpty) return null;
    return _templates.cast<Map<String, dynamic>?>().firstWhere(
          (t) => t?['id']?.toString() == _selectedTemplateId,
          orElse: () => _templates.first,
        );
  }

  Future<void> _pickAndUploadAvatar() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;
      final file = res.files.first;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) return;
      setState(() => _uploadingAvatar = true);
      final ext = (file.extension ?? 'jpg').toLowerCase();
      final path = 'cv_avatars/${user.id}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      await supabase.storage.from('receipts').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(upsert: true, contentType: 'image/$ext'),
          );
      final url = supabase.storage.from('receipts').getPublicUrl(path);
      if (!mounted) return;
      setState(() {
        _avatarUrl = url;
        _avatarBytes = bytes;
        _uploadingAvatar = false;
      });
      await _saveProfile();
      if (mounted) showMessage(context, '✅ تم رفع صورتك الشخصية وحفظها في السيرة الذاتية');
    } catch (e) {
      if (mounted) {
        setState(() => _uploadingAvatar = false);
        showMessage(context, 'تعذر رفع الصورة: $e', isError: true);
      }
    }
  }

  Map<String, dynamic>? _latestOrderForTemplate(String templateId) {
    for (final o in _myCvOrders) {
      if (o['template_id']?.toString() == templateId) return o;
    }
    return null;
  }

  Map<String, dynamic>? _approvedUnusedOrderForTemplate(String templateId) {
    for (final o in _myCvOrders) {
      if (o['template_id']?.toString() == templateId &&
          o['status'] == 'approved' &&
          o['download_used'] != true) {
        return o;
      }
    }
    return null;
  }

  Future<void> _downloadPdf() async {
    final tpl = _selectedTemplate;
    if (tpl == null) return;
    final tplId = tpl['id'].toString();
    final isPaid = tpl['is_paid'] == true;
    Map<String, dynamic>? orderToConsume;

    if (isPaid && !_hasPaidAccess) {
      final approved = _approvedUnusedOrderForTemplate(tplId);
      if (approved == null) {
        final latest = _latestOrderForTemplate(tplId);
        if (latest != null && latest['status'] == 'pending') {
          showMessage(context, '⏳ طلبك لهذا القالب قيد المراجعة من الإدارة — سيتم فتح التنزيل فور الموافقة');
          return;
        }
        await _openPaidCvOrderDialog(tpl);
        return;
      }
      orderToConsume = approved;
    }

    setState(() => _exportingPdf = true);
    try {
      await _saveProfile();
      final tplIdx = _templates.indexWhere((t) => t['id']?.toString() == tplId);
      final resolvedLayout = switch (tplIdx >= 0 ? tplIdx % 6 : 0) {
        0 => 'ats_classic',
        1 => 'modern_clinical',
        2 => 'royal_navy',
        3 => 'european_med',
        4 => 'executive_cyan',
        _ => 'academic_gold',
      };
      Uint8List? bytes;
      try {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        final boundary = _cvPreviewKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        if (boundary != null) {
          final uiImage = await boundary.toImage(pixelRatio: 3.0);
          final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
          if (byteData != null) {
            final pngBytes = byteData.buffer.asUint8List();
            final doc = pw.Document();
            final img = pw.MemoryImage(pngBytes);
            final primaryPdf = _parsePdfHexColor(
              (tpl['primary_color'] ?? '#0F2A4A').toString(),
              PdfColor.fromHex('#0F2A4A'),
            );
            final accentPdf = _parsePdfHexColor(
              (tpl['accent_color'] ?? '#C89B3C').toString(),
              PdfColor.fromHex('#C89B3C'),
            );
            doc.addPage(
              pw.Page(
                pageFormat: PdfPageFormat.a4,
                margin: const pw.EdgeInsets.all(14),
                build: (ctx) => pw.Container(
                  width: double.infinity,
                  height: double.infinity,
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    border: pw.Border.all(color: primaryPdf, width: 2.2),
                  ),
                  padding: const pw.EdgeInsets.all(4.5),
                  child: pw.Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      border: pw.Border.all(color: accentPdf, width: 0.9),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Container(
                          height: 3.5,
                          width: double.infinity,
                          color: primaryPdf,
                        ),
                        pw.Expanded(
                          child: pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: pw.Center(
                              child: pw.Image(img, fit: pw.BoxFit.contain),
                            ),
                          ),
                        ),
                        pw.Container(
                          height: 3.5,
                          width: double.infinity,
                          color: accentPdf,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            bytes = await doc.save();
          }
        }
      } catch (_) {
        bytes = null;
      }

      bytes ??= await _buildMedicalCvPdf(
        profile: _currentProfileMap(),
        template: tpl,
        lamhahCerts: _lamhahCerts,
        layoutMode: resolvedLayout,
      );
      final safeName = (_nameCtrl.text.trim().isEmpty ? 'lamhah-medical-cv' : _nameCtrl.text.trim())
          .replaceAll(RegExp(r'[^\w\u0600-\u06FF]+'), '-');
      await webDownloadBytes(bytes, '$safeName-CV.pdf');

      // Mark single-download order as used
      if (orderToConsume != null) {
        await supabase.from('cv_template_orders').update({
          'download_used': true,
          'downloaded_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', orderToConsume['id']);
        await _loadAll();
      }
      if (mounted) {
        showMessage(
          context,
          orderToConsume != null
              ? '✅ تم تنزيل سيرتك الذاتية PDF بنجاح (تم استخدام التنزيل الوحيد المعتمد لهذا القالب)'
              : '✅ تم توليد وتنزيل سيرتك الذاتية PDF بنجاح!',
        );
      }
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر توليد PDF: $e', isError: true);
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  Future<void> _openPaidCvOrderDialog(Map<String, dynamic> tpl) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;
    final priceYer = (tpl['price_yer'] ?? 500);
    final notesCtrl = TextEditingController();
    Uint8List? receiptBytes;
    String receiptName = '';
    bool submitting = false;

    List<Map<String, dynamic>> paymentMethods = [];
    try {
      final rows = await supabase
          .from('payment_methods')
          .select('id, name, account_details, instructions, currency, is_active')
          .eq('is_active', true)
          .order('sort_order', ascending: true);
      paymentMethods = List<Map<String, dynamic>>.from(rows);
    } catch (_) {}

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Row(
              children: [
                const Icon(Icons.workspace_premium_rounded, color: Color(0xFFD4AF37)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('طلب تنزيل قالب: ${tpl['name']}',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD4AF37)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('السعر: $priceYer ريال يمني (تنزيل واحد موثّق لهذا القالب)',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: LamhahColors.navy)),
                        const SizedBox(height: 4),
                        const Text(
                          'حوّل المبلغ إلى أحد حسابات الأكاديمية أدناه ثم ارفع صورة الإيصال، وسيصل طلبك فوراً لقسم المدفوعات باسمك الكامل.',
                          style: TextStyle(fontSize: 11.8, height: 1.45, color: Colors.black87),
                        ),
                      ],
                    ),
                  ),
                  if (paymentMethods.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text('حسابات وطرق الدفع المعتمدة:',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: LamhahColors.navy)),
                    const SizedBox(height: 6),
                    ...paymentMethods.map((m) {
                      final bankName = (m['name'] ?? 'حساب بنكي').toString();
                      final accNum = (m['account_details'] ?? '').toString().trim();
                      final accHolder = (m['instructions'] ?? '').toString().trim();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: LamhahColors.navy.withOpacity(0.2)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(bankName,
                                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: LamhahColors.navy)),
                                  if (accHolder.isNotEmpty)
                                    Text(accHolder, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                                  if (accNum.isNotEmpty)
                                    Text(accNum,
                                        style: const TextStyle(
                                            fontSize: 13.5, fontWeight: FontWeight.w900, color: Color(0xFF0F766E))),
                                ],
                              ),
                            ),
                            if (accNum.isNotEmpty)
                              TextButton.icon(
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: accNum));
                                  showMessage(context, '✅ تم نسخ رقم الحساب: $accNum');
                                },
                                icon: const Icon(Icons.copy_rounded, size: 16),
                                label: const Text('نسخ', style: TextStyle(fontWeight: FontWeight.w800)),
                              ),
                          ],
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: submitting
                          ? null
                          : () async {
                              final pick = await FilePicker.platform.pickFiles(
                                type: FileType.image,
                                withData: true,
                              );
                              if (pick != null && pick.files.isNotEmpty && pick.files.first.bytes != null) {
                                setDlg(() {
                                  receiptBytes = pick.files.first.bytes;
                                  receiptName = pick.files.first.name;
                                });
                              }
                            },
                      icon: Icon(receiptBytes == null ? Icons.upload_file_rounded : Icons.check_circle_rounded,
                          color: receiptBytes == null ? LamhahColors.navy : Colors.green),
                      label: Text(
                        receiptBytes == null ? 'رفع صورة إيصال الدفع *' : 'تم اختيار الإيصال: $receiptName ✓',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  if (receiptBytes != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(receiptBytes!, height: 120, width: double.infinity, fit: BoxFit.cover),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظة أو رقم الحوالة (اختياري)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx), child: const Text('إلغاء')),
              ElevatedButton.icon(
                onPressed: submitting
                    ? null
                    : () async {
                        if (receiptBytes == null) {
                          showMessage(context, 'يرجى رفع صورة إيصال الدفع أولاً', isError: true);
                          return;
                        }
                        setDlg(() => submitting = true);
                        try {
                          await _saveProfile();
                          final ext = receiptName.contains('.') ? receiptName.split('.').last.toLowerCase() : 'jpg';
                          final storagePath = 'cv_orders/${user.id}_${DateTime.now().millisecondsSinceEpoch}.$ext';
                          await supabase.storage.from('receipts').uploadBinary(
                                storagePath,
                                receiptBytes!,
                                fileOptions: FileOptions(upsert: true, contentType: 'image/$ext'),
                              );
                          final receiptUrl = supabase.storage.from('receipts').getPublicUrl(storagePath);
                          final studentName = _nameCtrl.text.trim().isNotEmpty
                              ? _nameCtrl.text.trim()
                              : (user.email ?? 'طالب أكاديمية لمحة');
                          await supabase.from('cv_template_orders').insert({
                            'user_id': user.id,
                            'student_name': studentName,
                            'student_email': _emailCtrl.text.trim().isNotEmpty ? _emailCtrl.text.trim() : user.email,
                            'student_phone': _phoneCtrl.text.trim(),
                            'template_id': tpl['id'],
                            'template_title': tpl['name'],
                            'amount_yer': priceYer,
                            'receipt_url': receiptUrl,
                            'notes': notesCtrl.text.trim(),
                            'status': 'pending',
                            'download_used': false,
                          });
                          if (!mounted) return;
                          Navigator.pop(ctx);
                          await _loadAll();
                          if (mounted) {
                            showMessage(context, '✅ تم إرسال طلبك وإيصال الدفع لقسم المدفوعات للمراجعة بنجاح!');
                          }
                        } catch (e) {
                          setDlg(() => submitting = false);
                          if (mounted) showMessage(context, 'تعذر إرسال الطلب: $e', isError: true);
                        }
                      },
                icon: submitting
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded),
                label: Text(submitting ? 'جارٍ الإرسال...' : 'تأكيد وإرسال للمراجعة ($priceYer ريال)'),
                style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSubscriptionRequiredDialog(Map<String, dynamic> tpl) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.workspace_premium_rounded, color: Color(0xFFD4AF37)),
              SizedBox(width: 8),
              Expanded(
                child: Text('قالب VIP حصري للمشتركين',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
            ],
          ),
          content: Text(
            'يمكنك معاينة سيرتك الذاتية داخل قالب «${tpl['name']}» بحرية، لكن تنزيل ملف PDF ومشاركته يتطلب اشتراكاً فعّالاً في أكاديمية لمحة.',
            style: const TextStyle(height: 1.5),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AltSubscriptionPaywallPage(isBlocking: false)),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
              icon: const Icon(Icons.diamond_rounded, color: LamhahColors.gold),
              label: const Text('اشترك الآن وافتح جميع القوالب'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addEducationDialog() async {
    final degCtrl = TextEditingController();
    final instCtrl = TextEditingController();
    final yearCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إضافة مؤهل علمي'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: degCtrl, decoration: const InputDecoration(labelText: 'الدرجة العلمية (مثلاً: بكالوريوس تمريض)')),
              const SizedBox(height: 8),
              TextField(controller: instCtrl, decoration: const InputDecoration(labelText: 'الجامعة / المعهد')),
              const SizedBox(height: 8),
              TextField(controller: yearCtrl, decoration: const InputDecoration(labelText: 'سنة التخرج (مثلاً: 2025)')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة')),
          ],
        ),
      ),
    );
    if (ok == true && degCtrl.text.trim().isNotEmpty) {
      setState(() {
        _education.add({
          'degree': degCtrl.text.trim(),
          'institution': instCtrl.text.trim(),
          'year': yearCtrl.text.trim(),
        });
      });
    }
  }

  Future<void> _addExperienceDialog() async {
    final titleCtrl = TextEditingController();
    final orgCtrl = TextEditingController();
    final periodCtrl = TextEditingController();
    final detCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إضافة خبرة سريرية / عملية'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'المسمى الوظيفي (مثلاً: ممرض عناية مركزة)')),
                const SizedBox(height: 8),
                TextField(controller: orgCtrl, decoration: const InputDecoration(labelText: 'المستشفى / المركز')),
                const SizedBox(height: 8),
                TextField(controller: periodCtrl, decoration: const InputDecoration(labelText: 'الفترة (مثلاً: 2023 – الآن)')),
                const SizedBox(height: 8),
                TextField(controller: detCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'أبرز المهام والإنجازات')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة')),
          ],
        ),
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      setState(() {
        _experience.add({
          'title': titleCtrl.text.trim(),
          'org': orgCtrl.text.trim(),
          'period': periodCtrl.text.trim(),
          'details': detCtrl.text.trim(),
        });
      });
    }
  }

  Future<void> _addSimpleChipDialog(String title, String hint, List<String> target) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(title),
          content: TextField(controller: ctrl, decoration: InputDecoration(labelText: hint)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة')),
          ],
        ),
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      setState(() => target.add(ctrl.text.trim()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
          title: const Text('الملف المهني الموثّق وصانع السيرة الذاتية', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          actions: [
            IconButton(
              tooltip: 'حفظ التغييرات',
              onPressed: _saving ? null : _saveProfile,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: LamhahColors.gold))
                  : const Icon(Icons.save_rounded, color: LamhahColors.gold),
            ),
          ],
          bottom: TabBar(
            controller: _tabCtrl,
            indicatorColor: LamhahColors.gold,
            labelColor: LamhahColors.gold,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(icon: Icon(Icons.verified_user_rounded), text: 'ملفي الموثّق'),
              Tab(icon: Icon(Icons.edit_note_rounded), text: 'بناء الـ CV'),
              Tab(icon: Icon(Icons.picture_as_pdf_rounded), text: 'القوالب وPDF'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabCtrl,
                children: [
                  _buildPortfolioTab(),
                  _buildCvEditorTab(),
                  _buildTemplatesAndPdfTab(),
                ],
              ),
      ),
    );
  }

  Widget _buildPortfolioTab() {
    final shareUrl = 'https://lamhaacademy.web.app/#/p/$_slug';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Royal Identity Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF07162B), Color(0xFF0F2A43), Color(0xFF172554)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: LamhahColors.gold.withOpacity(0.7), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: LamhahColors.gold.withOpacity(0.2),
                    child: const Icon(Icons.medical_services_rounded, color: LamhahColors.gold, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _nameCtrl.text.trim().isEmpty ? 'أكمل اسمك المهني' : _nameCtrl.text.trim(),
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                              ),
                            ),
                            if (_isVerifiedByAdmin) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.verified_rounded, color: Color(0xFF22D3EE), size: 20),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _headlineCtrl.text.trim().isEmpty ? 'أضف مسماك المهني في تبويب بناء الـ CV' : _headlineCtrl.text.trim(),
                          style: const TextStyle(color: Color(0xFFF7DF94), fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _badgeChip(_roleBadge, const Color(0xFF22D3EE)),
                  if (_specialtyCtrl.text.trim().isNotEmpty) _badgeChip(_specialtyCtrl.text.trim(), LamhahColors.gold),
                  if (_isVerifiedByAdmin) _badgeChip('موثّق رسمياً ✓', const Color(0xFF34D399)),
                ],
              ),
              if (_summaryCtrl.text.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(_summaryCtrl.text.trim(), style: const TextStyle(color: Colors.white70, height: 1.5, fontSize: 13)),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: shareUrl));
                        showMessage(context, '✅ تم نسخ رابط ملفك المهني الموثّق للمشاركة');
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.gold, foregroundColor: LamhahColors.navy),
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: const Text('نسخ رابط الملف للمشاركة', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Verified Certificates from Lamhah Academy
        Text('الشهادات الموثّقة من أكاديمية لمحة (${_lamhahCerts.length})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: LamhahColors.navy)),
        const SizedBox(height: 10),
        if (_lamhahCerts.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: const Text('عند إتمام أي دورة أو دبلوم داخل الأكاديمية ستظهر شهاداتك الموثّقة هنا وفي سيرتك الذاتية تلقائياً ✓'),
          )
        else
          ..._lamhahCerts.map((c) => Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: const Icon(Icons.workspace_premium_rounded, color: LamhahColors.gold),
                  title: Text((c['title'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('رقم التحقق: ${c['code']}'),
                  trailing: const Icon(Icons.verified_rounded, color: Color(0xFF059669)),
                ),
              )),
      ],
    );
  }

  Widget _badgeChip(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.16),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: color.withOpacity(0.6)),
        ),
        child: Text(text, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w800)),
      );

  Widget _buildCvEditorTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _editorCard('الصورة الشخصية للسيرة الذاتية', [
          Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: LamhahColors.navy.withOpacity(0.1),
                backgroundImage: _avatarUrl.isNotEmpty ? NetworkImage(_avatarUrl) : null,
                child: _avatarUrl.isEmpty
                    ? const Icon(Icons.person_rounded, size: 34, color: LamhahColors.navy)
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _uploadingAvatar ? null : _pickAndUploadAvatar,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LamhahColors.navy,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: _uploadingAvatar
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.add_a_photo_rounded, size: 18, color: LamhahColors.gold),
                      label: Text(_uploadingAvatar
                          ? 'جاري الرفع...'
                          : (_avatarUrl.isEmpty ? 'رفع صورتك الشخصية' : 'تغيير الصورة الشخصية')),
                    ),
                    if (_avatarUrl.isNotEmpty)
                      TextButton(
                        onPressed: () => setState(() => _avatarUrl = ''),
                        child: const Text('إزالة الصورة', style: TextStyle(color: Colors.red, fontSize: 12)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ]),
        const SizedBox(height: 14),

        _editorCard('البيانات الأساسية والمهنية', [
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'الاسم الكامل')),
          const SizedBox(height: 10),
          TextField(controller: _headlineCtrl, decoration: const InputDecoration(labelText: 'المسمى المهني (مثلاً: ممرض طوارئ وعناية مركزة / مدرب طبي معتمد)')),
          const SizedBox(height: 10),
          TextField(controller: _specialtyCtrl, decoration: const InputDecoration(labelText: 'التخصص الطبي')),
          const SizedBox(height: 10),
          TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'رقم الهاتف / واتساب')),
          const SizedBox(height: 10),
          TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'البريد الإلكتروني')),
          const SizedBox(height: 10),
          TextField(controller: _cityCtrl, decoration: const InputDecoration(labelText: 'المدينة والدولة')),
          const SizedBox(height: 10),
          TextField(controller: _summaryCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'النبذة المهنية المختصرة')),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('إدراج شهاداتي ودوراتي الموثّقة من أكاديمية لمحة تلقائياً ✓', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            value: _includeLamhahCerts,
            onChanged: (v) => setState(() => _includeLamhahCerts = v),
          ),
        ]),
        const SizedBox(height: 14),

        _editorCard('الخبرات السريرية والعملية', [
          ..._experience.asMap().entries.map((entry) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${entry.value['title']} — ${entry.value['org']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${entry.value['period']}\n${entry.value['details']}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => setState(() => _experience.removeAt(entry.key)),
                ),
              )),
          OutlinedButton.icon(onPressed: _addExperienceDialog, icon: const Icon(Icons.add), label: const Text('إضافة خبرة')),
        ]),
        const SizedBox(height: 14),

        _editorCard('المؤهلات العلمية', [
          ..._education.asMap().entries.map((entry) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${entry.value['degree']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${entry.value['institution']} (${entry.value['year']})'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => setState(() => _education.removeAt(entry.key)),
                ),
              )),
          OutlinedButton.icon(onPressed: _addEducationDialog, icon: const Icon(Icons.add), label: const Text('إضافة مؤهل علمي')),
        ]),
        const SizedBox(height: 14),

        _editorCard('المهارات والتراخيص واللغات', [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _skills
                .asMap()
                .entries
                .map((e) => Chip(label: Text(e.value), onDeleted: () => setState(() => _skills.removeAt(e.key))))
                .toList(),
          ),
          OutlinedButton.icon(
            onPressed: _addBulkSkillsDialog,
            icon: const Icon(Icons.playlist_add_rounded),
            label: const Text('إضافة مهارة أو عدة مهارات دفعة واحدة'),
          ),
          const Divider(height: 24),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _licenses
                .asMap()
                .entries
                .map((e) => Chip(label: Text(e.value), onDeleted: () => setState(() => _licenses.removeAt(e.key))))
                .toList(),
          ),
          OutlinedButton.icon(
            onPressed: () => _addSimpleChipDialog('إضافة ترخيص مهني', 'مثلاً: رخصة مزاولة المهنة / تصنيف الهيئة', _licenses),
            icon: const Icon(Icons.add),
            label: const Text('إضافة ترخيص مهني'),
          ),
        ]),
        const SizedBox(height: 14),

        _editorCard('اللغات ومستوى الإتقان (حقيقية بإضافتك)', [
          if (_languages.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('لم تضف أي لغة بعد — أضف اللغات التي تتقنها فقط لتظهر في سيرتك الذاتية.',
                  style: TextStyle(fontSize: 12, color: Colors.black54)),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _languages
                .map((lang) => Chip(
                      label: Text(lang, style: const TextStyle(fontWeight: FontWeight.w700)),
                      onDeleted: () => setState(() => _languages.remove(lang)),
                    ))
                .toList(),
          ),
          TextButton.icon(
            onPressed: _addLanguageWithPercentDialog,
            icon: const Icon(Icons.add),
            label: const Text('إضافة لغة مع نسبة الإتقان %'),
          ),
        ]),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _saving
                ? null
                : () async {
                    await _saveProfile();
                    if (mounted) _tabCtrl.animateTo(2);
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: LamhahColors.navy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.save_rounded, color: LamhahColors.gold),
            label: Text(_saving ? 'جاري الحفظ...' : 'حفظ البيانات والانتقال لاختيار القالب', style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ),
      ],
    );
  }

  Future<void> _addBulkSkillsDialog() async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('إضافة مهارات سريرية (دفعة واحدة)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'اكتب كل مهارة في سطر منفصل (أو افصل بينها بفاصلة «،») لإضافتها جميعاً دفعة واحدة:',
                style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.4),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'التعامل مع حالات الطوارئ\nالعناية المركزة ICU\nقراءة تخطيط القلب ECG\nتركيب الكانيولا وسحب الدم',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                final items = ctrl.text
                    .split(RegExp(r'[\n،,]'))
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                if (items.isNotEmpty) {
                  setState(() {
                    for (final s in items) {
                      if (!_skills.contains(s)) _skills.add(s);
                    }
                  });
                }
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
              child: const Text('إضافة المهارات'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addLanguageWithPercentDialog() async {
    final nameCtrl = TextEditingController();
    double pct = 85;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: const Text('إضافة لغة ونسبة الإتقان', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم اللغة (مثلاً: العربية، الإنجليزية)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('نسبة الإتقان الحقيقية:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    Text('${pct.round()}%', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: LamhahColors.navy)),
                  ],
                ),
                Slider(
                  value: pct,
                  min: 10,
                  max: 100,
                  divisions: 18,
                  activeColor: LamhahColors.navy,
                  label: '${pct.round()}%',
                  onChanged: (v) => setDlg(() => pct = v),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
              ElevatedButton(
                onPressed: () {
                  final n = nameCtrl.text.trim();
                  if (n.isEmpty) return;
                  setState(() => _languages.add('$n (${pct.round()}%)'));
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
                child: const Text('إضافة'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLuxuryLiveCvSheet(Map<String, dynamic> template, Color primary, Color accent) {
    final idx = _templates.indexWhere((t) => t['id']?.toString() == template['id']?.toString());
    final rawKey = (template['layout_style'] ?? template['layout_key'] ?? template['slug'] ?? '').toString();
    final layoutMode = switch (idx >= 0 ? idx % 6 : 0) {
      0 => 'ats_classic',
      1 => 'modern_clinical',
      2 => 'royal_navy',
      3 => 'european_med',
      4 => 'executive_cyan',
      _ => 'academic_gold',
    };
    const knownSlugs = {
      'ats_classic',
      'modern_clinical',
      'royal_navy',
      'european_med',
      'executive_cyan',
      'academic_gold',
      'obsidian_gold',
      'emerald_palace',
      'burgundy_diplomat',
      'sapphire_prism',
      'platinum_minimal',
      'rose_velvet',
      'amber_imperial',
      'teal_aurora',
      'indigo_horizon',
      'crimson_consultant',
      'slate_nordic',
      'violet_prestige',
      'bronze_heritage',
      'ocean_vanguard',
      'ivory_crown',
    };
    final slug = rawKey.isNotEmpty && knownSlugs.contains(rawKey) ? rawKey : layoutMode;
    final name = _nameCtrl.text.trim().isEmpty ? 'الاسم الكامل' : _nameCtrl.text.trim();
    final headline = _headlineCtrl.text.trim().isEmpty ? 'ممارس طبي محترف' : _headlineCtrl.text.trim();
    final summary = _summaryCtrl.text.trim();

    Widget avatarCircle({double size = 72}) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: accent, width: 3),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          clipBehavior: Clip.antiAlias,
          child: _avatarBytes != null
              ? Image.memory(_avatarBytes!, fit: BoxFit.cover)
              : (_avatarUrl.isNotEmpty
                  ? Image.network(_avatarUrl, fit: BoxFit.cover)
                  : Center(child: Icon(Icons.person_rounded, color: primary, size: size * 0.52))),
        );

    Widget timelineItem(String title, String sub, String period, String details) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(color: accent, shape: BoxShape.circle, border: Border.all(color: primary, width: 1.5)),
                  ),
                  Container(width: 1.6, height: 32, color: primary.withOpacity(0.25)),
                ],
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(title, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: primary)),
                        ),
                        if (period.isNotEmpty)
                          Text(period, style: const TextStyle(fontSize: 9.8, color: Colors.black54, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 10.6, fontWeight: FontWeight.w700, color: Colors.black87)),
                    if (details.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(details, style: const TextStyle(fontSize: 10, color: Colors.black54, height: 1.35)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );

    Widget skillBar(String label, double ratio, {bool light = false}) => Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 10.3, fontWeight: FontWeight.w800, color: light ? Colors.white : Colors.black87)),
              const SizedBox(height: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 5.5,
                  backgroundColor: light ? Colors.white24 : primary.withOpacity(0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(light ? accent : primary),
                ),
              ),
            ],
          ),
        );

    Widget qrBox() => (_includeLamhahCerts && _lamhahCerts.isNotEmpty)
        ? Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: primary.withOpacity(0.2))),
            child: Column(
              children: [
                Icon(Icons.qr_code_2_rounded, color: primary, size: 34),
                const Text('QR موثّق', style: TextStyle(fontSize: 7.8, fontWeight: FontWeight.w900)),
              ],
            ),
          )
        : const SizedBox.shrink();

    Widget buildSidebarColumn() => Container(
          width: 136,
          padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primary, primary.withOpacity(0.88)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: avatarCircle()),
              const SizedBox(height: 12),
              if (summary.isNotEmpty) ...[
                _sidebarRibbon('نبذة مختصرة', accent),
                Text(summary,
                    style: const TextStyle(color: Colors.white, fontSize: 9.8, height: 1.5)),
                const SizedBox(height: 10),
              ],
              if (_skills.isNotEmpty) ...[
                _sidebarRibbon('المهارات', accent),
                ..._skills.take(5).toList().asMap().entries.map(
                      (e) => skillBar(e.value, (0.94 - e.key * 0.07).clamp(0.62, 0.95), light: true),
                    ),
                const SizedBox(height: 8),
              ],
              if (_languages.isNotEmpty) ...[
                _sidebarRibbon('اللغات', accent),
                ..._languages.take(5).map((l) => skillBar(l, _parseLangRatio(l), light: true)),
                const SizedBox(height: 8),
              ],
              _sidebarRibbon('التواصل', accent),
              if (_phoneCtrl.text.trim().isNotEmpty)
                Text('📞 ${_phoneCtrl.text.trim()}', style: const TextStyle(color: Colors.white70, fontSize: 9.2)),
              if (_emailCtrl.text.trim().isNotEmpty)
                Text('✉️ ${_emailCtrl.text.trim()}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 9)),
              if (_cityCtrl.text.trim().isNotEmpty)
                Text('📍 ${_cityCtrl.text.trim()}', style: const TextStyle(color: Colors.white70, fontSize: 9.2)),
              const Spacer(),
              const SizedBox(height: 10),
              Center(child: qrBox()),
            ],
          ),
        );

    Widget buildMainColumn({bool useCards = false}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w900, color: primary)),
                const SizedBox(height: 2),
                Text(headline, style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w800, color: accent)),
                if (_specialtyCtrl.text.trim().isNotEmpty)
                  Text(_specialtyCtrl.text.trim(), style: const TextStyle(fontSize: 10.5, color: Colors.black54)),
                if (_includeLamhahCerts && _lamhahCerts.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: primary.withOpacity(0.25)),
                    ),
                    child: Text(
                      '$_roleBadge • شهادات موثّقة من أكاديمية لمحة ✓',
                      style: TextStyle(fontSize: 9.4, fontWeight: FontWeight.w800, color: primary),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (_experience.isNotEmpty) ...[
                  _mainRibbon('الخبرة السريرية والمهنية', primary),
                  const SizedBox(height: 8),
                  ..._experience.map((e) => useCards
                      ? Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: primary.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(10),
                            border: Border(right: BorderSide(color: accent, width: 3.5)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${e['title']} (${e['period']})',
                                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: primary)),
                              if ((e['org'] ?? '').toString().isNotEmpty)
                                Text((e['org'] ?? '').toString(), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                              if ((e['details'] ?? '').toString().isNotEmpty)
                                Text((e['details'] ?? '').toString(), style: const TextStyle(fontSize: 10, color: Colors.black54)),
                            ],
                          ),
                        )
                      : timelineItem(
                          (e['title'] ?? '').toString(),
                          (e['org'] ?? '').toString(),
                          (e['period'] ?? '').toString(),
                          (e['details'] ?? '').toString(),
                        )),
                ],
                if (_education.isNotEmpty) ...[
                  _mainRibbon('التعليم والمؤهلات العلمية', primary),
                  const SizedBox(height: 8),
                  ..._education.map((e) => timelineItem(
                        (e['degree'] ?? '').toString(),
                        (e['institution'] ?? '').toString(),
                        (e['year'] ?? '').toString(),
                        '',
                      )),
                ],
                if (_includeLamhahCerts && _lamhahCerts.isNotEmpty) ...[
                  _mainRibbon('شهادات أكاديمية لمحة الموثّقة', primary),
                  const SizedBox(height: 6),
                  ..._lamhahCerts.map((c) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('✓ ${c['title']} (${c['code']})',
                            style: TextStyle(fontSize: 10.6, fontWeight: FontWeight.w800, color: primary)),
                      )),
                ],
                if (_licenses.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _mainRibbon('التراخيص والاعتمادات', primary),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: _licenses
                        .map((l) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: accent.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: accent),
                              ),
                              child: Text(l, style: const TextStyle(fontSize: 9.8, fontWeight: FontWeight.w800)),
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        );

    // 21 COMPLETELY DISTINCT LUXURY STRUCTURAL LAYOUTS!
    const luxury15 = {
      'obsidian_gold',
      'emerald_palace',
      'burgundy_diplomat',
      'sapphire_prism',
      'platinum_minimal',
      'rose_velvet',
      'amber_imperial',
      'teal_aurora',
      'indigo_horizon',
      'crimson_consultant',
      'slate_nordic',
      'violet_prestige',
      'bronze_heritage',
      'ocean_vanguard',
      'ivory_crown',
    };
    Widget sheetBody;
    if (luxury15.contains(slug)) {
      final isDarkHero = const {
        'obsidian_gold',
        'emerald_palace',
        'burgundy_diplomat',
        'sapphire_prism',
        'amber_imperial',
        'teal_aurora',
        'indigo_horizon',
        'crimson_consultant',
        'violet_prestige',
        'ocean_vanguard',
      }.contains(slug);
      final isWarmPaper = const {'bronze_heritage', 'ivory_crown', 'amber_imperial'}.contains(slug);
      final isSoftPastel = const {'rose_velvet', 'teal_aurora', 'violet_prestige'}.contains(slug);
      final isCenteredCrest = const {'ivory_crown', 'obsidian_gold', 'bronze_heritage', 'platinum_minimal'}.contains(slug);
      final isTwoColCards = const {
        'emerald_palace',
        'sapphire_prism',
        'indigo_horizon',
        'slate_nordic',
        'ocean_vanguard',
        'crimson_consultant',
      }.contains(slug);

      final pageBg = isWarmPaper
          ? const Color(0xFFFFFCF5)
          : isSoftPastel
              ? accent.withOpacity(0.03)
              : Colors.white;

      final contactItems = [
        if (_phoneCtrl.text.trim().isNotEmpty) '📞 ${_phoneCtrl.text.trim()}',
        if (_emailCtrl.text.trim().isNotEmpty) '✉️ ${_emailCtrl.text.trim()}',
        if (_cityCtrl.text.trim().isNotEmpty) '📍 ${_cityCtrl.text.trim()}',
      ];

      Widget luxurySummaryBox() => summary.isEmpty
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _previewSecHeader('نبذة مختصرة', primary, accent),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [primary.withOpacity(0.05), accent.withOpacity(0.05)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border(
                      right: BorderSide(color: accent, width: 4),
                      top: BorderSide(color: primary.withOpacity(0.1)),
                      left: BorderSide(color: primary.withOpacity(0.1)),
                      bottom: BorderSide(color: primary.withOpacity(0.1)),
                    ),
                  ),
                  child: Text(
                    summary,
                    style: const TextStyle(
                      fontSize: 11.4,
                      height: 1.65,
                      color: Color(0xFF1F2937),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
              ],
            );

      Widget luxurySkillsBlock() => _skills.isEmpty
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _previewSecHeader('المهارات السريرية', primary, accent),
                if (slug == 'rose_velvet' || slug == 'teal_aurora' || slug == 'indigo_horizon')
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _skills
                        .map((s) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: primary.withOpacity(0.07),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: accent.withOpacity(0.45)),
                              ),
                              child: Text(s, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: primary)),
                            ))
                        .toList(),
                  )
                else
                  ..._skills.map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 4.5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 6.5,
                              height: 6.5,
                              margin: const EdgeInsets.only(top: 5, left: 8),
                              decoration: BoxDecoration(
                                color: accent,
                                shape: slug == 'platinum_minimal' || slug == 'slate_nordic'
                                    ? BoxShape.rectangle
                                    : BoxShape.circle,
                              ),
                            ),
                            Expanded(
                              child: Text(s, style: const TextStyle(fontSize: 11.2, height: 1.4, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      )),
              ],
            );

      Widget luxuryLanguagesBlock() => _languages.isEmpty
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _previewSecHeader('اللغات', primary, accent),
                ..._languages.map((l) => skillBar(l, _parseLangRatio(l))),
              ],
            );

      Widget heroHeader;
      if (isDarkHero) {
        heroHeader = Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primary, Color.lerp(primary, accent, 0.25) ?? primary],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            border: Border(bottom: BorderSide(color: accent, width: 3.5)),
          ),
          child: isCenteredCrest
              ? Column(
                  children: [
                    if (_avatarUrl.isNotEmpty) ...[avatarCircle(size: 70), const SizedBox(height: 8)],
                    Text(name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.22),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: accent.withOpacity(0.7)),
                      ),
                      child: Text(headline, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: accent)),
                    ),
                    if (contactItems.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        children: contactItems
                            .map((c) => Text(c, style: const TextStyle(color: Colors.white70, fontSize: 10)))
                            .toList(),
                      ),
                    ],
                  ],
                )
              : Row(
                  children: [
                    if (_avatarUrl.isNotEmpty) ...[avatarCircle(size: 66), const SizedBox(width: 14)],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white)),
                          const SizedBox(height: 2),
                          Text(headline, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: accent)),
                          if (contactItems.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 10,
                              runSpacing: 3,
                              children: contactItems
                                  .map((c) => Text(c, style: const TextStyle(color: Colors.white70, fontSize: 9.8)))
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
        );
      } else {
        heroHeader = Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
          decoration: BoxDecoration(
            color: primary.withOpacity(0.045),
            border: Border(
              top: BorderSide(color: primary, width: 5),
              bottom: BorderSide(color: accent.withOpacity(0.6), width: 1.5),
            ),
          ),
          child: Column(
            children: [
              if (_avatarUrl.isNotEmpty) ...[avatarCircle(size: 68), const SizedBox(height: 8)],
              Text(name,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: primary)),
              const SizedBox(height: 3),
              Text(headline,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w800, color: accent)),
              if (contactItems.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  alignment: WrapAlignment.center,
                  children: contactItems
                      .map((c) => Text(c, style: const TextStyle(color: Colors.black54, fontSize: 10)))
                      .toList(),
                ),
              ],
            ],
          ),
        );
      }

      sheetBody = Container(
        color: pageBg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heroHeader,
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  luxurySummaryBox(),
                  if (isTwoColCards)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_experience.isNotEmpty) ...[
                                _previewSecHeader('الخبرات السريرية والعملية', primary, accent),
                                ..._experience
                                    .map((e) => timelineItem('${e['title']}', '${e['org']}', '${e['period']}', '${e['details']}')),
                              ],
                              if (_education.isNotEmpty) ...[
                                _previewSecHeader('التعليم والمؤهلات العلمية', primary, accent),
                                ..._education.map((e) => Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Text('• ${e['degree']} — ${e['institution']} (${e['year']})',
                                          style: const TextStyle(fontSize: 11.2, fontWeight: FontWeight.w700)),
                                    )),
                              ],
                              if (_includeLamhahCerts && _lamhahCerts.isNotEmpty) ...[
                                _previewSecHeader('الشهادات الموثّقة', primary, accent),
                                ..._lamhahCerts.take(4).map((c) => Padding(
                                      padding: const EdgeInsets.only(bottom: 3),
                                      child: Text('✓ ${c['course_title']} (${c['certificate_code'] ?? ''})',
                                          style: TextStyle(fontSize: 10.8, fontWeight: FontWeight.w700, color: primary)),
                                    )),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          flex: 4,
                          child: Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: primary.withOpacity(0.03),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: primary.withOpacity(0.1)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                luxurySkillsBlock(),
                                luxuryLanguagesBlock(),
                                if (_includeLamhahCerts && _lamhahCerts.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  qrBox(),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    if (_experience.isNotEmpty) ...[
                      _previewSecHeader('الخبرات السريرية والعملية', primary, accent),
                      ..._experience
                          .map((e) => timelineItem('${e['title']}', '${e['org']}', '${e['period']}', '${e['details']}')),
                    ],
                    if (_education.isNotEmpty) ...[
                      _previewSecHeader('التعليم والمؤهلات العلمية', primary, accent),
                      ..._education.map((e) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('• ${e['degree']} — ${e['institution']} (${e['year']})',
                                style: const TextStyle(fontSize: 11.4, fontWeight: FontWeight.w700)),
                          )),
                    ],
                    luxurySkillsBlock(),
                    luxuryLanguagesBlock(),
                    if (_includeLamhahCerts && _lamhahCerts.isNotEmpty) ...[
                      _previewSecHeader('الشهادات الموثّقة', primary, accent),
                      ..._lamhahCerts.take(4).map((c) => Text('✓ ${c['course_title']} (${c['certificate_code'] ?? ''})',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: primary))),
                      const SizedBox(height: 10),
                      qrBox(),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    } else if (slug == 'ats_classic') {
      // 1) Classic Centered Academic ATS (Single Column, Clean Rules)
      sheetBody = Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  if (_avatarUrl.isNotEmpty) ...[avatarCircle(size: 62), const SizedBox(height: 8)],
                  Text(name, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: primary)),
                  Text(headline, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accent)),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (_phoneCtrl.text.trim().isNotEmpty) _phoneCtrl.text.trim(),
                      if (_emailCtrl.text.trim().isNotEmpty) _emailCtrl.text.trim(),
                      if (_cityCtrl.text.trim().isNotEmpty) _cityCtrl.text.trim(),
                    ].join('  |  '),
                    style: const TextStyle(fontSize: 10.5, color: Colors.black54),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            Divider(height: 20, thickness: 1.5, color: primary),
            if (summary.isNotEmpty) ...[
              _previewSecHeader('نبذة مختصرة', primary, accent),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.035),
                  borderRadius: BorderRadius.circular(8),
                  border: Border(
                    right: BorderSide(color: accent, width: 3.5),
                    top: BorderSide(color: primary.withOpacity(0.08)),
                    left: BorderSide(color: primary.withOpacity(0.08)),
                    bottom: BorderSide(color: primary.withOpacity(0.08)),
                  ),
                ),
                child: Text(
                  summary,
                  style: const TextStyle(
                    fontSize: 11.8,
                    height: 1.65,
                    color: Color(0xFF1F2937),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
            if (_experience.isNotEmpty) ...[
              _previewSecHeader('الخبرات السريرية والعملية', primary, accent),
              ..._experience.map((e) => timelineItem('${e['title']}', '${e['org']}', '${e['period']}', '${e['details']}')),
            ],
            if (_education.isNotEmpty) ...[
              _previewSecHeader('التعليم والمؤهلات العلمية', primary, accent),
              ..._education.map((e) => Text('• ${e['degree']} — ${e['institution']} (${e['year']})',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700))),
            ],
            if (_skills.isNotEmpty) ...[
              _previewSecHeader('المهارات السريرية', primary, accent),
              ..._skills.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(top: 6, left: 8),
                          decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                        ),
                        Expanded(child: Text(s, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, height: 1.4))),
                      ],
                    ),
                  )),
            ],
            if (_languages.isNotEmpty) ...[
              _previewSecHeader('اللغات', primary, accent),
              Text(_languages.join(' • '), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            ],
          ],
        ),
      );
    } else if (slug == 'modern_clinical') {
      // 2) Full Top Banner + Overlapping Avatar + 2-Card Grid
      sheetBody = Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [primary, accent], begin: Alignment.topRight, end: Alignment.bottomLeft),
            ),
            child: Row(
              children: [
                avatarCircle(size: 68),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                      Text(headline, style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w700)),
                      if (_cityCtrl.text.trim().isNotEmpty)
                        Text('📍 ${_cityCtrl.text.trim()}', style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
                    ],
                  ),
                ),
                qrBox(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (summary.isNotEmpty) ...[
                  _previewSecHeader('نبذة مهنية', primary, accent),
                  Text(summary, style: const TextStyle(fontSize: 11.5, height: 1.5)),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_skills.isNotEmpty)
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: primary.withOpacity(0.06), borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('المهارات', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: primary)),
                              const SizedBox(height: 6),
                              ..._skills.take(4).map((s) => skillBar(s, 0.88)),
                            ],
                          ),
                        ),
                      ),
                    if (_skills.isNotEmpty && _languages.isNotEmpty) const SizedBox(width: 8),
                    if (_languages.isNotEmpty)
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: accent.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('اللغات', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: primary)),
                              const SizedBox(height: 6),
                              ..._languages.map((l) => skillBar(l, _parseLangRatio(l))),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                if (_experience.isNotEmpty) ...[
                  _previewSecHeader('الخبرات السريرية', primary, accent),
                  ..._experience.map((e) => timelineItem('${e['title']}', '${e['org']}', '${e['period']}', '${e['details']}')),
                ],
                if (_education.isNotEmpty) ...[
                  _previewSecHeader('المؤهلات العلمية', primary, accent),
                  ..._education.map((e) => timelineItem('${e['degree']}', '${e['institution']}', '${e['year']}', '')),
                ],
              ],
            ),
          ),
        ],
      );
    } else if (slug == 'european_med') {
      // 3) Diagonal Geometric Header + Asymmetric 2-Column Split (like Reference #1 & #2)
      sheetBody = Column(
        children: [
          Stack(
            children: [
              Container(
                height: 116,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [primary, accent.withOpacity(0.9)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('السيرة الذاتية الطبية', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 10, fontWeight: FontWeight.w700)),
                            Text(name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                            Text(headline, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      avatarCircle(size: 78),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (summary.isNotEmpty) ...[
                          _previewSecHeader('نبذة مختصرة', primary, accent),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                            decoration: BoxDecoration(
                              color: primary.withOpacity(0.035),
                              borderRadius: BorderRadius.circular(8),
                              border: Border(
                                right: BorderSide(color: accent, width: 3),
                                top: BorderSide(color: primary.withOpacity(0.08)),
                                left: BorderSide(color: primary.withOpacity(0.08)),
                                bottom: BorderSide(color: primary.withOpacity(0.08)),
                              ),
                            ),
                            child: Text(
                              summary,
                              style: const TextStyle(
                                fontSize: 10.8,
                                height: 1.55,
                                color: Color(0xFF1F2937),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                        if (_skills.isNotEmpty) ...[
                          _previewSecHeader('المهارات', primary, accent),
                          ..._skills.take(5).map((s) => skillBar(s, 0.85)),
                        ],
                        if (_languages.isNotEmpty) ...[
                          _previewSecHeader('اللغات', primary, accent),
                          ..._languages.map((l) => Text('◆ $l', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700))),
                        ],
                        const SizedBox(height: 10),
                        qrBox(),
                      ],
                    ),
                  ),
                  VerticalDivider(width: 18, thickness: 1.2, color: primary.withOpacity(0.25)),
                  Expanded(
                    flex: 6,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_experience.isNotEmpty) ...[
                          _previewSecHeader('الخبرات العملية', primary, accent),
                          ..._experience.map((e) => timelineItem('${e['title']}', '${e['org']}', '${e['period']}', '${e['details']}')),
                        ],
                        if (_education.isNotEmpty) ...[
                          _previewSecHeader('التحصيل العلمي', primary, accent),
                          ..._education.map((e) => timelineItem('${e['degree']}', '${e['institution']}', '${e['year']}', '')),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    } else if (slug == 'executive_cyan') {
      // 4) LEFT-Side Colored Sidebar + Glassy Experience Cards
      sheetBody = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            buildMainColumn(useCards: true),
            buildSidebarColumn(),
          ],
        ),
      );
    } else if (slug == 'academic_gold') {
      // 5) Royal Double-Gold Framed Academic Certificate CV
      sheetBody = Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: accent, width: 2.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Row(
              children: [
                avatarCircle(size: 66),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: primary)),
                      Text(headline, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accent)),
                      Text(_roleBadge, style: const TextStyle(fontSize: 10.5, color: Colors.black54)),
                    ],
                  ),
                ),
                qrBox(),
              ],
            ),
            Divider(height: 18, thickness: 2, color: accent),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_experience.isNotEmpty) ...[
                          _previewSecHeader('السجل الأكاديمي والتدريبي', primary, accent),
                          ..._experience.map((e) => timelineItem('${e['title']}', '${e['org']}', '${e['period']}', '${e['details']}')),
                        ],
                        if (_education.isNotEmpty) ...[
                          _previewSecHeader('المؤهلات العلمية', primary, accent),
                          ..._education.map((e) => timelineItem('${e['degree']}', '${e['institution']}', '${e['year']}', '')),
                        ],
                      ],
                    ),
                  ),
                  VerticalDivider(width: 16, thickness: 1.5, color: accent.withOpacity(0.5)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (summary.isNotEmpty) ...[
                          _previewSecHeader('النبذة الأكاديمية', primary, accent),
                          Text(summary, style: const TextStyle(fontSize: 10.8, height: 1.45)),
                        ],
                        if (_skills.isNotEmpty) ...[
                          _previewSecHeader('الكفاءات والمهارات', primary, accent),
                          ..._skills.map((s) => skillBar(s, 0.9)),
                        ],
                        if (_languages.isNotEmpty) ...[
                          _previewSecHeader('اللغات', primary, accent),
                          ..._languages.map((l) => Text('★ $l', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700))),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      // 6) Royal Navy: RIGHT-Side Luxury Colored Sidebar + Ribbon Headers + Timeline
      sheetBody = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            buildSidebarColumn(),
            buildMainColumn(),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: primary.withOpacity(0.35), width: 1.5),
        boxShadow: [BoxShadow(color: primary.withOpacity(0.14), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      clipBehavior: Clip.antiAlias,
      child: sheetBody,
    );
  }

  Widget _sidebarRibbon(String title, Color accent) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.22),
          border: Border(right: BorderSide(color: accent, width: 3)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900)),
      );

  Widget _mainRibbon(String title, Color primary) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
        decoration: BoxDecoration(
          color: primary,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w900)),
      );

  Widget _previewSecHeader(String title, Color primary, Color accent) => Container(
        margin: const EdgeInsets.only(top: 12, bottom: 6),
        padding: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: accent, width: 1.6))),
        child: Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: primary)),
      );

  Widget _editorCard(String title, List<Widget> children) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: LamhahColors.navy)),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      );

  void _openLuxuryCvPreviewPopup(Map<String, dynamic> template, Color primary, Color accent) {
    final isPaid = template['is_paid'] == true;
    final priceYer = int.tryParse('${template['price_yer'] ?? 500}') ?? 500;
    final tplId = template['id'].toString();
    final hasApproved = _approvedOrderFor(tplId) != null;
    final hasPending = _pendingOrderFor(tplId) != null;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 620,
            maxHeight: MediaQuery.of(dialogCtx).size.height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Luxury Popup Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [primary, Color.lerp(primary, accent, 0.2) ?? primary],
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: accent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (template['name'] ?? 'معاينة القالب').toString(),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            isPaid ? (hasApproved ? 'مفتوح للتنزيل ✓' : '$priceYer ريال • تنزيل معتمد 👑') : 'قالب مجاني ✓',
                            style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                      tooltip: 'إغلاق',
                    ),
                  ],
                ),
              ),
              // Scrollable Live Luxury CV Preview
              Flexible(
                child: Container(
                  color: const Color(0xFFF3F4F6),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: primary.withOpacity(0.25), width: 1.4),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 16, offset: const Offset(0, 6)),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _buildLuxuryLiveCvSheet(template, primary, accent),
                    ),
                  ),
                ),
              ),
              // Bottom Action Bar
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _exportingPdf
                            ? null
                            : () {
                                Navigator.of(dialogCtx).pop();
                                if (isPaid && !hasApproved && !hasPending) {
                                  _openPaidTemplateOrderDialog(template);
                                } else if (!isPaid || hasApproved) {
                                  _exportCvPdf();
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: (isPaid && hasPending) ? Colors.amber.shade800 : primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: Icon(
                          isPaid && !hasApproved
                              ? (hasPending ? Icons.hourglass_top_rounded : Icons.lock_open_rounded)
                              : Icons.picture_as_pdf_rounded,
                          size: 19,
                        ),
                        label: Text(
                          isPaid && !hasApproved
                              ? (hasPending
                                  ? 'طلبك قيد مراجعة الإدارة ⏳'
                                  : 'طلب فتح هذا القالب ($priceYer ريال) 👑')
                              : 'تنزيل السيرة الذاتية PDF فوراً',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTemplatesAndPdfTab() {
    final selected = _selectedTemplate;
    final selPrimary = _parseHexColor((selected?['primary_color'] ?? '#0B1D3A').toString());
    final selAccent = _parseHexColor((selected?['accent_color'] ?? '#D4AF37').toString());
    final selIsPaid = selected?['is_paid'] == true;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('اختر قالب سيرتك الذاتية (المجاني والمدفوع VIP)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: LamhahColors.navy)),
        const SizedBox(height: 10),
        ..._templates.map((t) {
          final isSel = t['id'].toString() == _selectedTemplateId;
          final isPaid = t['is_paid'] == true;
          final isFeat = t['is_featured'] == true;
          final primary = _parseHexColor((t['primary_color'] ?? '#0B1D3A').toString());
          final accent = _parseHexColor((t['accent_color'] ?? '#D4AF37').toString());

          return GestureDetector(
            onTap: () {
              setState(() => _selectedTemplateId = t['id'].toString());
              _openLuxuryCvPreviewPopup(t, primary, accent);
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isSel ? primary : Colors.black12, width: isSel ? 2.4 : 1.0),
                boxShadow: isSel
                    ? [BoxShadow(color: primary.withOpacity(0.18), blurRadius: 12, offset: const Offset(0, 4))]
                    : null,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 60,
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: accent, width: 2),
                    ),
                    child: Icon(Icons.description_rounded, color: accent, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text((t['name'] ?? '').toString(),
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: LamhahColors.navy)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isPaid ? const Color(0xFFFEF3C7) : const Color(0xFFD1FAE5),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                isPaid ? '${t['price_yer'] ?? 500} ريال 👑' : 'مجاني ✓',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: isPaid ? const Color(0xFF92400E) : const Color(0xFF065F46),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text((t['subtitle'] ?? '').toString(), style: const TextStyle(fontSize: 12, color: Colors.black54)),
                        if (isFeat)
                          const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: Text('⭐ قالب مميّز وأكثر اختياراً', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFB7791F))),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),

        if (selected != null) ...[
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: LamhahColors.gold, size: 18),
              SizedBox(width: 6),
              Text('معاينة حية فاخرة للسيرة الذاتية (A4):',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: LamhahColors.navy)),
            ],
          ),
          const SizedBox(height: 10),
          RepaintBoundary(
            key: _cvPreviewKey,
            child: _buildLuxuryLiveCvSheet(selected, selPrimary, selAccent),
          ),
          const SizedBox(height: 16),
          Builder(builder: (ctx) {
            final tplId = selected['id'].toString();
            final priceYer = selected['price_yer'] ?? 500;
            final approvedOrder = _approvedUnusedOrderForTemplate(tplId);
            final latestOrder = _latestOrderForTemplate(tplId);
            final isPending = selIsPaid && !_hasPaidAccess && approvedOrder == null && latestOrder != null && latestOrder['status'] == 'pending';
            final canDownloadNow = !selIsPaid || _hasPaidAccess || approvedOrder != null;

            return SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _exportingPdf ? null : _downloadPdf,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPending
                      ? const Color(0xFFB7791F)
                      : (approvedOrder != null ? const Color(0xFF065F46) : (canDownloadNow ? LamhahColors.navy : const Color(0xFF92400E))),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: Icon(
                  isPending
                      ? Icons.hourglass_top_rounded
                      : (canDownloadNow ? Icons.picture_as_pdf_rounded : Icons.receipt_long_rounded),
                  color: LamhahColors.gold,
                ),
                label: Text(
                  _exportingPdf
                      ? 'جاري تجهيز ملف PDF عالي الجودة...'
                      : isPending
                          ? '⏳ طلبك قيد المراجعة من الإدارة ($priceYer ريال)'
                          : approvedOrder != null
                              ? '✓ تمت الموافقة — تنزيل السيرة الذاتية PDF (تنزيل واحد متاح)'
                              : canDownloadNow
                                  ? 'تنزيل السيرة الذاتية PDF مجاناً (A4 + QR موثّق) ✓'
                                  : 'شراء وتنزيل هذا القالب ($priceYer ريال) — رفع الإيصال 👑',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

/// ═══════════════════════════════════════════════════════════════════════════
/// ADMIN: FULL CONTROL OVER CV TEMPLATES & VERIFIED MEDICAL PORTFOLIOS
/// ═══════════════════════════════════════════════════════════════════════════
class AdminCvTemplatesAndPortfoliosPage extends StatefulWidget {
  const AdminCvTemplatesAndPortfoliosPage({super.key});

  @override
  State<AdminCvTemplatesAndPortfoliosPage> createState() => _AdminCvTemplatesAndPortfoliosPageState();
}

class _AdminCvTemplatesAndPortfoliosPageState extends State<AdminCvTemplatesAndPortfoliosPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool _loading = true;
  List<Map<String, dynamic>> _templates = [];
  List<Map<String, dynamic>> _profiles = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final res = await Future.wait<dynamic>([
        supabase.from('cv_templates').select().order('sort_order', ascending: true),
        supabase.from('professional_profiles').select().order('updated_at', ascending: false).limit(100),
      ]);
      if (!mounted) return;
      setState(() {
        _templates = (res[0] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _profiles = (res[1] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showMessage(context, 'تعذر التحميل: $e', isError: true);
      }
    }
  }

  Future<void> _openTemplateEditor([Map<String, dynamic>? existing]) async {
    final nameCtrl = TextEditingController(text: (existing?['name'] ?? '').toString());
    final subCtrl = TextEditingController(text: (existing?['subtitle'] ?? '').toString());
    final catCtrl = TextEditingController(text: (existing?['category'] ?? 'طبي').toString());
    final primaryCtrl = TextEditingController(text: (existing?['primary_color'] ?? '#0B1D3A').toString());
    final accentCtrl = TextEditingController(text: (existing?['accent_color'] ?? '#D4AF37').toString());
    final priceCtrl = TextEditingController(text: (existing?['price_usd'] ?? '5').toString());
    String layoutStyle = (existing?['layout_style'] ?? 'royal_navy').toString();
    bool isPaid = existing?['is_paid'] == true;
    bool isFeatured = existing?['is_featured'] == true;
    bool isActive = existing?['is_active'] != false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(existing == null ? 'إضافة قالب سيرة ذاتية جديد' : 'تعديل القالب'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم القالب')),
                  TextField(controller: subCtrl, decoration: const InputDecoration(labelText: 'وصف مختصر')),
                  TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'التصنيف (طبي / تمريضي / صيدلاني / أكاديمي)')),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: layoutStyle,
                    decoration: const InputDecoration(labelText: 'نمط التصميم'),
                    items: const [
                      DropdownMenuItem(value: 'royal_navy', child: Text('الملكي الكحلي والذهبي')),
                      DropdownMenuItem(value: 'ats_classic', child: Text('الكلاسيكي ATS')),
                      DropdownMenuItem(value: 'modern_clinical', child: Text('السريري الحديث')),
                      DropdownMenuItem(value: 'european_med', child: Text('الأوروبي الطبي')),
                      DropdownMenuItem(value: 'executive_cyan', child: Text('التنفيذي السايان')),
                      DropdownMenuItem(value: 'academic_gold', child: Text('الأكاديمي للمدربين')),
                    ],
                    onChanged: (v) => setDlg(() => layoutStyle = v ?? 'royal_navy'),
                  ),
                  TextField(controller: primaryCtrl, decoration: const InputDecoration(labelText: 'اللون الأساسي Hex (مثلاً #0B1D3A)')),
                  TextField(controller: accentCtrl, decoration: const InputDecoration(labelText: 'اللون الثانوي Hex (مثلاً #D4AF37)')),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('قالب مدفوع VIP (للمشتركين فقط)'),
                    value: isPaid,
                    onChanged: (v) => setDlg(() => isPaid = v),
                  ),
                  if (isPaid)
                    TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر المرجعي (USD)')),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('قالب مميّز ⭐'),
                    value: isFeatured,
                    onChanged: (v) => setDlg(() => isFeatured = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('مفعّل وظاهر للمستخدمين'),
                    value: isActive,
                    onChanged: (v) => setDlg(() => isActive = v),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              ElevatedButton(
                onPressed: () async {
                  final payload = {
                    'name': nameCtrl.text.trim(),
                    'subtitle': subCtrl.text.trim(),
                    'category': catCtrl.text.trim(),
                    'layout_style': layoutStyle,
                    'primary_color': primaryCtrl.text.trim(),
                    'accent_color': accentCtrl.text.trim(),
                    'is_paid': isPaid,
                    'price_usd': double.tryParse(priceCtrl.text.trim()) ?? 0,
                    'is_featured': isFeatured,
                    'is_active': isActive,
                    'updated_at': DateTime.now().toUtc().toIso8601String(),
                  };
                  if (existing == null) {
                    await supabase.from('cv_templates').insert(payload);
                  } else {
                    await supabase.from('cv_templates').update(payload).eq('id', existing['id']);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                },
                child: const Text('حفظ القالب'),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == true) _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
          title: const Text('إدارة القوالب والملفات المهنية الموثّقة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          bottom: TabBar(
            controller: _tabCtrl,
            indicatorColor: LamhahColors.gold,
            labelColor: LamhahColors.gold,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(icon: const Icon(Icons.style_rounded), text: 'القوالب (${_templates.length})'),
              Tab(icon: const Icon(Icons.verified_user_rounded), text: 'الملفات المهنية (${_profiles.length})'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: LamhahColors.navy,
          foregroundColor: LamhahColors.gold,
          onPressed: () => _openTemplateEditor(),
          icon: const Icon(Icons.add),
          label: const Text('إضافة قالب جديد', style: TextStyle(fontWeight: FontWeight.w900)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabCtrl,
                children: [
                  ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _templates.length,
                    itemBuilder: (_, i) {
                      final t = _templates[i];
                      final isPaid = t['is_paid'] == true;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _parseHexColor((t['primary_color'] ?? '#0B1D3A').toString()),
                            child: Icon(Icons.description_rounded, color: _parseHexColor((t['accent_color'] ?? '#D4AF37').toString())),
                          ),
                          title: Text((t['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
                          subtitle: Text('${t['category']} • ${isPaid ? "مدفوع VIP" : "مجاني"}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_rounded, color: LamhahColors.navy),
                                onPressed: () => _openTemplateEditor(t),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () async {
                                  await supabase.from('cv_templates').delete().eq('id', t['id']);
                                  _loadAll();
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _profiles.length,
                    itemBuilder: (_, i) {
                      final p = _profiles[i];
                      final verified = p['is_verified_by_admin'] == true;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        child: ListTile(
                          leading: Icon(
                            verified ? Icons.verified_rounded : Icons.person_outline_rounded,
                            color: verified ? const Color(0xFF059669) : Colors.grey,
                          ),
                          title: Text((p['full_name'] ?? 'بدون اسم').toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
                          subtitle: Text('${p['role_badge']} • ${p['specialty'] ?? ''}'),
                          trailing: ElevatedButton(
                            onPressed: () async {
                              await supabase
                                  .from('professional_profiles')
                                  .update({'is_verified_by_admin': !verified})
                                  .eq('id', p['id']);
                              _loadAll();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: verified ? Colors.grey.shade200 : const Color(0xFF059669),
                              foregroundColor: verified ? Colors.black87 : Colors.white,
                            ),
                            child: Text(verified ? 'إلغاء التوثيق' : 'توثيق رسمي ✓'),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
      ),
    );
  }
}
