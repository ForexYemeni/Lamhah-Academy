import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../interactive_courses/rich_medical_lesson_renderer.dart';

/// Luxury Add / Edit Subject Dialog that guarantees saving into BOTH
/// `academic_subjects` and `academic_specialty_subjects` so it appears 100%
/// immediately for students and admins.
Future<bool> showAdminAddOrEditSubjectDialog({
  required BuildContext context,
  required List<Map<String, dynamic>> specialties,
  required String? defaultSpecialtyId,
  int defaultLevel = 1,
  int defaultSemester = 1,
  Map<String, dynamic>? existingSubject,
}) async {
  final isEdit = existingSubject != null;
  String? specId = (existingSubject?['specialty_id'] ??
          defaultSpecialtyId ??
          (specialties.isNotEmpty ? specialties.first['id'] : null))
      ?.toString();
  String track = (existingSubject?['degree_track'] ?? 'both').toString();
  int level = (existingSubject?['level_number'] as num?)?.toInt() ??
      (defaultLevel > 0 ? defaultLevel : 1);
  int semester = (existingSubject?['semester_number'] as num?)?.toInt() ??
      (defaultSemester > 0 ? defaultSemester : 1);

  final nameArCtrl =
      TextEditingController(text: (existingSubject?['name_ar'] ?? '').toString());
  final nameEnCtrl =
      TextEditingController(text: (existingSubject?['name_en'] ?? '').toString());
  final hoursCtrl = TextEditingController(
      text: ((existingSubject?['credit_hours'] as num?)?.toInt() ?? 3).toString());

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Row(
            children: [
              Icon(
                isEdit ? Icons.edit_note_rounded : Icons.add_box_rounded,
                color: const Color(0xFF0A1931),
              ),
              const SizedBox(width: 8),
              Text(
                isEdit ? 'تعديل بيانات المادة الجامعية' : 'إضافة مادة جامعية جديدة',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: Color(0xFF0A1931),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isEdit)
                  DropdownButtonFormField<String>(
                    value: specId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'التخصص الطبي',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: specialties
                        .map((sp) => DropdownMenuItem<String>(
                              value: sp['id'].toString(),
                              child: Text((sp['name_ar'] ?? '').toString()),
                            ))
                        .toList(),
                    onChanged: (v) => setD(() => specId = v),
                  ),
                if (!isEdit) const SizedBox(height: 10),
                TextField(
                  controller: nameArCtrl,
                  decoration: InputDecoration(
                    labelText: 'اسم المادة (عربي) *',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameEnCtrl,
                  decoration: InputDecoration(
                    labelText: 'اسم المادة (إنجليزي)',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: level,
                        decoration: InputDecoration(
                          labelText: 'المستوى',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        items: [1, 2, 3, 4]
                            .map((e) => DropdownMenuItem(
                                value: e, child: Text('مستوى $e')))
                            .toList(),
                        onChanged: (v) => setD(() => level = v ?? 1),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: semester,
                        decoration: InputDecoration(
                          labelText: 'الترم',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        items: [1, 2]
                            .map((e) => DropdownMenuItem(
                                value: e, child: Text('ترم $e')))
                            .toList(),
                        onChanged: (v) => setD(() => semester = v ?? 1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        value: track,
                        decoration: InputDecoration(
                          labelText: 'المسار الدراسي',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'both', child: Text('بكالوريوس ودبلوم')),
                          DropdownMenuItem(
                              value: 'bachelor', child: Text('بكالوريوس فقط')),
                          DropdownMenuItem(
                              value: 'diploma', child: Text('دبلوم فقط')),
                        ],
                        onChanged: (v) => setD(() => track = v ?? 'both'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: hoursCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'الساعات',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0A1931),
                foregroundColor: const Color(0xFFF3E5AB),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.save_rounded, size: 18),
              label: Text(
                isEdit ? 'حفظ التعديلات' : 'إضافة المادة الآن',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  if (ok != true || nameArCtrl.text.trim().isEmpty || specId == null) {
    return false;
  }

  final hrs = int.tryParse(hoursCtrl.text.trim()) ?? 3;
  final client = Supabase.instance.client;
  try {
    if (isEdit) {
      final subId = existingSubject['id'];
      await client.from('academic_subjects').update({
        'name_ar': nameArCtrl.text.trim(),
        'name_en': nameEnCtrl.text.trim(),
        'degree_track': track,
        'level_number': level,
        'semester_number': semester,
        'credit_hours': hrs,
      }).eq('id', subId);

      if (existingSubject['bridge_id'] != null) {
        await client.from('academic_specialty_subjects').update({
          'degree_track': track,
          'level_number': level,
          'semester_number': semester,
          'credit_hours': hrs,
        }).eq('id', existingSubject['bridge_id']);
      }
    } else {
      final inserted = await client
          .from('academic_subjects')
          .insert({
            'specialty_id': specId,
            'degree_track': track,
            'level_number': level,
            'semester_number': semester,
            'name_ar': nameArCtrl.text.trim(),
            'name_en': nameEnCtrl.text.trim(),
            'credit_hours': hrs,
            'is_active': true,
          })
          .select('id')
          .single();

      await client.from('academic_specialty_subjects').upsert(
        {
          'specialty_id': specId,
          'subject_id': inserted['id'],
          'degree_track': track,
          'level_number': level,
          'semester_number': semester,
          'credit_hours': hrs,
          'is_active': true,
        },
        onConflict: 'specialty_id,subject_id,degree_track',
      );
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF059669),
          content: Text(isEdit
              ? 'تم تحديث بيانات المادة بنجاح!'
              : 'تمت إضافة المادة وربطها بالتخصص بنجاح 100%!'),
        ),
      );
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('خطأ: $e')));
    }
    return false;
  }
}

/// Full CMS Manager for all Units / Lectures of a Subject.
class AdminSubjectUnitsManagerPage extends StatefulWidget {
  final Map<String, dynamic> subject;

  const AdminSubjectUnitsManagerPage({super.key, required this.subject});

  @override
  State<AdminSubjectUnitsManagerPage> createState() =>
      _AdminSubjectUnitsManagerPageState();
}

class _AdminSubjectUnitsManagerPageState
    extends State<AdminSubjectUnitsManagerPage> {
  static const _navyDark = Color(0xFF071327);
  static const _gold = Color(0xFFD4AF37);
  static const _goldSoft = Color(0xFFF3E5AB);
  static const _emerald = Color(0xFF059669);
  static const _crimson = Color(0xFFDC2626);

  bool _loading = true;
  List<Map<String, dynamic>> _units = [];

  @override
  void initState() {
    super.initState();
    _loadUnits();
  }

  Future<void> _loadUnits() async {
    setState(() => _loading = true);
    try {
      final rows = await Supabase.instance.client
          .from('academic_subject_units')
          .select()
          .eq('subject_id', widget.subject['id'])
          .order('unit_number', ascending: true);
      if (mounted) {
        setState(() {
          _units = List<Map<String, dynamic>>.from(rows as List);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openEditor({Map<String, dynamic>? unit}) async {
    final nextNum = _units.isEmpty
        ? 1
        : ((_units.last['unit_number'] as num?)?.toInt() ?? _units.length) + 1;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminUnitEditorPage(
          subject: widget.subject,
          existingUnit: unit,
          suggestedNumber: nextNum,
        ),
      ),
    );
    if (changed == true) {
      await _loadUnits();
    }
  }

  Future<void> _deleteUnit(Map<String, dynamic> unit) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف الوحدة / المحاضرة'),
          content: Text('هل تريد حذف «${unit['title']}» نهائياً؟'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: _crimson, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف نهائي'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await Supabase.instance.client
          .from('academic_subject_units')
          .delete()
          .eq('id', unit['id']);
      await _loadUnits();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: _emerald,
            content: Text('تم حذف المحاضرة بنجاح'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          title: Text(
            '📚 وحدات: ${widget.subject['name_ar']}',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: _navyDark,
          foregroundColor: _goldSoft,
          onPressed: () => _openEditor(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('إضافة وحدة / محاضرة',
              style: TextStyle(fontWeight: FontWeight.w900)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _units.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.menu_book_rounded,
                            size: 56, color: Color(0xFF94A3B8)),
                        const SizedBox(height: 10),
                        const Text(
                          'لا توجد وحدات أو محاضرات لهذه المادة بعد',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _navyDark,
                            foregroundColor: _goldSoft,
                          ),
                          onPressed: () => _openEditor(),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('إضافة أول محاضرة الآن'),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
                    itemCount: _units.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final u = _units[i];
                      final contentLen =
                          (u['content'] ?? '').toString().trim().length;
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border:
                              Border.all(color: _gold.withValues(alpha: 0.4)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _navyDark,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${u['unit_number'] ?? i + 1}',
                                style: const TextStyle(
                                  color: _goldSoft,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (u['title'] ?? '').toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                      color: _navyDark,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '$contentLen حرف في الشرح الجامعي',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF64748B),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_rounded,
                                  color: _navyDark),
                              tooltip: 'تعديل كل حرف ومعاينة',
                              onPressed: () => _openEditor(unit: u),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: _crimson),
                              tooltip: 'حذف المحاضرة',
                              onPressed: () => _deleteUnit(u),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

/// Full-Screen Luxury Lecture Editor with 100% Live Student Template Preview.
class AdminUnitEditorPage extends StatefulWidget {
  final Map<String, dynamic> subject;
  final Map<String, dynamic>? existingUnit;
  final int suggestedNumber;

  const AdminUnitEditorPage({
    super.key,
    required this.subject,
    this.existingUnit,
    required this.suggestedNumber,
  });

  @override
  State<AdminUnitEditorPage> createState() => _AdminUnitEditorPageState();
}

class _AdminUnitEditorPageState extends State<AdminUnitEditorPage> {
  static const _navyDark = Color(0xFF071327);
  static const _gold = Color(0xFFD4AF37);
  static const _goldSoft = Color(0xFFF3E5AB);
  static const _emerald = Color(0xFF059669);

  late final TextEditingController _numCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  bool _previewMode = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final u = widget.existingUnit;
    _numCtrl = TextEditingController(
      text: ((u?['unit_number'] as num?)?.toInt() ?? widget.suggestedNumber)
          .toString(),
    );
    _titleCtrl = TextEditingController(text: (u?['title'] ?? '').toString());
    _contentCtrl =
        TextEditingController(text: (u?['content'] ?? '').toString());
  }

  @override
  void dispose() {
    _numCtrl.dispose();
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال عنوان الوحدة / المحاضرة')),
      );
      return;
    }
    setState(() => _saving = true);
    final payload = {
      'subject_id': widget.subject['id'],
      'unit_number':
          int.tryParse(_numCtrl.text.trim()) ?? widget.suggestedNumber,
      'title': _titleCtrl.text.trim(),
      'content': _contentCtrl.text.trim(),
    };
    try {
      final client = Supabase.instance.client;
      if (widget.existingUnit != null) {
        await client
            .from('academic_subject_units')
            .update(payload)
            .eq('id', widget.existingUnit!['id']);
      } else {
        await client.from('academic_subject_units').insert(payload);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: _emerald,
            content: Text('تم حفظ المحاضرة الجامعية بنجاح 100%!'),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ أثناء الحفظ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingUnit != null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          title: Text(
            isEdit ? '✍️ تعديل المحاضرة الجامعية' : '✨ إضافة محاضرة جامعية جديدة',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
          ),
          actions: [
            if (!_previewMode)
              IconButton(
                tooltip: 'تنسيق ذكي وتنظيف النص تلقائياً',
                icon: const Icon(Icons.auto_fix_high_rounded, color: _goldSoft),
                onPressed: () {
                  final cleaned = _contentCtrl.text
                      .replaceAll('**', '')
                      .replaceAll('\r\n', '\n')
                      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
                      .replaceAll(RegExp(r'(?m)^-\s+'), '• ')
                      .trim();
                  setState(() => _contentCtrl.text = cleaned);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: _emerald,
                      content: Text('تم تنسيق وتنظيف النص تلقائياً ✨'),
                    ),
                  );
                },
              ),
            TextButton.icon(
              onPressed: () => setState(() => _previewMode = !_previewMode),
              icon: Icon(
                _previewMode ? Icons.edit_rounded : Icons.visibility_rounded,
                color: _goldSoft,
                size: 18,
              ),
              label: Text(
                _previewMode ? 'تحرير' : 'معاينة الطالب',
                style: const TextStyle(
                    color: _goldSoft, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _navyDark,
                foregroundColor: _goldSoft,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _goldSoft),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(
                _saving ? 'جاري الحفظ...' : 'حفظ المحاضرة الآن',
                style: const TextStyle(
                    fontWeight: FontWeight.w900, fontSize: 15),
              ),
            ),
          ),
        ),
        body: _previewMode
            ? SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_navyDark, Color(0xFF173B6C)],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _gold, width: 1.4),
                      ),
                      child: Text(
                        _titleCtrl.text.trim().isEmpty
                            ? 'عنوان المحاضرة'
                            : _titleCtrl.text.trim(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    RichMedicalLessonRenderer(
                      rawContent: _contentCtrl.text.trim(),
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 96,
                          child: TextField(
                            controller: _numCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'رقم الوحدة',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _titleCtrl,
                            decoration: InputDecoration(
                              labelText: 'عنوان الوحدة / المحاضرة *',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'نص الشرح الجامعي (الصق أي نص هنا وسيُعرض بنفس القالب الفاخر للطالب 100%):',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: _navyDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _contentCtrl,
                      maxLines: 18,
                      minLines: 12,
                      decoration: InputDecoration(
                        hintText:
                            'الصق نص المحاضرة هنا أو عدّل أي حرف بكل حرية...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
