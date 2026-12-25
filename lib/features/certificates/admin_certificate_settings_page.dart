import 'package:flutter/material.dart';

import '../../core/app_core.dart';
import '../../core/translation_and_settings_service.dart';

/// Luxury Admin Page for:
/// 1. Toggling the Academy-wide Multilingual Translation System (`عربي / EN`) ON/OFF.
/// 2. Editing EVERY static text inside the official Royal Certificate (AR & EN)
///    while protecting all automatic dynamic fields (Student Name, Course Name,
///    Grade, Date, Hours, QR, Serial Number) which auto-translate 100%.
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

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _svc.refreshSettings();
    final cfg = _svc.certificateConfig.value;
    for (final key in AcademyTranslationService.defaultCertificateConfig.keys) {
      _ctrls[key] = TextEditingController(
        text: cfg[key] ?? AcademyTranslationService.defaultCertificateConfig[key] ?? '',
      );
    }
    if (!mounted) return;
    setState(() {
      _multilingual = _svc.multilingualEnabled.value;
      _loading = false;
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
            : 'تم تعطيل زر تبديل اللغة (ستعمل الأكاديمية بالعربية فقط)',
      );
    } catch (e) {
      setState(() => _multilingual = !value);
      if (mounted) showMessage(context, 'تعذر تحديث إعداد الترجمة: $e', isError: true);
    }
  }

  Future<void> _saveAll() async {
    setState(() => _saving = true);
    try {
      final updated = <String, String>{};
      for (final entry in _ctrls.entries) {
        updated[entry.key] = entry.value.text.trim();
      }
      await _svc.saveCertificateConfig(updated);
      if (!mounted) return;
      showMessage(context, '✅ تم حفظ إعدادات الشهادة وتطبيقها فوراً على جميع الشهادات');
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر الحفظ: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _restoreDefaults() {
    for (final entry in AcademyTranslationService.defaultCertificateConfig.entries) {
      _ctrls[entry.key]?.text = entry.value;
    }
    setState(() {});
    showMessage(context, 'تم استعادة النصوص الافتراضية — اضغط "حفظ التغييرات" لتأكيدها');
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
                                      'عند التفعيل يظهر زر التبديل بين العربية والإنجليزية في الأكاديمية بالكامل. ترجمة الشهادات (يمين عربي + يسار إنجليزي) تعمل تلقائياً 100% دائماً.',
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
                              Icon(Icons.verified_rounded, color: _burgundy),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'الحقول التلقائية المحمية (اسم الطالب، اسم الدورة، التقدير، التاريخ، الساعات، الرقم التسلسلي، والـ QR) تُجلب وتُترجم تلقائياً 100% من قاعدة البيانات ولا تتأثر بالتعديل اليدوي.',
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

                        // ---- 2. HEADER TEXTS ----
                        _sectionCard(
                          title: 'الترويسة العلوية للشهادة (عربي + إنجليزي)',
                          icon: Icons.account_balance_rounded,
                          children: [
                            _field('country_ar', 'اسم الدولة (عربي)'),
                            _field('country_en', 'Country Name (English)', ltr: true),
                            _field('academy_name_ar', 'اسم الأكاديمية (عربي)'),
                            _field('academy_name_en', 'Academy Name (English)', ltr: true),
                            _field('academy_subtitle_ar', 'الوصف أسفل اسم الأكاديمية (عربي)'),
                            _field('academy_subtitle_en', 'Academy Subtitle (English)', ltr: true),
                          ],
                        ),

                        // ---- 3. CERTIFICATE BODY TITLES & PHRASES ----
                        _sectionCard(
                          title: 'عناوين ونصوص الشهادة الرئيسية',
                          icon: Icons.workspace_premium_rounded,
                          children: [
                            _field('cert_title_ar', 'عنوان الشهادة الرئيسي (عربي)'),
                            _field('cert_title_en', 'Certificate Banner Title (English)', ltr: true),
                            _field('intro_ar', 'عبارة التقديم قبل اسم المتدرب (عربي)'),
                            _field('intro_en', 'Intro Text Before Student Name (English)', ltr: true),
                            _field('completion_ar', 'عبارة الاجتياز قبل اسم البرنامج (عربي)'),
                            _field('completion_en', 'Completion Text Before Course Title (English)', ltr: true),
                          ],
                        ),

                        // ---- 4. SIGNATORIES & SLOGAN ----
                        _sectionCard(
                          title: 'مسميات التوقيعات والشعار السفلي',
                          icon: Icons.draw_rounded,
                          children: [
                            _field('director_title_ar', 'مسمى مدير الأكاديمية (عربي)'),
                            _field('director_title_en', 'Academy Director Title (English)', ltr: true),
                            _field('instructor_title_ar', 'مسمى المسؤول التدريبي (عربي)'),
                            _field('instructor_title_en', 'Course Instructor Title (English)', ltr: true),
                            _field('slogan_ar', 'الشعار السفلي الوسطي (عربي)'),
                            _field('slogan_en', 'Bottom Center Slogan (English)', ltr: true),
                          ],
                        ),

                        // ---- 5. FOOTER BAR ----
                        _sectionCard(
                          title: 'الشريط السفلي (التذييل)',
                          icon: Icons.public_rounded,
                          children: [
                            _field('footer_website', 'رابط الموقع الإلكتروني', ltr: true),
                            _field('footer_email', 'البريد الإلكتروني الرسمي', ltr: true),
                            _field('footer_trust', 'عبارة الثقة (Trusted • Verified • Professional)', ltr: true),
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
                              _saving ? 'جاري الحفظ...' : 'حفظ جميع تعديلات الشهادة وتطبيقها فوراً',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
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
