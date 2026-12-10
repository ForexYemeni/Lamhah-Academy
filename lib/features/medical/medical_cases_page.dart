import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

// ======================================================
// MEDICAL CASE OF THE DAY — حالة لمحة الطبية اليومية
// Luxury medical UI, rich case format, quiz flow,
// progress/results, archive, AI-assisted badge.
// ======================================================

class MedicalCasesPage extends StatefulWidget {
  const MedicalCasesPage({super.key});

  @override
  State<MedicalCasesPage> createState() => _MedicalCasesPageState();
}

class _MedicalCasesPageState extends State<MedicalCasesPage> {
  bool loading = true;
  List<Map<String, dynamic>> cases = [];
  List<Map<String, dynamic>> categories = [];
  Map<String, Map<String, dynamic>> myAttempts = {};
  String? selectedCategory;
  String searchQuery = '';
  String difficultyFilter = 'all';
  bool canCreate = false;     // instructors + admins can add cases
  bool isAdmin = false;      // only admins see admin panel / management actions

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser?.id;
      final prof = uid != null
          ? await supabase.from('profiles').select('role').eq('id', uid).maybeSingle()
          : null;
      final role = prof?['role']?.toString() ?? '';
      isAdmin = role == 'admin' || role == 'superadmin';
      canCreate = isAdmin || role == 'instructor';

      final catRows = await supabase.from('medical_case_categories').select('id, name').eq('is_active', true).order('sort_order');
      var q = supabase.from('medical_cases').select('*').eq('status', 'published');
      final selectedSpec = selectedCategory;
      if (selectedSpec != null) q = q.eq('specialty', selectedSpec);
      if (difficultyFilter != 'all') q = q.eq('difficulty', difficultyFilter);
      final cRows = await q.order('is_case_of_day', ascending: false).order('published_at', ascending: false).limit(100);
      final list = List<Map<String, dynamic>>.from(cRows);

      final attempts = <String, Map<String, dynamic>>{};
      if (uid != null && list.isNotEmpty) {
        try {
          final aRows = await supabase
              .from('medical_case_attempts')
              .select('*')
              .eq('user_id', uid)
              .inFilter('case_id', list.map((c) => c['id'].toString()).toList());
          for (final a in (aRows as List)) {
            attempts[a['case_id'].toString()] = a;
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        categories = List<Map<String, dynamic>>.from(catRows);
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
          if (isAdmin)
            IconButton(
              tooltip: 'إدارة الحالات',
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MedicalCasesAdminPage())),
              icon: const Icon(Icons.admin_panel_settings_rounded),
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
              onPressed: _showCreateCaseDialog,
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text('حالة جديدة'),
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
                  await supabase.from('medical_cases').insert({
                    'title': titleCtrl.text.trim(),
                    'slug': slug,
                    'specialty': specialty,
                    'difficulty': difficulty,
                    'chief_complaint': complaintCtrl.text.trim(),
                    'history': historyCtrl.text.trim(),
                    'examination': examCtrl.text.trim(),
                    'status': 'draft',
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
    int score = 0;
    for (int i = 0; i < questions.length; i++) {
      if (answers[i] == (questions[i]['correct_index'] as num?)?.toInt()) score++;
    }
    final pct = questions.isEmpty ? 0 : ((score / questions.length) * 100).round();
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        await supabase.from('medical_case_attempts').upsert({
          'case_id': widget.caseData['id'].toString(),
          'user_id': uid,
          'answers': answers.map((k, v) => MapEntry(k.toString(), v)),
          'score': score,
          'total_questions': questions.length,
          'percentage': pct,
          'completed': true,
          'completed_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'case_id,user_id');
      }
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
                    '${c['patient_age'] != null ? 'العمر: ${c['patient_age']}\n' : ''}${c['patient_gender'] != null ? 'الجنس: ${c['patient_gender']}\n\n' : '\n'}الشكوى الرئيسية:\n${c['chief_complaint']}\n\nالتاريخ المرضي:\n${c['history']}',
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
                            questions.isEmpty ? 'راجعت الحالة بنجاح' : 'نتيجتك: ${(answers.entries.where((e) => questions[e.key]['correct_index'] == e.value).length)} / ${questions.length}',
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

// ---------------- Admin: manage cases (simple) ----------------

class MedicalCasesAdminPage extends StatefulWidget {
  const MedicalCasesAdminPage({super.key});

  @override
  State<MedicalCasesAdminPage> createState() => _MedicalCasesAdminPageState();
}

class _MedicalCasesAdminPageState extends State<MedicalCasesAdminPage> {
  bool loading = true;
  List<Map<String, dynamic>> cases = [];

  Future<void> _showCreateDialog() async {
    final titleCtrl = TextEditingController();
    final complaintCtrl = TextEditingController();
    String specialty = 'باطنة';
    bool saving = false;
    final specialties = ['باطنة', 'جراحة', 'أطفال', 'نساء وتوليد', 'طوارئ', 'قلب', 'أعصاب', 'جلدية', 'عظام', 'عام'];

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDlg) => AlertDialog(
        title: const Text('إضافة حالة طبية جديدة'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: titleCtrl, decoration: appInput('العنوان', Icons.title)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: specialty,
            decoration: appInput('التخصص', Icons.category),
            items: specialties.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
            onChanged: (v) => setDlg(() => specialty = v ?? specialty),
          ),
          const SizedBox(height: 10),
          TextField(controller: complaintCtrl, maxLines: 3, decoration: appInput('الشكوى الرئيسية', Icons.sick_outlined)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
            onPressed: saving ? null : () async {
              if (titleCtrl.text.trim().isEmpty) return;
              setDlg(() => saving = true);
              try {
                final ts = DateTime.now().millisecondsSinceEpoch;
                final tSlug = titleCtrl.text.trim();
                final slug = 'case-$ts-${tSlug.substring(0, tSlug.length > 20 ? 20 : tSlug.length)}'
                    .toLowerCase().replaceAll(RegExp(r'[^\w\u0600-\u06ff]+'), '-');
                await supabase.from('medical_cases').insert({
                  'title': titleCtrl.text.trim(),
                  'slug': slug,
                  'specialty': specialty,
                  'chief_complaint': complaintCtrl.text.trim(),
                  'status': 'draft',
                });
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
                setDlg(() => saving = false);
              }
            },
            child: Text(saving ? '...' : 'حفظ'),
          ),
        ],
      )),
    );
    if (saved == true) load();
  }


  @override
  void initState() {
    super.initState();
    load();
  }

  String? loadError;
  Future<void> load() async {
    setState(() { loading = true; loadError = null; });
    try {
      final rows = await supabase.from('medical_cases')
          .select('id, title, status, specialty, difficulty, created_at, is_case_of_day, is_pinned, published_at')
          .order('created_at', ascending: false).limit(200);
      if (!mounted) return;
      setState(() { cases = List<Map<String, dynamic>>.from(rows); loading = false; });
    } catch (e) {
      if (mounted) setState(() { loading = false; loadError = e.toString(); });
    }
  }

  Future<void> setStatus(Map<String, dynamic> c, String status, {bool caseOfDay = false, bool pinned = false}) async {
    try {
      final patch = <String, dynamic>{'status': status};
      if (status == 'published') patch['published_at'] = DateTime.now().toUtc().toIso8601String();
      if (caseOfDay) {
        // Unset case-of-day from all other cases (use neq with any valid id)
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

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading(label: 'جاري التحميل...');
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة الحالات الطبية'),
        actions: [
          IconButton(
            tooltip: 'إضافة حالة',
            onPressed: _showCreateDialog,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateDialog,
        icon: const Icon(Icons.add),
        label: const Text('حالة جديدة'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: load,
        child: loadError != null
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
          : cases.isEmpty
            ? ListView(children: [
                const SizedBox(height: 80),
                const Center(child: Icon(Icons.medical_services_outlined, size: 72, color: Colors.black26)),
                const SizedBox(height: 16),
                const Center(child: Text('لا توجد حالات طبية بعد', style: TextStyle(fontSize: 16, color: Colors.black45, fontWeight: FontWeight.bold))),
                const SizedBox(height: 6),
                const Center(child: Text('عندما يضيف المدرّبون حالات سريرية ستظهر هنا للمراجعة والنشر', style: TextStyle(fontSize: 12.5, color: Colors.black38), textAlign: TextAlign.center)),
              ])
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: cases.length,
          itemBuilder: (context, i) {
            final c = cases[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c['title']?.toString() ?? '(بدون عنوان)', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('${c['status'] ?? '-'} • ${c['specialty'] ?? '-'} • ${c['difficulty'] ?? '-'}', style: const TextStyle(fontSize: 12.5, color: Colors.black54)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if ((c['status'] ?? '').toString() != 'published')
                          FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700), onPressed: () => setStatus(c, 'published'), child: const Text('نشر')),
                        if (c['is_case_of_day'] != true)
                          OutlinedButton(onPressed: () => setStatus(c, c['status']?.toString() ?? 'draft', caseOfDay: true), child: const Text('تعيين حالة اليوم')),
                        TextButton(onPressed: () => setStatus(c, 'draft', pinned: true), child: Text(c['is_pinned'] == true ? 'إلغاء التثبيت' : 'تثبيت')),
                        if ((c['status'] ?? '').toString() != 'archived')
                          TextButton(onPressed: () => setStatus(c, 'archived'), child: const Text('أرشفة', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
