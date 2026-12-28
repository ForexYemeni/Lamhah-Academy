import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/app_core.dart';

/// Luxury Admin Gift & VIP Unlock Center:
/// Allows Admins to select ANY student and instantly unlock paid courses,
/// medical simulations, clinical cases, drug guide, and AI subscriptions,
/// while sending a luxury notification + animated fireworks Gift Card to the student.
class AdminGiftAccessPage extends StatefulWidget {
  const AdminGiftAccessPage({super.key});

  @override
  State<AdminGiftAccessPage> createState() => _AdminGiftAccessPageState();
}

class _AdminGiftAccessPageState extends State<AdminGiftAccessPage> {
  static const Color _navy = Color(0xFF0A1D3D);
  static const Color _navyMid = Color(0xFF15386B);
  static const Color _gold = Color(0xFFC9A227);
  static const Color _bg = Color(0xFFF4F6FA);

  bool _loading = true;
  bool _submitting = false;

  final _studentSearchCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _interactiveCourses = [];

  Map<String, dynamic>? _selectedStudent;
  final Set<String> _selectedCourseIds = {};
  final Set<String> _selectedInteractiveCourseIds = {};
  final Set<String> _selectedSimulations = {};
  bool _grantClinicalCases = false;
  bool _grantDrugGuide = false;
  bool _grantAi = false;
  int _durationDays = 365;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _studentSearchCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _loading = true);
    try {
      final sRows = await supabase.rpc('admin_search_users', params: {'p_query': ''});
      final cRows = await supabase
          .from('courses')
          .select('id, title, price, status')
          .order('created_at', ascending: false)
          .limit(100);
      final icRows = await supabase
          .from('interactive_courses')
          .select('id, title, price_usd')
          .order('created_at', ascending: false)
          .limit(50);
      if (!mounted) return;
      setState(() {
        _students = List<Map<String, dynamic>>.from(sRows as List);
        _courses = List<Map<String, dynamic>>.from(cRows as List);
        _interactiveCourses = List<Map<String, dynamic>>.from(icRows as List);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMessage(context, 'تعذر تحميل البيانات: $e', isError: true);
    }
  }

  List<Map<String, dynamic>> get _filteredStudents {
    final q = _studentSearchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _students;
    return _students.where((s) {
      final n = (s['full_name'] ?? '').toString().toLowerCase();
      final e = (s['email'] ?? '').toString().toLowerCase();
      final p = (s['phone'] ?? '').toString().toLowerCase();
      return n.contains(q) || e.contains(q) || p.contains(q);
    }).toList();
  }

  void _selectEverything() {
    setState(() {
      _selectedCourseIds.addAll(_courses.map((c) => c['id'].toString()));
      _selectedInteractiveCourseIds
          .addAll(_interactiveCourses.map((c) => c['id'].toString()));
      _selectedSimulations.addAll([
        'virtual_hospital',
        'emergency_center',
        'icu_simulation',
      ]);
      _grantClinicalCases = true;
      _grantDrugGuide = true;
      _grantAi = true;
    });
  }

  void _clearSelections() {
    setState(() {
      _selectedCourseIds.clear();
      _selectedInteractiveCourseIds.clear();
      _selectedSimulations.clear();
      _grantClinicalCases = false;
      _grantDrugGuide = false;
      _grantAi = false;
    });
  }

  int get _totalSelectedCount =>
      _selectedCourseIds.length +
      _selectedInteractiveCourseIds.length +
      _selectedSimulations.length +
      (_grantClinicalCases ? 1 : 0) +
      (_grantDrugGuide ? 1 : 0) +
      (_grantAi ? 1 : 0);

  Future<void> _grantGift() async {
    if (_selectedStudent == null) {
      showMessage(context, 'اختر الطالب أولاً', isError: true);
      return;
    }
    if (_totalSelectedCount == 0) {
      showMessage(context, 'اختر دورة أو ميزة واحدة على الأقل لمنحها كهدية',
          isError: true);
      return;
    }

    setState(() => _submitting = true);
    try {
      await supabase.rpc('admin_grant_student_gift', params: {
        'p_student_id': _selectedStudent!['id'].toString(),
        'p_course_ids': _selectedCourseIds.toList(),
        'p_interactive_course_ids': _selectedInteractiveCourseIds.toList(),
        'p_simulations': _selectedSimulations.toList(),
        'p_grant_clinical_cases': _grantClinicalCases,
        'p_grant_drug_guide': _grantDrugGuide,
        'p_grant_ai': _grantAi,
        'p_duration_days': _durationDays,
        'p_custom_note': _noteCtrl.text.trim(),
      });

      if (!mounted) return;
      final studentName = (_selectedStudent!['full_name'] ?? 'الطالب').toString();
      showMessage(
        context,
        '🎁 تم فتح الهدايا لـ $studentName وإرسال الإشعار وبطاقة الألعاب النارية بنجاح!',
      );
      _clearSelections();
      _noteCtrl.clear();
    } catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر منح الهدية: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          title: const Text('منح الهدايا وفتح الصلاحيات VIP'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
                children: [
                  // 1. Luxury Header Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_navy, _navyMid],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _gold.withValues(alpha: 0.5),
                        width: 1.3,
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.card_giftcard_rounded, color: _gold, size: 32),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'إهداء الدورات والمزايا المدفوعة 🎁',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15.5,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'اختر الطالب وافتح له أي دورة أو محاكاة أو أدوية أو ذكاء اصطناعي مع بطاقة فاخرة وألعاب نارية فورية',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Step 1: Select Student
                  _stepTitle('1. اختر الطالب المستفيد'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _studentSearchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: appInput(
                      'ابحث باسم الطالب أو البريد أو الرقم...',
                      Icons.person_search_rounded,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_selectedStudent != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF059669)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              color: Color(0xFF059669)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (_selectedStudent!['full_name'] ?? 'طالب').toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: _navy,
                                  ),
                                ),
                                Text(
                                  '${_selectedStudent!['email'] ?? ''}  ${_selectedStudent!['phone'] ?? ''}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black54),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _selectedStudent = null),
                            child: const Text('تغيير'),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      constraints: const BoxConstraints(maxHeight: 200),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _navy.withValues(alpha: 0.1)),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _filteredStudents.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final s = _filteredStudents[idx];
                          return ListTile(
                            dense: true,
                            leading: CircleAvatar(
                              backgroundColor: _navy.withValues(alpha: 0.1),
                              child: const Icon(Icons.person_rounded,
                                  color: _navy, size: 18),
                            ),
                            title: Text(
                              (s['full_name'] ?? 'مستخدم').toString(),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                            subtitle: Text(
                              '${s['email'] ?? ''} ${s['phone'] ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: const Icon(Icons.add_circle_outline_rounded,
                                color: _navy),
                            onTap: () => setState(() => _selectedStudent = s),
                          );
                        },
                      ),
                    ),

                  const SizedBox(height: 18),

                  // 3. Step 2: Select Paid Features & Courses
                  Row(
                    children: [
                      Expanded(child: _stepTitle('2. اختر الهدايا والصلاحيات')),
                      TextButton.icon(
                        onPressed: _selectEverything,
                        icon: const Icon(Icons.auto_awesome_rounded,
                            color: _gold, size: 18),
                        label: const Text('تحديد الكل VIP',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Core Paid Systems
                  Card(
                    child: Column(
                      children: [
                        _featureCheck(
                          'مستشفى لمحة التفاعلي المتكامل',
                          Icons.local_hospital_rounded,
                          _selectedSimulations.contains('virtual_hospital'),
                          (v) => setState(() => v
                              ? _selectedSimulations.add('virtual_hospital')
                              : _selectedSimulations.remove('virtual_hospital')),
                        ),
                        const Divider(height: 1),
                        _featureCheck(
                          'مركز الطوارئ والإنعاش',
                          Icons.medical_services_rounded,
                          _selectedSimulations.contains('emergency_center'),
                          (v) => setState(() => v
                              ? _selectedSimulations.add('emergency_center')
                              : _selectedSimulations.remove('emergency_center')),
                        ),
                        const Divider(height: 1),
                        _featureCheck(
                          'محاكي العناية المركزة ICU',
                          Icons.monitor_heart_rounded,
                          _selectedSimulations.contains('icu_simulation'),
                          (v) => setState(() => v
                              ? _selectedSimulations.add('icu_simulation')
                              : _selectedSimulations.remove('icu_simulation')),
                        ),
                        const Divider(height: 1),
                        _featureCheck(
                          'محاكي الحالات السريرية',
                          Icons.medical_information_rounded,
                          _grantClinicalCases,
                          (v) => setState(() => _grantClinicalCases = v),
                        ),
                        const Divider(height: 1),
                        _featureCheck(
                          'دليل الأدوية السريري',
                          Icons.medication_rounded,
                          _grantDrugGuide,
                          (v) => setState(() => _grantDrugGuide = v),
                        ),
                        const Divider(height: 1),
                        _featureCheck(
                          'الذكاء الاصطناعي الطبي AI',
                          Icons.auto_awesome_rounded,
                          _grantAi,
                          (v) => setState(() => _grantAi = v),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),
                  _stepTitle(
                      'الدورات التفاعلية (${_selectedInteractiveCourseIds.length}/${_interactiveCourses.length})'),
                  const SizedBox(height: 6),
                  Card(
                    child: _interactiveCourses.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: Text(
                              'لا توجد دورات تفاعلية مسجلة حالياً',
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : Column(
                            children: _interactiveCourses.map((ic) {
                              final icId = ic['id'].toString();
                              final checked =
                                  _selectedInteractiveCourseIds.contains(icId);
                              return CheckboxListTile(
                                value: checked,
                                activeColor: _navy,
                                secondary: const Icon(
                                  Icons.monitor_heart_rounded,
                                  color: _gold,
                                ),
                                title: Text(
                                  (ic['title'] ?? 'دورة تفاعلية').toString(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5),
                                ),
                                subtitle: Text(
                                  'السعر: \$${ic['price_usd'] ?? 0}',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                onChanged: (v) {
                                  setState(() {
                                    if (v == true) {
                                      _selectedInteractiveCourseIds.add(icId);
                                    } else {
                                      _selectedInteractiveCourseIds
                                          .remove(icId);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                  ),

                  const SizedBox(height: 12),
                  _stepTitle('الدورات التدريبية (${_selectedCourseIds.length}/${_courses.length})'),
                  const SizedBox(height: 6),
                  Card(
                    child: Column(
                      children: _courses.map((c) {
                        final cid = c['id'].toString();
                        final checked = _selectedCourseIds.contains(cid);
                        return CheckboxListTile(
                          value: checked,
                          activeColor: _navy,
                          title: Text(
                            (c['title'] ?? 'دورة').toString(),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                          subtitle: Text(
                            'السعر: \$${c['price'] ?? 0}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          onChanged: (v) {
                            setState(() {
                              if (v == true) {
                                _selectedCourseIds.add(cid);
                              } else {
                                _selectedCourseIds.remove(cid);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 14),
                  _stepTitle('3. مدة الصلاحية ورسالة الإهداء'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _durationChip(30, '30 يوماً'),
                      _durationChip(90, '3 أشهر'),
                      _durationChip(365, 'سنة كاملة'),
                      _durationChip(3650, 'مدى الحياة'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteCtrl,
                    maxLines: 2,
                    decoration: appInput(
                      'رسالة تهنئة خاصة للطالب (اختياري)...',
                      Icons.edit_note_rounded,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Submit CTA
                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _submitting ? null : _grantGift,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _navy,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      icon: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.card_giftcard_rounded, color: _gold),
                      label: Text(
                        _submitting
                            ? 'جاري فتح الهدايا وإرسال الإشعار...'
                            : '🎁 منح الهدية الآن ($_totalSelectedCount عنصر)',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 15),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _stepTitle(String t) => Text(
        t,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: _navy,
        ),
      );

  Widget _featureCheck(
    String title,
    IconData icon,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return CheckboxListTile(
      value: value,
      activeColor: _navy,
      secondary: Icon(icon, color: _navy),
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
      onChanged: (v) => onChanged(v == true),
    );
  }

  Widget _durationChip(int days, String label) {
    final selected = _durationDays == days;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: _navy,
      labelStyle: TextStyle(
        color: selected ? Colors.white : _navy,
        fontWeight: FontWeight.w800,
      ),
      onSelected: (_) => setState(() => _durationDays = days),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// LUXURY STUDENT GIFT CELEBRATION CARD WITH ANIMATED FIREWORKS 🎆🎁
// ═══════════════════════════════════════════════════════════════════════════

class StudentGiftFireworksDialog extends StatefulWidget {
  final String title;
  final String body;
  final VoidCallback onClaim;

  const StudentGiftFireworksDialog({
    super.key,
    required this.title,
    required this.body,
    required this.onClaim,
  });

  @override
  State<StudentGiftFireworksDialog> createState() =>
      _StudentGiftFireworksDialogState();
}

class _StudentGiftFireworksDialogState extends State<StudentGiftFireworksDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Animated Fireworks Layer
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, __) => CustomPaint(
                    painter: _FireworksPainter(_ctrl.value),
                  ),
                ),
              ),
            ),
            // Royal Navy & Gold Gift Card
            Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0A1D3D), Color(0xFF15386B)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: const Color(0xFFC9A227),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFC9A227).withValues(alpha: 0.35),
                    blurRadius: 28,
                    spreadRadius: 2,
                  ),
                ],
              ),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.84,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Glowing Gift Emblem
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFDE047), Color(0xFFC9A227)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFC9A227).withValues(alpha: 0.55),
                          blurRadius: 22,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.card_giftcard_rounded,
                      color: Color(0xFF0A1D3D),
                      size: 38,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '🎉 مبارك لك! هدية خاصة 🎁',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFFDE047),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFC9A227).withValues(alpha: 0.45),
                        ),
                      ),
                      child: Builder(
                        builder: (context) {
                          final raw = widget.body.trim();
                          final parts = raw.split(' • ');
                          if (parts.length <= 1) {
                            return SingleChildScrollView(
                              child: Text(
                                raw,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  height: 1.6,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          }
                          final intro = parts.first.contains('تشمل:')
                              ? parts.first.split('تشمل:').first.trim()
                              : '';
                          final firstItem = parts.first.contains('تشمل:')
                              ? parts.first.split('تشمل:').last.trim()
                              : parts.first.trim();
                          final items = [
                            if (firstItem.isNotEmpty) firstItem,
                            ...parts.skip(1).map((e) => e.trim()).where((e) => e.isNotEmpty),
                          ];
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (intro.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    intro,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFC9A227).withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: const Color(0xFFFDE047).withValues(alpha: 0.6)),
                                ),
                                child: Text(
                                  '✨ تشمل ${items.length} دورة وميزة مفتوحة لك (مرّر للاستعراض)',
                                  style: const TextStyle(
                                    color: Color(0xFFFDE047),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Flexible(
                                child: Scrollbar(
                                  thumbVisibility: true,
                                  child: ListView.separated(
                                    shrinkWrap: true,
                                    itemCount: items.length,
                                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                                    itemBuilder: (_, idx) => Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0A1D3D).withValues(alpha: 0.65),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(0xFFC9A227).withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 22,
                                            height: 22,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFC9A227),
                                              borderRadius: BorderRadius.circular(7),
                                            ),
                                            child: Text(
                                              '${idx + 1}',
                                              style: const TextStyle(
                                                color: Color(0xFF0A1D3D),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              items[idx],
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12.5,
                                                height: 1.4,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: widget.onClaim,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC9A227),
                        foregroundColor: const Color(0xFF0A1D3D),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text(
                        '✨ استلام هديتي والبدء الآن',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BurstSpec {
  final Offset center;
  final Color color;
  final double phase;
  const _BurstSpec(this.center, this.color, this.phase);
}

class _FireworksPainter extends CustomPainter {
  final double progress;
  _FireworksPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final bursts = [
      _BurstSpec(Offset(size.width * 0.18, size.height * 0.14), const Color(0xFFFDE047), 0.0),
      _BurstSpec(Offset(size.width * 0.84, size.height * 0.16), const Color(0xFF34D399), 0.25),
      _BurstSpec(Offset(size.width * 0.14, size.height * 0.82), const Color(0xFFF472B6), 0.5),
      _BurstSpec(Offset(size.width * 0.86, size.height * 0.84), const Color(0xFF38BDF8), 0.72),
    ];

    for (final b in bursts) {
      final t = (progress + b.phase) % 1.0;
      final radius = 14 + t * 72;
      final alpha = (1.0 - t).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = b.color.withValues(alpha: alpha)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;

      const rays = 14;
      for (int i = 0; i < rays; i++) {
        final angle = (i * 2 * math.pi) / rays;
        final p1 = Offset(
          b.center.dx + math.cos(angle) * (radius * 0.45),
          b.center.dy + math.sin(angle) * (radius * 0.45),
        );
        final p2 = Offset(
          b.center.dx + math.cos(angle) * radius,
          b.center.dy + math.sin(angle) * radius,
        );
        canvas.drawLine(p1, p2, paint);
        canvas.drawCircle(p2, 2.2 * alpha, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FireworksPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
