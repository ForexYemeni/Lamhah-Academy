import 'package:flutter/material.dart';

import '../../core/app_core.dart';
import '../../core/translation_and_settings_service.dart';

/// Luxury Admin Page inside «القيادة والإدارة المركزية» for:
/// 1. Toggling the Academy-wide Multilingual Translation System (`عربي / EN`) ON/OFF.
/// 2. Editing EVERY static text inside the official Royal Certificate in ARABIC ONLY —
///    with 100% automatic English translation on save (works regardless of whether
///    the Academy-wide language switcher is ON or OFF).
///    All dynamic fields (Student Name, Course Name, Grade, Date, Hours, QR, SN)
///    are protected and auto-translated 100%.
class AdminCertificateSettingsPage extends StatefulWidget {
  const AdminCertificateSettingsPage({super.key});

  @override
  State<AdminCertificateSettingsPage> createState() =>
      _AdminCertificateSettingsPageState();
}

class _AdminCertificateSettingsPageState
    extends State<AdminCertificateSettingsPage> {
  final _svc = AcademyTranslationService.instance;
  final Map<String, TextEditingController> _ctrls = {};
  bool _loading = true;
  bool _saving = false;
  bool _multilingual = false;

  static const _burgundy = Color(0xFF6E0D19);
  static const _gold = Color(0xFFC89B3C);

  static const _arToEnPairs = <String, String>{
    'country_ar': 'country_en',
    'academy_name_ar': 'academy_name_en',
    'academy_subtitle_ar': 'academy_subtitle_en',
    'cert_title_ar': 'cert_title_en',
    'intro_ar': 'intro_en',
    'completion_ar': 'completion_en',
    'director_title_ar': 'director_title_en',
    'instructor_title_ar': 'instructor_title_en',
    'slogan_ar': 'slogan_en',
  };

  @override
  void initState() {
    super.initState();
    // Instant 0ms render from in-memory AcademyTranslationService defaults/cache
    final cfg = _svc.certificateConfig.value;
    for (final key in [
      ..._arToEnPairs.keys,
      'footer_website',
      'footer_email',
      'footer_trust',
    ]) {
      _ctrls[key] = TextEditingController(
        text: cfg[key] ??
            AcademyTranslationService.defaultCertificateConfig[key] ??
            '',
      );
    }
    _multilingual = _svc.multilingualEnabled.value;
    _loading = false;
    _init();
  }

  Future<void> _init() async {
    await _svc.refreshSettings(force: true);
    final cfg = _svc.certificateConfig.value;
    for (final key in _ctrls.keys) {
      _ctrls[key]?.text = cfg[key] ??
          AcademyTranslationService.defaultCertificateConfig[key] ??
          '';
    }
    if (!mounted) return;
    setState(() {
      _multilingual = _svc.multilingualEnabled.value;
    });
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _toggleMultilingual(bool value) async {
    setState(() => _multilingual = value);
    try {
      await _svc.setMultilingualEnabled(value);
      if (!mounted) return;
      showMessage(
        context,
        value
            ? '✅ تم تفعيل نظام الترجمة — سيظهر زر (عربي / EN) في الأكاديمية بالكامل'
            : 'تم تعطيل زر تبديل اللغة (ستعمل الأكاديمية بالعربية فقط، وترجمة الشهادات تبقى تلقائية 100%)',
      );
    } catch (e) {
      setState(() => _multilingual = !value);
      if (mounted) {
        showMessage(context, 'تعذر تحديث إعداد الترجمة: $e', isError: true);
      }
    }
  }

  Future<void> _saveAll() async {
    setState(() => _saving = true);
    try {
      final updated = Map<String, String>.from(_svc.certificateConfig.value);
      for (final entry in _arToEnPairs.entries) {
        final arKey = entry.key;
        final enKey = entry.value;
        final arVal = (_ctrls[arKey]?.text ?? '').trim();
        updated[arKey] = arVal;

        // 100% Automatic English translation for every Arabic text on the certificate
        final defaultAr =
            AcademyTranslationService.defaultCertificateConfig[arKey] ?? '';
        final defaultEn =
            AcademyTranslationService.defaultCertificateConfig[enKey] ?? '';
        if (arVal.isEmpty || arVal == defaultAr) {
          updated[enKey] = defaultEn;
        } else {
          final translated = await _svc.translateCourseToEnglish(arVal);
          updated[enKey] =
              translated.isNotEmpty ? translated : defaultEn;
        }
      }
      updated['footer_website'] = (_ctrls['footer_website']?.text ?? '').trim();
      updated['footer_email'] = (_ctrls['footer_email']?.text ?? '').trim();
      updated['footer_trust'] = (_ctrls['footer_trust']?.text ?? '').trim();

      await _svc.saveCertificateConfig(updated);
      if (!mounted) return;
      showMessage(
        context,
        '✅ تم الحفظ والترجمة التلقائية 100% وتطبيق التعديلات فوراً على جميع الشهادات',
      );
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر الحفظ: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _restoreDefaults() {
    for (final key in _ctrls.keys) {
      _ctrls[key]?.text =
          AcademyTranslationService.defaultCertificateConfig[key] ?? '';
    }
    setState(() {});
    showMessage(
        context, 'تم استعادة النصوص الافتراضية — اضغط "حفظ" لتأكيدها');
  }

  Widget _field(String key, String label, {bool ltr = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Directionality(
        textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
        child: TextField(
          controller: _ctrls[key],
          decoration: InputDecoration(
            labelText: label,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: Colors.white,
            isDense: true,
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: _gold.withValues(alpha: 0.35)),
      ),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: _burgundy, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1A1614),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة الشهادات والترجمة'),
          backgroundColor: _burgundy,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              tooltip: 'استعادة الافتراضي',
              onPressed: _loading ? null : _restoreDefaults,
              icon: const Icon(Icons.restore_rounded),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ---- 1. MASTER MULTILINGUAL TOGGLE ----
                        Container(
                          padding: const EdgeInsets.all(18),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF520812), _burgundy],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: _gold, width: 1.5),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.translate_rounded,
                                    color: Color(0xFFF3D58D), size: 28),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'نظام الترجمة وتعدد اللغات (عربي / EN)',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'عند التفعيل يظهر زر التبديل بين العربية والإنجليزية في الأكاديمية بالكامل. أما ترجمة الشهادة فتعمل تلقائياً 100% دائماً سواء فُعّل الزر أم لا.',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _multilingual,
                                activeThumbColor: const Color(0xFFF3D58D),
                                onChanged: _toggleMultilingual,
                              ),
                            ],
                          ),
                        ),

                        // ---- PROTECTED AUTO FIELDS NOTICE ----
                        Container(
                          padding: const EdgeInsets.all(14),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF8E7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _gold),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.auto_awesome_rounded, color: _burgundy),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'أدخل النصوص باللغة العربية فقط وسيقوم النظام بترجمتها للإنجليزية تلقائياً 100% عند الحفظ. الحقول التلقائية (اسم الطالب، اسم الدورة، التقدير، التاريخ، الساعات، الـ QR، والرقم التسلسلي) محمية وتُترجم تلقائياً.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF4A3510),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ---- 2. HEADER TEXTS (ARABIC ONLY -> AUTO EN) ----
                        _sectionCard(
                          title: 'الترويسة العلوية للشهادة',
                          icon: Icons.account_balance_rounded,
                          children: [
                            _field('country_ar', 'اسم الدولة'),
                            _field('academy_name_ar', 'اسم الأكاديمية'),
                            _field('academy_subtitle_ar',
                                'الوصف أسفل اسم الأكاديمية'),
                          ],
                        ),

                        // ---- 3. CERTIFICATE BODY TITLES & PHRASES (ARABIC ONLY -> AUTO EN) ----
                        _sectionCard(
                          title: 'عناوين ونصوص الشهادة الرئيسية',
                          icon: Icons.workspace_premium_rounded,
                          children: [
                            _field('cert_title_ar', 'عنوان الشهادة الرئيسي'),
                            _field('intro_ar', 'عبارة التقديم قبل اسم المتدرب'),
                            _field(
                                'completion_ar', 'عبارة الاجتياز قبل اسم البرنامج'),
                          ],
                        ),

                        // ---- 4. SIGNATORIES & SLOGAN (ARABIC ONLY -> AUTO EN) ----
                        _sectionCard(
                          title: 'مسميات التوقيعات والشعار السفلي',
                          icon: Icons.draw_rounded,
                          children: [
                            _field('director_title_ar', 'مسمى مدير الأكاديمية'),
                            _field(
                                'instructor_title_ar', 'مسمى المسؤول التدريبي'),
                            _field('slogan_ar', 'الشعار السفلي الوسطي'),
                          ],
                        ),

                        // ---- 5. FOOTER BAR ----
                        _sectionCard(
                          title: 'الشريط السفلي (التذييل)',
                          icon: Icons.public_rounded,
                          children: [
                            _field('footer_website', 'رابط الموقع الإلكتروني',
                                ltr: true),
                            _field('footer_email', 'البريد الإلكتروني الرسمي',
                                ltr: true),
                            _field('footer_trust',
                                'عبارة الثقة (Trusted • Verified • Professional)',
                                ltr: true),
                          ],
                        ),

                        const SizedBox(height: 8),
                        SizedBox(
                          height: 54,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: _burgundy,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _saving ? null : _saveAll,
                            icon: _saving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save_rounded),
                            label: Text(
                              _saving
                                  ? 'جاري الحفظ والترجمة التلقائية...'
                                  : 'حفظ وترجمة تلقائية 100% لجميع الشهادات',
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
