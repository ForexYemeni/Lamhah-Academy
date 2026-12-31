import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../../core/luxury_shimmer_and_prefetch.dart';
import '../../core/perf_cache.dart';
import '../subscriptions/feature_subscriptions_page.dart';
import 'interactive_exam_widget.dart';
import 'deferred_course_router.dart';
import 'clinical_simulators_widget.dart';
import '../simulations/lamhah_simulation_platform_page.dart';
import '../lesson_questions/lesson_questions_feature.dart';
import 'built_in_course_content_registry.dart';
import 'rich_medical_lesson_renderer.dart';

/// Student-facing section rendered at the top of CoursesPage.
/// Loads all published interactive courses from Supabase `public.interactive_courses`.
class InteractiveCoursesSectionWidget extends StatefulWidget {
  const InteractiveCoursesSectionWidget({super.key});

  @override
  State<InteractiveCoursesSectionWidget> createState() =>
      _InteractiveCoursesSectionWidgetState();
}

class _InteractiveCoursesSectionWidgetState
    extends State<InteractiveCoursesSectionWidget> {
  static const Map<String, dynamic> _defaultEcgCourse = {
    'slug': 'ecg-mastery',
    'title': 'إتقان قراءة تخطيط القلب التفاعلي (ECG Mastery)',
    'subtitle':
        'دورة شاملة 100%: 7 وحدات سريرية + محاكي مونيتور حي لـ 10 نظم قلبية + 5 حالات طوارئ + 10 بطاقات + اختبار نهائي من 15 سؤالاً',
    'category': 'القلب والطوارئ',
    'cover_asset': 'assets/images/course_covers/ecg_mastery.webp',
    'is_paid': false,
    'price_usd': 0,
    'price_yer': 0,
    'is_published': true,
    'built_in_key': 'ecg_mastery',
  };

  bool _enabled = true;
  FeatureAccessState _access = const FeatureAccessState();
  List<Map<String, dynamic>> _courses = [_defaultEcgCourse];
  Map<String, String> _enrollStatus = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final acc = await FeatureAccessService.load();
      _access = acc;
      _enabled = acc.interactiveCoursesEnabled || acc.isAdmin;
      if (_enabled) {
        final rows = await supabase
            .from('interactive_courses')
            .select()
            .eq('is_published', true)
            .order('created_at', ascending: true);
        final list = List<Map<String, dynamic>>.from(rows as List);
        if (list.isNotEmpty) {
          _courses = list;
        }
        final uid = supabase.auth.currentUser?.id;
        if (uid != null) {
          final enr = await supabase
              .from('interactive_course_enrollments')
              .select('course_id, status')
              .eq('user_id', uid);
          _enrollStatus = {
            for (final e in (enr as List))
              e['course_id'].toString(): (e['status'] ?? '').toString(),
          };
        }
      }
    } catch (_) {}
    if (mounted) setState(() {});
  }

  String _priceLabel(Map<String, dynamic> c) {
    final isPaid = c['is_paid'] == true;
    final usd = num.tryParse('${c['price_usd'] ?? 0}') ?? 0;
    if (!isPaid || usd <= 0) return 'مجانية';
    return PlatformConfig.instance.formatPriceUsd(usd);
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled || _courses.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        // Compact Unified Entry to LAMHAH MEDICAL SIMULATIONS
        InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const LamhahMedicalSimulationsPage()),
          ),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF123B70), Color(0xFF2475B9)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE7C77A), width: 1.5),
            ),
            child: const Row(
              children: [
                Icon(Icons.monitor_heart_rounded, color: Color(0xFFE7C77A), size: 26),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LAMHAH MEDICAL SIMULATIONS — المحاكاة الطبية التفاعلية',
                        style: TextStyle(color: Color(0xFFE7C77A), fontWeight: FontWeight.w900, fontSize: 13),
                      ),
                      Text(
                        'ICU • الحالات السريرية • جهاز التنفس • ABG • حاسبة التسريب',
                        style: TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFFE7C77A), size: 16),
              ],
            ),
          ),
        ),
        for (final c in _courses) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF07162B), Color(0xFF0F2A43), Color(0xFF173B5E)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Color(0xFF22D3EE).withValues(alpha: 0.78),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: LamhahColors.navy.withValues(alpha: 0.24),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Color(0xFF22D3EE),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '⚡ دورة تفاعلية حية • ${c['category'] ?? 'طب سريري'}',
                        style: const TextStyle(
                          color: Color(0xFF07162B),
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Color(0xFF22D3EE).withValues(alpha: 0.6)),
                      ),
                      child: Text(
                        _priceLabel(c),
                        style: const TextStyle(
                          color: Color(0xFF22D3EE),
                          fontWeight: FontWeight.w900,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
                if ((c['cover_asset'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      c['cover_asset'].toString(),
                      height: 130,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  (c['title'] ?? '').toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if ((c['subtitle'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    c['subtitle'].toString(),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Builder(
                  builder: (_) {
                    final cid = (c['id'] ?? '').toString();
                    final status = _enrollStatus[cid] ?? '';
                    final coursePaid = c['is_paid'] == true || _access.interactiveCoursesPaid;
                    final approved = status == 'approved';
                    final pending = status == 'pending';
                    final locked = coursePaid && !_access.isAdmin && !approved;
                    return ElevatedButton.icon(
                      onPressed: () async {
                        if (locked) {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => InteractiveCourseCheckoutPage(
                                course: c,
                                initialStatus: status,
                              ),
                            ),
                          );
                          _load();
                          return;
                        }
                        final builtIn = (c['built_in_key'] ?? '').toString();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                buildDeferredInteractiveCoursePage(c),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: pending
                            ? const Color(0xFFFEF3C7)
                            : locked
                                ? Colors.white
                                : Color(0xFF22D3EE),
                        foregroundColor: const Color(0xFF07162B),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: Icon(
                        pending
                            ? Icons.hourglass_top_rounded
                            : locked
                                ? Icons.lock_rounded
                                : Icons.play_circle_filled_rounded,
                        size: 20,
                      ),
                      label: Text(
                        pending
                            ? 'طلبك قيد المراجعة — بانتظار موافقة الإدارة'
                            : locked
                                ? 'اشترك لفتح الدورة (${_priceLabel(c)})'
                                : 'ابدأ الدورة التفاعلية الآن',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Full Admin & Permitted-Instructor Management Hub for Interactive Courses:
/// 1. Create / Edit / Price (USD & YER) / Publish / Edit Full Content (Modules, Cases, Flashcards, Exam)
/// 2. Grant / Revoke Instructor Permissions to create & edit interactive courses
/// 3. Global Enable/Disable & Free/Paid VIP Settings
class AdminInteractiveCoursesManagerPage extends StatefulWidget {
  const AdminInteractiveCoursesManagerPage({super.key});

  @override
  State<AdminInteractiveCoursesManagerPage> createState() =>
      _AdminInteractiveCoursesManagerPageState();
}

class _AdminInteractiveCoursesManagerPageState
    extends State<AdminInteractiveCoursesManagerPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  bool _loading = true;
  bool _globalEnabled = true;
  bool _globalPaid = false;
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _instructors = [];
  List<Map<String, dynamic>> _enrollmentRequests = [];
  Set<String> _permittedUserIds = {};
  final _searchCtrl = TextEditingController();
  String _courseSearch = '';
  String _courseFilter = 'all'; // all | paid | free | hidden

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final ctrl = await supabase
          .from('academy_feature_controls')
          .select('interactive_courses_enabled, interactive_courses_paid')
          .eq('id', 'global')
          .maybeSingle();
      if (ctrl != null) {
        _globalEnabled = ctrl['interactive_courses_enabled'] != false;
        _globalPaid = ctrl['interactive_courses_paid'] == true;
      }

      final rows = await supabase
          .from('interactive_courses')
          .select()
          .order('created_at', ascending: true);
      _courses = List<Map<String, dynamic>>.from(rows as List);

      final perms = await supabase
          .from('interactive_course_permissions')
          .select('user_id, can_create');
      _permittedUserIds = {
        for (final p in (perms as List))
          if (p['can_create'] == true) p['user_id'].toString(),
      };

      try {
        final profs = await supabase
            .from('profiles')
            .select('id, full_name, role')
            .order('created_at', ascending: false)
            .limit(80);
        _instructors = List<Map<String, dynamic>>.from(profs as List);
      } catch (_) {}

      try {
        final reqs = await supabase
            .from('interactive_course_enrollments')
            .select()
            .order('created_at', ascending: false)
            .limit(60);
        _enrollmentRequests = List<Map<String, dynamic>>.from(reqs as List);
      } catch (_) {}
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveGlobal({bool? enabled, bool? paid}) async {
    final nextE = enabled ?? _globalEnabled;
    final nextP = paid ?? _globalPaid;
    setState(() {
      _globalEnabled = nextE;
      _globalPaid = nextP;
    });
    try {
      await supabase.from('academy_feature_controls').update({
        'interactive_courses_enabled': nextE,
        'interactive_courses_paid': nextP,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', 'global');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ الإعدادات العامة بنجاح ✅'), backgroundColor: Color(0xFF0F766E)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر الحفظ: $e'), backgroundColor: Colors.red.shade700),
        );
      }
    }
  }

  Future<void> _toggleInstructorPermission(String userId, bool grant) async {
    try {
      if (grant) {
        await supabase.from('interactive_course_permissions').upsert({
          'user_id': userId,
          'can_create': true,
          'can_edit_own': true,
          'granted_by': supabase.auth.currentUser?.id,
          'granted_at': DateTime.now().toIso8601String(),
        });
        setState(() => _permittedUserIds.add(userId));
      } else {
        await supabase
            .from('interactive_course_permissions')
            .delete()
            .eq('user_id', userId);
        setState(() => _permittedUserIds.remove(userId));
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(grant ? 'تم منح تصريح إضافة الدورات التفاعلية بنجاح ✅' : 'تم سحب التصريح بنجاح'),
            backgroundColor: grant ? const Color(0xFF0F766E) : Colors.orange.shade800,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تحديث التصريح: $e'), backgroundColor: Colors.red.shade700),
        );
      }
    }
  }

  Future<void> _openCourseForm({Map<String, dynamic>? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final subtitleCtrl = TextEditingController(text: existing?['subtitle']?.toString() ?? '');
    final catCtrl = TextEditingController(text: existing?['category']?.toString() ?? 'طب سريري');
    final usdCtrl = TextEditingController(text: '${existing?['price_usd'] ?? 0}');
    final sortOrderCtrl = TextEditingController(text: '${existing?['sort_order'] ?? 100}');
    final origYerCtrl = TextEditingController(text: '${existing?['original_price_yer'] ?? 0}');
    final discountLabelCtrl = TextEditingController(text: existing?['discount_label']?.toString() ?? '');
    bool isPaid = existing?['is_paid'] == true;
    bool isMostPopular = existing?['is_most_popular'] == true;
    bool isPublished = existing == null ? true : existing['is_published'] != false;
    final passPctCtrl = TextEditingController(
      text: '${existing?['pass_percentage'] ?? 70}',
    );
    final retakeFeeCtrl = TextEditingController(
      text: '${existing?['retake_fee_yer'] ?? 0}',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final parsedUsd = double.tryParse(usdCtrl.text.trim()) ?? 0;
          final autoYerText = PlatformConfig.instance.formatPriceUsd(parsedUsd, currencyCode: 'YER');
          return AlertDialog(
          title: Text(existing == null ? 'إضافة دورة تفاعلية جديدة' : 'تعديل الدورة والسعر'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان الدورة التفاعلية *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: subtitleCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'وصف مختصر للدورة'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'التخصص / المجال (مثال: القلب والطوارئ)'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('دورة مدفوعة (تحديد سعر)'),
                  value: isPaid,
                  onChanged: (v) => setDlg(() => isPaid = v),
                ),
                if (isPaid) ...[
                  TextField(
                    controller: usdCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setDlg(() {}),
                    decoration: const InputDecoration(
                      labelText: 'السعر بالدولار الأمريكي (\$) *',
                      helperText: 'يتم التحويل تلقائياً حسب سعر الصرف المعتمد في حساب الإدارة',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDF6E3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Color(0xFF22D3EE)),
                    ),
                    child: Text(
                      'المعادل التلقائي بسعر الصرف الحالي: $autoYerText',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: LamhahColors.navy),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: origYerCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'السعر الأصلي قبل الخصم بالريال اليمني (0 = بدون خصم)',
                      helperText: 'مثال: 7950 لعرضه مشطوباً بجانب السعر الحالي',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: discountLabelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'نص شارة العرض/الخصم (اختياري)',
                      helperText: 'مثال: عرض ملكي -33% 🔥 أو عرض الإطلاق',
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: sortOrderCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'ترتيب الظهور (الأصغر يظهر أولاً — مثال: 1، 2، 3)',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('🔥 إبراز كـ «الأكثر اشتراكاً»'),
                  value: isMostPopular,
                  onChanged: (v) => setDlg(() => isMostPopular = v),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passPctCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'شرط النجاح وإصدار الشهادة (%) — مثال: 70',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: retakeFeeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'رسوم إعادة الاختبار بالريال اليمني (0 = مجاني، مثال: 500)',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('منشورة وتظهر للطلاب في الدورات'),
                  value: isPublished,
                  onChanged: (v) => setDlg(() => isPublished = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
              onPressed: () async {
                final t = titleCtrl.text.trim();
                if (t.isEmpty) return;
                final usd = double.tryParse(usdCtrl.text.trim()) ?? 0;
                final yer = PlatformConfig.instance.convertFromUsd(usd, 'YER').round();
                final passPct = (int.tryParse(passPctCtrl.text.trim()) ?? 70).clamp(1, 100);
                final retakeFee = (int.tryParse(retakeFeeCtrl.text.trim()) ?? 0).clamp(0, 1000000);
                final sortOrder = (int.tryParse(sortOrderCtrl.text.trim()) ?? 100).clamp(1, 9999);
                final origYer = (int.tryParse(origYerCtrl.text.trim()) ?? 0).clamp(0, 10000000);
                final discLabel = discountLabelCtrl.text.trim();
                try {
                  if (existing == null) {
                    final slug = 'ic-${DateTime.now().millisecondsSinceEpoch}';
                    await supabase.from('interactive_courses').insert({
                      'slug': slug,
                      'title': t,
                      'subtitle': subtitleCtrl.text.trim(),
                      'category': catCtrl.text.trim().isEmpty ? 'طب سريري' : catCtrl.text.trim(),
                      'is_paid': isPaid,
                      'price_usd': isPaid ? usd : 0,
                      'price_yer': isPaid ? yer : 0,
                      'original_price_yer': isPaid ? origYer : 0,
                      'discount_label': isPaid ? discLabel : '',
                      'sort_order': sortOrder,
                      'is_most_popular': isMostPopular,
                      'pass_percentage': passPct,
                      'retake_fee_yer': retakeFee,
                      'is_published': isPublished,
                      'created_by': supabase.auth.currentUser?.id,
                    });
                  } else {
                    await supabase.from('interactive_courses').update({
                      'title': t,
                      'subtitle': subtitleCtrl.text.trim(),
                      'category': catCtrl.text.trim().isEmpty ? 'طب سريري' : catCtrl.text.trim(),
                      'is_paid': isPaid,
                      'price_usd': isPaid ? usd : 0,
                      'price_yer': isPaid ? yer : 0,
                      'original_price_yer': isPaid ? origYer : 0,
                      'discount_label': isPaid ? discLabel : '',
                      'sort_order': sortOrder,
                      'is_most_popular': isMostPopular,
                      'pass_percentage': passPct,
                      'retake_fee_yer': retakeFee,
                      'is_published': isPublished,
                      'updated_at': DateTime.now().toIso8601String(),
                    }).eq('id', existing['id']);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('خطأ في الحفظ: $e'), backgroundColor: Colors.red.shade700),
                    );
                  }
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        );
        },
      ),
    );
    if (saved == true) _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('إدارة الدورات التفاعلية والتصاريح'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(tooltip: 'تحديث', onPressed: _loadAll, icon: const Icon(Icons.refresh_rounded)),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          indicatorColor: Color(0xFF22D3EE),
          labelColor: Color(0xFF22D3EE),
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.auto_stories_rounded, size: 18), text: 'الدورات والأسعار'),
            Tab(icon: Icon(Icons.verified_user_rounded, size: 18), text: 'تصاريح المدربين'),
            Tab(icon: Icon(Icons.tune_rounded, size: 18), text: 'الإعدادات العامة'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        onPressed: () => _openCourseForm(),
        icon: const Icon(Icons.add_rounded, color: Color(0xFF22D3EE)),
        label: const Text('إضافة دورة تفاعلية', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : TabBarView(
              controller: _tabs,
              children: [
                _buildCoursesTab(),
                _buildPermissionsTab(),
                _buildGlobalTab(),
              ],
            ),
    );
  }

  Widget _buildAdminKpiPill(String label, String value, Color accent, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: accent),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaBadge(IconData icon, String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg),
          ),
        ],
      ),
    );
  }

  Widget _buildCoursesTab() {
    if (_courses.isEmpty) {
      return const Center(child: Text('لا توجد دورات تفاعلية بعد. اضغط على + إضافة دورة تفاعلية.'));
    }

    final totalCount = _courses.length;
    final pubCount = _courses.where((c) => c['is_published'] != false).length;
    final paidCount = _courses.where((c) => c['is_paid'] == true).length;
    final freeCount = totalCount - paidCount;

    final q = _courseSearch.trim().toLowerCase();
    final filtered = _courses.where((c) {
      final isPaid = c['is_paid'] == true;
      final isPub = c['is_published'] != false;
      if (_courseFilter == 'paid' && !isPaid) return false;
      if (_courseFilter == 'free' && isPaid) return false;
      if (_courseFilter == 'hidden' && isPub) return false;
      if (q.isNotEmpty) {
        final hay = '${c['title'] ?? ''} ${c['category'] ?? ''} ${c['built_in_key'] ?? ''}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 92),
      children: [
        // Executive KPI Summary Banner
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0A1628), Color(0xFF132F4C)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0A1628).withValues(alpha: 0.18),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: Color(0xFF22D3EE), size: 18),
                  SizedBox(width: 6),
                  Text(
                    'لوحة التحكم التنفيذية للدورات التفاعلية',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildAdminKpiPill('الإجمالي', '$totalCount', const Color(0xFF38BDF8), Icons.library_books_rounded),
                  const SizedBox(width: 8),
                  _buildAdminKpiPill('منشورة', '$pubCount', const Color(0xFF4ADE80), Icons.check_circle_rounded),
                  const SizedBox(width: 8),
                  _buildAdminKpiPill('مدفوعة', '$paidCount', const Color(0xFFFBBF24), Icons.payments_rounded),
                  const SizedBox(width: 8),
                  _buildAdminKpiPill('مجانية', '$freeCount', const Color(0xFFC084FC), Icons.card_giftcard_rounded),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Instant Search Bar
        TextField(
          onChanged: (v) => setState(() => _courseSearch = v),
          decoration: InputDecoration(
            hintText: 'ابحث باسم الدورة أو التخصص (مثل: موسوعة، ECG، تخدير)...',
            hintStyle: const TextStyle(fontSize: 12.5),
            prefixIcon: const Icon(Icons.search_rounded, size: 20, color: LamhahColors.navy),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in <(String, String)>[
                ('all', 'الكل ($totalCount)'),
                ('paid', 'مدفوعة ($paidCount)'),
                ('free', 'مجانية ($freeCount)'),
                ('hidden', 'مخفية (${totalCount - pubCount})'),
              ])
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(
                      f.$2,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: _courseFilter == f.$1 ? Colors.white : LamhahColors.navy,
                      ),
                    ),
                    selected: _courseFilter == f.$1,
                    selectedColor: LamhahColors.navy,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: _courseFilter == f.$1 ? Colors.transparent : Colors.grey.shade300,
                    ),
                    onSelected: (_) => setState(() => _courseFilter = f.$1),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text(
                'لا توجد دورات مطابقة للبحث أو الفلتر المحدد.',
                style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w700),
              ),
            ),
          ),

        // Ultra-Luxury Course Cards
        for (int i = 0; i < filtered.length; i++)
          Builder(
            builder: (_) {
              final c = filtered[i];
              final isPaid = c['is_paid'] == true;
              final isPub = c['is_published'] != false;
              final usd = c['price_usd'] ?? 0;
              final yer = c['price_yer'] ?? 0;
              final passPct = c['pass_percentage'] ?? 70;
              final retakeFee = c['retake_fee_yer'] ?? 1000;
              final builtIn = (c['built_in_key'] ?? '').toString();
              final modsCount = (c['modules_json'] as List?)?.length ?? 0;
              final casesCount = (c['cases_json'] as List?)?.length ?? 0;
              final examCount = (c['exam_json'] as List?)?.length ?? 0;

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top status accent bar
                    Container(
                      height: 4,
                      width: double.infinity,
                      color: isPub ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: LamhahColors.navy.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                    color: LamhahColors.navy,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  (c['title'] ?? '').toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14.5,
                                    color: LamhahColors.navy,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isPub ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isPub ? const Color(0xFF86EFAC) : const Color(0xFFFCD34D),
                                  ),
                                ),
                                child: Text(
                                  isPub ? 'منشورة' : 'مخفية',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: isPub ? const Color(0xFF166534) : const Color(0xFF92400E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Rich Metadata Pills
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _buildMetaBadge(
                                Icons.payments_rounded,
                                isPaid ? '\$$usd • $yer ر.ي' : 'مجانية 100%',
                                isPaid ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7),
                                isPaid ? const Color(0xFF92400E) : const Color(0xFF166534),
                              ),
                              _buildMetaBadge(
                                Icons.refresh_rounded,
                                'إعادة الاختبار: $retakeFee ر.ي',
                                const Color(0xFFE0F2FE),
                                const Color(0xFF0369A1),
                              ),
                              _buildMetaBadge(
                                Icons.verified_rounded,
                                'النجاح: $passPct%',
                                const Color(0xFFF3E8FF),
                                const Color(0xFF6B21A8),
                              ),
                              _buildMetaBadge(
                                Icons.category_rounded,
                                '${c['category'] ?? 'طب سريري'}',
                                const Color(0xFFF1F5F9),
                                const Color(0xFF334155),
                              ),
                            ],
                          ),

                          if (builtIn != 'ecg_mastery' && (modsCount > 0 || casesCount > 0 || examCount > 0)) ...[
                            const SizedBox(height: 8),
                            Text(
                              'المحتوى المضاف: $modsCount وحدة • $casesCount حالة • $examCount سؤال اختبار',
                              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                            ),
                          ],

                          const SizedBox(height: 12),
                          const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          const SizedBox(height: 10),

                          // Clean Aligned Action Row
                          Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: ElevatedButton.icon(
                                  onPressed: () => _openCourseForm(existing: c),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: LamhahColors.navy,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                                    elevation: 0,
                                  ),
                                  icon: const Icon(Icons.price_change_rounded, size: 16, color: Color(0xFF22D3EE)),
                                  label: const Text('السعر والبيانات', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                flex: 4,
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    await Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => InteractiveCourseContentEditorPage(course: c),
                                      ),
                                    );
                                    _loadAll();
                                  },
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                                  ),
                                  icon: const Icon(Icons.edit_note_rounded, size: 16, color: LamhahColors.navy),
                                  label: const Text('المحتوى', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: LamhahColors.navy)),
                                ),
                              ),
                              const SizedBox(width: 6),
                              OutlinedButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => buildDeferredInteractiveCoursePage({
                                      ...c,
                                      'is_admin_preview': true,
                                    }),
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                                  minimumSize: const Size(42, 40),
                                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                                ),
                                child: const Icon(Icons.visibility_rounded, size: 17, color: LamhahColors.navy),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildEnrollmentRequestsTab() {
    if (_enrollmentRequests.isEmpty) {
      return const Center(child: Text('لا توجد طلبات اشتراك للدورات التفاعلية حتى الآن.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: _enrollmentRequests.length,
      itemBuilder: (_, i) {
        final r = _enrollmentRequests[i];
        final status = (r['status'] ?? 'pending').toString();
        final course = _courses.firstWhere(
          (c) => c['id'].toString() == r['course_id'].toString(),
          orElse: () => {'title': 'دورة تفاعلية'},
        );
        final user = _instructors.firstWhere(
          (u) => u['id'].toString() == r['user_id'].toString(),
          orElse: () => {'full_name': r['user_id'].toString(), 'email': ''},
        );
        final receiptUrl = (r['receipt_url'] ?? '').toString();
        final usd = num.tryParse('${r['amount_usd'] ?? 0}') ?? 0;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${course['title'] ?? 'دورة تفاعلية'}',
                        style: const TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy, fontSize: 14.5),
                      ),
                    ),
                    Chip(
                      backgroundColor: status == 'approved'
                          ? const Color(0xFFDCFCE7)
                          : status == 'rejected'
                              ? const Color(0xFFFEE2E2)
                              : const Color(0xFFFEF3C7),
                      label: Text(
                        status == 'approved'
                            ? 'مقبول ✅'
                            : status == 'rejected'
                                ? 'مرفوض ❌'
                                : 'قيد المراجعة ⏳',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                Text('الطالب: ${user['full_name'] ?? ''} (${user['email'] ?? ''})', style: const TextStyle(fontSize: 12.5)),
                Text(
                  'المبلغ: ${PlatformConfig.instance.formatPriceUsd(usd)} • طريقة الدفع: ${r['payment_method_name'] ?? '-'}',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFB7791F)),
                ),
                if (receiptUrl.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  FutureBuilder<String>(
                    future: _resolveReceiptUrl(receiptUrl),
                    builder: (ctx, snap) {
                      final resolved = snap.data ?? receiptUrl;
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          height: 150,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return InkWell(
                        onTap: () => showDialog(
                          context: context,
                          builder: (dCtx) => Dialog(
                            insetPadding: const EdgeInsets.all(14),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppBar(
                                  title: const Text('معاينة إيصال التحويل'),
                                  backgroundColor: LamhahColors.navy,
                                  foregroundColor: Colors.white,
                                  automaticallyImplyLeading: false,
                                  actions: [
                                    IconButton(
                                      icon: const Icon(Icons.close),
                                      onPressed: () => Navigator.pop(dCtx),
                                    ),
                                  ],
                                ),
                                Flexible(
                                  child: InteractiveViewer(
                                    child: Image.network(
                                      resolved,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => const Padding(
                                        padding: EdgeInsets.all(24),
                                        child: Text('تعذر عرض صورة الإيصال'),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            resolved,
                            height: 170,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Text('تعذر عرض صورة الإيصال'),
                          ),
                        ),
                      );
                    },
                  ),
                ],
                if (status == 'pending') ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            try {
                              await supabase.from('interactive_course_enrollments').update({
                                'status': 'approved',
                                'reviewed_at': DateTime.now().toIso8601String(),
                              }).eq('id', r['id']);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('✅ تم تفعيل اشتراك الطالب في الدورة'),
                                    backgroundColor: Color(0xFF0F766E),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('تعذر تنفيذ الموافقة: $e'), backgroundColor: const Color(0xFFB91C1C)),
                                );
                              }
                            }
                            _loadAll();
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F766E), foregroundColor: Colors.white),
                          icon: const Icon(Icons.check_circle_rounded, size: 18),
                          label: const Text('موافقة وتفعيل'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            try {
                              await supabase.from('interactive_course_enrollments').update({
                                'status': 'rejected',
                                'reviewed_at': DateTime.now().toIso8601String(),
                              }).eq('id', r['id']);
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('تعذر تنفيذ الرفض: $e'), backgroundColor: const Color(0xFFB91C1C)),
                                );
                              }
                            }
                            _loadAll();
                          },
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
                          icon: const Icon(Icons.cancel_rounded, size: 18),
                          label: const Text('رفض'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String> _resolveReceiptUrl(String rawUrl) async {
    try {
      const marker = '/receipts/';
      final idx = rawUrl.indexOf(marker);
      final storagePath = idx >= 0
          ? Uri.decodeComponent(rawUrl.substring(idx + marker.length).split('?').first)
          : rawUrl;
      return await supabase.storage.from('receipts').createSignedUrl(storagePath, 3600);
    } catch (_) {
      return rawUrl;
    }
  }

  Widget _buildPermissionsTab() {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = _instructors.where((u) {
      if (q.isEmpty) return true;
      final name = (u['full_name'] ?? '').toString().toLowerCase();
      final email = (u['email'] ?? '').toString().toLowerCase();
      return name.contains(q) || email.contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ابحث باسم المدرب أو بريده الإلكتروني لمنح التصريح...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 80),
            itemCount: filtered.length,
            itemBuilder: (_, i) {
              final u = filtered[i];
              final uid = u['id'].toString();
              final role = (u['role'] ?? 'student').toString();
              final isAdmin = role == 'admin' || role == 'super_admin';
              final permitted = isAdmin || _permittedUserIds.contains(uid);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: SwitchListTile(
                  title: Text(
                    (u['full_name'] ?? u['email'] ?? 'مستخدم').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  subtitle: Text('${u['email'] ?? ''} • الدور: $role'),
                  value: permitted,
                  activeThumbColor: LamhahColors.navy,
                  onChanged: isAdmin ? null : (v) => _toggleInstructorPermission(uid, v),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildGlobalTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('تفعيل الدورات التفاعلية للطلاب', style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('عند الإيقاف تبقى مفتوحة للأدمن دائماً وتُخفى عن الطلاب.'),
                activeThumbColor: LamhahColors.navy,
                value: _globalEnabled,
                onChanged: (v) => _saveGlobal(enabled: v),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('جعل الدورات التفاعلية مدفوعة (باقات VIP)', style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('عند التفعيل تتطلب اشتراكاً فعالاً أو فترة تجربة/اشتراك في النظام الآخر.'),
                activeThumbColor: Color(0xFF22D3EE),
                value: _globalPaid,
                onChanged: (v) => _saveGlobal(paid: v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Interactive Content Editor for any Interactive Course (Modules, Cases, Flashcards, Exam Questions).
class InteractiveCourseContentEditorPage extends StatefulWidget {
  final Map<String, dynamic> course;
  const InteractiveCourseContentEditorPage({super.key, required this.course});

  @override
  State<InteractiveCourseContentEditorPage> createState() =>
      _InteractiveCourseContentEditorPageState();
}

class _InteractiveCourseContentEditorPageState
    extends State<InteractiveCourseContentEditorPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  late List<Map<String, dynamic>> _modules;
  late List<Map<String, dynamic>> _cases;
  late List<Map<String, dynamic>> _flashcards;
  late List<Map<String, dynamic>> _exam;
  bool _saving = false;
  String _editorSearch = '';
  int _editorPage = 0;
  static const int _editorPerPage = 30;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _tabs.addListener(() {
      if (mounted) setState(() => _editorPage = 0);
    });
    _modules = List<Map<String, dynamic>>.from((widget.course['modules_json'] as List?) ?? []);
    _cases = List<Map<String, dynamic>>.from((widget.course['cases_json'] as List?) ?? []);
    _flashcards = List<Map<String, dynamic>>.from((widget.course['flashcards_json'] as List?) ?? []);
    _exam = List<Map<String, dynamic>>.from((widget.course['exam_json'] as List?) ?? []);

    final builtInKey = (widget.course['built_in_key'] ?? '').toString().trim();
    if (BuiltInCourseContentRegistry.hasDefaults(builtInKey)) {
      final defaults = BuiltInCourseContentRegistry.loadDefaults(builtInKey);
      if (_modules.isEmpty) _modules = defaults['modules']!;
      if (_cases.isEmpty) _cases = defaults['cases']!;
      if (_flashcards.isEmpty) _flashcards = defaults['flashcards']!;
      if (_exam.isEmpty) _exam = defaults['exam']!;
    }
    if (_modules.isEmpty && _cases.isNotEmpty) {
      _tabs.index = 1;
    }
  }

  Future<void> _restoreBuiltInDefaults() async {
    final builtInKey = (widget.course['built_in_key'] ?? '').toString().trim();
    if (!BuiltInCourseContentRegistry.hasDefaults(builtInKey)) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Icon(Icons.restore_rounded, color: Color(0xFFD97706)),
              SizedBox(width: 8),
              Text('استعادة النسخة الأصلية', style: TextStyle(fontWeight: FontWeight.w900)),
            ],
          ),
          content: const Text(
            'سيتم استعادة جميع الوحدات والحالات والبطاقات وأسئلة الاختبار إلى النسخة الأصلية المدمجة، وحفظها في قاعدة البيانات.\n\nهل تريد المتابعة؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.restore_rounded, size: 18),
              label: const Text('نعم، استعادة الأصل'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final defaults = BuiltInCourseContentRegistry.loadDefaults(builtInKey);
    setState(() {
      _modules = defaults['modules']!;
      _cases = defaults['cases']!;
      _flashcards = defaults['flashcards']!;
      _exam = defaults['exam']!;
      _editorPage = 0;
    });
    await _saveToDb();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ تم استعادة النسخة الأصلية الكاملة وحفظها بنجاح'),
          backgroundColor: Color(0xFF0F766E),
        ),
      );
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _saveToDb() async {
    setState(() => _saving = true);
    try {
      await supabase.from('interactive_courses').update({
        'modules_json': _modules,
        'cases_json': _cases,
        'flashcards_json': _flashcards,
        'exam_json': _exam,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', widget.course['id']);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ محتوى الدورة التفاعلية بنجاح ✅'), backgroundColor: Color(0xFF0F766E)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر الحفظ: $e'), backgroundColor: Colors.red.shade700),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addOrEditModule({int? editIndex}) async {
    final existing = editIndex != null ? _modules[editIndex] : null;
    final t = TextEditingController(text: existing?['title']?.toString() ?? '');
    final b = TextEditingController(text: existing?['body']?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(editIndex == null ? 'إضافة وحدة منهجية' : 'تعديل الوحدة المنهجية'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: t, decoration: const InputDecoration(labelText: 'عنوان الوحدة *')),
              const SizedBox(height: 8),
              TextField(controller: b, maxLines: 6, decoration: const InputDecoration(labelText: 'الشرح السريري التفصيلي *')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(editIndex == null ? 'إضافة' : 'حفظ التعديل')),
        ],
      ),
    );
    if (ok == true && t.text.trim().isNotEmpty) {
      final item = {'title': t.text.trim(), 'body': b.text.trim()};
      setState(() {
        if (editIndex == null) {
          _modules.add(item);
        } else {
          _modules[editIndex] = item;
        }
      });
      await _saveToDb();
    }
  }

  Future<void> _addOrEditFlashcard({int? editIndex}) async {
    final existing = editIndex != null ? _flashcards[editIndex] : null;
    final q = TextEditingController(text: existing?['q']?.toString() ?? '');
    final a = TextEditingController(text: existing?['a']?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(editIndex == null ? 'إضافة بطاقة استذكار' : 'تعديل بطاقة الاستذكار'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: q, decoration: const InputDecoration(labelText: 'السؤال (الوجه الأمامي) *')),
              const SizedBox(height: 8),
              TextField(controller: a, maxLines: 4, decoration: const InputDecoration(labelText: 'الإجابة الذهبية (الوجه الخلفي) *')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(editIndex == null ? 'إضافة' : 'حفظ التعديل')),
        ],
      ),
    );
    if (ok == true && q.text.trim().isNotEmpty) {
      final item = {'q': q.text.trim(), 'a': a.text.trim()};
      setState(() {
        if (editIndex == null) {
          _flashcards.add(item);
        } else {
          _flashcards[editIndex] = item;
        }
      });
      await _saveToDb();
    }
  }

  Future<void> _addOrEditQuestion({required bool isExam, int? editIndex}) async {
    final list = isExam ? _exam : _cases;
    final existing = editIndex != null ? list[editIndex] : null;
    final existingOpts = List<String>.from((existing?['options'] as List?) ?? []);
    final title = TextEditingController(text: existing?['title']?.toString() ?? '');
    final q = TextEditingController(text: existing?['question']?.toString() ?? '');
    final o1 = TextEditingController(text: existingOpts.isNotEmpty ? existingOpts[0] : '');
    final o2 = TextEditingController(text: existingOpts.length > 1 ? existingOpts[1] : '');
    final o3 = TextEditingController(text: existingOpts.length > 2 ? existingOpts[2] : '');
    final o4 = TextEditingController(text: existingOpts.length > 3 ? existingOpts[3] : '');
    final exp = TextEditingController(text: existing?['explanation']?.toString() ?? '');
    int correct = (existing?['correctIndex'] as int?) ?? 0;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(editIndex == null
              ? (isExam ? 'إضافة سؤال للاختبار النهائي' : 'إضافة حالة سريرية تفاعلية')
              : (isExam ? 'تعديل سؤال الاختبار' : 'تعديل الحالة السريرية')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان الحالة / السؤال *')),
                TextField(controller: q, maxLines: 2, decoration: const InputDecoration(labelText: 'نص السؤال السريري *')),
                TextField(controller: o1, decoration: const InputDecoration(labelText: 'الخيار 1 *')),
                TextField(controller: o2, decoration: const InputDecoration(labelText: 'الخيار 2 *')),
                TextField(controller: o3, decoration: const InputDecoration(labelText: 'الخيار 3')),
                TextField(controller: o4, decoration: const InputDecoration(labelText: 'الخيار 4')),
                DropdownButtonFormField<int>(
                  value: correct.clamp(0, 3),
                  decoration: const InputDecoration(labelText: 'الإجابة الصحيحة'),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('الخيار 1')),
                    DropdownMenuItem(value: 1, child: Text('الخيار 2')),
                    DropdownMenuItem(value: 2, child: Text('الخيار 3')),
                    DropdownMenuItem(value: 3, child: Text('الخيار 4')),
                  ],
                  onChanged: (v) => setDlg(() => correct = v ?? 0),
                ),
                TextField(controller: exp, maxLines: 2, decoration: const InputDecoration(labelText: 'الشرح العلمي للإجابة')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(editIndex == null ? 'إضافة' : 'حفظ التعديل')),
          ],
        ),
      ),
    );
    if (ok == true && q.text.trim().isNotEmpty) {
      final opts = [o1.text.trim(), o2.text.trim(), o3.text.trim(), o4.text.trim()]
          .where((e) => e.isNotEmpty)
          .toList();
      final item = {
        'title': title.text.trim().isEmpty ? 'سؤال سريري' : title.text.trim(),
        'question': q.text.trim(),
        'options': opts,
        'correctIndex': correct.clamp(0, opts.isEmpty ? 0 : opts.length - 1),
        'explanation': exp.text.trim(),
      };
      setState(() {
        if (editIndex == null) {
          list.add(item);
        } else {
          list[editIndex] = item;
        }
      });
      await _saveToDb();
    }
  }

  String _builtInSummary(String key) {
    switch (key) {
      case 'clinical_cases_encyclopedia':
        return '24 تخصصاً طبياً وتمريضياً • 1,200 حالة سريرية فريدة • 240 سؤال اختبار نهائي';
      case 'anesthesia_pharmacology_mastery':
        return '8 وحدات سريرية • محاكي دوائي تفاعلي • 100 سيناريو غرفة عمليات • 20 بطاقة • اختبار نهائي';
      case 'ecg_mastery':
        return '7 وحدات سريرية • محاكي مونيتور حي لـ 10 نظم قلبية • حالات طوارئ • بطاقات • اختبار نهائي';
      case 'antibiotics_mastery':
        return '8 وحدات موسعة • 16 درساً • 100 حالة اختيار مضاد حيوي • بطاقات • اختبار نهائي';
      case 'community_pharmacy_mastery':
        return 'وحدات الصيدلة المجتمعية والأدوية اللاوصفية OTC • حالات صيدلانية • اختبار نهائي';
      default:
        return 'دورة تفاعلية مدمجة بالكامل (وحدات منهجية + محاكيات/حالات سريرية + بطاقات + اختبار نهائي رسمي)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final builtInKey = (widget.course['built_in_key'] ?? '').toString().trim();
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: Text('محرر المحتوى: ${widget.course['title'] ?? ''}'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        actions: [
          if (BuiltInCourseContentRegistry.hasDefaults(builtInKey))
            IconButton(
              tooltip: 'استعادة النسخة الأصلية',
              icon: const Icon(Icons.restore_rounded, color: Color(0xFFFBBF24)),
              onPressed: _saving ? null : _restoreBuiltInDefaults,
            ),
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF22D3EE))),
            )
          else
            IconButton(
              tooltip: 'حفظ جميع التعديلات',
              icon: const Icon(Icons.save_rounded, color: Color(0xFF22D3EE)),
              onPressed: _saveToDb,
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          indicatorColor: const Color(0xFF22D3EE),
          labelColor: const Color(0xFF22D3EE),
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'الوحدات (${_modules.length})'),
            Tab(text: 'الحالات (${_cases.length})'),
            Tab(text: 'البطاقات (${_flashcards.length})'),
            Tab(text: 'الاختبار (${_exam.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (builtInKey.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(14, 12, 14, 4),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0A1628), Color(0xFF132F4C)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF22D3EE).withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_rounded, color: Color(0xFF4ADE80), size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'محتوى مدمج جاهز ونشط 100% ($builtInKey)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _builtInSummary(builtInKey),
                    style: const TextStyle(
                      color: Color(0xFF99F6E4),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'التبويبات بالأسفل مخصصة لإضافة محتوى إضافي مخصص من قاعدة البيانات فوق المحتوى المدمج.',
                    style: TextStyle(color: Colors.white70, fontSize: 11.5),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => buildDeferredInteractiveCoursePage({
                            ...widget.course,
                            'is_admin_preview': true,
                          }),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D9488),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.visibility_rounded, size: 18),
                      label: const Text(
                        'معاينة كامل المحتوى المدمج والإجابات الصحيحة',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
        children: [
          _buildListTab(
            items: _modules,
            addLabel: 'إضافة وحدة منهجية',
            onAdd: () => _addOrEditModule(),
            onEdit: (i) => _addOrEditModule(editIndex: i),
            titleOf: (m) => '${m['title'] ?? ''}',
            subOf: (m) => '${m['body'] ?? ''}',
          ),
          _buildListTab(
            items: _cases,
            addLabel: 'إضافة حالة سريرية',
            onAdd: () => _addOrEditQuestion(isExam: false),
            onEdit: (i) => _addOrEditQuestion(isExam: false, editIndex: i),
            titleOf: (m) => '${m['title'] ?? ''}',
            subOf: (m) => '${m['question'] ?? ''}',
          ),
          _buildListTab(
            items: _flashcards,
            addLabel: 'إضافة بطاقة استذكار',
            onAdd: () => _addOrEditFlashcard(),
            onEdit: (i) => _addOrEditFlashcard(editIndex: i),
            titleOf: (m) => '${m['q'] ?? ''}',
            subOf: (m) => '${m['a'] ?? ''}',
          ),
          _buildListTab(
            items: _exam,
            addLabel: 'إضافة سؤال اختبار',
            onAdd: () => _addOrEditQuestion(isExam: true),
            onEdit: (i) => _addOrEditQuestion(isExam: true, editIndex: i),
            titleOf: (m) => '${m['title'] ?? ''}',
            subOf: (m) => '${m['question'] ?? ''}',
          ),
        ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListTab({
    required List<Map<String, dynamic>> items,
    required String addLabel,
    required VoidCallback onAdd,
    required void Function(int index) onEdit,
    required String Function(Map<String, dynamic>) titleOf,
    required String Function(Map<String, dynamic>) subOf,
  }) {
    final q = _editorSearch.trim().toLowerCase();
    final indexed = <int>[];
    for (int i = 0; i < items.length; i++) {
      if (q.isEmpty) {
        indexed.add(i);
      } else {
        final t = titleOf(items[i]).toLowerCase();
        final s = subOf(items[i]).toLowerCase();
        final sp = (items[i]['specialty'] ?? items[i]['id'] ?? '').toString().toLowerCase();
        if (t.contains(q) || s.contains(q) || sp.contains(q)) {
          indexed.add(i);
        }
      }
    }
    final totalPages = (indexed.length / _editorPerPage).ceil().clamp(1, 9999);
    final safePage = _editorPage.clamp(0, totalPages - 1);
    final start = safePage * _editorPerPage;
    final end = (start + _editorPerPage).clamp(0, indexed.length);
    final pageIndices = indexed.sublist(start, end);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onAdd,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                icon: const Icon(Icons.add_circle_rounded, color: Color(0xFF22D3EE)),
                label: Text(addLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
        if (items.length > 10) ...[
          const SizedBox(height: 10),
          TextField(
            decoration: InputDecoration(
              hintText: 'ابحث في ${items.length} عنصر (بالعنوان، النص، أو التخصص)...',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onChanged: (v) => setState(() {
              _editorSearch = v;
              _editorPage = 0;
            }),
          ),
        ],
        if (indexed.length > _editorPerPage) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'عرض ${start + 1} - $end من أصل ${indexed.length} عنصر',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: safePage > 0 ? () => setState(() => _editorPage = safePage - 1) : null,
                  ),
                  Text('${safePage + 1} / $totalPages', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: safePage < totalPages - 1 ? () => setState(() => _editorPage = safePage + 1) : null,
                  ),
                ],
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        for (final realIdx in pageIndices)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              onTap: () => onEdit(realIdx),
              leading: CircleAvatar(
                radius: 16,
                backgroundColor: LamhahColors.navy.withOpacity(0.1),
                child: Text(
                  '${realIdx + 1}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: LamhahColors.navy),
                ),
              ),
              title: Text(titleOf(items[realIdx]), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(subOf(items[realIdx]), maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'تعديل',
                    icon: const Icon(Icons.edit_rounded, color: LamhahColors.navy),
                    onPressed: () => onEdit(realIdx),
                  ),
                  IconButton(
                    tooltip: 'حذف',
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                    onPressed: () async {
                      setState(() => items.removeAt(realIdx));
                      await _saveToDb();
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Dynamic Interactive Course Player for any custom interactive course created by Admin or Permitted Instructor.
class DynamicInteractiveCoursePage extends StatefulWidget {
  final Map<String, dynamic> course;
  const DynamicInteractiveCoursePage({super.key, required this.course});

  @override
  State<DynamicInteractiveCoursePage> createState() =>
      _DynamicInteractiveCoursePageState();
}

class _DynamicInteractiveCoursePageState
    extends State<DynamicInteractiveCoursePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  int _cardIdx = 0;
  bool _flipped = false;
  final Map<int, int> _casePicked = {};
  final Map<int, int> _examPicked = {};

  late Map<String, dynamic> _courseData;
  bool _loadingDetails = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
    _courseData = Map<String, dynamic>.from(widget.course);
    if (_courseData['modules_json'] == null || _courseData['exam_json'] == null) {
      _fetchFullCourseDetails();
    }
  }

  Future<void> _fetchFullCourseDetails() async {
    final cid = (_courseData['id'] ?? '').toString();
    if (cid.isEmpty) return;
    final uid = supabase.auth.currentUser?.id;
    final cacheKey = 'ic_course_detail_v1_$cid';
    final cached = LamhahPerfCache.instance.get<Map>(cacheKey, uid: uid);
    if (cached != null && cached.isNotEmpty) {
      _courseData = {..._courseData, ...Map<String, dynamic>.from(cached)};
      _loadingDetails = false;
      if (mounted) setState(() {});
    } else {
      setState(() => _loadingDetails = true);
    }
    try {
      final row = await supabase
          .from('interactive_courses')
          .select('modules_json, cases_json, flashcards_json, exam_json, pass_percentage, retake_fee_yer, exam_duration_minutes')
          .eq('id', cid)
          .maybeSingle();
      if (row != null && mounted) {
        final fresh = Map<String, dynamic>.from(row);
        LamhahPerfCache.instance.set(cacheKey, fresh, uid: uid);
        setState(() {
          _courseData = {..._courseData, ...fresh};
          _loadingDetails = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingDetails = false);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mods = List<Map<String, dynamic>>.from((_courseData['modules_json'] as List?) ?? []);
    final cases = List<Map<String, dynamic>>.from((_courseData['cases_json'] as List?) ?? []);
    final cards = List<Map<String, dynamic>>.from((_courseData['flashcards_json'] as List?) ?? []);
    final exam = List<Map<String, dynamic>>.from((_courseData['exam_json'] as List?) ?? []);

    if (_loadingDetails) {
      return Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          title: Text((_courseData['title'] ?? 'دورة تفاعلية').toString()),
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
        ),
        body: const LuxuryPageSkeleton(cardCount: 4),
      );
    }

    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: Text((widget.course['title'] ?? 'دورة تفاعلية').toString()),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          indicatorColor: Color(0xFF22D3EE),
          labelColor: Color(0xFF22D3EE),
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'المنهج (${mods.length})'),
            const Tab(text: 'الخرائط والمحاكاة'),
            Tab(text: 'الحالات (${cases.length})'),
            Tab(text: 'البطاقات (${cards.length})'),
            Tab(text: 'الاختبار (${exam.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          mods.isEmpty
              ? const Center(child: Text('لم تتم إضافة وحدات منهجية بعد.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: mods.length,
                  itemBuilder: (_, i) {
                    final m = mods[i];
                    final body = (m['content'] ?? m['body'] ?? '').toString();
                    final summary = (m['summary'] ?? '').toString();
                    final dur = (m['duration'] ?? '').toString();
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: ExpansionTile(
                        initiallyExpanded: i == 0,
                        title: Text(
                          '${m['title'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy),
                        ),
                        subtitle: (dur.isNotEmpty || summary.isNotEmpty)
                            ? Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  [if (dur.isNotEmpty) '⏱ $dur', if (summary.isNotEmpty) summary].join(' • '),
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                ),
                              )
                            : null,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                RichMedicalLessonRenderer(
                                  rawContent: body,
                                  comparisonTable: (m['comparison_table'] is List)
                                      ? List<Map<String, dynamic>>.from(
                                          (m['comparison_table'] as List)
                                              .whereType<Map>()
                                              .map((e) => Map<String, dynamic>.from(e)),
                                        )
                                      : null,
                                  accentColor: LamhahColors.navy,
                                ),
                                LessonAskQuestionCard(
                                  courseType: 'interactive',
                                  courseId: (widget.course['id'] ?? '').toString(),
                                  courseTitle: (widget.course['title'] ?? 'دورة تفاعلية').toString(),
                                  lessonId: 'module_${i + 1}',
                                  lessonTitle: (m['title'] ?? '').toString().trim().isEmpty
                                      ? 'الوحدة ${i + 1}'
                                      : (m['title'] ?? '').toString(),
                                  instructorId: (widget.course['instructor_id'] ?? '').toString().trim().isEmpty
                                      ? null
                                      : (widget.course['instructor_id'] ?? '').toString(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
          _buildMindMapAndSimulatorTab(),
          _buildCasesList(cases),
          cards.isEmpty
              ? const Center(child: Text('لم تتم إضافة بطاقات استذكار بعد.'))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    GestureDetector(
                      onTap: () => setState(() => _flipped = !_flipped),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 210),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: _flipped ? const Color(0xFFFDF6E3) : LamhahColors.navy,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Color(0xFF22D3EE), width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _flipped
                              ? '${cards[_cardIdx]['a'] ?? cards[_cardIdx]['back'] ?? cards[_cardIdx]['answer'] ?? cards[_cardIdx]['definition'] ?? ''}'
                              : '${cards[_cardIdx]['q'] ?? cards[_cardIdx]['front'] ?? cards[_cardIdx]['question'] ?? cards[_cardIdx]['term'] ?? ''}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _flipped ? LamhahColors.navy : Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        OutlinedButton(
                          onPressed: () => setState(() {
                            _cardIdx = (_cardIdx - 1 + cards.length) % cards.length;
                            _flipped = false;
                          }),
                          child: const Text('السابقة'),
                        ),
                        Text('${_cardIdx + 1} / ${cards.length}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        OutlinedButton(
                          onPressed: () => setState(() {
                            _cardIdx = (_cardIdx + 1) % cards.length;
                            _flipped = false;
                          }),
                          child: const Text('التالية'),
                        ),
                      ],
                    ),
                  ],
                ),
          exam.isEmpty
              ? const Center(child: Text('لم تتم إضافة أسئلة اختبار بعد.'))
              : InteractiveExamWidget(
                  course: widget.course,
                  exam: exam,
                ),
        ],
      ),
    );
  }

  int _simIdx = 0;

  Widget _buildMindMapAndSimulatorTab() {
    final slug = (widget.course['slug'] ?? '').toString();
    final List<Map<String, dynamic>> mindMapNodes;
    final List<Map<String, String>> simScenarios;
    String simTitle;

    if (slug == 'immunization-yemen-who-mastery') {
      simTitle = '💉 محاكي قرارات التحصين وجدول التطعيم اليمني (EPI Live Lab)';
      mindMapNodes = [
        {
          'title': '📅 جدول التحصين اليمني السريع (MoPHP / WHO)',
          'color': 0xFF0F766E,
          'items': [
            'الولادة (0–24س): BCG (0.05ml ID أيسر) + OPV-0 + HepB-0 (IM فخذ أيمن)',
            '6 و 10 أسابيع: الخماسي + PCV-13 + OPV + الروتا الفموي',
            '14 أسبوعاً: الخماسي 3 + PCV-3 + IPV-1 (فصل ≥2.5سم) + OPV-3',
            '9 و 18 شهراً: MR (0.5ml SC ذراع أيمن) + OPV + فيتامين أ (100k ثم 200k IU)',
          ]
        },
        {
          'title': '❄️ سلسلة التبريد، راصد VVM، واختبار الرج',
          'color': 0xFF0369A1,
          'items': [
            'الحرارة المثالية: +2°C إلى +8°C + تكييف أكياس الثلج حتى 0°C قبل الحمل',
            'VVM المرحلة 1 و 2: صالح ✅ | المرحلة 3 و 4: يُتلف فوراً ❌',
            'اللقاحات المحلولة (BCG / MR): تُتلف بعد 6 ساعات أو نهاية الجلسة أيهما أسبق',
            'اللقاح الخماسي / Td / HepB: حساسة للتجميد ← تُفحص باختبار الرج (Shake Test)',
          ]
        },
        {
          'title': '🎯 زوايا الحقن الآمن وتعويض الجرعات (Catch-Up)',
          'color': 0xFF6D28D9,
          'items': [
            'ID (BCG): 10–15° | SC (MR): 45° | IM (الخماسي/PCV/IPV): 90° في الفخذ الأمامي الوحشي',
            'ممنوع الحقن في الإلية (Buttock) للرضع (خطر العصب الوركي)',
            'قاعدة Catch-Up: لا تُعد السلسلة أبداً (Never Restart)؛ الفاصل الأدنى 28 يوماً',
            'الزكام الخفيف وحرارة <38.5°C والمضادات الحيوية وسوء التغذية: موانع كاذبة (طعّم اليوم!)',
          ]
        },
        {
          'title': '🚨 طوارئ صدمة الحساسية المفرطة (AEFI & Anaphylaxis)',
          'color': 0xFFB91C1C,
          'items': [
            'المراقبة الإلزامية: 15–30 دقيقة بعد كل تطعيم داخل المركز الصحي',
            'الدواء الأول المنقذ للحياة: Epinephrine 1:1000 IM فوراً بجرعة 0.01 ml/kg',
            'الطفل 10 كجم ← 0.1 ml IM | 15 كجم ← 0.15 ml IM | الحد الأقصى للطفل 0.3 ml',
            'تكرار كل 5–15 دقيقة + أكسجين + Normal Saline 20 ml/kg + نقل للمستشفى',
          ]
        },
      ];
      simScenarios = [
        {
          'label': 'راصد VVM المرحلة 3',
          'input': 'انقطاع كهرباء 14 ساعة • قارورة OPV • المربع الداخلي يطابق لون الدائرة الخارجية',
          'result': '❌ القرار: إتلاف القارورة فوراً (VVM Stage 3 — Discard Point).\nاللقاح فقد فعاليته الحرارية ولا يجوز إعطاؤه لأي طفل.'
        },
        {
          'label': 'تعويض جرعات فائتة (6 أشهر)',
          'input': 'طفل عمره 6 أشهر • أخذ جرعة الولادة و 6 أسابيع فقط • انقطع 4 أشهر',
          'result': '✅ القرار: لا تُعد السلسلة أبداً (Never Restart)!\nأعطه اليوم: Penta-2 + PCV-2 + OPV-2 + Rota-2، والموعد القادم بعد 4 أسابيع (28 يوماً).'
        },
        {
          'label': 'صدمة حساسية (طفل 10 كجم)',
          'input': 'بعد 8 دقائق من لقاح MR • طفح شرى + تورم شفتين + صرير حنجري Stridor',
          'result': '🚨 القرار الفوري: Epinephrine 1:1000 IM في الفخذ الأمامي الوحشي بجرعة 0.1 ml (0.01 ml/kg) فوراً!\n+ استلقاء ورفع الساقين + أكسجين + تكرار كل 5–15 دقيقة عند اللزوم.'
        },
        {
          'label': 'اشتباه تجميد الخماسي (-2°C)',
          'input': 'ثلاجة المركز سجّلت -2°C • قوارير الخماسي ملاصقة للفريزر',
          'result': '🧪 القرار: إجراء اختبار الرج (WHO Shake Test) مع قارورة ضابطة مجمدة عمداً.\nإذا ترسبت القارورة المشتبه بها بسرعة الضابطة ← تالفة بالتجميد وتُتلف فوراً ❌.'
        },
        {
          'label': 'حامل بالأسبوع 24 (غير مطعمة)',
          'input': 'أول حمل • الأسبوع 24 • لم تأخذ Td من قبل',
          'result': '✅ القرار: Td1 اليوم (الأسبوع 24) + Td2 بعد 4 أسابيع (الأسبوع 28 — قبل الولادة بأسبوعين) لحماية 3 سنوات، ثم Td3 بعد 6 أشهر، Td4 بعد سنة، Td5 بعد سنة (حماية مدى الحياة).'
        },
      ];
    } else if (slug == 'clinical-lab-mastery') {
      simTitle = '🧪 محاكي تحليل ABG والشوارد الحي';
      mindMapNodes = [
        {'title': '🩸 CBC & الأنيميا', 'color': 0xFFB91C1C, 'items': ['MCV < 80: IDA (↓Ferritin, ↑RDW) vs Thalassemia (Mentzer < 13)', 'MCV 80–100: Retics > 2% (انحلال/نزف) vs < 2% (نخاع/كلى)', 'MCV > 100: B12 (↑MMA) vs Folate (MMA طبيعي)']},
        {'title': '🫁 ABG في 5 خطوات', 'color': 0xFF0369A1, 'items': ['pH < 7.35 Acidemia | > 7.45 Alkalemia', 'ROME: تنفسي عكسي | استقلابي طردي', 'AG = Na - (Cl+HCO3) | Winter: (1.5×HCO3)+8±2']},
        {'title': '🩺 الكلى والكبد والشوارد', 'color': 0xFF0F766E, 'items': ['Prerenal: BUN/Cr > 20, FENa < 1% | ATN: FENa > 2%, Muddy casts', 'Cholestatic: ↑ALP + ↑GGT | Synthetic: PT/INR الأسرع', 'Hyperkalemia ECG → Calcium Gluconate IV فوراً!']},
      ];
      simScenarios = [
        {'label': 'DKA (HAGMA)', 'input': 'pH 7.16 • PaCO2 23 • HCO3 10 • Na 130 • Cl 94', 'result': 'AG = 26 (HAGMA) • Winter = 23±2 (معاوضة مثالية) • العلاج: سوائل + أنسولين + مراقبة K+.'},
        {'label': 'Hyperkalemia', 'input': 'K+ 7.2 mEq/L • Peaked T waves + Wide QRS', 'result': '1) Calcium Gluconate 10% IV فوراً\n2) Insulin 10U + D50%\n3) Albuterol + غسيل كلى.'},
        {'label': 'Prerenal AKI', 'input': 'Cr 2.6 • BUN 68 • UNa 12 • FENa 0.4%', 'result': 'BUN/Cr = 26:1 (>20) + FENa < 1% = Prerenal AKI • العلاج: تعويض سوائل وريدية فوري.'},
      ];
    } else if (slug == 'er-icu-algorithms') {
      simTitle = '🚨 محاكي قرارات الطوارئ والعناية المركزة (ACLS / Shock)';
      mindMapNodes = [
        {'title': '⚡ ACLS السريع', 'color': 0xFFB91C1C, 'items': ['VF/pVT: صدمة 200J ← CPR دقيقتين ← Epinephrine ← Amiodarone 300mg', 'Asystole/PEA: لا صدمة! CPR + Epinephrine + 5 H\'s & 5 T\'s', 'Post-ROSC: SpO2 92–98% • MAP ≥ 65 • ECG/PCI']},
        {'title': '💉 الصدمات والرافعات', 'color': 0xFF7C2D12, 'items': ['Septic Shock: 30 mL/kg + مضادات خلال ساعة + Norepinephrine', 'Anaphylaxis: Epinephrine 0.3–0.5 mg IM في الفخذ فوراً', 'Tension Pneumothorax: Needle Decompression بدون انتظار الأشعة']},
        {'title': '🫁 جهاز التنفس (ARDS)', 'color': 0xFF0369A1, 'items': ['Vt = 6 mL/kg IBW | Pplat < 30 cmH2O', 'PaO2/FiO2 < 150 → Prone Positioning 16h/day', 'COPD + pH < 7.35 → BiPAP كخط أول']},
      ];
      simScenarios = [
        {'label': 'VF Arrest', 'input': 'بلا نبض • المونيتور: Ventricular Fibrillation', 'result': 'صدمة 200J فوراً ← CPR دقيقتين ← Epinephrine 1mg IV بعد الصدمة 2 ← Amiodarone 300mg بعد الصدمة 3.'},
        {'label': 'Unstable VT', 'input': 'HR 186 • BP 74/48 • ألم صدري + تشوش وعي', 'result': 'صدم كهربائي متزامن فوري (Synchronized Cardioversion 100J) — لا تؤخر للأدوية!'},
        {'label': 'Septic Shock', 'input': 'BP 76/44 • Lactate 4.8 • Temp 39.2', 'result': 'Hour-1 Bundle: مزرعتي دم ← مضادات واسعة فوراً ← 30 mL/kg سوائل ← Norepinephrine (MAP ≥ 65).'},
      ];
    } else if (slug == 'clinical-pharmacy-mastery') {
      simTitle = '💊 محاكي فحص الوصفة الطبية وكشف الأخطاء القاتلة';
      mindMapNodes = [
        {'title': '⚠️ تداخلات قاتلة', 'color': 0xFFB91C1C, 'items': ['Warfarin + Bactrim/Metronidazole → نزيف قاتل (↑↑INR)', 'Simvastatin + Clarithromycin → Rhabdomyolysis', 'Nitrates + Sildenafil → هبوط ضغط قاتل خلال دقائق']},
        {'title': '🩺 الكلى والحمل والأطفال', 'color': 0xFF0F766E, 'items': ['eGFR < 30: أوقف Metformin و Nitrofurantoin و NSAIDs', 'الحمل: ممنوع ACEi/ARB و Warfarin و Isotretinoin و Valproate', 'الأطفال: ممنوع Aspirin (Reye) و Codeine < 12 سنة']},
        {'title': '🚨 High-Alert (ISMP)', 'color': 0xFF1D4ED8, 'items': ['Methotrexate للروماتويد: أسبوعياً فقط وليس يومياً!', 'KCl IV: ممنوع IV Push أبداً — تسريب بطيء مخفّف', 'Triple Whammy: ACEi/ARB + Diuretic + NSAID = AKI']},
      ];
      simScenarios = [
        {'label': 'خطأ Methotrexate', 'input': 'Methotrexate 15 mg يومياً لالتهاب المفاصل الروماتويدي', 'result': '🚨 خطأ قاتل! يجب إيقاف الصرف فوراً وتعديله إلى مرة واحدة أسبوعياً فقط.'},
        {'label': 'خطأ Warfarin', 'input': 'Warfarin 5 mg + TMP-SMX (Bactrim) لالتهاب مسالك', 'result': '🚨 تداخل CYP2C9 شديد يرفع INR للنزف! استبدل المضاد ببديل آمن أو خفّض Warfarin وراقب INR.'},
        {'label': 'خطأ الحمل', 'input': 'Lisinopril 10 mg لمريضة حامل في الأسبوع 16', 'result': '🚨 ماسخ للجنين (Teratogen)! استبدله فوراً بـ Labetalol أو Nifedipine ER أو Methyldopa.'},
      ];
    } else {
      simTitle = '🦠 محاكي اختيار المضاد الحيوي التجريبي (Antibiotics Selector)';
      mindMapNodes = [
        {'title': '🛡️ تغطية MRSA', 'color': 0xFFB91C1C, 'items': ['IV: Vancomycin • Linezolid • Daptomycin (ممنوع للرئة!) • Ceftaroline', 'PO: Doxycycline • TMP-SMX • Clindamycin • Linezolid', 'MSSA في الدم: Cefazolin أفضل وأكثر إنقاذاً من Vancomycin!']},
        {'title': '🎯 تغطية Pseudomonas', 'color': 0xFF0369A1, 'items': ['Tazocin • Cefepime • Ceftazidime • Meropenem/Imipenem', 'فموياً: Ciprofloxacin و Levofloxacin فقط', 'حساسية بنسلين شديدة: Aztreonam آمن 100%']},
        {'title': '📋 البروتوكولات الذهبية', 'color': 0xFF0F766E, 'items': ['CAP منوّم: Ceftriaxone + Azithromycin', 'السحايا (>50 سنة): Vancomycin + Ceftriaxone + Ampicillin + Dex', 'C. difficile: Oral Vancomycin أو Fidaxomicin']},
      ];
      simScenarios = [
        {'label': 'CAP منوّم', 'input': 'التهاب رئوي مكتسب من المجتمع — جناح باطني', 'result': 'Ceftriaxone IV + Azithromycin (يغطي Strep pneumoniae + Atypicals).'},
        {'label': 'Meningitis >50y', 'input': 'مريض عمره 62 عاماً بحمى وتصلب رقبة', 'result': 'Vancomycin + Ceftriaxone 2g q12h + Ampicillin (لـ Listeria) + Dexamethasone.'},
        {'label': 'C. difficile', 'input': 'إسهال مائي شديد بعد Clindamycin', 'result': 'Oral Vancomycin 125 mg QID لمدة 10 أيام (أو Fidaxomicin) — وليس IV Vancomycin!'},
      ];
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Luxury 15-Scenario Interactive Clinical Simulator
        InteractiveClinicalSimulatorWidget(slug: slug),
        const SizedBox(height: 18),
        const Text('🧠 الخريطة الذهبية التفاعلية (Mind Map)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: LamhahColors.navy)),
        const SizedBox(height: 10),
        for (final node in mindMapNodes) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Color(node['color'] as int).withValues(alpha: 0.4), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(node['title'] as String, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: Color(node['color'] as int))),
                const SizedBox(height: 8),
                for (final item in (node['items'] as List<String>))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• ', style: TextStyle(fontWeight: FontWeight.w900, color: Color(node['color'] as int))),
                        Expanded(child: Text(item, style: const TextStyle(height: 1.5, fontSize: 13.2))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  final Set<int> _revealedCases = {};

  Widget _buildCasesList(List<Map<String, dynamic>> list) {
    if (list.isEmpty) return const Center(child: Text('لم تتم إضافة حالات سريرية بعد.'));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (_, i) {
        final item = list[i];
        final opts = List<String>.from((item['options'] as List?) ?? []);
        if (opts.isNotEmpty) {
          return _buildQuizCard(item, i, _casePicked);
        }
        final pres = (item['presentation'] ?? item['scenario'] ?? '').toString();
        final q = (item['question'] ?? item['q'] ?? '').toString();
        final ans = (item['answer'] ?? item['explanation'] ?? '').toString();
        final revealed = _revealedCases.contains(i);
        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item['title'] ?? 'حالة سريرية ${i + 1}'}',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: LamhahColors.navy),
                ),
                if (pres.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(pres, style: const TextStyle(height: 1.65, fontSize: 13.5)),
                  ),
                ],
                if (q.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('❓ $q', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0F2A43))),
                ],
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () => setState(() {
                    if (revealed) {
                      _revealedCases.remove(i);
                    } else {
                      _revealedCases.add(i);
                    }
                  }),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: revealed ? const Color(0xFF0F766E) : LamhahColors.navy,
                    foregroundColor: Colors.white,
                  ),
                  icon: Icon(revealed ? Icons.visibility_off_rounded : Icons.lightbulb_rounded, size: 18, color: Color(0xFF22D3EE)),
                  label: Text(revealed ? 'إخفاء التشخيص والحل' : 'كشف التشخيص والحل السريري'),
                ),
                if (revealed && ans.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF10B981)),
                    ),
                    child: Text(ans, style: const TextStyle(height: 1.7, fontSize: 13.5, color: Color(0xFF065F46))),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuizCard(Map<String, dynamic> item, int i, Map<int, int> picked) {
    final opts = List<String>.from((item['options'] as List?) ?? []);
    final correct = (item['correct'] as int?) ?? (item['correctIndex'] as int?) ?? 0;
    final sel = picked[i];
    final title = (item['title'] ?? '').toString();
    final questionText = (item['q'] ?? item['question'] ?? '').toString();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy)),
              ),
            if (questionText.isNotEmpty)
              Text(questionText, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: LamhahColors.navy, height: 1.5)),
            const SizedBox(height: 8),
            for (int k = 0; k < opts.length; k++)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: sel == null
                      ? const Color(0xFFF8FAFC)
                      : k == correct
                          ? const Color(0xFFDCFCE7)
                          : k == sel
                              ? const Color(0xFFFEE2E2)
                              : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: sel == null
                        ? const Color(0xFFE2E8F0)
                        : k == correct
                            ? const Color(0xFF16A34A)
                            : k == sel
                                ? const Color(0xFFDC2626)
                                : const Color(0xFFE2E8F0),
                  ),
                ),
                child: ListTile(
                  dense: true,
                  title: Text(opts[k], style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: sel != null ? null : () => setState(() => picked[i] = k),
                ),
              ),
            if (sel != null && (item['explanation'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('✅ التفسير: ${item['explanation']}', style: const TextStyle(fontSize: 12.8, height: 1.55, color: Color(0xFF0F766E), fontWeight: FontWeight.w700)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuizList(List<Map<String, dynamic>> list, Map<int, int> picked, String emptyMsg) {
    if (list.isEmpty) return Center(child: Text(emptyMsg));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (_, i) => _buildQuizCard(list[i], i, picked),
    );
  }
}

/// Direct Checkout Page for a specific Interactive Course:
/// Shows Academy payment methods, 1-tap copy account number, receipt upload, and pending review status.
class InteractiveCourseCheckoutPage extends StatefulWidget {
  final Map<String, dynamic> course;
  final String initialStatus;
  const InteractiveCourseCheckoutPage({
    super.key,
    required this.course,
    this.initialStatus = '',
  });

  @override
  State<InteractiveCourseCheckoutPage> createState() =>
      _InteractiveCourseCheckoutPageState();
}

class _InteractiveCourseCheckoutPageState
    extends State<InteractiveCourseCheckoutPage> {
  bool _loading = true;
  bool _submitting = false;
  String _status = '';
  List<Map<String, dynamic>> _methods = [];
  Map<String, dynamic>? _selectedMethod;
  Uint8List? _receiptBytes;
  String? _receiptName;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _loadMethods();
  }

  Future<void> _loadMethods() async {
    final uid = supabase.auth.currentUser?.id;
    final cachedMethods =
        LamhahPerfCache.instance.get<List>('ic_payment_methods_v1', uid: uid);
    if (cachedMethods != null && cachedMethods.isNotEmpty) {
      _methods = cachedMethods
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      _selectedMethod = _methods.first;
      _loading = false;
      if (mounted) setState(() {});
    }
    try {
      final rows = await supabase
          .from('payment_methods')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: true);
      _methods = List<Map<String, dynamic>>.from(rows as List);
      LamhahPerfCache.instance.set('ic_payment_methods_v1', _methods, uid: uid);
      if (_methods.isNotEmpty) _selectedMethod = _methods.first;

      final cid = widget.course['id']?.toString();
      if (uid != null && cid != null && cid.isNotEmpty) {
        final enr = await supabase
            .from('interactive_course_enrollments')
            .select('status')
            .eq('user_id', uid)
            .eq('course_id', cid)
            .maybeSingle();
        if (enr != null) _status = (enr['status'] ?? '').toString();
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickReceipt() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (res != null && res.files.isNotEmpty && res.files.first.bytes != null) {
      setState(() {
        _receiptBytes = res.files.first.bytes;
        _receiptName = res.files.first.name;
      });
    }
  }

  Future<void> _submit() async {
    final uid = supabase.auth.currentUser?.id;
    final cid = widget.course['id']?.toString();
    if (uid == null || cid == null || cid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تسجيل الدخول أولاً للاشتراك في الدورة.')),
      );
      return;
    }
    if (_receiptBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى رفع صورة إيصال التحويل أولاً.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final path = '$uid/ic_${cid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await supabase.storage.from('receipts').uploadBinary(
            path,
            _receiptBytes!,
            fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
          );
      final usd = double.tryParse('${widget.course['price_usd'] ?? 0}') ?? 0;

      await supabase.from('interactive_course_enrollments').upsert({
        'user_id': uid,
        'course_id': cid,
        'amount_usd': usd,
        'payment_method_name': (_selectedMethod?['name'] ?? _selectedMethod?['title'] ?? 'تحويل بنكي').toString(),
        'receipt_url': path, // raw path — receipts bucket is private
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id,course_id');

      if (mounted) {
        setState(() {
          _status = 'pending';
          _submitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إرسال الطلب: $e'), backgroundColor: Colors.red.shade700),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final usd = double.tryParse('${widget.course['price_usd'] ?? 0}') ?? 0;
    final priceStr = PlatformConfig.instance.formatPriceUsd(usd);

    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('الاشتراك في الدورة التفاعلية'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : _status == 'pending'
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Color(0xFF22D3EE), width: 1.5),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.hourglass_top_rounded, size: 58, color: Color(0xFFD97706)),
                          const SizedBox(height: 12),
                          const Text(
                            'طلبك قيد المراجعة ⏳',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: LamhahColors.navy),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'تم استلام إيصال الدفع لدورة «${widget.course['title'] ?? ''}» بنجاح.\nسيتم فتح الدورة لك تلقائياً فور موافقة الإدارة.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(height: 1.6, fontSize: 13.5),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
                            child: const Text('العودة للدورات'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Course Summary
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF07162B), Color(0xFF0F2A43)]),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Color(0xFF22D3EE), width: 1.4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.course['title'] ?? ''}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'المبلغ المطلوب: $priceStr (\$$usd)',
                            style: const TextStyle(color: Color(0xFF22D3EE), fontWeight: FontWeight.w900, fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      '1) اختر طريقة الدفع وانسخ رقم الحساب:',
                      style: TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy, fontSize: 14.5),
                    ),
                    const SizedBox(height: 8),
                    for (final m in _methods) ...[
                      Builder(
                        builder: (_) {
                          final selected = _selectedMethod?['id'] == m['id'];
                          final name = (m['name'] ?? m['title'] ?? 'حساب بنكي').toString();
                          final accNum = (m['account_details'] ?? m['account_number'] ?? m['details'] ?? '').toString();
                          final holder = (m['instructions'] ?? m['account_name'] ?? m['holder_name'] ?? '').toString();
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: selected ? Color(0xFF22D3EE) : Colors.grey.shade300,
                                width: selected ? 1.8 : 1,
                              ),
                            ),
                            child: InkWell(
                              onTap: () => setState(() => _selectedMethod = m),
                              borderRadius: BorderRadius.circular(14),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          selected ? Icons.radio_button_checked : Icons.radio_button_off,
                                          color: LamhahColors.navy,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(name, style: const TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy)),
                                        ),
                                        if (accNum.isNotEmpty)
                                          TextButton.icon(
                                            onPressed: () {
                                              Clipboard.setData(ClipboardData(text: accNum));
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('تم نسخ رقم الحساب: $accNum ✅')),
                                              );
                                            },
                                            icon: const Icon(Icons.copy_rounded, size: 16),
                                            label: const Text('نسخ الرقم'),
                                          ),
                                      ],
                                    ),
                                    if (holder.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(right: 32),
                                        child: Text('باسم: $holder', style: const TextStyle(fontSize: 12.5)),
                                      ),
                                    if (accNum.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(right: 32, top: 2),
                                        child: Text(
                                          'رقم الحساب: $accNum',
                                          style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0F766E)),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Text(
                      '2) ارفع صورة إيصال التحويل:',
                      style: TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy, fontSize: 14.5),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _pickReceipt,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: LamhahColors.navy),
                      ),
                      icon: const Icon(Icons.upload_file_rounded),
                      label: Text(
                        _receiptName != null ? 'تم اختيار الإيصال: $_receiptName ✅' : 'اختيار صورة إيصال التحويل',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: _submitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LamhahColors.navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: _submitting
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF22D3EE)))
                          : const Icon(Icons.send_rounded, color: Color(0xFF22D3EE)),
                      label: const Text('إرسال إيصال الدفع للمراجعة والتفعيل', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
    );
  }
}
