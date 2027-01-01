import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

// ======================================================
// LAMHAH KNOWLEDGE LIBRARY — مكتبة المعرفة
// Books, PDFs, medical references, guides, summaries.
// Paid files live in PRIVATE storage; access is granted
// only via signed URLs from the library-access Edge
// Function after purchase verification.
// ======================================================

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  static final Map<String, Map<String, dynamic>> _libraryCache = {};

  bool loading = true;
  List<Map<String, dynamic>> items = [];
  List<Map<String, dynamic>> categories = [];
  Set<String> myPurchases = {};
  String? selectedCategoryId;
  String searchQuery = '';
  bool isAdmin = false;

  String _cacheKey() =>
      '${supabase.auth.currentUser?.id ?? 'guest'}:${selectedCategoryId ?? 'all'}';

  @override
  void initState() {
    super.initState();
    final cached = _libraryCache[_cacheKey()];
    if (cached != null) {
      items = List<Map<String, dynamic>>.from(cached['items'] as List);
      categories = List<Map<String, dynamic>>.from(cached['categories'] as List);
      myPurchases = Set<String>.from(cached['purchases'] as Set);
      isAdmin = cached['isAdmin'] == true;
      loading = false;
    }
    loadLibrary(silent: cached != null);
  }

  Future<void> loadLibrary({bool silent = false}) async {
    final key = _cacheKey();
    final cached = _libraryCache[key];
    if (!silent && cached != null && mounted) {
      setState(() {
        items = List<Map<String, dynamic>>.from(cached['items'] as List);
        categories = List<Map<String, dynamic>>.from(cached['categories'] as List);
        myPurchases = Set<String>.from(cached['purchases'] as Set);
        isAdmin = cached['isAdmin'] == true;
        loading = false;
      });
      silent = true;
    } else if (!silent && mounted) {
      setState(() => loading = true);
    }

    try {
      final uid = supabase.auth.currentUser?.id;
      var query = supabase
          .from('library_items')
          .select('*, library_categories(name)')
          .eq('status', 'published');
      if (selectedCategoryId != null) {
        query = query.eq('category_id', selectedCategoryId!);
      }

      final results = await Future.wait<dynamic>([
        uid != null
            ? supabase
                .from('profiles')
                .select('role')
                .eq('id', uid)
                .maybeSingle()
                .catchError((_) => null)
            : Future.value(null),
        supabase
            .from('library_categories')
            .select('id, name')
            .eq('is_active', true)
            .order('sort_order'),
        query.order('created_at', ascending: false),
        uid != null
            ? supabase
                .from('library_purchases')
                .select('item_id')
                .eq('user_id', uid)
                .eq('status', 'paid')
                .catchError((_) => <dynamic>[])
            : Future.value(<dynamic>[]),
      ]);

      final prof = results[0] as Map<String, dynamic>?;
      final adminFlag = prof?['role'] == 'admin';
      final cats = List<Map<String, dynamic>>.from(results[1] as List);
      final list = List<Map<String, dynamic>>.from(results[2] as List);
      final purchases = <String>{
        for (final e in (results[3] as List)) e['item_id'].toString(),
      };

      _libraryCache[key] = {
        'items': list,
        'categories': cats,
        'purchases': purchases,
        'isAdmin': adminFlag,
      };

      if (!mounted) return;
      setState(() {
        isAdmin = adminFlag;
        categories = cats;
        items = list;
        myPurchases = purchases;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> openItem(Map<String, dynamic> item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _LibraryItemDetailPage(
          item: item,
          owned: myPurchases.contains(item['id'].toString()),
        ),
      ),
    );
    loadLibrary();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = searchQuery.trim().isEmpty
        ? items
        : items.where((i) {
            final q = searchQuery.trim().toLowerCase();
            return i['title'].toString().toLowerCase().contains(q) ||
                i['author'].toString().toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('مكتبة المعرفة'),
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: 'إدارة المكتبة',
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LibraryAdminPage())),
              icon: const Icon(Icons.admin_panel_settings_rounded),
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadLibrary,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [LamhahColors.royalDark, LamhahColors.navy, LamhahColors.blue],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: LamhahColors.gold.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.menu_book_rounded, color: LamhahColors.gold, size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'مكتبة لمحة المعرفية',
                                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${filtered.length} مادة تعليمية: كتب ومراجع وأدلة وملخصات',
                                style: const TextStyle(color: Colors.white70, fontSize: 13),
                              ),
                            ],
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
                      border: Border.all(color: LamhahColors.navy.withValues(alpha: 0.12)),
                    ),
                    child: TextField(
                      onChanged: (v) => setState(() => searchQuery = v),
                      decoration: InputDecoration(
                        hintText: 'ابحث عن كتاب أو مرجع أو مؤلف...',
                        prefixIcon: const Icon(Icons.search_rounded, color: LamhahColors.navy),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (categories.isNotEmpty)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _catPill(null, 'الكل'),
                          ...categories.map((c) => _catPill(c['id'].toString(), c['name'].toString())),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  if (filtered.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: Text('لا توجد مواد مطابقة حالياً.')),
                      ),
                    ),
                  ...filtered.map((item) {
                    final owned = myPurchases.contains(item['id'].toString());
                    final free = item['is_free'] == true || item['access_type'] == 'free';
                    final coverUrl = publicStorageUrl('course-covers', item['cover_path']?.toString());
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      child: InkWell(
                        onTap: () => openItem(item),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 84,
                              height: 112,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [LamhahColors.royalDark, LamhahColors.navy],
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                ),
                              ),
                              child: coverUrl != null
                                  ? Image.network(coverUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const _BookIcon())
                                  : const _BookIcon(),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['title'].toString(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold, color: LamhahColors.navy),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'تأليف: ${item['author']}${item['publisher'].toString().isNotEmpty ? ' • ${item['publisher']}' : ''}',
                                      style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: free || owned
                                                ? Colors.green.withValues(alpha: 0.12)
                                                : LamhahColors.gold.withValues(alpha: 0.18),
                                            borderRadius: BorderRadius.circular(11),
                                            border: Border.all(
                                              color: free || owned
                                                  ? Colors.green.withValues(alpha: 0.4)
                                                  : LamhahColors.goldDeep.withValues(alpha: 0.45),
                                            ),
                                          ),
                                          child: Text(
                                            owned
                                                ? 'في مكتبتك ✓'
                                                : free
                                                    ? 'مجاني'
                                                    : PlatformConfig.instance.formatPriceUsd(num.tryParse(item['price'].toString()) ?? 0),
                                            style: TextStyle(
                                              color: free || owned ? Colors.green.shade700 : LamhahColors.goldDeep,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          ((item['library_categories'] as Map?)?['name'] ?? '').toString(),
                                          style: const TextStyle(fontSize: 12, color: Colors.black54),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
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

  Widget _catPill(String? id, String label) {
    final selected = selectedCategoryId == id;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() {
          selectedCategoryId = id;
          loadLibrary();
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? LamhahColors.navy : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? LamhahColors.navy : Colors.black12),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : LamhahColors.navy,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _BookIcon extends StatelessWidget {
  const _BookIcon();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(Icons.menu_book_rounded, color: LamhahColors.gold, size: 34),
    );
  }
}

// ---------------- Item Detail + Purchase ----------------

class _LibraryItemDetailPage extends StatefulWidget {
  final Map<String, dynamic> item;
  final bool owned;
  const _LibraryItemDetailPage({required this.item, required this.owned});

  @override
  State<_LibraryItemDetailPage> createState() => _LibraryItemDetailPageState();
}

class _LibraryItemDetailPageState extends State<_LibraryItemDetailPage> {
  bool opening = false;

  bool get _free => widget.item['is_free'] == true || widget.item['access_type'] == 'free';
  bool get _canAccess => _free || widget.owned;

  Future<void> openFile() async {
    setState(() => opening = true);
    try {
      final res = await supabase.functions.invoke('library-access', body: {
        'item_id': widget.item['id'].toString(),
      });
      final data = res.data;
      final url = data is Map ? data['signed_url']?.toString() : null;
      if (url == null || url.isEmpty) {
        if (mounted) showMessage(context, 'تعذر الحصول على رابط الوصول. تأكد من الشراء أولاً.', isError: true);
        return;
      }
      await openExternalLink(context, url);
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر فتح الملف. حاول لاحقاً.', isError: true);
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  Future<void> purchase() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      showMessage(context, 'سجّل الدخول أولاً', isError: true);
      return;
    }
    final refCtrl = TextEditingController();
    final ref = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إتمام شراء المادة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'السعر: ${PlatformConfig.instance.formatPriceUsd(num.tryParse(widget.item['price'].toString()) ?? 0)}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: LamhahColors.navy),
            ),
            const SizedBox(height: 6),
            const Text(
              'حوّل المبلغ إلى حساب الأكاديمية المعتمد ثم أدخل رقم الحوالة. سيتم التحقق من الدفع قبل منح الوصول.',
              style: TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.5),
            ),
            const SizedBox(height: 12),
            TextField(controller: refCtrl, decoration: appInput('رقم الحوالة / المرجع *', Icons.receipt_long_outlined)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
            onPressed: () => Navigator.pop(ctx, refCtrl.text.trim()),
            child: const Text('إرسال طلب الشراء'),
          ),
        ],
      ),
    );
    if (ref == null || ref.isEmpty || !mounted) return;
    try {
      await supabase.from('library_purchases').insert({
        'item_id': widget.item['id'].toString(),
        'user_id': uid,
        'amount': num.tryParse(widget.item['price'].toString()) ?? 0,
        'currency': widget.item['currency'] ?? 'USD',
        'payment_reference': ref,
        'status': 'pending',
      });
      if (!mounted) return;
      showMessage(context, 'تم إرسال طلب الشراء للتحقق ✓ سيُمنح الوصول بعد اعتماد الدفع');
      Navigator.pop(context);
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Scaffold(
      appBar: AppBar(title: Text(item['title'].toString())),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [LamhahColors.royalDark, LamhahColors.navy, LamhahColors.blue],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title'].toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'تأليف: ${item['author']}${item['publisher'].toString().isNotEmpty ? ' • الناشر: ${item['publisher']}' : ''}',
                  style: const TextStyle(color: LamhahColors.gold, fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        ((item['library_categories'] as Map?)?['name'] ?? '').toString(),
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _free ? 'مجاني' : 'مدفوع',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('وصف المادة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: LamhahColors.navy)),
                  const SizedBox(height: 8),
                  Text(
                    (item['description'] ?? '').toString().isEmpty ? 'لا يوجد وصف تفصيلي لهذه المادة بعد.' : item['description'].toString(),
                    style: const TextStyle(height: 1.7, fontSize: 14, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_canAccess)
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
                onPressed: opening ? null : openFile,
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: Text(opening ? 'جاري تجهيز الرابط الآمن...' : 'فتح الملف (رابط آمن مؤقت)'),
              ),
            )
          else
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                onPressed: purchase,
                icon: const Icon(Icons.shopping_bag_rounded),
                label: Text('شراء المادة — ${PlatformConfig.instance.formatPriceUsd(num.tryParse(item['price'].toString()) ?? 0)}'),
              ),
            ),
          const SizedBox(height: 10),
          const Text(
            'الملفات المدفوعة محمية في تخزين خاص ولا تُعرض روابطها مباشرة. يُمنح الوصول برابط مؤقت بعد التحقق من الدفع.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// ADMIN: LIBRARY MANAGEMENT
// ======================================================

class LibraryAdminPage extends StatefulWidget {
  final Map<String, dynamic>? permissions;
  const LibraryAdminPage({super.key, this.permissions});

  factory LibraryAdminPage.staffMode({required Map<String, dynamic> permissions}) =>
      LibraryAdminPage(permissions: permissions);

  @override
  State<LibraryAdminPage> createState() => _LibraryAdminPageState();
}

class _LibraryAdminPageState extends State<LibraryAdminPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _isAdmin = false;
  bool get _canManage => _isAdmin || (widget.permissions?['manage_library'] == true);
  bool get _canDelete => _isAdmin; // الحذف للإدارة فقط

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _init();
  }

  Future<void> _init() async {
    final u = supabase.auth.currentUser;
    if (u != null) {
      try {
        final p = await supabase.from('profiles').select('role').eq('id', u.id).maybeSingle();
        if (mounted) setState(() => _isAdmin = (p?['role']?.toString() ?? '') == 'admin' || (p?['role']?.toString() ?? '') == 'superadmin');
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة مكتبة المعرفة'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.menu_book_rounded), text: 'المواد'),
            Tab(icon: Icon(Icons.shopping_bag_rounded), text: 'المشتريات'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _LibraryItemsAdminTab(
            isAdmin: _isAdmin,
            canManage: _canManage,
            canDelete: _canDelete,
          ),
          const _LibraryPurchasesAdminTab(),
        ],
      ),
    );
  }
}

class _LibraryItemsAdminTab extends StatefulWidget {
  final bool isAdmin;
  final bool canManage;
  final bool canDelete;
  const _LibraryItemsAdminTab({
    required this.isAdmin,
    required this.canManage,
    required this.canDelete,
  });

  @override
  State<_LibraryItemsAdminTab> createState() => _LibraryItemsAdminTabState();
}

class _LibraryItemsAdminTabState extends State<_LibraryItemsAdminTab> {
  bool loading = true;
  List<Map<String, dynamic>> items = [];
  List<Map<String, dynamic>> categories = [];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      final iRows = await supabase.from('library_items').select('*, library_categories(name)').order('created_at', ascending: false);
      final cRows = await supabase.from('library_categories').select('id, name').order('sort_order');
      if (!mounted) return;
      setState(() {
        items = List<Map<String, dynamic>>.from(iRows);
        categories = List<Map<String, dynamic>>.from(cRows);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> openEditor({Map<String, dynamic>? item}) async {
    if (!widget.canManage) {
      showMessage(context, 'ليس لديك صلاحية إدارة المكتبة.', isError: true);
      return;
    }
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _LibraryItemEditorPage(item: item, categories: categories)),
    );
    if (saved == true) loadData();
  }

  Future<void> togglePublish(Map<String, dynamic> item) async {
    if (!widget.canManage) { showMessage(context, 'ليس لديك صلاحية النشر.', isError: true); return; }
    final published = item['status'] == 'published';
    await supabase.from('library_items').update({'status': published ? 'draft' : 'published'}).eq('id', item['id'].toString());
    if (!mounted) return;
    showMessage(context, published ? 'تم إيقاف النشر' : 'تم نشر المادة ✓');
    loadData();
  }

  Future<void> _deleteItem(Map<String, dynamic> item) async {
    if (!widget.canDelete) { showMessage(context, 'ليس لديك صلاحية الحذف (للإدارة العامة فقط).', isError: true); return; }
    final ok = await confirmDeleteDialog(context, 'حذف المادة',
        'سيتم حذف المادة "${item['title']}" من المكتبة. سجلات الشراء ستبقى محفوظة.');
    if (!ok) return;
    try {
      await supabase.from('library_items').update({'deleted_at': DateTime.now().toIso8601String(), 'status': 'deleted'}).eq('id', item['id'].toString());
      try { await supabase.rpc('write_audit', params: {
        'p_action': 'library_item_deleted',
        'p_entity_table': 'library_items',
        'p_entity_id': item['id'].toString(),
        'p_details': {'title': item['title']},
      }); } catch (_) {}
      if (!mounted) return;
      showMessage(context, 'تم حذف المادة');
      loadData();
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر حذف المادة', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          if (widget.canManage)
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                onPressed: () => openEditor(),
                icon: const Icon(Icons.add),
                label: const Text('إضافة مادة جديدة'),
              ),
            ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: Text('لا توجد مواد في المكتبة بعد.')),
              ),
            ),
          ...items.map((item) {
            final published = item['status'] == 'published';
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: published ? Colors.green.withValues(alpha: 0.12) : Colors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    published ? Icons.check_circle_rounded : Icons.drafts_rounded,
                    color: published ? Colors.green : Colors.orange,
                  ),
                ),
                title: Text(item['title'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  '${item['author']} • ${item['is_free'] == true ? 'مجاني' : '${item['price']} \$'} • ${item['status']}',
                  style: const TextStyle(fontSize: 12.5),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: published ? 'إيقاف النشر' : 'نشر',
                      onPressed: () => togglePublish(item),
                      icon: Icon(published ? Icons.visibility_off_outlined : Icons.publish_rounded, color: LamhahColors.blue),
                    ),
                    IconButton(
                      tooltip: 'تعديل',
                      onPressed: () => openEditor(item: item),
                      icon: const Icon(Icons.edit_outlined, color: LamhahColors.blue),
                    ),
                    IconButton(
                      tooltip: 'حذف',
                      onPressed: () => _deleteItem(item),
                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _LibraryItemEditorPage extends StatefulWidget {
  final Map<String, dynamic>? item;
  final List<Map<String, dynamic>> categories;
  const _LibraryItemEditorPage({this.item, required this.categories});

  @override
  State<_LibraryItemEditorPage> createState() => _LibraryItemEditorPageState();
}

class _LibraryItemEditorPageState extends State<_LibraryItemEditorPage> {
  final titleCtrl = TextEditingController();
  final authorCtrl = TextEditingController();
  final publisherCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final priceCtrl = TextEditingController(text: '0');
  String? categoryId;
  String itemType = 'book';
  String accessType = 'free';
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    if (i != null) {
      titleCtrl.text = (i['title'] ?? '').toString();
      authorCtrl.text = (i['author'] ?? '').toString();
      publisherCtrl.text = (i['publisher'] ?? '').toString();
      descCtrl.text = (i['description'] ?? '').toString();
      priceCtrl.text = (i['price'] ?? 0).toString();
      categoryId = i['category_id']?.toString();
      itemType = (i['item_type'] ?? 'book').toString();
      accessType = (i['access_type'] ?? 'free').toString();
    }
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    authorCtrl.dispose();
    publisherCtrl.dispose();
    descCtrl.dispose();
    priceCtrl.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (titleCtrl.text.trim().isEmpty) {
      showMessage(context, 'أدخل عنوان المادة', isError: true);
      return;
    }
    setState(() => saving = true);
    try {
      final price = num.tryParse(priceCtrl.text.trim()) ?? 0;
      final payload = {
        'title': titleCtrl.text.trim(),
        'author': authorCtrl.text.trim(),
        'publisher': publisherCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'category_id': categoryId,
        'item_type': itemType,
        'access_type': accessType,
        'is_free': accessType == 'free',
        'price': accessType == 'free' ? 0 : price,
        'currency': 'USD',
        'created_by': supabase.auth.currentUser!.id,
      };
      if (widget.item == null) {
        await supabase.from('library_items').insert({...payload, 'status': 'draft'});
      } else {
        await supabase.from('library_items').update(payload).eq('id', widget.item!['id'].toString());
      }
      if (!mounted) return;
      showMessage(context, 'تم حفظ المادة ✓ (ارفع الملف من التخزين الخاص library-files ثم انشرها)');
      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.item == null ? 'مادة جديدة' : 'تعديل مادة')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(controller: titleCtrl, decoration: appInput('عنوان المادة *', Icons.title)),
                    const SizedBox(height: 12),
                    TextField(controller: authorCtrl, decoration: appInput('المؤلف', Icons.person_outline_rounded)),
                    const SizedBox(height: 12),
                    TextField(controller: publisherCtrl, decoration: appInput('الناشر', Icons.business_outlined)),
                    const SizedBox(height: 12),
                    if (widget.categories.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: categoryId,
                        decoration: appInput('التصنيف', Icons.category_outlined),
                        items: widget.categories
                            .map((c) => DropdownMenuItem(value: c['id'].toString(), child: Text(c['name'].toString())))
                            .toList(),
                        onChanged: (v) => setState(() => categoryId = v),
                      ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: itemType,
                      decoration: appInput('نوع المادة', Icons.folder_copy_outlined),
                      items: const [
                        DropdownMenuItem(value: 'book', child: Text('كتاب إلكتروني')),
                        DropdownMenuItem(value: 'pdf', child: Text('ملف PDF')),
                        DropdownMenuItem(value: 'medical_reference', child: Text('مرجع طبي')),
                        DropdownMenuItem(value: 'guide', child: Text('دليل تدريبي')),
                        DropdownMenuItem(value: 'summary', child: Text('ملخص')),
                        DropdownMenuItem(value: 'document', child: Text('نموذج / وثيقة')),
                      ],
                      onChanged: (v) => setState(() => itemType = v ?? 'book'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: accessType,
                      decoration: appInput('نظام الوصول', Icons.lock_outline_rounded),
                      items: const [
                        DropdownMenuItem(value: 'free', child: Text('مجاني')),
                        DropdownMenuItem(value: 'paid', child: Text('مدفوع')),
                        DropdownMenuItem(value: 'plan', child: Text('لمشتركي باقة')),
                        DropdownMenuItem(value: 'restricted', child: Text('فئة محددة')),
                      ],
                      onChanged: (v) => setState(() => accessType = v ?? 'free'),
                    ),
                    if (accessType == 'paid') ...[
                      const SizedBox(height: 12),
                      TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: appInput('السعر بالدولار', Icons.attach_money)),
                    ],
                    const SizedBox(height: 12),
                    TextField(controller: descCtrl, maxLines: 4, decoration: appInput('وصف تفصيلي', Icons.description_outlined)),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                        onPressed: saving ? null : save,
                        child: Text(saving ? 'جاري الحفظ...' : 'حفظ المادة'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryPurchasesAdminTab extends StatefulWidget {
  const _LibraryPurchasesAdminTab();

  @override
  State<_LibraryPurchasesAdminTab> createState() => _LibraryPurchasesAdminTabState();
}

class _LibraryPurchasesAdminTabState extends State<_LibraryPurchasesAdminTab> {
  bool loading = true;
  List<Map<String, dynamic>> purchases = [];
  Map<String, String> itemTitles = {};
  Map<String, String> userNames = {};

  @override
  void initState() {
    super.initState();
    loadPurchases();
  }

  Future<void> loadPurchases() async {
    setState(() => loading = true);
    try {
      final rows = await supabase.from('library_purchases').select('*').order('created_at', ascending: false).limit(100);
      final list = List<Map<String, dynamic>>.from(rows);
      final itemIds = list.map((p) => p['item_id'].toString()).toSet().toList();
      final userIds = list.map((p) => p['user_id'].toString()).toSet().toList();
      final titles = <String, String>{};
      if (itemIds.isNotEmpty) {
        final iRows = await supabase.from('library_items').select('id, title').inFilter('id', itemIds);
        for (final i in (iRows as List)) {
          titles[i['id'].toString()] = (i['title'] ?? '').toString();
        }
      }
      final names = <String, String>{};
      if (userIds.isNotEmpty) {
        try {
          final pRows = await supabase.rpc('get_public_profiles', params: {'p_ids': userIds});
          if (pRows is List) {
            for (final p in pRows) {
              names[p['id'].toString()] = (p['full_name'] ?? 'مشتري').toString();
            }
          }
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        purchases = list;
        itemTitles = titles;
        userNames = names;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> updateStatus(Map<String, dynamic> p, String status) async {
    // Lamhah 2.0: approval moves through the guarded server RPC.
    await supabase.rpc('process_library_purchase', params: {
      'p_purchase_id': p['id'].toString(),
      'p_decision': status,
    });
    if (!mounted) return;
    showMessage(context, status == 'paid' ? 'تم اعتماد الدفع ومنح الوصول ✓' : 'تم تحديث حالة الشراء');
    loadPurchases();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (purchases.isEmpty) {
      return const Center(child: Text('لا توجد مشتريات بعد.'));
    }
    return RefreshIndicator(
      onRefresh: loadPurchases,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: purchases.length,
        itemBuilder: (context, i) {
          final p = purchases[i];
          final status = p['status'].toString();
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          itemTitles[p['item_id'].toString()] ?? 'مادة',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Chip(
                        label: Text(status, style: const TextStyle(fontSize: 11)),
                        backgroundColor: status == 'paid' ? Colors.green.withValues(alpha: 0.12) : Colors.orange.withValues(alpha: 0.12),
                        side: BorderSide.none,
                      ),
                    ],
                  ),
                  Text(
                    '${userNames[p['user_id'].toString()] ?? 'مشتري'} • ${p['amount']} \$ • المرجع: ${p['payment_reference']} • ${formatDateAr(p['created_at'])}',
                    style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                  ),
                  if (status == 'pending') ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
                          onPressed: () => updateStatus(p, 'paid'),
                          child: const Text('اعتماد الدفع'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => updateStatus(p, 'rejected'),
                          child: const Text('رفض'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
