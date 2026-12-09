import 'package:flutter/material.dart';
import 'package:lamhah_academy/main.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});
  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  List<Map<String, dynamic>> rows = [];
  bool busy = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => busy = true);
    try {
      final r = await db.from('categories').select().order('sort_order');
      if (mounted) setState(() => rows = r.map((e) => Map<String, dynamic>.from(e)).toList());
    } catch (e) {
      if (mounted) snack(context, errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit([Map<String, dynamic>? old]) async {
    final name = TextEditingController(text: old?['name'] ?? '');
    final desc = TextEditingController(text: old?['description'] ?? '');
    final order = TextEditingController(text: '${old?['sort_order'] ?? rows.length}');
    bool active = old?['is_active'] ?? true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(old == null ? 'تصنيف جديد' : 'تعديل تصنيف'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
                TextField(controller: desc, maxLines: 2, decoration: const InputDecoration(labelText: 'الوصف')),
                TextField(controller: order, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ترتيب العرض')),
                CheckboxListTile(value: active, onChanged: (v) => set(() => active = v ?? true), title: const Text('مفعّل')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final data = {
      'name': name.text.trim(),
      'slug': slugify(name.text),
      'description': desc.text.trim(),
      'sort_order': int.tryParse(order.text.trim()) ?? rows.length,
      'is_active': active,
    };
    try {
      if (old == null) {
        await db.from('categories').insert(data);
      } else {
        await db.from('categories').update(data).eq('id', old['id']);
      }
      if (mounted) snack(context, 'تم الحفظ.');
      load();
    } catch (e) {
      if (mounted) snack(context, errText(e));
    }
  }

  Future<void> toggle(Map<String, dynamic> row) async {
    try {
      await db.from('categories').update({'is_active': !(row['is_active'] as bool)}).eq('id', row['id']);
      load();
    } catch (e) {
      if (mounted) snack(context, errText(e));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('إدارة التصنيفات'), actions: [IconButton(onPressed: load, icon: const Icon(Icons.refresh))]),
    floatingActionButton: FloatingActionButton.extended(onPressed: () => edit(), icon: const Icon(Icons.add), label: const Text('تصنيف')),
    body: busy
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: load,
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: rows.isEmpty
                  ? [const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('لا توجد تصنيفات.')))]
                  : rows.map((r) => Card(
                        child: ListTile(
                          title: Text(r['name'] ?? ''),
                          subtitle: Text(r['description'] ?? ''),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(icon: Icon(r['is_active'] ? Icons.visibility : Icons.visibility_off), onPressed: () => toggle(r), tooltip: 'تفعيل/تعطيل'),
                              IconButton(icon: const Icon(Icons.edit), onPressed: () => edit(r)),
                            ],
                          ),
                        ),
                      ))
                      .toList(),
            ),
          ),
  );
}
