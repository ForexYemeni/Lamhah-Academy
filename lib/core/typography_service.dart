import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_core.dart';

class LamhahFontOption {
  final String family;
  final String nameAr;
  final String nameEn;
  final String tagline;
  final String badge;

  const LamhahFontOption({
    required this.family,
    required this.nameAr,
    required this.nameEn,
    required this.tagline,
    required this.badge,
  });
}

const List<LamhahFontOption> kLamhahArabicFonts = [
  LamhahFontOption(
    family: 'ArefRuqaa',
    nameAr: 'عارف رقعة (Aref Ruqaa)',
    nameEn: 'Aref Ruqaa',
    tagline: 'أشهر خط رقعة عربي عالمي أصيل بجمال الخط العربي اليدوي الفاخر',
    badge: 'خط الرقعة الفاخر',
  ),
  LamhahFontOption(
    family: 'Amiri',
    nameAr: 'أميري نسخ (Amiri)',
    nameEn: 'Amiri',
    tagline: 'خط نسخ كلاسيكي ملكي فاخر مستوحى من المطبوعات الأكاديمية العريقة',
    badge: 'خط النسخ الملكي',
  ),
  LamhahFontOption(
    family: 'ScheherazadeNew',
    nameAr: 'شهرزاد نسخ (Scheherazade New)',
    nameEn: 'Scheherazade New',
    tagline: 'خط نسخ عربي أصيل فائق الوضوح ومريح جداً للقراءة الأكاديمية',
    badge: 'خط النسخ الأصيل',
  ),
  LamhahFontOption(
    family: 'Lateef',
    nameAr: 'لطيف نسخ (Lateef)',
    nameEn: 'Lateef',
    tagline: 'خط نسخ عربي ناعم ومتوازن يجمع بين الأصالة والوضوح العالي',
    badge: 'خط النسخ الناعم',
  ),
  LamhahFontOption(
    family: 'Harmattan',
    nameAr: 'هرمتان نسخ (Harmattan)',
    nameEn: 'Harmattan',
    tagline: 'خط نسخ حديث بوضوح فائق للعناوين والنصوص الطويلة على الشاشات',
    badge: 'خط النسخ الحديث',
  ),
  LamhahFontOption(
    family: 'ReemKufi',
    nameAr: 'ريم كوفي (Reem Kufi)',
    nameEn: 'Reem Kufi',
    tagline: 'خط كوفي عربي معماري فاخر بهوية بصرية مميزة وجذابة',
    badge: 'خط كوفي فاخر',
  ),
  LamhahFontOption(
    family: 'Cairo',
    nameAr: 'القاهرة (Cairo)',
    nameEn: 'Cairo',
    tagline: 'خط هندسي عصري فاخر للواجهات الطبية والأكاديمية العالمية',
    badge: 'عصري فاخر',
  ),
  LamhahFontOption(
    family: 'Tajawal',
    nameAr: 'تجوال (Tajawal)',
    nameEn: 'Tajawal',
    tagline: 'أنيق، ناعم، وفائق السرعة في التحميل والقراءة على الجوال',
    badge: 'خفيف وسريع',
  ),
  LamhahFontOption(
    family: 'IBMPlexSansArabic',
    nameAr: 'آي بي إم بلكس (IBM Plex Arabic)',
    nameEn: 'IBM Plex Sans Arabic',
    tagline: 'خط مؤسسي طبي وتقني عالمي بدقة متناهية للحروف والأرقام',
    badge: 'طبي عالمي',
  ),
  LamhahFontOption(
    family: 'Almarai',
    nameAr: 'المراعي (Almarai)',
    nameEn: 'Almarai',
    tagline: 'واضح ونقي جداً للمحتوى التعليمي الطويل والدروس المكثفة',
    badge: 'واضح ومريح',
  ),
  LamhahFontOption(
    family: 'ReadexPro',
    nameAr: 'ريدكس برو (Readex Pro)',
    nameEn: 'Readex Pro',
    tagline: 'مصمم خصيصاً لرفع سرعة القراءة وتقليل إجهاد العين',
    badge: 'للقراءة السريعة',
  ),
  LamhahFontOption(
    family: 'LamhahArabic',
    nameAr: 'نوتو نسخ (Noto Naskh Arabic)',
    nameEn: 'Noto Naskh Arabic',
    tagline: 'خط النسخ الأكاديمي القياسي من Google للتعليم والكتب',
    badge: 'نسخ قياسي',
  ),
];

class LamhahTypographyService {
  LamhahTypographyService._();
  static final LamhahTypographyService instance = LamhahTypographyService._();

  static const String _prefKey = 'lamhah_global_font_family_v1';
  static const String defaultFont = 'Cairo';

  final ValueNotifier<String> fontFamilyNotifier = ValueNotifier<String>(defaultFont);

  static bool isValidFont(String? f) =>
      f != null && kLamhahArabicFonts.any((o) => o.family == f);

  static const Map<String, List<String>> _fontAssetFiles = {
    'ArefRuqaa': ['assets/fonts/ArefRuqaa-Regular.ttf', 'assets/fonts/ArefRuqaa-Bold.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'ScheherazadeNew': ['assets/fonts/ScheherazadeNew-Regular.ttf', 'assets/fonts/ScheherazadeNew-Bold.ttf'],
    'Lateef': ['assets/fonts/Lateef-Regular.ttf', 'assets/fonts/Lateef-Bold.ttf'],
    'Harmattan': ['assets/fonts/Harmattan-Regular.ttf', 'assets/fonts/Harmattan-Bold.ttf'],
    'ReemKufi': ['assets/fonts/ReemKufi.ttf'],
    'Cairo': ['assets/fonts/Cairo.ttf'],
    'Tajawal': ['assets/fonts/Tajawal-Regular.ttf', 'assets/fonts/Tajawal-Bold.ttf'],
    'IBMPlexSansArabic': ['assets/fonts/IBMPlexSansArabic-Regular.ttf', 'assets/fonts/IBMPlexSansArabic-Bold.ttf'],
    'Almarai': ['assets/fonts/Almarai-Regular.ttf', 'assets/fonts/Almarai-Bold.ttf'],
    'ReadexPro': ['assets/fonts/ReadexPro.ttf'],
    'LamhahArabic': ['assets/fonts/NotoNaskhArabic-Regular.ttf'],
  };

  final Set<String> _loadedFamilies = {};

  /// Explicitly loads a bundled font via FontLoader so it ALWAYS renders on
  /// Flutter Web even if the browser cached an older FontManifest.json.
  Future<void> ensureFontLoaded(String family) async {
    if (_loadedFamilies.contains(family)) return;
    final files = _fontAssetFiles[family];
    if (files == null || files.isEmpty) return;
    try {
      final loader = FontLoader(family);
      for (final path in files) {
        loader.addFont(rootBundle.load(path));
      }
      await loader.load();
      _loadedFamilies.add(family);
    } catch (_) {}
  }

  Future<void> preloadAllFonts() async {
    await Future.wait(_fontAssetFiles.keys.map(ensureFontLoaded));
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_prefKey);
      if (isValidFont(cached)) {
        await ensureFontLoaded(cached!);
        fontFamilyNotifier.value = cached;
      } else {
        await ensureFontLoaded(defaultFont);
      }
    } catch (_) {}
    // Refresh from Supabase in background (never blocks app boot)
    syncFromServer();
  }

  Future<void> syncFromServer() async {
    try {
      final row = await supabase
          .from('site_typography_settings')
          .select('font_family')
          .eq('id', 'global')
          .maybeSingle();
      final remote = row?['font_family']?.toString();
      if (isValidFont(remote)) {
        await ensureFontLoaded(remote!);
        if (remote != fontFamilyNotifier.value) {
          fontFamilyNotifier.value = remote;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_prefKey, remote);
        }
      }
    } catch (_) {}
  }

  Future<void> saveGlobalFont(String fontFamily) async {
    if (!isValidFont(fontFamily)) {
      throw Exception('الخط المختار غير مدعوم.');
    }
    await ensureFontLoaded(fontFamily);
    final uid = supabase.auth.currentUser?.id;
    await supabase.from('site_typography_settings').upsert({
      'id': 'global',
      'font_family': fontFamily,
      'updated_by': uid,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
    fontFamilyNotifier.value = fontFamily;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, fontFamily);
    } catch (_) {}
  }
}

class AdminArabicTypographyPage extends StatefulWidget {
  const AdminArabicTypographyPage({super.key});

  @override
  State<AdminArabicTypographyPage> createState() =>
      _AdminArabicTypographyPageState();
}

class _AdminArabicTypographyPageState extends State<AdminArabicTypographyPage> {
  late String _activeFont;
  late String _previewFont;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _activeFont = LamhahTypographyService.instance.fontFamilyNotifier.value;
    _previewFont = _activeFont;
    LamhahTypographyService.instance.preloadAllFonts().then((_) {
      if (mounted) setState(() {});
    });
    LamhahTypographyService.instance.syncFromServer().then((_) {
      if (!mounted) return;
      final latest = LamhahTypographyService.instance.fontFamilyNotifier.value;
      setState(() {
        _activeFont = latest;
      });
    });
  }

  Future<void> _confirmAndSave() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await LamhahTypographyService.instance.saveGlobalFont(_previewFont);
      if (!mounted) return;
      setState(() {
        _activeFont = _previewFont;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF157347),
          content: Text(
            'تم اعتماد الخط وتطبيقه على الموقع بالكامل بنجاح ✓',
            style: TextStyle(fontFamily: _previewFont, fontWeight: FontWeight.bold),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('تعذر حفظ الخط: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewOption = kLamhahArabicFonts.firstWhere(
      (f) => f.family == _previewFont,
      orElse: () => kLamhahArabicFonts.first,
    );
    final hasPendingChange = _previewFont != _activeFont;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          title: const Text('إدارة الخطوط العربية للموقع'),
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Live Interactive Preview Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [LamhahColors.navy, Color(0xFF1D4F8C)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: LamhahColors.gold.withValues(alpha: 0.65),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: LamhahColors.navy.withValues(alpha: 0.22),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: LamhahColors.gold.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: LamhahColors.gold.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Text(
                          'معاينة حية قبل التأكيد • ${previewOption.nameAr}',
                          style: TextStyle(
                            fontFamily: _previewFont,
                            color: LamhahColors.gold,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'أكاديمية لمحة الطبية — من المحاكاة إلى الخبرة السريرية',
                    style: TextStyle(
                      fontFamily: _previewFont,
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'تعلّم الطب الحديث عبر الدورات التفاعلية، مستشفى لمحة التفاعلي المتكامل، وخرائط الفرز السريري بإشراف نخبة من الأطباء والخبراء. الأرقام: 100% • 24/7 • 12 قسماً.',
                    style: TextStyle(
                      fontFamily: _previewFont,
                      color: const Color(0xFFDCE9FA),
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: hasPendingChange
                                ? LamhahColors.gold
                                : Colors.white.withValues(alpha: 0.18),
                            foregroundColor: hasPendingChange
                                ? LamhahColors.navy
                                : Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed:
                              (_saving || !hasPendingChange) ? null : _confirmAndSave,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(hasPendingChange
                                  ? Icons.check_circle_rounded
                                  : Icons.verified_rounded),
                          label: Text(
                            _saving
                                ? 'جاري تطبيق الخط على الموقع...'
                                : hasPendingChange
                                    ? 'اعتماد وتطبيق هذا الخط على الموقع بالكامل'
                                    : 'هذا هو الخط المفعّل حالياً على الموقع ✓',
                            style: TextStyle(
                              fontFamily: _previewFont,
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            const Text(
              'اختر من مكتبة الخطوط العربية العالمية الفاخرة:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: LamhahColors.navy,
              ),
            ),
            const SizedBox(height: 10),

            ...kLamhahArabicFonts.map((opt) {
              final isPreviewing = opt.family == _previewFont;
              final isActive = opt.family == _activeFont;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isPreviewing
                        ? LamhahColors.blue
                        : const Color(0xFFE3EAF4),
                    width: isPreviewing ? 2 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => setState(() => _previewFont = opt.family),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                opt.nameAr,
                                style: TextStyle(
                                  fontFamily: opt.family,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: LamhahColors.navy,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? const Color(0xFF157347)
                                        .withValues(alpha: 0.12)
                                    : LamhahColors.gold.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                isActive ? 'مفعّل حالياً ✓' : opt.badge,
                                style: TextStyle(
                                  fontFamily: opt.family,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: isActive
                                      ? const Color(0xFF157347)
                                      : LamhahColors.navy,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          opt.tagline,
                          style: TextStyle(
                            fontFamily: opt.family,
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6F9FD),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'كل معرفة تبدأ بلمحة — بوابة التعليم الطبي الاحترافي 2026',
                            style: TextStyle(
                              fontFamily: opt.family,
                              fontSize: 15,
                              color: LamhahColors.navy,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
