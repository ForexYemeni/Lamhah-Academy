import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr/qr.dart';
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

Future<Uint8List> _buildMedicalCvPdf({
  required Map<String, dynamic> profile,
  required Map<String, dynamic> template,
  required List<Map<String, dynamic>> lamhahCerts,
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

  pw.Widget secTitle(String title) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 12, bottom: 6),
      padding: const pw.EdgeInsets.only(bottom: 3),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: accent, width: 1.5)),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          font: cairo,
          fontSize: 13,
          fontWeight: pw.FontWeight.bold,
          color: primary,
        ),
      ),
    );
  }

  doc.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: cairo, bold: cairo),
      ),
      build: (ctx) => [
        // Header Banner
        pw.Container(
          padding: const pw.EdgeInsets.all(18),
          decoration: pw.BoxDecoration(
            color: style == 'ats_classic' ? PdfColors.grey100 : primary,
            borderRadius: pw.BorderRadius.circular(10),
            border: style == 'ats_classic'
                ? pw.Border.all(color: primary, width: 1.2)
                : null,
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      fullName.isEmpty ? 'السيرة الذاتية الطبية' : fullName,
                      style: pw.TextStyle(
                        font: cairo,
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: style == 'ats_classic' ? primary : PdfColors.white,
                      ),
                    ),
                    if (headline.isNotEmpty)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 3),
                        child: pw.Text(
                          headline,
                          style: pw.TextStyle(
                            font: cairo,
                            fontSize: 12,
                            color: style == 'ats_classic' ? PdfColors.grey800 : accent,
                          ),
                        ),
                      ),
                    pw.SizedBox(height: 6),
                    pw.Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        if (specialty.isNotEmpty)
                          pw.Text(
                            'التخصص: $specialty',
                            style: pw.TextStyle(
                              font: cairo,
                              fontSize: 9.5,
                              color: style == 'ats_classic' ? PdfColors.grey800 : PdfColors.white,
                            ),
                          ),
                        if (city.isNotEmpty)
                          pw.Text(
                            'الموقع: $city',
                            style: pw.TextStyle(
                              font: cairo,
                              fontSize: 9.5,
                              color: style == 'ats_classic' ? PdfColors.grey800 : PdfColors.white,
                            ),
                          ),
                        if (phone.isNotEmpty)
                          pw.Text(
                            'الهاتف: $phone',
                            style: pw.TextStyle(
                              font: cairo,
                              fontSize: 9.5,
                              color: style == 'ats_classic' ? PdfColors.grey800 : PdfColors.white,
                            ),
                          ),
                        if (email.isNotEmpty)
                          pw.Text(
                            'البريد: $email',
                            style: pw.TextStyle(
                              font: cairo,
                              fontSize: 9.5,
                              color: style == 'ats_classic' ? PdfColors.grey800 : PdfColors.white,
                            ),
                          ),
                      ],
                    ),
                    pw.SizedBox(height: 6),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: pw.BoxDecoration(
                        color: accent,
                        borderRadius: pw.BorderRadius.circular(99),
                      ),
                      child: pw.Text(
                        isVerified ? '$roleBadge • موثّق رسمياً من أكاديمية لمحة' : '$roleBadge • أكاديمية لمحة الطبية',
                        style: pw.TextStyle(
                          font: cairo,
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 14),
              pw.Container(
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  borderRadius: pw.BorderRadius.circular(8),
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
                    pw.Text(
                      'تحقق فوري',
                      style: pw.TextStyle(font: cairo, fontSize: 7.5, color: PdfColors.grey800),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        if (summary.isNotEmpty) ...[
          secTitle('النبذة المهنية'),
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
                        pw.Text(
                          (e['title'] ?? '').toString(),
                          style: pw.TextStyle(font: cairo, fontSize: 11, fontWeight: pw.FontWeight.bold, color: primary),
                        ),
                        pw.Text(
                          (e['period'] ?? '').toString(),
                          style: pw.TextStyle(font: cairo, fontSize: 9, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                    if ((e['org'] ?? '').toString().isNotEmpty)
                      pw.Text((e['org'] ?? '').toString(), style: pw.TextStyle(font: cairo, fontSize: 9.5, color: PdfColors.grey800)),
                    if ((e['details'] ?? '').toString().isNotEmpty)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 3),
                        child: pw.Text((e['details'] ?? '').toString(), style: pw.TextStyle(font: cairo, fontSize: 9.5)),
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

        if (includeCerts && lamhahCerts.isNotEmpty) ...[
          secTitle('الشهادات والدورات الموثّقة من أكاديمية لمحة الطبية'),
          ...lamhahCerts.map((c) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        '✓ ${(c['title'] ?? 'شهادة معتمدة').toString()}',
                        style: pw.TextStyle(font: cairo, fontSize: 10, color: primary),
                      ),
                    ),
                    if ((c['code'] ?? '').toString().isNotEmpty)
                      pw.Text(
                        'رقم التحقق: ${c['code']}',
                        style: pw.TextStyle(font: cairo, fontSize: 8.5, color: PdfColors.grey700),
                      ),
                  ],
                ),
              )),
        ],

        if (licenses.isNotEmpty) ...[
          secTitle('التراخيص والاعتمادات المهنية'),
          pw.Wrap(
            spacing: 8,
            runSpacing: 5,
            children: licenses
                .map((l) => pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: primary, width: 0.8),
                        borderRadius: pw.BorderRadius.circular(99),
                      ),
                      child: pw.Text(l, style: pw.TextStyle(font: cairo, fontSize: 9)),
                    ))
                .toList(),
          ),
        ],

        if (skills.isNotEmpty) ...[
          secTitle('المهارات السريرية والمهنية'),
          pw.Wrap(
            spacing: 6,
            runSpacing: 5,
            children: skills
                .map((s) => pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.grey200,
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Text(s, style: pw.TextStyle(font: cairo, fontSize: 9)),
                    ))
                .toList(),
          ),
        ],

        if (languages.isNotEmpty) ...[
          secTitle('اللغات'),
          pw.Text(languages.join('  •  '), style: pw.TextStyle(font: cairo, fontSize: 10)),
        ],

        pw.SizedBox(height: 16),
        pw.Divider(color: PdfColors.grey300),
        pw.Center(
          child: pw.Text(
            'تم إنشاء هذه السيرة الذاتية عبر أكاديمية لمحة الطبية — Lamhah Academy ($verifyUrl)',
            style: pw.TextStyle(font: cairo, fontSize: 8, color: PdfColors.grey600),
          ),
        ),
      ],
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
  List<String> _languages = ['العربية (اللغة الأم)', 'الإنجليزية (طبي سريري)'];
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

      if (!mounted) return;
      setState(() {
        _templates = templates;
        _lamhahCerts = certs;
        _hasPaidAccess = alt.grantsFullAccess || feat.hasActivePdfSub || feat.hasActiveDrugSub || feat.isAdmin;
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

  Future<void> _downloadPdf() async {
    final tpl = _selectedTemplate;
    if (tpl == null) return;
    final isPaid = tpl['is_paid'] == true;
    if (isPaid && !_hasPaidAccess) {
      _showSubscriptionRequiredDialog(tpl);
      return;
    }

    setState(() => _exportingPdf = true);
    try {
      await _saveProfile();
      final bytes = await _buildMedicalCvPdf(
        profile: _currentProfileMap(),
        template: tpl,
        lamhahCerts: _lamhahCerts,
      );
      final safeName = (_nameCtrl.text.trim().isEmpty ? 'lamhah-medical-cv' : _nameCtrl.text.trim())
          .replaceAll(RegExp(r'[^\w\u0600-\u06FF]+'), '-');
      await webDownloadBytes(bytes, '$safeName-CV.pdf');
      if (mounted) showMessage(context, '✅ تم توليد وتنزيل سيرتك الذاتية PDF بنجاح!');
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر توليد PDF: $e', isError: true);
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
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
            onPressed: () => _addSimpleChipDialog('إضافة مهارة سريرية', 'مثلاً: قراءة تخطيط القلب ECG / إنعاش قلبي CPR', _skills),
            icon: const Icon(Icons.add),
            label: const Text('إضافة مهارة'),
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

  Widget _buildLuxuryLiveCvSheet(Map<String, dynamic> template, Color primary, Color accent) {
    final slug = (template['slug'] ?? '').toString();
    final isTwoCol = slug != 'ats_classic';
    final name = _nameCtrl.text.trim().isEmpty ? 'الاسم الكامل' : _nameCtrl.text.trim();
    final headline = _headlineCtrl.text.trim().isEmpty ? 'ممارس طبي محترف' : _headlineCtrl.text.trim();
    final summary = _summaryCtrl.text.trim().isEmpty
        ? 'ممارس صحي متميز يسعى لتقديم أعلى معايير الرعاية السريرية والتطوير المهني المستمر.'
        : _summaryCtrl.text.trim();
    final previewSkills = _skills.isNotEmpty ? _skills : ['العناية السريرية', 'إدارة الطوارئ', 'التواصل مع المرضى'];
    final previewLangs = _languages.isNotEmpty ? _languages : ['العربية (اللغة الأم)', 'الإنجليزية (متقدم)'];

    Widget avatarCircle() => Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: accent, width: 3),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Center(
            child: Icon(Icons.medical_services_rounded, color: primary, size: 34),
          ),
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
                  Container(width: 1.6, height: 36, color: primary.withOpacity(0.25)),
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
                          child: Text(title, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.2, color: primary)),
                        ),
                        if (period.isNotEmpty)
                          Text(period, style: const TextStyle(fontSize: 9.8, color: Colors.black54, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 10.8, fontWeight: FontWeight.w700, color: Colors.black87)),
                    if (details.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(details, style: const TextStyle(fontSize: 10.2, color: Colors.black54, height: 1.35)),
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
                      fontSize: 10.5, fontWeight: FontWeight.w800, color: light ? Colors.white : Colors.black87)),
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

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: primary.withOpacity(0.35), width: 1.5),
        boxShadow: [BoxShadow(color: primary.withOpacity(0.14), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      clipBehavior: Clip.antiAlias,
      child: isTwoCol
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // RIGHT/START LUXURY COLORED SIDEBAR (like reference #3 & #1)
                  Container(
                    width: 138,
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
                        _sidebarRibbon('نبذة عني', accent),
                        Text(summary,
                            maxLines: 5,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 9.8, height: 1.45)),
                        const SizedBox(height: 12),
                        _sidebarRibbon('المهارات', accent),
                        ...previewSkills.take(4).toList().asMap().entries.map(
                              (e) => skillBar(e.value, (0.94 - e.key * 0.08).clamp(0.6, 0.95), light: true),
                            ),
                        const SizedBox(height: 10),
                        _sidebarRibbon('اللغات', accent),
                        ...previewLangs.take(3).map((l) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(l,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700)),
                                  ),
                                  Row(
                                    children: List.generate(
                                      4,
                                      (idx) => Container(
                                        width: 6,
                                        height: 6,
                                        margin: const EdgeInsets.only(right: 2),
                                        decoration: BoxDecoration(
                                          color: idx < 3 ? accent : Colors.white24,
                                          borderRadius: BorderRadius.circular(1.5),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )),
                        const SizedBox(height: 10),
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
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                            child: Column(
                              children: [
                                Icon(Icons.qr_code_2_rounded, color: primary, size: 36),
                                const Text('QR موثّق', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // MAIN WHITE COLUMN WITH RIBBON HEADERS & TIMELINE
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: primary)),
                          const SizedBox(height: 2),
                          Text(headline, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accent)),
                          if (_specialtyCtrl.text.trim().isNotEmpty)
                            Text(_specialtyCtrl.text.trim(), style: const TextStyle(fontSize: 10.5, color: Colors.black54)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: primary.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: primary.withOpacity(0.25)),
                            ),
                            child: Text(
                              _isVerifiedByAdmin ? '$_roleBadge • موثّق رسمياً ✓' : '$_roleBadge • أكاديمية لمحة',
                              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: primary),
                            ),
                          ),
                          const SizedBox(height: 12),

                          _mainRibbon('الخبرة السريرية والمهنية', primary),
                          const SizedBox(height: 8),
                          if (_experience.isEmpty)
                            timelineItem('ممارس سريري', 'مستشفى / مركز طبي', '2024 - الآن', 'أضف خبراتك من تبويب «بناء الـ CV» لتظهر هنا تلقائياً.')
                          else
                            ..._experience.map((e) => timelineItem(
                                  (e['title'] ?? '').toString(),
                                  (e['org'] ?? '').toString(),
                                  (e['period'] ?? '').toString(),
                                  (e['details'] ?? '').toString(),
                                )),

                          _mainRibbon('التعليم والمؤهلات العلمية', primary),
                          const SizedBox(height: 8),
                          if (_education.isEmpty)
                            timelineItem('بكالوريوس علوم طبية / تمريض', 'الجامعة الطبية', '2024', '')
                          else
                            ..._education.map((e) => timelineItem(
                                  (e['degree'] ?? '').toString(),
                                  (e['institution'] ?? '').toString(),
                                  (e['year'] ?? '').toString(),
                                  '',
                                )),

                          if (_includeLamhahCerts && _lamhahCerts.isNotEmpty) ...[
                            _mainRibbon('شهادات أكاديمية لمحة الموثّقة', primary),
                            const SizedBox(height: 6),
                            ..._lamhahCerts.map((c) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text('✓ ${c['title']} (${c['code']})',
                                      style: TextStyle(fontSize: 10.8, fontWeight: FontWeight.w800, color: primary)),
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
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: primary)),
                            Text(headline, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: accent)),
                          ],
                        ),
                      ),
                      Icon(Icons.qr_code_2_rounded, color: primary, size: 42),
                    ],
                  ),
                  const Divider(height: 18),
                  _previewSecHeader('الملف الشخصي', primary, accent),
                  Text(summary, style: const TextStyle(fontSize: 12, height: 1.5)),
                  _previewSecHeader('الخبرات السريرية', primary, accent),
                  if (_experience.isEmpty)
                    const Text('أضف خبراتك السريرية في تبويب «بناء الـ CV».', style: TextStyle(fontSize: 11.5, color: Colors.black54))
                  else
                    ..._experience.map((e) => timelineItem(
                          (e['title'] ?? '').toString(),
                          (e['org'] ?? '').toString(),
                          (e['period'] ?? '').toString(),
                          (e['details'] ?? '').toString(),
                        )),
                  _previewSecHeader('المهارات', primary, accent),
                  ...previewSkills.take(4).map((s) => skillBar(s, 0.88)),
                ],
              ),
            ),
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
            onTap: () => setState(() => _selectedTemplateId = t['id'].toString()),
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
                                isPaid ? 'VIP مدفوع 👑' : 'مجاني ✓',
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
          _buildLuxuryLiveCvSheet(selected, selPrimary, selAccent),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _exportingPdf ? null : _downloadPdf,
              style: ElevatedButton.styleFrom(
                backgroundColor: (selIsPaid && !_hasPaidAccess) ? const Color(0xFF92400E) : LamhahColors.navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: Icon(
                (selIsPaid && !_hasPaidAccess) ? Icons.lock_rounded : Icons.picture_as_pdf_rounded,
                color: LamhahColors.gold,
              ),
              label: Text(
                _exportingPdf
                    ? 'جاري تجهيز ملف PDF عالي الجودة...'
                    : (selIsPaid && !_hasPaidAccess)
                        ? 'تنزيل PDF (يتطلب اشتراك VIP لهذا القالب 👑)'
                        : 'تنزيل السيرة الذاتية PDF (A4 + QR موثّق) ✓',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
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
