import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

// ======================================================
// MEDICAL CASE OF THE DAY — حالة لمحة الطبية اليومية
// Luxury medical UI, rich case format, quiz flow,
// progress/results, archive, AI-assisted badge.
// ======================================================

const _genderCodes = <String, String>{
  'male': 'ذكر', 'female': 'أنثى', 'other': 'آخر',
  'ذكر': 'male', 'أنثى': 'female', 'آخر': 'other',
};
String normalizeGenderCode(String raw) {
  final r = raw.trim().toLowerCase();
  if (r == 'male' || r == 'female' || r == 'other') return r;
  return _genderCodes[raw.trim()] ?? 'male';
}
String genderLabel(String code) => _genderCodes[normalizeGenderCode(code)] ?? 'غير محدد';

class MedicalCasesPage extends StatefulWidget {
  const MedicalCasesPage({super.key});

  @override
  State<MedicalCasesPage> createState() => _MedicalCasesPageState();
}

class _MedicalCasesPageState extends State<MedicalCasesPage> {
  bool loading = true;
  List<Map<String, dynamic>> cases = [];
  List<Map<String, dynamic>> categories = [];
  static final Map<String, Map<String, dynamic>> _casesCache = {};

  Map<String, Map<String, dynamic>> myAttempts = {};
  String? selectedCategory;
  String searchQuery = '';
  String difficultyFilter = 'all';
  bool canCreate = false;     // instructors + admins + staff can add cases
  bool isAdmin = false;      // only admins see admin panel / management actions
  bool isInstructor = false;
  bool isStaff = false;
  String myRole = 'student';

  String _cacheKey() =>
      '${supabase.auth.currentUser?.id ?? 'guest'}:${selectedCategory ?? 'all'}:$difficultyFilter';

  @override
  void initState() {
    super.initState();
    final cached = _casesCache[_cacheKey()];
    if (cached != null) {
      categories = List<Map<String, dynamic>>.from(cached['categories'] as List);
      cases = List<Map<String, dynamic>>.from(cached['cases'] as List);
      myAttempts = Map<String, Map<String, dynamic>>.from(cached['attempts'] as Map);
      myRole = (cached['myRole'] ?? 'student').toString();
      isAdmin = cached['isAdmin'] == true;
      isInstructor = cached['isInstructor'] == true;
      isStaff = cached['isStaff'] == true;
      canCreate = cached['canCreate'] == true;
      loading = false;
    }
    load(silent: cached != null);
  }

  Future<void> load({bool silent = false}) async {
    final key = _cacheKey();
    final cached = _casesCache[key];
    if (!silent && cached != null && mounted) {
      setState(() {
        categories = List<Map<String, dynamic>>.from(cached['categories'] as List);
        cases = List<Map<String, dynamic>>.from(cached['cases'] as List);
        myAttempts = Map<String, Map<String, dynamic>>.from(cached['attempts'] as Map);
        myRole = (cached['myRole'] ?? 'student').toString();
        isAdmin = cached['isAdmin'] == true;
        isInstructor = cached['isInstructor'] == true;
        isStaff = cached['isStaff'] == true;
        canCreate = cached['canCreate'] == true;
        loading = false;
      });
      silent = true;
    } else if (!silent && mounted) {
      setState(() => loading = true);
    }

    try {
      final uid = supabase.auth.currentUser?.id;
      var q = supabase.from('medical_cases').select('*').eq('status', 'published');
      final selectedSpec = selectedCategory;
      if (selectedSpec != null) q = q.eq('specialty', selectedSpec);
      if (difficultyFilter != 'all') q = q.eq('difficulty', difficultyFilter);

      final results = await Future.wait<dynamic>([
        uid != null
            ? supabase
                .from('profiles')
                .select('role,full_name')
                .eq('id', uid)
                .maybeSingle()
                .catchError((_) => null)
            : Future.value(null),
        uid != null
            ? supabase
                .from('staff_members')
                .select('id')
                .eq('user_id', uid)
                .eq('is_active', true)
                .maybeSingle()
                .catchError((_) => null)
            : Future.value(null),
        supabase
            .from('medical_case_categories')
            .select('id, name')
            .eq('is_active', true)
            .order('sort_order'),
        q.order('is_case_of_day', ascending: false)
            .order('published_at', ascending: false)
            .limit(100),
        uid != null
            ? supabase
                .from('medical_case_attempts')
                .select('*')
                .eq('user_id', uid)
                .catchError((_) => <dynamic>[])
            : Future.value(<dynamic>[]),
      ]);

      final prof = results[0] as Map<String, dynamic>?;
      final sm = results[1];
      final role = prof?['role']?.toString() ?? '';
      myRole = role;
      isAdmin = role == 'admin' || role == 'superadmin';
      isInstructor = role == 'instructor';
      isStaff = sm != null || role == 'staff';
      canCreate = isAdmin || isInstructor || isStaff;

      final cats = List<Map<String, dynamic>>.from(results[2] as List);
      final list = List<Map<String, dynamic>>.from(results[3] as List);
      final attempts = <String, Map<String, dynamic>>{};
      for (final a in List<Map<String, dynamic>>.from(results[4] as List)) {
        attempts[a['case_id'].toString()] = a;
      }

      _casesCache[key] = {
        'categories': cats,
        'cases': list,
        'attempts': attempts,
        'myRole': myRole,
        'isAdmin': isAdmin,
        'isInstructor': isInstructor,
        'isStaff': isStaff,
        'canCreate': canCreate,
      };

      if (!mounted) return;
      setState(() {
        categories = cats;
        cases = list;
        myAttempts = attempts;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> openCase(Map<String, dynamic> c) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _MedicalCaseDetailPage(caseData: c)),
    );
    if (changed == true) load();
  }

  Future<void> _openCreate() async {
    final changed = await Navigator.push<bool>(context,
      MaterialPageRoute(builder: (_) => const _AdminMedicalCaseEditPage()),
    );
    if (changed == true) load();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = searchQuery.trim().isEmpty
        ? cases
        : cases.where((c) {
            final q = searchQuery.trim().toLowerCase();
            return c['title'].toString().toLowerCase().contains(q) ||
                c['specialty'].toString().toLowerCase().contains(q) ||
                c['chief_complaint'].toString().toLowerCase().contains(q);
          }).toList();

    final caseOfDay = filtered.where((c) => c['is_case_of_day'] == true).take(1).toList();
    final otherCases = filtered.where((c) => c['is_case_of_day'] != true).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('الحالة الطبية اليومية'),
        actions: [
          if (isAdmin || isInstructor || isStaff)
            IconButton(
              tooltip: isAdmin ? 'إدارة الحالات' : 'حالاتي',
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MedicalCasesAdminPage())),
              icon: Icon(isAdmin ? Icons.admin_panel_settings_rounded : Icons.folder_rounded),
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF0F3D2E),
                          Colors.teal.shade800,
                          Colors.teal.shade600,
                        ],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.teal.withValues(alpha: 0.25),
                          blurRadius: 18,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.medical_information_rounded, color: Colors.white, size: 32),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'حالة لمحة الطبية اليومية',
                                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'حالات افتراضية تعليمية لتطوير مهارات التشخيص والتفكير السريري',
                                    style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.5),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.red.shade600,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'لأغراض تعليمية فقط — ليست بديلاً عن التشخيص الطبي',
                            style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: TextField(
                      onChanged: (v) => setState(() => searchQuery = v),
                      decoration: InputDecoration(
                        hintText: 'ابحث في الحالات...',
                        prefixIcon: const Icon(Icons.search_rounded, color: LamhahColors.navy),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterPill(null, 'الكل'),
                        ...categories.map((c) => _filterPill(c['name'].toString(), c['name'].toString())),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _diffPill('all', 'جميع المستويات'),
                        _diffPill('beginner', 'مبتدئ'),
                        _diffPill('intermediate', 'متوسط'),
                        _diffPill('advanced', 'متقدم'),
                        _diffPill('expert', 'خبير'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (caseOfDay.isNotEmpty) ...[
                    const Text('✨ حالة اليوم', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                    const SizedBox(height: 10),
                    _featuredCaseCard(caseOfDay.first),
                    const SizedBox(height: 18),
                  ],
                  const Text('أرشيف الحالات', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                  const SizedBox(height: 10),
                  if (otherCases.isEmpty)
                    const Card(child: Padding(padding: EdgeInsets.all(28), child: Center(child: Text('لا توجد حالات منشورة بعد.')))),
                  ...otherCases.map(_caseCard),
                ],
              ),
            ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: _openCreate,
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: Text(isAdmin ? 'إضافة حالة' : 'إرسال حالة جديدة'),
              backgroundColor: LamhahColors.navy,
              foregroundColor: Colors.white,
            )
          : null,
    );
  }

  Future<void> _showCreateCaseDialog() async {
    final titleCtrl = TextEditingController();
    final complaintCtrl = TextEditingController();
    final historyCtrl = TextEditingController();
    final examCtrl = TextEditingController();
    String specialty = 'باطنة';
    String difficulty = 'intermediate';
    final specialties = ['باطنة', 'جراحة', 'أطفال', 'نساء وتوليد', 'طوارئ', 'قلب', 'أعصاب', 'جلدية', 'عظام', 'عام'];
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDlg) {
        return AlertDialog(
          title: const Row(children: [
            Icon(Icons.medical_services_rounded, color: LamhahColors.navy),
            SizedBox(width: 10),
            Text('إضافة حالة طبية جديدة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ]),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: appInput('عنوان الحالة (مثال: ألم صدري حاد)', Icons.title),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: specialty,
                    decoration: appInput('التخصص', Icons.category),
                    items: specialties.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (v) => setDlg(() => specialty = v ?? specialty),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: difficulty,
                    decoration: appInput('مستوى الصعوبة', Icons.bar_chart),
                    items: const [
                      DropdownMenuItem(value: 'beginner', child: Text('مبتدئ')),
                      DropdownMenuItem(value: 'intermediate', child: Text('متوسط')),
                      DropdownMenuItem(value: 'advanced', child: Text('متقدم')),
                    ],
                    onChanged: (v) => setDlg(() => difficulty = v ?? difficulty),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: complaintCtrl,
                    maxLines: 2,
                    decoration: appInput('الشكوى الرئيسية (Chief Complaint)', Icons.sick_outlined),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: historyCtrl,
                    maxLines: 3,
                    decoration: appInput('التاريخ المرضي', Icons.history_edu),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: examCtrl,
                    maxLines: 3,
                    decoration: appInput('الفحص السريري (النتائج)', Icons.fact_check_outlined),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'سيتم حفظ الحالة كـ"مسودة" ويمكنك مراجعتها وإكمال بقية التفاصيل (التشخيص، الخطة العلاجية، الأسئلة) من صفحة الإدارة قبل النشر.',
                    style: TextStyle(fontSize: 11.5, color: Colors.black54, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
              onPressed: saving ? null : () async {
                if (titleCtrl.text.trim().isEmpty || complaintCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('أدخل العنوان والشكوى الرئيسية على الأقل'), backgroundColor: Colors.red),
                  );
                  return;
                }
                setDlg(() => saving = true);
                try {
                  final slugBase = titleCtrl.text.trim();
                  final slug = 'case-${DateTime.now().millisecondsSinceEpoch}-${slugBase.substring(0, slugBase.length > 20 ? 20 : slugBase.length)}'
                      .toLowerCase()
                      .replaceAll(RegExp(r'[^\w\u0600-\u06ff]+'), '-');
                  final uid = supabase.auth.currentUser?.id;
                  final pname = (await supabase.from('profiles').select('full_name,role').eq('id', uid!).maybeSingle());
                  final draftRole = isAdmin ? 'admin' : (isStaff ? 'staff' : 'instructor');
                  await supabase.from('medical_cases').insert({
                    'title': titleCtrl.text.trim(),
                    'slug': slug,
                    'specialty': specialty,
                    'difficulty': difficulty,
                    'chief_complaint': complaintCtrl.text.trim(),
                    'history': historyCtrl.text.trim(),
                    'examination': examCtrl.text.trim(),
                    'differential_diagnoses': [],
                    'status': isAdmin ? 'draft' : 'pending_review',
                    'author_id': uid,
                    'created_by': uid,
                    'author_name': pname?['full_name'] ?? '',
                    'author_role': draftRole,
                  });
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
                    );
                  }
                  setDlg(() => saving = false);
                }
              },
              icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save),
              label: Text(saving ? 'جاري الحفظ...' : 'حفظ كمسودة'),
            ),
          ],
        );
      }),
    );
    if (saved == true) {
      if (mounted) showMessage(context, '✅ تم حفظ الحالة كمسودة. توجه لصفحة الإدارة لإكمالها ونشرها.');
      load();
    }
  }

  Widget _featuredCaseCard(Map<String, dynamic> c) {
    final attempt = myAttempts[c['id'].toString()];
    final completed = attempt?['completed'] == true;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: InkWell(
        onTap: () => openCase(c),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.white, Colors.teal.shade50],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (c['ai_assisted'] == true)
                    Container(
                      margin: const EdgeInsetsDirectional.only(end: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.purple.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('AI مساعدة', style: TextStyle(color: Colors.purple, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: LamhahColors.gold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(c['specialty'].toString(), style: const TextStyle(color: LamhahColors.goldDeep, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(c['title'].toString(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: LamhahColors.navy, height: 1.4)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  _meta(Icons.timer_outlined, '${c['read_time_minutes']} دقيقة قراءة'),
                  _meta(Icons.bar_chart_rounded, _diffLabel(c['difficulty'].toString())),
                  if (c['patient_age'] != null) _meta(Icons.person_outline, 'العمر: ${c['patient_age']}'),
                  if (completed) _meta(Icons.check_circle_rounded, 'نتيجتك: ${attempt?['percentage']}%'),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.teal.shade700),
                  onPressed: () => openCase(c),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(completed ? 'إعادة المحاولة' : 'ابدأ الحالة الآن'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _caseCard(Map<String, dynamic> c) {
    final attempt = myAttempts[c['id'].toString()];
    final completed = attempt?['completed'] == true;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openCase(c),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.teal.shade800, Colors.teal.shade600],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  completed ? Icons.check_circle_rounded : Icons.medical_services_outlined,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(c['title'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: LamhahColors.navy)),
                        ),
                        if (c['is_pinned'] == true) const Icon(Icons.push_pin_rounded, size: 16, color: LamhahColors.goldDeep),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${c['specialty']} • ${_diffLabel(c['difficulty'].toString())} • ${formatDateAr(c['published_at'] ?? c['created_at'])}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    if (completed) ...[
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: ((attempt?['percentage'] ?? 0) as num).toDouble() / 100,
                        minHeight: 6,
                        backgroundColor: Colors.black12,
                        valueColor: AlwaysStoppedAnimation(Colors.teal.shade600),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_left_rounded, color: Colors.black45),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterPill(String? spec, String label) {
    final selected = selectedCategory == spec;
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() { selectedCategory = spec; load(); }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? Colors.teal.shade700 : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? Colors.teal.shade700 : Colors.black12),
          ),
          child: Text(label, style: TextStyle(color: selected ? Colors.white : LamhahColors.navy, fontWeight: FontWeight.w600, fontSize: 12.5)),
        ),
      ),
    );
  }

  Widget _diffPill(String diff, String label) {
    final selected = difficultyFilter == diff;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => difficultyFilter = diff),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? LamhahColors.navy : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? LamhahColors.navy : Colors.black12),
          ),
          child: Text(label, style: TextStyle(color: selected ? Colors.white : Colors.black54, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.black54),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      );

  String _diffLabel(String d) => switch (d) {
        'beginner' => 'مبتدئ',
        'advanced' => 'متقدم',
        'expert' => 'خبير',
        _ => 'متوسط',
      };
}

// ---------------- Case detail + quiz flow ----------------

class _MedicalCaseDetailPage extends StatefulWidget {
  final Map<String, dynamic> caseData;
  const _MedicalCaseDetailPage({required this.caseData});

  @override
  State<_MedicalCaseDetailPage> createState() => _MedicalCaseDetailPageState();
}

class _MedicalCaseDetailPageState extends State<_MedicalCaseDetailPage> {
  int step = 0; // 0:intro,1:patient,2:symptoms,3:exam,4:labs,5:differential,6:quiz,7:result
  List<Map<String, dynamic>> questions = [];
  Map<int, int> answers = {};
  // Lamhah 2.0: server-graded results (answer keys are private server-side).
  int _serverScore = 0;
  int _serverTotal = 0;
  Map<int, bool> _perCorrect = {};
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    final qRaw = widget.caseData['questions'];
    if (qRaw is String) {
      questions = List<Map<String, dynamic>>.from(jsonDecode(qRaw) as List);
    } else if (qRaw is List) {
      questions = qRaw.cast<Map<String, dynamic>>();
    }
  }

  int get totalSteps => 8;
  double get progress => (step + 1) / totalSteps;

  Widget _section(String title, String body, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 10),
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
              ],
            ),
            const SizedBox(height: 12),
            Text(body.isEmpty ? 'لا تتوفر بيانات إضافية في هذا القسم.' : body,
                style: const TextStyle(fontSize: 14.5, height: 1.8, color: Colors.black87)),
          ],
        ),
      ),
    );
  }

  Future<void> submitResult() async {
    if (submitting) return;
    setState(() => submitting = true);
    try {
      // Lamhah 2.0: grading happens on the server — correct answers live in
      // schema 'private' and are never sent to the client.
      final res = await supabase.rpc('submit_medical_case_quiz', params: {
        'p_case_id': widget.caseData['id'].toString(),
        'p_answers': answers.map((k, v) => MapEntry(k.toString(), v)),
      });
      final map = Map<String, dynamic>.from(res as Map);
      _serverScore = (map['score'] as num?)?.toInt() ?? 0;
      _serverTotal = (map['total'] as num?)?.toInt() ?? questions.length;
      _perCorrect = {
        for (final e in (map['per_question'] as List? ?? []))
          ((e as Map)['idx'] as num).toInt(): (e as Map)['correct'] == true,
      };
      if (!mounted) return;
      setState(() => step = 7);
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر حفظ النتيجة، لكن يمكنك متابعة الحالة', isError: true);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Widget _quizPage() {
    if (questions.isEmpty) {
      return _section(
        'الأسئلة التعليمية',
        'لم يتم إضافة أسئلة تفاعلية لهذه الحالة بعد. يمكنك الانتقال مباشرة إلى التشخيص النهائي.',
        Icons.quiz_rounded,
        Colors.purple,
      );
    }
    return Column(
      children: [
        for (int i = 0; i < questions.length; i++) ...[
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('السؤال ${i + 1}: ${questions[i]['question']}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: LamhahColors.navy)),
                  const SizedBox(height: 10),
                  ...((questions[i]['choices'] as List).asMap().entries.map((e) {
                    final idx = e.key;
                    final label = e.value.toString();
                    final selected = answers[i] == idx;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => answers[i] = idx),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: selected ? LamhahColors.softBlue : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: selected ? LamhahColors.blue : Colors.black12),
                          ),
                          child: Row(children: [
                            Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                                color: selected ? LamhahColors.blue : Colors.black45, size: 20),
                            const SizedBox(width: 10),
                            Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
                          ]),
                        ),
                      ),
                    );
                  })),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.caseData;
    return Scaffold(
      appBar: AppBar(title: Text(c['title'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: Colors.black12,
            valueColor: const AlwaysStoppedAnimation(Color(0xFF0F766E)),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                if (step == 0) ...[
                  _section(
                    'مقدمة الحالة',
                    '${c['chief_complaint']}\n\nالتخصص: ${c['specialty']}\nمستوى الصعوبة: ${switch (c['difficulty'].toString()) { 'beginner' => 'مبتدئ', 'advanced' => 'متقدم', 'expert' => 'خبير', _ => 'متوسط' }}\nوقت القراءة المتوقع: ${c['read_time_minutes']} دقيقة\n\nاقرأ بيانات الحالة خطوة بخطوة ثم أجب عن الأسئلة للوصول إلى التشخيص النهائي.',
                    Icons.medical_information_rounded,
                    Colors.teal,
                  ),
                  if (c['ai_assisted'] == true)
                    Card(
                      color: Colors.purple.shade50,
                      child: const Padding(
                        padding: EdgeInsets.all(14),
                        child: Row(children: [
                          Icon(Icons.smart_toy_outlined, color: Colors.purple),
                          SizedBox(width: 10),
                          Expanded(child: Text('هذه الحالة مُعدّة بمساعدة الذكاء الاصطناعي وخضعت للمراجعة الطبية قبل النشر.', style: TextStyle(fontSize: 13, height: 1.5))),
                        ]),
                      ),
                    ),
                ],
                if (step == 1) _section('بيانات المريض والشكوى الرئيسية',
                    '${c['patient_age'] != null ? 'العمر: ${c['patient_age']}\n' : ''}${c['patient_gender'] != null ? 'الجنس: ${genderLabel(c['patient_gender'].toString())}\n\n' : '\n'}الشكوى الرئيسية:\n${c['chief_complaint']}\n\nالتاريخ المرضي:\n${c['history']}',
                    Icons.person_outline_rounded, Colors.blue),
                if (step == 2) _section('الأعراض والعلامات السريرية',
                    'الأعراض:\n${c['symptoms']}\n\nالعلامات السريرية:\n${c['clinical_signs']}',
                    Icons.sick_rounded, Colors.orange),
                if (step == 3) _section('الفحص السريري', c['examination'].toString(), Icons.favorite_outline_rounded, Colors.red),
                if (step == 4) _section('نتائج التحاليل والصور الطبية', c['lab_results'].toString(), Icons.science_outlined, Colors.indigo),
                if (step == 5) _section('التشخيصات التفريقية', c['differential_diagnoses'].toString(), Icons.help_outline_rounded, Colors.amber.shade900),
                if (step == 6) _quizPage(),
                if (step == 7) ...[
                  Card(
                    color: Colors.teal.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(Icons.celebration_rounded, color: Color(0xFF0F766E), size: 56),
                          const SizedBox(height: 8),
                          const Text('أكملت الحالة!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
                          const SizedBox(height: 8),
                          Text(
                            questions.isEmpty ? 'راجعت الحالة بنجاح' : 'نتيجتك: $_serverScore / $_serverTotal',
                            style: const TextStyle(fontSize: 16, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _section('التشخيص النهائي', c['final_diagnosis'].toString(), Icons.check_circle_outline_rounded, Colors.green),
                  _section('التفسير العلمي', c['explanation'].toString(), Icons.lightbulb_outline_rounded, Colors.amber.shade900),
                  _section('خطة التعامل والعلاج التعليمية', c['management_plan'].toString(), Icons.medical_services_outlined, Colors.blueGrey),
                ],
                const SizedBox(height: 14),
                Row(children: [
                  if (step > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => step--),
                        child: const Text('السابق'),
                      ),
                    ),
                  if (step > 0) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: step == 7 ? Colors.teal.shade700 : LamhahColors.navy),
                      onPressed: submitting ? null : () {
                        if (step == 6) {
                          if (questions.length != answers.length) {
                            showMessage(context, 'أجب عن جميع الأسئلة أولاً', isError: true);
                            return;
                          }
                          submitResult();
                        } else if (step == totalSteps - 1) {
                          Navigator.pop(context, true);
                        } else {
                          setState(() => step++);
                        }
                      },
                      child: Text(submitting
                          ? 'جاري الحفظ...'
                          : step == 6
                              ? 'عرض النتيجة'
                              : step == 7
                                  ? 'إنهاء'
                                  : 'التالي'),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Admin: manage cases (luxury) ----------------

class MedicalCasesAdminPage extends StatefulWidget {
  final Map<String, dynamic>? permissions;
  const MedicalCasesAdminPage({super.key, this.permissions});

  factory MedicalCasesAdminPage.staffMode({required Map<String, dynamic> permissions}) =>
      MedicalCasesAdminPage(permissions: permissions);

  @override
  State<MedicalCasesAdminPage> createState() => _MedicalCasesAdminPageState();
}

class _MedicalCasesAdminPageState extends State<MedicalCasesAdminPage> {
  bool loading = true;
  List<Map<String, dynamic>> cases = [];
  String? loadError;
  String _filter = 'all';
  bool _isAdmin = false;
  bool _canReview = false;
  bool _canPublish = false;
  bool _canManage = false;
  String? _myId;

  bool get _canSeeAll => _isAdmin || _canReview || _canPublish || _canManage;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final u = supabase.auth.currentUser;
    _myId = u?.id;
    var perms = widget.permissions;
    if (u != null) {
      _isAdmin = await appPermCache.isAdmin();
    }
    // Auto-load staff permissions if not passed explicitly and user is not admin
    if (perms == null && u != null && !_isAdmin) {
      try {
        final sm = await supabase.from('staff_members')
            .select('staff_roles(permissions)')
            .eq('user_id', u.id).eq('is_active', true).maybeSingle();
        final roleData = sm?['staff_roles'] as Map?;
        if (roleData != null && roleData['permissions'] is Map) {
          perms = (roleData['permissions'] as Map).cast<String, dynamic>();
        }
      } catch (_) {}
    }
    _canReview = perms?['review_medical_cases'] == true;
    _canPublish = perms?['publish_medical_cases'] == true;
    _canManage = perms?['manage_medical_cases'] == true;
    // If admin, grant all
    if (_isAdmin) { _canReview = true; _canPublish = true; _canManage = true; }
    if (mounted) setState(() {});
    await load();
  }

  Future<void> load() async {
    setState(() { loading = true; loadError = null; });
    try {
      var q = supabase.from('medical_cases').select('*');
      if (!_canSeeAll && _myId != null) q = q.eq('author_id', _myId!);
      if (_filter == 'draft') q = q.eq('status', 'draft');
      else if (_filter == 'pending_review') q = q.eq('status', 'pending_review');
      else if (_filter == 'published') q = q.eq('status', 'published');
      else if (_filter == 'archived') q = q.eq('status', 'archived');
      final rows = await q.order('created_at', ascending: false).limit(200);
      if (!mounted) return;
      setState(() { cases = List<Map<String, dynamic>>.from(rows); loading = false; });
    } catch (e) {
      if (mounted) setState(() { loading = false; loadError = e.toString(); });
    }
  }

  Future<void> _deleteCase(Map<String, dynamic> c) async {
    final title = c['title']?.toString() ?? 'الحالة';
    final ok = await confirmDeleteDialog(
      context,
      'حذف الحالة: $title',
      'سيتم حذف هذه الحالة نهائياً مع جميع بياناتها. لا يمكن التراجع.',
    );
    if (!ok) return;
    if (!await confirmPasswordForDestructiveAction(context)) return;
    try {
      await supabase.from('medical_cases').delete().eq('id', c['id'].toString());
      if (mounted) { showMessage(context, '✅ تم حذف الحالة بنجاح'); load(); }
    } catch (e) {
      if (mounted) showMessage(context, 'خطأ: $e', isError: true);
    }
  }

  Future<void> _openCreate() async {
    final changed = await Navigator.push<bool>(context,
      MaterialPageRoute(builder: (_) => const _AdminMedicalCaseEditPage()),
    );
    if (changed == true) load();
  }

  Future<void> _openCase(Map<String, dynamic> c) async {
    // Ensure we have full data
    Map<String, dynamic> full = Map<String, dynamic>.from(c);
    try {
      final row = await supabase.from('medical_cases').select('*').eq('id', c['id']).maybeSingle();
      if (row != null) full = Map<String, dynamic>.from(row);
    } catch (_) {}
    if (!mounted) return;
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => _MedicalCaseDetailPage(caseData: full)));
    if (changed == true) load();
  }

  Future<void> setStatus(Map<String, dynamic> c, String status, {bool caseOfDay = false, bool pinned = false}) async {
    try {
      final patch = <String, dynamic>{'status': status};
      if (status == 'published') patch['published_at'] = DateTime.now().toUtc().toIso8601String();
      if (caseOfDay) {
        await supabase.from('medical_cases').update({'is_case_of_day': false}).neq('is_case_of_day', false);
        patch['is_case_of_day'] = true;
      }
      if (pinned) patch['is_pinned'] = !(c['is_pinned'] == true);
      await supabase.from('medical_cases').update(patch).eq('id', c['id'].toString());
      if (!mounted) return;
      showMessage(context, 'تم تحديث الحالة ✓');
      load();
    } catch (e) {
      if (mounted) showMessage(context, 'خطأ: ${e.toString()}', isError: true);
    }
  }

  Color _statusColor(String? s) => switch (s) {
    'published' => Colors.green.shade700,
    'pending_review' => Colors.orange,
    'rejected' => Colors.red,
    'archived' => Colors.blueGrey,
    _ => LamhahColors.blue,
  };
  String _statusLabel(String? s) => switch (s) {
    'published' => 'منشورة',
    'pending_review' => 'قيد المراجعة',
    'rejected' => 'مرفوضة',
    'archived' => 'مؤرشفة',
    _ => 'مسودة',
  };

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading(label: 'جاري التحميل...');
    return Scaffold(
      appBar: AppBar(
        title: Text(_canSeeAll ? 'إدارة الحالات الطبية' : 'حالاتي الطبية'),
        actions: [
          IconButton(tooltip: _canSeeAll ? 'إضافة حالة' : 'إرسال حالة جديدة', onPressed: _openCreate,
            icon: const Icon(Icons.add_circle_outline)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate, icon: const Icon(Icons.add),
        label: Text(_canSeeAll ? 'حالة جديدة' : 'إرسال حالة جديدة'),
        backgroundColor: LamhahColors.navy, foregroundColor: LamhahColors.gold,
      ),
      body: RefreshIndicator(onRefresh: load, child: loadError != null
        ? ListView(children: [
            Padding(padding: const EdgeInsets.all(24), child: Column(children: [
              const Icon(Icons.error_outline_rounded, color: Colors.red, size: 48),
              const SizedBox(height: 12),
              const Text('تعذر تحميل الحالات الطبية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Text(loadError!, style: const TextStyle(fontSize: 12, color: Colors.red)),
              const SizedBox(height: 16),
              FilledButton.icon(onPressed: load, icon: const Icon(Icons.refresh_rounded), label: const Text('إعادة المحاولة')),
            ])),
          ])
        : Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _filterChip('الكل', 'all', Icons.all_inclusive),
                _filterChip('مسودات', 'draft', Icons.edit_note),
                _filterChip('قيد المراجعة', 'pending_review', Icons.hourglass_empty),
                _filterChip('منشورة', 'published', Icons.check_circle),
                _filterChip('مؤرشفة', 'archived', Icons.archive),
              ]),
            )),
            Expanded(child: cases.isEmpty
              ? ListView(children: const [
                  SizedBox(height: 80),
                  Center(child: Icon(Icons.medical_services_outlined, size: 72, color: Colors.black26)),
                  SizedBox(height: 16),
                  Center(child: Text('لا توجد حالات في هذا التصنيف', style: TextStyle(fontSize: 16, color: Colors.black45, fontWeight: FontWeight.bold))),
                ])
              : ListView.builder(padding: const EdgeInsets.all(16), itemCount: cases.length,
                  itemBuilder: (context, i) => _adminCaseCard(cases[i])),
            ),
          ]),
      ),
    );
  }

  Widget _filterChip(String label, String key, IconData icon) {
    final sel = _filter == key;
    return Padding(padding: const EdgeInsets.only(left: 6), child: FilterChip(
      selected: sel,
      label: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 14), const SizedBox(width: 4), Text(label)]),
      onSelected: (_) { setState(() => _filter = key); load(); },
      selectedColor: LamhahColors.navy,
      labelStyle: TextStyle(color: sel ? Colors.white : LamhahColors.navy, fontWeight: FontWeight.bold, fontSize: 11.5),
      checkmarkColor: Colors.white,
    ));
  }

  Widget _adminCaseCard(Map<String, dynamic> c) {
    final status = c['status']?.toString() ?? 'draft';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openCase(c),
        child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: _statusColor(status).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.medical_services_rounded, color: _statusColor(status), size: 22)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c['title']?.toString() ?? '(بدون عنوان)',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: LamhahColors.navy)),
              const SizedBox(height: 3),
              Text('${c['specialty'] ?? '-'} • ${levelLabelAr(c['difficulty']?.toString())}',
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ])),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: _statusColor(status).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
              child: Text(_statusLabel(status), style: TextStyle(color: _statusColor(status), fontWeight: FontWeight.bold, fontSize: 11))),
          ]),
          if (c['chief_complaint'] != null && c['chief_complaint'].toString().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(c['chief_complaint'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: Colors.black87, height: 1.4)),
          ],
          if (c['is_pinned'] == true || c['is_case_of_day'] == true) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, children: [
              if (c['is_pinned'] == true) Chip(
                label: const Text('مثبتة', style: TextStyle(fontSize: 10, color: LamhahColors.navy)),
                backgroundColor: LamhahColors.gold.withValues(alpha: 0.2), side: BorderSide.none, visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.push_pin_rounded, size: 12, color: LamhahColors.goldDeep)),
              if (c['is_case_of_day'] == true) Chip(
                label: const Text('حالة اليوم', style: TextStyle(fontSize: 10, color: Colors.teal)),
                backgroundColor: Colors.teal.withValues(alpha: 0.12), side: BorderSide.none, visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.wb_twilight_rounded, size: 12, color: Colors.teal)),
            ]),
          ],
          const SizedBox(height: 6),
          const Divider(height: 1),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            if ((_isAdmin || _canPublish || _canManage) && status != 'published') FilledButton.tonalIcon(
              style: FilledButton.styleFrom(backgroundColor: Colors.green.shade50, foregroundColor: Colors.green.shade800, visualDensity: VisualDensity.compact),
              onPressed: () => setStatus(c, 'published'),
              icon: const Icon(Icons.publish_rounded, size: 15), label: const Text('نشر')),
            if (_isAdmin && c['is_case_of_day'] != true) OutlinedButton.icon(
              style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: Colors.teal),
              onPressed: () => setStatus(c, status, caseOfDay: true),
              icon: const Icon(Icons.wb_twilight_rounded, size: 14), label: const Text('حالة اليوم')),
            if (_isAdmin || _canManage) TextButton.icon(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: LamhahColors.goldDeep),
              onPressed: () => setStatus(c, 'draft', pinned: true),
              icon: Icon(c['is_pinned'] == true ? Icons.push_pin_rounded : Icons.push_pin_outlined, size: 14),
              label: Text(c['is_pinned'] == true ? 'إلغاء التثبيت' : 'تثبيت')),
            if ((_isAdmin || _canReview || _canManage) && status != 'archived') TextButton.icon(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: Colors.blueGrey),
              onPressed: () => setStatus(c, 'archived'),
              icon: const Icon(Icons.archive_outlined, size: 14), label: const Text('أرشفة')),
            if (_isAdmin) TextButton.icon(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: Colors.red),
              onPressed: () => _deleteCase(c),
              icon: const Icon(Icons.delete_outline_rounded, size: 14), label: const Text('حذف')),
          ]),
        ])),
      ),
    );
  }
}

// ---------------- Admin: luxury create/edit case page ----------------

class _AdminMedicalCaseEditPage extends StatefulWidget {
  final Map<String, dynamic>? existing;
  const _AdminMedicalCaseEditPage({this.existing});
  @override
  State<_AdminMedicalCaseEditPage> createState() => _AdminMedicalCaseEditPageState();
}

class _AdminMedicalCaseEditPageState extends State<_AdminMedicalCaseEditPage> {
  final _titleCtrl = TextEditingController();
  final _subtitleCtrl = TextEditingController();
  final _introCtrl = TextEditingController();
  final _complaintCtrl = TextEditingController();
  final _historyCtrl = TextEditingController();
  final _symptomsCtrl = TextEditingController();
  final _signsCtrl = TextEditingController();
  final _examCtrl = TextEditingController();
  final _labsCtrl = TextEditingController();
  final _diagnosisCtrl = TextEditingController();
  final _diffCtrl = TextEditingController();
  final _planCtrl = TextEditingController();
  final _explanationCtrl = TextEditingController();
  final _learningPointsCtrl = TextEditingController();
  final _patientAgeCtrl = TextEditingController();
  final _patientGenderCtrl = TextEditingController(text: 'male');
  final _patientInfoCtrl = TextEditingController();
  final _vitalTempCtrl = TextEditingController();
  final _vitalHrCtrl = TextEditingController();
  final _vitalBpCtrl = TextEditingController();
  final _vitalRrCtrl = TextEditingController();
  final _vitalSpo2Ctrl = TextEditingController();
  String _specialty = 'باطنة';
  String _difficulty = 'intermediate';
  String _status = 'draft';
  bool _saving = false;
  int _step = 0;
  bool _isAdmin = false;
  bool _canPublish = false;
  bool _canManage = false;
  String _authorName = '';
  String _myId = '';

  bool get _canPublishDirectly => _isAdmin || _canPublish || _canManage;

  Future<void> _initRole() async {
    final u = supabase.auth.currentUser;
    if (u == null) return;
    _myId = u.id;
    try {
      final p = await supabase.from('profiles').select('role,full_name').eq('id', u.id).maybeSingle();
      final role = (p?['role'] ?? '').toString();
      _authorName = (p?['full_name'] ?? 'إدارة الأكاديمية').toString();
      _isAdmin = role == 'admin' || role == 'superadmin';
      // الموظفون المخولون بالنشر من صفحة الإشراف
      if (!_isAdmin) {
        try {
          final sm = await supabase.from('staff_members').select('is_active, staff_roles(permissions)').eq('user_id', u.id).eq('is_active', true).maybeSingle();
          final perms = ((sm?['staff_roles'] as Map?)?['permissions'] as Map?) ?? const {};
          _canPublish = perms['publish_medical_cases'] == true;
          _canManage = perms['manage_medical_cases'] == true;
        } catch (_) {}
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }
  final _specialties = const ['باطنة', 'جراحة', 'أطفال', 'نساء وتوليد', 'طوارئ', 'قلب', 'أعصاب', 'جلدية', 'عظام', 'أنف وأذن', 'عام'];
  final List<String> _steps = ['البيانات الأساسية', 'المريض والشكوى', 'التاريخ المرضي', 'الأعراض والعلامات', 'العلامات الحيوية', 'الفحص والتحاليل', 'التشخيصات', 'الخطة والتفسير', 'نقاط تعليمية', 'المراجعة والنشر'];

  @override
  void initState() {
    super.initState();
    _initRole();
    final e = widget.existing;
    if (e != null) {
      _titleCtrl.text = (e['title'] ?? '').toString();
      _subtitleCtrl.text = (e['subtitle'] ?? '').toString();
      _introCtrl.text = (e['introduction'] ?? '').toString();
      _complaintCtrl.text = (e['chief_complaint'] ?? '').toString();
      _historyCtrl.text = (e['history'] ?? '').toString();
      _symptomsCtrl.text = (e['symptoms'] ?? '').toString();
      _signsCtrl.text = (e['clinical_signs'] ?? '').toString();
      _examCtrl.text = (e['examination'] ?? '').toString();
      _labsCtrl.text = (e['lab_results'] ?? '').toString();
      _diagnosisCtrl.text = (e['final_diagnosis'] ?? '').toString();
      // differential_diagnoses is jsonb (List) — convert to newline-separated for editing
      final dd = e['differential_diagnoses'];
      if (dd is List) {
        _diffCtrl.text = dd.map((d) => d.toString().replaceAll(RegExp(r'^[•\-\*\s]+'), '').trim()).join('\n');
      } else {
        _diffCtrl.text = (dd ?? '').toString();
      }
      _planCtrl.text = (e['management_plan'] ?? '').toString();
      _explanationCtrl.text = (e['explanation'] ?? '').toString();
      _learningPointsCtrl.text = (e['learning_points'] is List ? (e['learning_points'] as List).join('\n• ') : (e['learning_points'] ?? '').toString());
      _patientAgeCtrl.text = (e['patient_age'] ?? '').toString();
      _patientGenderCtrl.text = normalizeGenderCode((e['patient_gender'] ?? 'male').toString());
      _patientInfoCtrl.text = (e['patient_info'] ?? '').toString();
      _vitalTempCtrl.text = (e['vital_temp'] ?? '').toString();
      _vitalHrCtrl.text = (e['vital_hr'] ?? '').toString();
      final bps = e['vital_bp_sys'], bpd = e['vital_bp_dia'];
      _vitalBpCtrl.text = (bps != null && bpd != null) ? '$bps/$bpd' : '';
      _vitalRrCtrl.text = (e['vital_rr'] ?? '').toString();
      _vitalSpo2Ctrl.text = (e['vital_spo2'] ?? '').toString();
      _specialty = (e['specialty'] ?? 'باطنة').toString();
      _difficulty = (e['difficulty'] ?? 'intermediate').toString();
      _status = (e['status'] ?? 'draft').toString();
    }
  }

  Future<void> _save({bool publish = false}) async {
    if (_titleCtrl.text.trim().isEmpty || _complaintCtrl.text.trim().isEmpty) {
      showMessage(context, 'أدخل العنوان والشكوى الرئيسية', isError: true); return;
    }
    setState(() => _saving = true);
    try {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final tSlug = _titleCtrl.text.trim();
      final slug = 'case-$ts-${tSlug.substring(0, tSlug.length > 20 ? 20 : tSlug.length)}'
          .toLowerCase().replaceAll(RegExp(r'[^\w\u0600-\u06ff]+'), '-');
      // Parse BP "120/80" format
      int? bpSys, bpDia;
      final bpMatch = RegExp(r'(\d{2,3})\s*/\s*(\d{2,3})').firstMatch(_vitalBpCtrl.text.trim());
      if (bpMatch != null) { bpSys = int.tryParse(bpMatch.group(1)!); bpDia = int.tryParse(bpMatch.group(2)!); }
      final lp = _learningPointsCtrl.text.trim();
      final lpList = lp.isEmpty ? <String>[] : lp.split('\n').where((s) => s.trim().isNotEmpty).map((s) => s.replaceAll(RegExp(r'^[•\-\*\s]+'), '').trim()).toList();
      final diff = _diffCtrl.text.trim();
      final diffList = diff.isEmpty ? <String>[] : diff.split('\n').where((s) => s.trim().isNotEmpty).map((s) => s.replaceAll(RegExp(r'^[•\-\*\s]+'), '').trim()).toList();
      // Determine author_role
      String authorRole = 'instructor';
      if (_isAdmin) authorRole = 'admin';
      else if (_canPublish || _canManage) authorRole = 'staff';
      final payload = <String, dynamic>{
        'title': _titleCtrl.text.trim(),
        'subtitle': _subtitleCtrl.text.trim(),
        'introduction': _introCtrl.text.trim(),
        'slug': slug,
        'specialty': _specialty,
        'difficulty': _difficulty,
        'patient_age': int.tryParse(_patientAgeCtrl.text.trim()),
        'patient_gender': _patientGenderCtrl.text.trim(),
        'patient_info': _patientInfoCtrl.text.trim(),
        'chief_complaint': _complaintCtrl.text.trim(),
        'history': _historyCtrl.text.trim(),
        'symptoms': _symptomsCtrl.text.trim(),
        'clinical_signs': _signsCtrl.text.trim(),
        'examination': _examCtrl.text.trim(),
        'lab_results': _labsCtrl.text.trim(),
        'vital_temp': num.tryParse(_vitalTempCtrl.text.trim()),
        'vital_hr': int.tryParse(_vitalHrCtrl.text.trim()),
        'vital_bp_sys': bpSys,
        'vital_bp_dia': bpDia,
        'vital_rr': int.tryParse(_vitalRrCtrl.text.trim()),
        'vital_spo2': int.tryParse(_vitalSpo2Ctrl.text.trim()),
        'final_diagnosis': _diagnosisCtrl.text.trim(),
        'differential_diagnoses': diffList,
        'management_plan': _planCtrl.text.trim(),
        'explanation': _explanationCtrl.text.trim(),
        'learning_points': lpList,
        'status': publish
            ? (_canPublishDirectly ? 'published' : 'pending_review')
            : _status,
        'author_id': _myId.isNotEmpty ? _myId : null,
        'created_by': _myId.isNotEmpty ? _myId : null,
        'author_name': _authorName.isNotEmpty ? _authorName : null,
        'author_role': authorRole,
      };
      if (publish && _canPublishDirectly) payload['published_at'] = DateTime.now().toUtc().toIso8601String();
      if (widget.existing != null) {
        await supabase.from('medical_cases').update(payload).eq('id', widget.existing!['id'].toString());
      } else {
        await supabase.from('medical_cases').insert(payload);
      }
      if (!mounted) return;
      final msg = publish
          ? (_canPublishDirectly ? '✅ تم نشر الحالة' : '✅ تم إرسال الحالة للمراجعة؛ ستُنشر بعد موافقة الإدارة.')
          : '✅ تم حفظ الحالة كمسودة';
      showMessage(context, msg);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, 'خطأ: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing != null ? 'تعديل الحالة الطبية' : 'إضافة حالة طبية فاخرة'),
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
      ),
      body: Column(children: [
        // Progress indicator
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [LamhahColors.royalDark, LamhahColors.navy]),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('الخطوة ${_step + 1} من ${_steps.length}', style: const TextStyle(color: LamhahColors.gold, fontSize: 12, fontWeight: FontWeight.bold)),
              Text(_steps[_step], style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 10),
            ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
              value: (_step + 1) / _steps.length, minHeight: 6,
              backgroundColor: Colors.white24, valueColor: const AlwaysStoppedAnimation(LamhahColors.gold))),
          ]),
        ),
        // Step content
        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: _buildStep())),
        // Navigation
        SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: Row(children: [
          if (_step > 0) Expanded(child: OutlinedButton.icon(
            onPressed: _saving ? null : () => setState(() => _step--),
            icon: const Icon(Icons.arrow_back_rounded, size: 16), label: const Text('السابق'))),
          if (_step > 0) const SizedBox(width: 10),
          Expanded(flex: 2, child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _step == _steps.length - 1 ? Colors.teal.shade700 : LamhahColors.navy, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _saving ? null : () {
              if (_step < _steps.length - 1) { setState(() => _step++); }
              else { _save(publish: true); }
            },
            icon: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Icon(_step == _steps.length - 1 ? (_canPublishDirectly ? Icons.publish_rounded : Icons.send_rounded) : Icons.arrow_forward_rounded, size: 18),
            label: Text(_saving ? 'جاري الحفظ...' : _step == _steps.length - 1 ? (_canPublishDirectly ? 'نشر الحالة' : 'إرسال للمراجعة') : 'التالي'),
          )),
          const SizedBox(width: 8),
          if (_step == _steps.length - 1) TextButton.icon(
            onPressed: _saving ? null : () => _save(publish: false),
            icon: const Icon(Icons.save_outlined, size: 16), label: const Text('مسودة')),
        ]))),
      ]),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0: return _step1Basic();
      case 1: return _stepPatient();
      case 2: return _stepComplaint();
      case 3: return _stepSymptoms();
      case 4: return _stepVitals();
      case 5: return _stepExamLabs();
      case 6: return _stepDiagnosis();
      case 7: return _stepPlanExplanation();
      case 8: return _stepLearning();
      default: return _stepReview();
    }
  }

  Widget _luxuryField(TextEditingController c, String label, IconData i, {int lines = 1, String? hint}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(controller: c, maxLines: lines,
      decoration: appInput(label, i, hint: hint).copyWith(
        filled: true, fillColor: Colors.white,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: LamhahColors.blue.withValues(alpha: 0.2))),
      )),
  );

  Widget _step1Basic() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _sectionHeader(Icons.title_rounded, 'عنوان الحالة', 'اختر عنواناً سريرياً واضحاً'),
    _luxuryField(_titleCtrl, 'عنوان الحالة', Icons.title, hint: 'مثال: ألم بطني حاد في الربع السفلي الأيمن'),
    const SizedBox(height: 8),
    _luxuryField(_subtitleCtrl, 'عنوان مختصر جذاب', Icons.short_text_rounded, hint: 'جملة تلخص الحالة في بضع كلمات'),
    const SizedBox(height: 8),
    _luxuryField(_introCtrl, 'مقدمة الحالة', Icons.subject_rounded, lines: 3, hint: 'نظرة عامة تمهيدية عن الحالة وأهميتها السريرية'),
    const SizedBox(height: 8),
    _sectionHeader(Icons.category_rounded, 'التصنيف', 'التخصص ومستوى الصعوبة'),
    Row(children: [
      Expanded(child: DropdownButtonFormField<String>(value: _specialty,
        decoration: appInput('التخصص', Icons.local_hospital_rounded),
        items: _specialties.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
        onChanged: (v) => setState(() => _specialty = v ?? _specialty))),
      const SizedBox(width: 10),
      Expanded(child: DropdownButtonFormField<String>(value: _difficulty,
        decoration: appInput('المستوى', Icons.bar_chart_rounded),
        items: const [
          DropdownMenuItem(value: 'beginner', child: Text('مبتدئ')),
          DropdownMenuItem(value: 'intermediate', child: Text('متوسط')),
          DropdownMenuItem(value: 'advanced', child: Text('متقدم')),
        ],
        onChanged: (v) => setState(() => _difficulty = v ?? _difficulty))),
    ]),
  ]);

  Widget _stepPatient() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _sectionHeader(Icons.person_outline_rounded, 'بيانات المريض الافتراضية', 'بيانات تعليمية وهمية'),
    Row(children: [
      Expanded(child: _luxuryField(_patientAgeCtrl, 'العمر', Icons.cake_rounded)),
      const SizedBox(width: 10),
      Expanded(child: DropdownButtonFormField<String>(
        value: normalizeGenderCode(_patientGenderCtrl.text),
        decoration: appInput('الجنس', Icons.person_outline),
        items: const [
          DropdownMenuItem(value: 'male', child: Text('ذكر')),
          DropdownMenuItem(value: 'female', child: Text('أنثى')),
          DropdownMenuItem(value: 'other', child: Text('آخر')),
        ],
        onChanged: (v) => setState(() => _patientGenderCtrl.text = v ?? 'male'))),
    ]),
    _luxuryField(_patientInfoCtrl, 'معلومات المريض الافتراضية', Icons.info_outline_rounded, lines: 3,
        hint: 'مثل: مريض افتراضي يعمل كـ، لا يعاني من أمراض مزمنة...'),
    const SizedBox(height: 8),
    _sectionHeader(Icons.sick_outlined, 'الشكوى الرئيسية', 'Chief Complaint (CC)'),
    _luxuryField(_complaintCtrl, 'الشكوى الرئيسية', Icons.sick, lines: 2,
        hint: 'الشكوى الأساسية التي جاء المريض من أجلها والمدة'),
  ]);

  Widget _stepComplaint() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _sectionHeader(Icons.history_edu_rounded, 'التاريخ المرضي', 'History of Present Illness (HPI)'),
    _luxuryField(_historyCtrl, 'التاريخ المرضي الكامل', Icons.medical_information_outlined, lines: 8,
        hint: 'بداية الأعراض، المدة، تطور الحالة، العوامل المحفزة/المخففة، التاريخ المرضي السابق، الأدوية، الحساسية...'),
  ]);

  Widget _stepSymptoms() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _sectionHeader(Icons.sick_rounded, 'الأعراض', 'Symptoms - ما يشكو منه المريض'),
    _luxuryField(_symptomsCtrl, 'قائمة الأعراض', Icons.sentiment_neutral_rounded, lines: 6,
        hint: 'اذكر كل عرض مع وصفه ومدته وشدته: مثال:\n• ألم حاد في البطن (منذ 6 ساعات)\n• غثيان وقيء مرتين'),
    const SizedBox(height: 8),
    _sectionHeader(Icons.visibility_outlined, 'العلامات السريرية', 'Clinical Signs - ما يكتشفه الفاحص'),
    _luxuryField(_signsCtrl, 'العلامات السريرية', Icons.fact_check_outlined, lines: 6,
        hint: 'العلامات الظاهرة للفاحص: تعرق، شحوب، حمى، إيلام عند الجس، أصوات غير طبيعية...'),
  ]);

  Widget _stepVitals() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _sectionHeader(Icons.monitor_heart_rounded, 'العلامات الحيوية', 'Vital Signs - اترك الحقل فارغاً إذا غير متوفر'),
    Row(children: [
      Expanded(child: _luxuryField(_vitalTempCtrl, 'الحرارة (مئوية)', Icons.thermostat_rounded)),
      const SizedBox(width: 10),
      Expanded(child: _luxuryField(_vitalHrCtrl, 'معدل النبض (bpm)', Icons.favorite_rounded)),
    ]),
    Row(children: [
      Expanded(child: _luxuryField(_vitalBpCtrl, 'ضغط الدم (مثل 120/80)', Icons.monitor_heart_rounded)),
      const SizedBox(width: 10),
      Expanded(child: _luxuryField(_vitalRrCtrl, 'معدل التنفس', Icons.masks_rounded)),
    ]),
    Row(children: [
      Expanded(child: _luxuryField(_vitalSpo2Ctrl, 'تشبع الأكسجين SpO₂ (%)', Icons.water_drop_rounded)),
      const SizedBox(width: 10),
      const Expanded(child: SizedBox()),
    ]),
    const SizedBox(height: 10),
    _infoBox(Icons.info_outline_rounded, 'اترك أي قيمة غير متوفرة فارغة. لا تضف قيماً افتراضية.'),
  ]);

  Widget _stepExamLabs() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _sectionHeader(Icons.fact_check_outlined, 'الفحص السريري', 'Physical Examination'),
    _luxuryField(_examCtrl, 'نتائج الفحص السريري المفصّل', Icons.medical_services_rounded, lines: 7,
        hint: 'فحص عام + فحص موجه للجهاز المصاب + النتائج الطبيعية وغير الطبيعية'),
    const SizedBox(height: 8),
    _sectionHeader(Icons.science_outlined, 'التحاليل والصور', 'Investigations & Imaging'),
    _luxuryField(_labsCtrl, 'نتائج المختبر والصور الطبية', Icons.biotech_rounded, lines: 6,
        hint: 'CBC, electrolytes, imaging (X-ray/CT/US), ECG... مع النتائج الرئيسية.'),
  ]);

  Widget _stepDiagnosis() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _sectionHeader(Icons.lightbulb_outline_rounded, 'التشخيص النهائي', 'Final Diagnosis'),
    _luxuryField(_diagnosisCtrl, 'التشخيص النهائي', Icons.medical_services_rounded, lines: 3),
    const SizedBox(height: 8),
    _sectionHeader(Icons.help_outline_rounded, 'التشخيصات التفريقية', 'Differential Diagnoses'),
    _luxuryField(_diffCtrl, 'قائمة التشخيصات التفريقية', Icons.list_alt_rounded, lines: 5,
        hint: 'اذكر كل تشخيص بديل مع الأدلة المؤيدة والمعارضة له.'),
  ]);

  Widget _stepPlanExplanation() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _sectionHeader(Icons.medication_outlined, 'الخطة العلاجية', 'Management Plan'),
    _luxuryField(_planCtrl, 'الخطة العلاجية والإرشادات', Icons.healing_rounded, lines: 5,
        hint: 'المبادئ العامة، الفحوصات الإضافية، العلاج، المتابعة، المضاعفات المحتملة، علامات الخطر.'),
    const SizedBox(height: 8),
    _sectionHeader(Icons.menu_book_rounded, 'التفسير العلمي', 'Scientific Explanation'),
    _luxuryField(_explanationCtrl, 'شرح علمي للحالة', Icons.auto_stories_rounded, lines: 5,
        hint: 'ربط الأعراض والعلامات والفحوصات بالتشخيص النهائي، تفسير الآليات الفسيولوجية...'),
  ]);

  Widget _stepLearning() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _sectionHeader(Icons.school_rounded, 'نقاط تعليمية', 'Key Learning Points for students'),
    _luxuryField(_learningPointsCtrl, 'النقاط التعليمية الأساسية', Icons.emoji_objects_outlined, lines: 8,
        hint: 'ما الذي يجب أن يتعلمه الطالب من هذه الحالة؟ علامات خطر؟ قواعد سريرية؟ دروس مهمة؟'),
    const SizedBox(height: 8),
    _infoBox(Icons.tips_and_updates_outlined,
        'سيتم استخدام هذه النقاط في شاشة نتيجة الطالب بعد حل الحالة (صفحة "ما تعلمته اليوم").'),
  ]);

  Widget _stepReview() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _sectionHeader(Icons.preview_outlined, 'مراجعة قبل النشر', 'راجع جميع الحقول قبل النشر'),
    const SizedBox(height: 8),
    _previewTile('العنوان', _titleCtrl.text, Icons.title),
    if (_subtitleCtrl.text.isNotEmpty) _previewTile('العنوان المختصر', _subtitleCtrl.text, Icons.short_text),
    _previewTile('التخصص', _specialty, Icons.category),
    _previewTile('المستوى', levelLabelAr(_difficulty), Icons.bar_chart),
    _previewTile('المريض', '${_patientAgeCtrl.text} سنة / ${genderLabel(_patientGenderCtrl.text)}', Icons.person),
    _previewTile('الشكوى الرئيسية', _complaintCtrl.text, Icons.sick),
    _previewTile('التاريخ المرضي', _historyCtrl.text, Icons.history),
    _previewTile('الأعراض', _symptomsCtrl.text, Icons.sick),
    _previewTile('العلامات السريرية', _signsCtrl.text, Icons.visibility),
    _previewTile('العلامات الحيوية', 'T: ${_vitalTempCtrl.text} | HR: ${_vitalHrCtrl.text} | BP: ${_vitalBpCtrl.text} | RR: ${_vitalRrCtrl.text} | SpO2: ${_vitalSpo2Ctrl.text}%', Icons.monitor_heart),
    _previewTile('الفحص السريري', _examCtrl.text, Icons.fact_check),
    _previewTile('التحاليل', _labsCtrl.text, Icons.science),
    _previewTile('التشخيص', _diagnosisCtrl.text, Icons.lightbulb),
    _previewTile('التشخيصات التفريقية', _diffCtrl.text, Icons.help),
    _previewTile('الخطة العلاجية', _planCtrl.text, Icons.medication),
    _previewTile('التفسير العلمي', _explanationCtrl.text, Icons.menu_book),
    _previewTile('النقاط التعليمية', _learningPointsCtrl.text, Icons.school),
    const SizedBox(height: 20),
    _infoBox(Icons.check_circle_outline,
        'يمكنك حفظ الحالة كمسودة بالضغط على زر "مسودة" أو نشرها فوراً بالضغط على "نشر الحالة". يمكنك إضافة الصور الطبية والأسئلة التفاعلية لاحقاً.'),
  ]);

  Widget _sectionHeader(IconData i, String t, String sub) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [
    Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: LamhahColors.gold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
      child: Icon(i, color: LamhahColors.goldDeep, size: 18)),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
      Text(sub, style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
    ])),
  ]));

  Widget _infoBox(IconData i, String t) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: LamhahColors.softBlue, borderRadius: BorderRadius.circular(12),
      border: Border.all(color: LamhahColors.blue.withValues(alpha: 0.25))),
    child: Row(children: [
      Icon(i, color: LamhahColors.blue, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(t, style: const TextStyle(fontSize: 12, color: LamhahColors.navy, height: 1.5))),
    ]),
  );

  Widget _previewTile(String label, String val, IconData i) => Container(
    margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black12)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(i, size: 18, color: LamhahColors.blue),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(val.trim().isEmpty ? '(فارغ)' : val,
          style: TextStyle(fontSize: 13, color: val.trim().isEmpty ? Colors.black38 : LamhahColors.navy, height: 1.4)),
      ])),
    ]),
  );
}
