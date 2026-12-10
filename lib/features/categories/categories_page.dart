import 'package:flutter/material.dart';

import '../../core/app_core.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  List<Map<String, dynamic>> categories = [];

  bool loading = true;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  Future<void> loadCategories() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final result = await supabase
          .from('categories')
          .select('id, name, slug, description, is_active, sort_order')
          .order('sort_order')
          .order('name');

      if (!mounted) return;

      setState(() {
        categories = List<Map<String, dynamic>>.from(result);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'تعذر تحميل التصنيفات. تحقق من الاتصال والصلاحيات.';
      });
    }
  }

  Future<void> addCategory() async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _CategoryFormDialog(),
    );
    if (data == null || !mounted) return;
    await saveCategory(data);
  }

  Future<void> editCategory(Map<String, dynamic> category) async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _CategoryFormDialog(category: category),
    );
    if (data == null || !mounted) return;
    await saveCategory(data, id: category['id'].toString());
  }

  Future<void> saveCategory(
    Map<String, dynamic> data, {
    String? id,
  }) async {
    setState(() => saving = true);

    try {
      if (id == null) {
        await supabase.from('categories').insert(data);
      } else {
        await supabase.from('categories').update(data).eq('id', id);
      }

      if (!mounted) return;

      showMessage(
        context,
        id == null ? 'تمت إضافة التصنيف بنجاح' : 'تم تحديث التصنيف بنجاح',
      );

      await loadCategories();
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'تعذر حفظ التصنيف. تأكد من عدم تكرار الاسم أو الرابط المختصر.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> toggleCategory(Map<String, dynamic> category) async {
    try {
      final newStatus = !(category['is_active'] as bool);

      await supabase
          .from('categories')
          .update({'is_active': newStatus})
          .eq('id', category['id'].toString());

      if (!mounted) return;

      showMessage(
        context,
        newStatus ? 'تم تفعيل التصنيف' : 'تم إيقاف التصنيف',
      );

      await loadCategories();
    } catch (_) {
      if (mounted) {
        showMessage(context, 'تعذر تغيير حالة التصنيف', isError: true);
      }
    }
  }

  Future<void> deleteCategory(Map<String, dynamic> category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('حذف التصنيف'),
          content: Text(
            'هل أنت متأكد من حذف تصنيف "${category['name']}"؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('حذف'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await supabase
          .from('categories')
          .delete()
          .eq('id', category['id'].toString());

      if (!mounted) return;

      showMessage(context, 'تم حذف التصنيف');
      await loadCategories();
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'تعذر الحذف. ربما توجد دورات مرتبطة بهذا التصنيف.',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'إدارة التصنيفات',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loading ? null : loadCategories,
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: saving ? null : addCategory,
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إضافة تصنيف'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 45,
                      ),
                      const SizedBox(height: 12),
                      Text(error!),
                      const SizedBox(height: 15),
                      FilledButton(
                        onPressed: loadCategories,
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadCategories,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
                    children: [
                      buildGradientBanner(
                        title: 'التصنيفات التعليمية',
                        subtitle: 'إجمالي التصنيفات: ${categories.length}',
                        badge:
                            'النشطة: ${categories.where((c) => c['is_active'] == true).length}',
                      ),
                      const SizedBox(height: 20),
                      if (categories.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(
                            child: Text('لا توجد تصنيفات حتى الآن'),
                          ),
                        ),
                      ...categories.map((category) {
                        final active = category['is_active'] == true;

                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const CircleAvatar(
                                    backgroundColor: LamhahColors.softBlue,
                                    child: Icon(
                                      Icons.category,
                                      color: LamhahColors.navy,
                                    ),
                                  ),
                                  title: Text(
                                    category['name'].toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if ((category['description'] ?? '')
                                          .toString()
                                          .isNotEmpty) ...[
                                        const SizedBox(height: 5),
                                        Text(
                                          category['description'].toString(),
                                        ),
                                      ],
                                      const SizedBox(height: 5),
                                      Text(
                                        'الرابط المختصر: ${category['slug']}  •  الترتيب: ${category['sort_order']}',
                                        style: const TextStyle(
                                          color: Colors.black45,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          Icon(
                                            active
                                                ? Icons.check_circle
                                                : Icons.pause_circle,
                                            color: active
                                                ? Colors.green
                                                : Colors.orange,
                                            size: 19,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(active ? 'نشط' : 'متوقف'),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'تعديل',
                                      onPressed: saving
                                          ? null
                                          : () => editCategory(category),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        color: LamhahColors.blue,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: active ? 'إيقاف' : 'تفعيل',
                                      onPressed: saving
                                          ? null
                                          : () => toggleCategory(category),
                                      icon: Icon(
                                        active
                                            ? Icons.toggle_on
                                            : Icons.toggle_off,
                                        color:
                                            active ? Colors.green : Colors.grey,
                                        size: 29,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'حذف',
                                      onPressed: saving
                                          ? null
                                          : () => deleteCategory(category),
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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

class _CategoryFormDialog extends StatefulWidget {
  final Map<String, dynamic>? category;

  const _CategoryFormDialog({this.category});

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController nameController;
  late final TextEditingController slugController;
  late final TextEditingController descriptionController;
  late final TextEditingController orderController;
  late bool active;

  @override
  void initState() {
    super.initState();
    final c = widget.category;
    nameController = TextEditingController(text: c?['name']?.toString() ?? '');
    slugController = TextEditingController(text: c?['slug']?.toString() ?? '');
    descriptionController =
        TextEditingController(text: c?['description']?.toString() ?? '');
    orderController =
        TextEditingController(text: (c?['sort_order'] ?? 0).toString());
    active = c?['is_active'] ?? true;
  }

  @override
  void dispose() {
    nameController.dispose();
    slugController.dispose();
    descriptionController.dispose();
    orderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.category != null;

    return AlertDialog(
      title: Text(
        isEdit ? 'تعديل التصنيف' : 'إضافة تصنيف جديد',
        style: const TextStyle(
          color: LamhahColors.navy,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'اسم التصنيف',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'أدخل اسم التصنيف';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: slugController,
                decoration: const InputDecoration(
                  labelText: 'الرابط المختصر',
                  hintText: 'medical-science',
                  prefixIcon: Icon(Icons.link),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'أدخل رابطاً مختصراً';
                  }
                  if (!RegExp(r'^[a-z0-9-]+$').hasMatch(value.trim())) {
                    return 'استخدم أحرفاً إنجليزية صغيرة وأرقاماً وشرطة فقط';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'وصف التصنيف',
                  prefixIcon: Icon(Icons.description_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: orderController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'ترتيب العرض',
                  prefixIcon: Icon(Icons.sort),
                ),
                validator: (value) {
                  if (int.tryParse(value ?? '') == null) {
                    return 'أدخل رقماً صحيحاً';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تصنيف نشط'),
                value: active,
                onChanged: (value) => setState(() => active = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
          onPressed: () {
            if (!formKey.currentState!.validate()) return;
            Navigator.pop(context, {
              'name': nameController.text.trim(),
              'slug': slugController.text.trim(),
              'description': descriptionController.text.trim(),
              'sort_order': int.parse(orderController.text.trim()),
              'is_active': active,
            });
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
