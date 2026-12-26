import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'academy_ui_strings.dart';
import 'app_core.dart';

/// Synchronous translation for fixed interface copy (not user-provided content).
String academyUi(String arabic, [String? english]) =>
    AcademyTranslationService.instance.tr(arabic, english);

/// Unified service for:
/// 1. Admin-controlled Multilingual Toggle (`multilingualEnabled`) & active app locale (`ar` / `en`).
/// 2. Admin-editable Certificate Static Text Configuration (`certificateConfig`).
/// 3. 100% Automatic Arabic -> English Translation (Instant Medical Dictionary + Supabase Cache + Live Cloud API).
class AcademyTranslationService {
  AcademyTranslationService._();
  static final AcademyTranslationService instance = AcademyTranslationService._();

  final ValueNotifier<bool> multilingualEnabled = ValueNotifier<bool>(false);
  final ValueNotifier<Locale> locale = ValueNotifier<Locale>(const Locale('ar'));
  final ValueNotifier<Map<String, String>> certificateConfig =
      ValueNotifier<Map<String, String>>(Map<String, String>.from(defaultCertificateConfig));

  final Map<String, String> _memoryCache = {};
  bool _initialized = false;
  DateTime? _lastSettingsFetch;
  static const Duration _settingsTtl = Duration(minutes: 5);

  static const Map<String, String> defaultCertificateConfig = {
    'country_ar': 'الجمهورية اليمنية',
    'country_en': 'REPUBLIC OF YEMEN',
    'academy_name_ar': 'أكاديمية لمحة الطبية',
    'academy_name_en': 'Lamhah Medical Academy',
    'academy_subtitle_ar': 'للتدريب الطبي والاستشارات المتقدمة',
    'academy_subtitle_en': 'Advanced Medical Training & Consultation',
    'cert_title_ar': 'شهادة إتمام برنامج تدريبي',
    'cert_title_en': 'CERTIFICATE OF EXCELLENCE',
    'intro_ar': 'تشهد إدارة أكاديمية لمحة الطبية بأن المتدرب/ة:',
    'intro_en': 'Lamhah Medical Academy hereby certifies that:',
    'completion_ar': 'قد أتمّ بنجاح متطلبات واجتاز الاختبار الرسمي لبرنامج:',
    'completion_en': 'Has successfully completed and passed the official exam of:',
    'slogan_ar': '— معاً .. نحو تعليم طبي متميز —',
    'slogan_en': 'Together .. for Excellence in Medical Education',
    'director_title_ar': 'مدير الأكاديمية',
    'director_title_en': 'Academy Director',
    'instructor_title_ar': 'المسؤول التدريبي',
    'instructor_title_en': 'Course Instructor',
    'footer_website': 'www.lamhaacademy.web.app',
    'footer_email': 'info@lamhah-academy.com',
    'footer_trust': 'Trusted • Verified • Professional',
  };

  /// Built-in instant medical & academic dictionary for 0ms translation.
  static const Map<String, String> _medicalDictionary = {
    'إتقان القبالة السريرية ومتابعة الولادة الطبيعية': 'Clinical Midwifery Mastery',
    'موسوعة الحالات السريرية': 'Clinical Cases Encyclopedia',
    'موسوعة الحالات السريرية المتقدمة': 'Advanced Clinical Cases Encyclopedia',
    'محاكي أدوية التخدير': 'Anesthesia Drug Simulator',
    'محاكي تخطيط القلب': 'ECG Simulator & Interpretation Mastery',
    'تخطيط القلب الكهربائي': 'Electrocardiography (ECG) Mastery',
    'إتقان تخطيط القلب': 'ECG Interpretation Mastery',
    'الطوارئ الطبية': 'Emergency Medicine Mastery',
    'طب الطوارئ': 'Emergency Medicine',
    'العناية المركزة': 'Intensive Care Unit (ICU) Mastery',
    'التخدير والعناية المركزة': 'Anesthesia & Intensive Care',
    'الأمراض الباطنية': 'Internal Medicine',
    'الباطنية': 'Internal Medicine',
    'الجراحة العامة': 'General Surgery',
    'طب الأطفال': 'Pediatrics',
    'النساء والولادة': 'Obstetrics & Gynecology',
    'القبالة السريرية': 'Clinical Midwifery',
    'التمريض السريري': 'Clinical Nursing',
    'الصيدلة السريرية': 'Clinical Pharmacy',
    'علم الأدوية': 'Clinical Pharmacology',
    'الأشعة التشخيصية': 'Diagnostic Radiology',
    'المختبرات الطبية': 'Medical Laboratory Sciences',
    'الإسعافات الأولية': 'First Aid & Basic Life Support',
    'الإنعاش القلبي الرئوي': 'Cardiopulmonary Resuscitation (CPR / ACLS)',
    'قراءة التحاليل المخبرية': 'Clinical Laboratory Interpretation',
    'تشخيص الأمراض': 'Clinical Diagnosis',
  };

  bool get isEnglish => multilingualEnabled.value && locale.value.languageCode == 'en';

  String tr(String ar, [String? en]) => translateAcademyUi(
        ar,
        english: isEnglish,
        override: en,
      );

  Future<void> init({bool force = false}) async {
    if (_initialized && !force) return;
    _initialized = true;
    await refreshSettings();
  }

  Future<void> refreshSettings({bool force = false}) async {
    if (!force &&
        _lastSettingsFetch != null &&
        DateTime.now().difference(_lastSettingsFetch!) < _settingsTtl) {
      return;
    }
    try {
      final row = await supabase
          .from('academy_settings')
          .select('multilingual_enabled, certificate_config')
          .eq('id', 'global')
          .maybeSingle();
      _lastSettingsFetch = DateTime.now();
      if (row != null) {
        final enabled = row['multilingual_enabled'] == true;
        multilingualEnabled.value = enabled;
        if (!enabled && locale.value.languageCode != 'ar') {
          locale.value = const Locale('ar');
        }
        final rawCfg = row['certificate_config'];
        if (rawCfg is Map) {
          final merged = Map<String, String>.from(defaultCertificateConfig);
          rawCfg.forEach((k, v) {
            final s = (v ?? '').toString();
            if (s.isNotEmpty) merged[k.toString()] = s;
          });
          certificateConfig.value = merged;
        }
      }
    } catch (_) {
      // Keep safe defaults if offline
    }
  }

  void toggleLocale() {
    if (!multilingualEnabled.value) return;
    locale.value = locale.value.languageCode == 'ar'
        ? const Locale('en')
        : const Locale('ar');
  }

  Future<void> setMultilingualEnabled(bool enabled) async {
    await supabase.from('academy_settings').update({
      'multilingual_enabled': enabled,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', 'global');
    multilingualEnabled.value = enabled;
    if (!enabled) {
      locale.value = const Locale('ar');
    }
  }

  Future<void> saveCertificateConfig(Map<String, String> config) async {
    await supabase.from('academy_settings').update({
      'certificate_config': config,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', 'global');
    certificateConfig.value = Map<String, String>.from(config);
    _lastSettingsFetch = DateTime.now();
  }

  /// 100% Automatic Arabic -> English translation for any course / diploma title.
  /// 1. Extracts explicit English if already bilingual (`AR | EN` or `AR (EN)`).
  /// 2. Checks instant medical dictionary.
  /// 3. Checks memory + Supabase `translation_cache`.
  /// 4. Calls live cloud translation API and caches permanently in Supabase.
  Future<String> translateCourseToEnglish(String raw) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Advanced Clinical Medical Training Program';

    // Already English
    if (!RegExp(r'[\u0600-\u06FF]').hasMatch(trimmed)) return trimmed;

    // Bilingual with pipe
    if (trimmed.contains('|')) {
      final parts = trimmed.split('|').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      final en = parts.where((p) => !RegExp(r'[\u0600-\u06FF]').hasMatch(p)).toList();
      if (en.isNotEmpty) return en.first;
    }

    // Parenthetical English e.g. "دورة تخطيط القلب (ECG Mastery)"
    final parenMatch = RegExp(r'\(([A-Za-z][A-Za-z0-9\s&\-\+\/]+)\)').firstMatch(trimmed);
    if (parenMatch != null) return parenMatch.group(1)!.trim();

    // Instant built-in medical dictionary
    if (_medicalDictionary.containsKey(trimmed)) {
      return _medicalDictionary[trimmed]!;
    }
    for (final entry in _medicalDictionary.entries) {
      if (trimmed.contains(entry.key)) {
        return entry.value;
      }
    }

    // Memory cache
    if (_memoryCache.containsKey(trimmed)) {
      return _memoryCache[trimmed]!;
    }

    // Supabase permanent cache
    try {
      final cached = await supabase
          .from('translation_cache')
          .select('translated_en')
          .eq('source_text', trimmed)
          .maybeSingle();
      final cachedText = (cached?['translated_en'] ?? '').toString().trim();
      if (cachedText.isNotEmpty) {
        _memoryCache[trimmed] = cachedText;
        return cachedText;
      }
    } catch (_) {}

    // Live automatic cloud translation (MyMemory API — free, CORS-enabled)
    try {
      final uri = Uri.parse(
        'https://api.mymemory.translated.net/get?q=${Uri.encodeComponent(trimmed)}&langpair=ar|en',
      );
      final resp = await http.get(uri).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        final translated =
            (decoded['responseData']?['translatedText'] ?? '').toString().trim();
        if (translated.isNotEmpty &&
            !RegExp(r'[\u0600-\u06FF]').hasMatch(translated)) {
          final titleCased = _toTitleCase(translated);
          _memoryCache[trimmed] = titleCased;
          // Save permanently to Supabase cache (best effort)
          try {
            await supabase.from('translation_cache').upsert({
              'source_text': trimmed,
              'translated_en': titleCased,
            });
          } catch (_) {}
          return titleCased;
        }
      }
    } catch (_) {}

    return 'Advanced Clinical Medical Training Program';
  }

  static String _toTitleCase(String input) {
    const minor = {'of', 'in', 'and', 'the', 'for', 'to', 'on', 'with', 'at', 'by', 'a', 'an'};
    final words = input.split(RegExp(r'\s+'));
    return List.generate(words.length, (i) {
      final w = words[i];
      if (w.isEmpty) return w;
      if (w == w.toUpperCase() && w.length <= 5) return w; // Keep ECG, ICU, CPR
      final lower = w.toLowerCase();
      if (i > 0 && minor.contains(lower)) return lower;
      return '${lower[0].toUpperCase()}${lower.substring(1)}';
    }).join(' ');
  }
}

/// Rebuilds a page when either the selected locale or the admin feature switch
/// changes. This also covers StatefulWidgets under a cached navigator route.
class AcademyLocaleBuilder extends StatelessWidget {
  const AcademyLocaleBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context) builder;

  @override
  Widget build(BuildContext context) {
    final svc = AcademyTranslationService.instance;
    return ValueListenableBuilder<bool>(
      valueListenable: svc.multilingualEnabled,
      builder: (context, _, __) => ValueListenableBuilder<Locale>(
        valueListenable: svc.locale,
        builder: (context, _, __) => builder(context),
      ),
    );
  }
}

/// Ultra-compact luxury language pill (`EN` / `ع`) that NEVER squeezes the
/// Academy logo on mobile screens, and ONLY appears when the Admin has enabled
/// `multilingualEnabled` in Admin settings.
class AcademyLanguageToggleButton extends StatelessWidget {
  final Color? foregroundColor;
  const AcademyLanguageToggleButton({super.key, this.foregroundColor});

  @override
  Widget build(BuildContext context) {
    final svc = AcademyTranslationService.instance;
    return ValueListenableBuilder<bool>(
      valueListenable: svc.multilingualEnabled,
      builder: (context, enabled, _) {
        if (!enabled) return const SizedBox.shrink();
        return ValueListenableBuilder<Locale>(
          valueListenable: svc.locale,
          builder: (context, loc, __) {
            final isEn = loc.languageCode == 'en';
            final label = isEn ? 'Switch to Arabic' : 'التبديل إلى الإنجليزية';
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Tooltip(
                message: label,
                child: Semantics(
                  button: true,
                  label: label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: svc.toggleLocale,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFFF3D58D).withValues(alpha: 0.7),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        isEn ? 'ع' : 'EN',
                        style: TextStyle(
                          color: foregroundColor ?? Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
