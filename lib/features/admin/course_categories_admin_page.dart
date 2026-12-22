import 'package:flutter/material.dart';
import '../../core/app_core.dart';

class CourseCategoriesAdminPage extends StatefulWidget {
  const CourseCategoriesAdminPage({super.key});

  @override
  State<CourseCategoriesAdminPage> createState() =>
      _CourseCategoriesAdminPageState();
}

class _CourseCategoriesAdminPageState extends State<CourseCategoriesAdminPage> {
  bool loading = true;
  List<Map<String, dynamic>> categories = [];
  Map<String, int> regularCounts = {};
  Map<String, int> interactiveCounts = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final cats = await supabase
          .from('categories')
          .select('id, name, slug')
          .order('name', ascending: true);
      final reg = await supabase
          .from('courses')
          .select('category_id')
          .eq('status', 'published');
      final inter = await supabase
          .from('interactive_courses')
          .select('category_id');

      final rMap = <String, int>{};
      for (final row in (reg as List)) {
        final cid = row['category_id']?.toString();
        if (cid != null) rMap[cid] = (rMap[cid] ?? 0) + 1;
      }
      final iMap = <String, int>{};
      for (final row in (inter as List)) {
        final cid = row['category_id']?.toString();
        if (cid != null) iMap[cid] = (iMap[cid] ?? 0) + 1;
      }

      if (!mounted) return;
      setState(() {
        categories = List<Map<String, dynamic>>.from(cats as List);
        regularCounts = rMap;
        interactiveCounts = iMap;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل الأقسام: $e', isError: true);
    }
  }

  Future<void> _openEditor({Map<String, dynamic>? existing}) async {
    final nameCtrl = TextEditingController(
      text: existing?['name']?.toString() ?? '',
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(existing == null ? 'إضافة قسم طبي جديد' : 'تعديل اسم القسم'),
          content: TextField(
            controller: nameCtrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'اسم القسم (مثال: المختبرات، التمريض، العناية...)',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                try {
                  if (existing == null) {
                    final slug = 'dept-${DateTime.now().millisecondsSinceEpoch}';
                    await supabase.from('categories').insert({
                      'name': name,
                      'slug': slug,
                    });
                  } else {
                    await supabase
                        .from('categories')
                        .update({'name': name})
                        .eq('id', existing['id'].toString());
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    showMessage(ctx, 'تعذر الحفظ: $e', isError: true);
                  }
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      showMessage(
        context,
        existing == null ? 'تمت إضافة القسم بنجاح!' : 'تم تحديث القسم بنجاح!',
      );
      await _load();
    }
  }

  Future<void> _deleteCategory(Map<String, dynamic> cat) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('حذف قسم «${cat['name']}»'),
          content: const Text(
            'هل أنت متأكد من حذف هذا القسم؟\nلن تُحذف أي دورات مرتبطة به، بل ستبقى جميع الدورات محفوظة وتعمل بشكل طبيعي.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف القسم'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await supabase
          .from('categories')
          .delete()
          .eq('id', cat['id'].toString());
      showMessage(context, 'تم حذف القسم بنجاح');
      await _load();
    } catch (e) {
      showMessage(context, 'تعذر حذف القسم: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة أقسام وتخصصات الدورات'),
          actions: [
            IconButton(
              tooltip: 'تحديث',
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
          onPressed: () => _openEditor(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('إضافة قسم جديد'),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  final cat = categories[idx];
                  final cid = cat['id'].toString();
                  final rCount = regularCounts[cid] ?? 0;
                  final iCount = interactiveCounts[cid] ?? 0;
                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: LamhahColors.navy.withOpacity(0.1),
                        child: const Icon(
                          Icons.category_rounded,
                          color: LamhahColors.navy,
                        ),
                      ),
                      title: Text(
                        cat['name'].toString(),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        'الدورات العادية: $rCount  •  الدورات التفاعلية: $iCount',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'تعديل',
                            onPressed: () => _openEditor(existing: cat),
                            icon: const Icon(Icons.edit_rounded, color: LamhahColors.blue),
                          ),
                          IconButton(
                            tooltip: 'حذف',
                            onPressed: () => _deleteCategory(cat),
                            icon: Icon(Icons.delete_outline_rounded, color: Colors.red.shade700),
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
