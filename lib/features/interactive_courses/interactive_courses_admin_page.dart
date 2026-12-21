import 'package:flutter/material.dart';

import '../../core/app_core.dart';
import '../subscriptions/feature_subscriptions_page.dart';
import 'ecg_mastery_page.dart';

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
    'cover_asset': 'assets/images/course_covers/ecg_mastery.png',
    'is_paid': false,
    'price_usd': 0,
    'price_yer': 0,
    'is_published': true,
    'built_in_key': 'ecg_mastery',
  };

  bool _enabled = true;
  FeatureAccessState _access = const FeatureAccessState();
  List<Map<String, dynamic>> _courses = [_defaultEcgCourse];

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
        const SizedBox(height: 16),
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
                color: LamhahColors.gold.withValues(alpha: 0.78),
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
                        color: LamhahColors.gold,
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
                        border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.6)),
                      ),
                      child: Text(
                        _priceLabel(c),
                        style: const TextStyle(
                          color: LamhahColors.gold,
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
                    final coursePaid = c['is_paid'] == true || _access.interactiveCoursesPaid;
                    final locked = coursePaid && !_access.isAdmin && !_access.hasActiveDrugSub;
                    return ElevatedButton.icon(
                      onPressed: () {
                        if (locked) {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const SubscriptionPlansPage()),
                          );
                          return;
                        }
                        final builtIn = (c['built_in_key'] ?? '').toString();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => builtIn == 'ecg_mastery'
                                ? const EcgMasteryInteractivePage()
                                : DynamicInteractiveCoursePage(course: c),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: locked ? Colors.white : LamhahColors.gold,
                        foregroundColor: const Color(0xFF07162B),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: Icon(
                        locked ? Icons.lock_rounded : Icons.play_circle_filled_rounded,
                        size: 20,
                      ),
                      label: Text(
                        locked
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
  Set<String> _permittedUserIds = {};
  final _searchCtrl = TextEditingController();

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

      final profs = await supabase
          .from('profiles')
          .select('id, full_name, email, role')
          .order('created_at', ascending: false)
          .limit(80);
      _instructors = List<Map<String, dynamic>>.from(profs as List);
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
    bool isPaid = existing?['is_paid'] == true;
    bool isPublished = existing == null ? true : existing['is_published'] != false;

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
                      border: Border.all(color: LamhahColors.gold),
                    ),
                    child: Text(
                      'المعادل التلقائي بسعر الصرف الحالي: $autoYerText',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: LamhahColors.navy),
                    ),
                  ),
                ],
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
          indicatorColor: LamhahColors.gold,
          labelColor: LamhahColors.gold,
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
        icon: const Icon(Icons.add_rounded, color: LamhahColors.gold),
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

  Widget _buildCoursesTab() {
    if (_courses.isEmpty) {
      return const Center(child: Text('لا توجد دورات تفاعلية بعد. اضغط على + إضافة دورة تفاعلية.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: _courses.length,
      itemBuilder: (_, i) {
        final c = _courses[i];
        final isPaid = c['is_paid'] == true;
        final isPub = c['is_published'] != false;
        final usd = c['price_usd'] ?? 0;
        final yer = c['price_yer'] ?? 0;
        final builtIn = (c['built_in_key'] ?? '').toString();
        final modsCount = (c['modules_json'] as List?)?.length ?? 0;
        final casesCount = (c['cases_json'] as List?)?.length ?? 0;
        final examCount = (c['exam_json'] as List?)?.length ?? 0;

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
                        (c['title'] ?? '').toString(),
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: LamhahColors.navy),
                      ),
                    ),
                    Chip(
                      backgroundColor: isPub ? const Color(0xFFDCFCE7) : Colors.grey.shade200,
                      label: Text(
                        isPub ? 'منشورة' : 'مخفية',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isPub ? const Color(0xFF166534) : Colors.black54,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'السعر: ${isPaid ? '\$$usd / $yer ر.ي' : 'مجانية'} • المجال: ${c['category'] ?? 'طب سريري'}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: Color(0xFFB7791F)),
                ),
                if (builtIn != 'ecg_mastery')
                  Text(
                    'المحتوى المضاف: $modsCount وحدة • $casesCount حالة • $examCount سؤال اختبار',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _openCourseForm(existing: c),
                      style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
                      icon: const Icon(Icons.price_change_rounded, size: 17, color: LamhahColors.gold),
                      label: const Text('تعديل السعر والبيانات', style: TextStyle(fontSize: 12)),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => InteractiveCourseContentEditorPage(course: c),
                          ),
                        );
                        _loadAll();
                      },
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: const Text('تعديل المحتوى والاختبار', style: TextStyle(fontSize: 12)),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => builtIn == 'ecg_mastery'
                              ? const EcgMasteryInteractivePage()
                              : DynamicInteractiveCoursePage(course: c),
                        ),
                      ),
                      icon: const Icon(Icons.visibility_rounded, size: 17),
                      label: const Text('معاينة', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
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
                activeThumbColor: LamhahColors.gold,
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

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _modules = List<Map<String, dynamic>>.from((widget.course['modules_json'] as List?) ?? []);
    _cases = List<Map<String, dynamic>>.from((widget.course['cases_json'] as List?) ?? []);
    _flashcards = List<Map<String, dynamic>>.from((widget.course['flashcards_json'] as List?) ?? []);
    _exam = List<Map<String, dynamic>>.from((widget.course['exam_json'] as List?) ?? []);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: Text('محرر المحتوى: ${widget.course['title'] ?? ''}'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: LamhahColors.gold)),
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          indicatorColor: LamhahColors.gold,
          labelColor: LamhahColors.gold,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'الوحدات (${_modules.length})'),
            Tab(text: 'الحالات (${_cases.length})'),
            Tab(text: 'البطاقات (${_flashcards.length})'),
            Tab(text: 'الاختبار (${_exam.length})'),
          ],
        ),
      ),
      body: TabBarView(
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ElevatedButton.icon(
          onPressed: onAdd,
          style: ElevatedButton.styleFrom(
            backgroundColor: LamhahColors.navy,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
          icon: const Icon(Icons.add_circle_rounded, color: LamhahColors.gold),
          label: Text(addLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 12),
        for (int i = 0; i < items.length; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              onTap: () => onEdit(i),
              title: Text(titleOf(items[i]), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(subOf(items[i]), maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'تعديل',
                    icon: const Icon(Icons.edit_rounded, color: LamhahColors.navy),
                    onPressed: () => onEdit(i),
                  ),
                  IconButton(
                    tooltip: 'حذف',
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                    onPressed: () async {
                      setState(() => items.removeAt(i));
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

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mods = List<Map<String, dynamic>>.from((widget.course['modules_json'] as List?) ?? []);
    final cases = List<Map<String, dynamic>>.from((widget.course['cases_json'] as List?) ?? []);
    final cards = List<Map<String, dynamic>>.from((widget.course['flashcards_json'] as List?) ?? []);
    final exam = List<Map<String, dynamic>>.from((widget.course['exam_json'] as List?) ?? []);

    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: Text((widget.course['title'] ?? 'دورة تفاعلية').toString()),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          indicatorColor: LamhahColors.gold,
          labelColor: LamhahColors.gold,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'المنهج (${mods.length})'),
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
                  itemBuilder: (_, i) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ExpansionTile(
                      title: Text('${mods[i]['title'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          child: Text('${mods[i]['body'] ?? ''}', style: const TextStyle(height: 1.6)),
                        ),
                      ],
                    ),
                  ),
                ),
          _buildQuizList(cases, _casePicked, 'لم تتم إضافة حالات سريرية بعد.'),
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
                          border: Border.all(color: LamhahColors.gold, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _flipped ? '${cards[_cardIdx]['a'] ?? ''}' : '${cards[_cardIdx]['q'] ?? ''}',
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
          _buildQuizList(exam, _examPicked, 'لم تتم إضافة أسئلة اختبار بعد.'),
        ],
      ),
    );
  }

  Widget _buildQuizList(List<Map<String, dynamic>> list, Map<int, int> picked, String emptyMsg) {
    if (list.isEmpty) return Center(child: Text(emptyMsg));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (_, i) {
        final item = list[i];
        final opts = List<String>.from((item['options'] as List?) ?? []);
        final correct = (item['correctIndex'] as int?) ?? 0;
        final sel = picked[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${item['title'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w900, color: LamhahColors.navy)),
                const SizedBox(height: 6),
                Text('${item['question'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                for (int k = 0; k < opts.length; k++)
                  ListTile(
                    dense: true,
                    tileColor: sel == null
                        ? null
                        : k == correct
                            ? const Color(0xFFDCFCE7)
                            : k == sel
                                ? const Color(0xFFFEE2E2)
                                : null,
                    title: Text(opts[k]),
                    onTap: sel != null ? null : () => setState(() => picked[i] = k),
                  ),
                if (sel != null && (item['explanation'] ?? '').toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('التفسير: ${item['explanation']}', style: const TextStyle(fontSize: 12.5, color: Color(0xFF0F766E))),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
