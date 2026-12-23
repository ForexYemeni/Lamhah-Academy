import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

// ======================================================
// LAMHAH COMMUNITY — مجتمع لمحة
// Posts, comments, likes, reposts, blocks, reports,
// moderation. Gated by system_toggles.community_enabled.
// Blocking is enforced at DB level via RLS (blocked
// authors' content is invisible to the blocker).
// ======================================================

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  static final Map<String, Map<String, dynamic>> _communityCache = {};

  bool loading = true;
  List<Map<String, dynamic>> posts = [];
  List<Map<String, dynamic>> categories = [];
  Map<String, String> authorNames = {};
  Set<String> likedPostIds = {};
  Set<String> repostedPostIds = {};
  String? selectedCategoryId;
  String searchQuery = '';
  String sortMode = 'newest'; // newest | popular
  bool isAdmin = false;
  bool canPost = true;

  String _cacheKey() =>
      '${supabase.auth.currentUser?.id ?? 'guest'}:${selectedCategoryId ?? 'all'}:$sortMode';

  @override
  void initState() {
    super.initState();
    final cached = _communityCache[_cacheKey()];
    if (cached != null) {
      posts = List<Map<String, dynamic>>.from(cached['posts'] as List);
      categories = List<Map<String, dynamic>>.from(cached['categories'] as List);
      authorNames = Map<String, String>.from(cached['authorNames'] as Map);
      likedPostIds = Set<String>.from(cached['liked'] as Set);
      repostedPostIds = Set<String>.from(cached['reposted'] as Set);
      isAdmin = cached['isAdmin'] == true;
      canPost = cached['canPost'] != false;
      loading = false;
    }
    loadCommunity(silent: cached != null);
  }

  Future<void> loadCommunity({bool silent = false}) async {
    final key = _cacheKey();
    final cached = _communityCache[key];
    if (!silent && cached != null && mounted) {
      setState(() {
        posts = List<Map<String, dynamic>>.from(cached['posts'] as List);
        categories = List<Map<String, dynamic>>.from(cached['categories'] as List);
        authorNames = Map<String, String>.from(cached['authorNames'] as Map);
        likedPostIds = Set<String>.from(cached['liked'] as Set);
        repostedPostIds = Set<String>.from(cached['reposted'] as Set);
        isAdmin = cached['isAdmin'] == true;
        canPost = cached['canPost'] != false;
        loading = false;
      });
      silent = true;
    } else if (!silent && mounted) {
      setState(() => loading = true);
    }
    try {
      final uid = supabase.auth.currentUser?.id;
      final prof = uid != null
          ? await supabase.from('profiles').select('role').eq('id', uid).maybeSingle()
          : null;
      final role = prof?['role']?.toString() ?? '';
      isAdmin = role == 'admin' || role == 'superadmin';

      final catRows = await supabase
          .from('community_categories')
          .select('id, name')
          .eq('is_active', true)
          .order('sort_order');
      categories = List<Map<String, dynamic>>.from(catRows);

      // Membership / posting permission — admins/superadmins/coaches always can post.
      if (isAdmin) {
        canPost = true;
        // Ensure admin has a membership row so RLS inserts don't fail.
        if (uid != null) {
          await supabase.from('community_memberships').upsert({
            'user_id': uid,
            'joined_at': DateTime.now().toIso8601String(),
            'can_post': true,
            'suspended': false,
          }, onConflict: 'user_id');
        }
      } else if (uid != null) {
        final mem = await supabase
            .from('community_memberships')
            .select('can_post, suspended')
            .eq('user_id', uid)
            .maybeSingle();
        canPost = mem == null || (mem['can_post'] == true && mem['suspended'] != true);
      }

      var query = supabase
          .from('community_posts')
          .select('*, community_categories(name)')
          .eq('is_hidden', false);
      if (selectedCategoryId != null) {
        query = query.eq('category_id', selectedCategoryId!);
      }
      final rows = await query.order('is_pinned', ascending: false).order('created_at', ascending: false).limit(60);
      var list = List<Map<String, dynamic>>.from(rows);

      if (sortMode == 'popular') {
        list.sort((a, b) {
          final la = (a['likes_count'] ?? 0) as int;
          final lb = (b['likes_count'] ?? 0) as int;
          return lb.compareTo(la);
        });
      }

      // Author names
      final ids = list.map((p) => p['author_id'].toString()).toSet().toList();
      final names = <String, String>{};
      if (ids.isNotEmpty) {
        try {
          final pRows = await supabase.rpc('get_public_profiles', params: {'p_ids': ids});
          if (pRows is List) {
            for (final p in pRows) {
              names[p['id'].toString()] = (p['full_name'] ?? 'عضو').toString();
            }
          }
        } catch (_) {}
      }

      // My likes & reposts
      final liked = <String>{};
      final reposted = <String>{};
      if (uid != null && list.isNotEmpty) {
        final pids = list.map((p) => p['id'].toString()).toList();
        try {
          final likeRows = await supabase
              .from('community_likes')
              .select('post_id')
              .eq('user_id', uid)
              .inFilter('post_id', pids);
          liked.addAll((likeRows as List).map((e) => e['post_id'].toString()));
          final repostRows = await supabase
              .from('community_reposts')
              .select('post_id')
              .eq('user_id', uid)
              .inFilter('post_id', pids);
          reposted.addAll((repostRows as List).map((e) => e['post_id'].toString()));
        } catch (_) {}
      }

      _communityCache[key] = {
        'posts': list,
        'categories': categories,
        'authorNames': names,
        'liked': liked,
        'reposted': reposted,
        'isAdmin': isAdmin,
        'canPost': canPost,
      };

      if (!mounted) return;
      setState(() {
        posts = list;
        authorNames = names;
        likedPostIds = liked;
        repostedPostIds = reposted;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> toggleLike(Map<String, dynamic> post) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    final pid = post['id'].toString();
    final liked = likedPostIds.contains(pid);
    try {
      if (liked) {
        await supabase.from('community_likes').delete().eq('post_id', pid).eq('user_id', uid);
        setState(() {
          likedPostIds.remove(pid);
          post['likes_count'] = ((post['likes_count'] ?? 1) as int) - 1;
        });
      } else {
        await supabase.from('community_likes').insert({'post_id': pid, 'user_id': uid});
        setState(() {
          likedPostIds.add(pid);
          post['likes_count'] = ((post['likes_count'] ?? 0) as int) + 1;
        });
      }
    } catch (_) {}
  }

  Future<void> toggleRepost(Map<String, dynamic> post) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    final pid = post['id'].toString();
    final reposted = repostedPostIds.contains(pid);
    try {
      if (reposted) {
        await supabase.from('community_reposts').delete().eq('post_id', pid).eq('user_id', uid);
        setState(() => repostedPostIds.remove(pid));
      } else {
        await supabase.from('community_reposts').insert({'post_id': pid, 'user_id': uid});
        setState(() => repostedPostIds.add(pid));
        if (mounted) showMessage(context, 'تمت إعادة النشر ✓');
      }
    } catch (_) {}
  }

  Future<void> openComments(Map<String, dynamic> post) async {
    final locked = post['comments_enabled'] == false;
    if (locked && !isAdmin) {
      showMessage(context, 'التعليقات مغلقة على هذا المنشور من قبل الإدارة.');
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _PostCommentsPage(post: post, isAdmin: isAdmin, locked: locked)),
    );
    loadCommunity();
  }

  Future<void> openCreatePost() async {
    if (!canPost) {
      showMessage(context, 'تم تقييد النشر في المجتمع لحسابك مؤقتاً. تواصل مع الإدارة.', isError: true);
      return;
    }
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _CreatePostPage(categories: categories)),
    );
    if (saved == true) loadCommunity();
  }

  Future<void> showPostMenu(Map<String, dynamic> post) async {
    final uid = supabase.auth.currentUser?.id;
    final isMine = post['author_id']?.toString() == uid;
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: const Text('الإبلاغ عن محتوى مخالف'),
              onTap: () => Navigator.pop(ctx, 'report'),
            ),
            if (!isMine)
              ListTile(
                leading: const Icon(Icons.block_rounded),
                title: const Text('حظر هذا المستخدم'),
                onTap: () => Navigator.pop(ctx, 'block'),
              ),
            if (isMine)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('حذف المنشور'),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            if (isAdmin)
              ListTile(
                leading: const Icon(Icons.visibility_off_outlined),
                title: Text(post['is_hidden'] == true ? 'إظهار المنشور' : 'إخفاء المنشور'),
                onTap: () => Navigator.pop(ctx, 'hide'),
              ),
            if (isAdmin)
              ListTile(
                leading: const Icon(Icons.push_pin_outlined),
                title: Text(post['is_pinned'] == true ? 'إلغاء التثبيت' : 'تثبيت المنشور'),
                onTap: () => Navigator.pop(ctx, 'pin'),
              ),
            if (isAdmin)
              ListTile(
                leading: Icon(post['comments_enabled'] == false ? Icons.comment_rounded : Icons.comments_disabled_rounded),
                title: Text(post['comments_enabled'] == false ? 'فتح التعليقات' : 'إغلاق التعليقات'),
                onTap: () => Navigator.pop(ctx, 'lock'),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    final pid = post['id'].toString();
    try {
      switch (choice) {
        case 'report':
          final reasonCtrl = TextEditingController();
          final reason = await showDialog<String>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('الإبلاغ عن المنشور'),
              content: TextField(controller: reasonCtrl, maxLines: 3, decoration: appInput('سبب البلاغ', Icons.flag_outlined)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                  onPressed: () => Navigator.pop(ctx, reasonCtrl.text.trim()),
                  child: const Text('إرسال البلاغ'),
                ),
              ],
            ),
          );
          if (reason == null) return;
          await supabase.from('community_reports').insert({
            'reporter_id': uid,
            'target_type': 'post',
            'target_id': pid,
            'reason': reason,
          });
          if (mounted) showMessage(context, 'تم إرسال البلاغ للإدارة ✓');
          break;
        case 'block':
          await supabase.from('user_blocks').insert({
            'blocker_id': uid,
            'blocked_id': post['author_id'].toString(),
          });
          if (mounted) showMessage(context, 'تم حظر المستخدم. لن تظهر منشوراته وتعليقاته لك بعد الآن ✓');
          loadCommunity();
          break;
        case 'delete':
          await supabase.from('community_posts').delete().eq('id', pid);
          if (mounted) showMessage(context, 'تم حذف المنشور');
          loadCommunity();
          break;
        case 'hide':
          await supabase.from('community_posts').update({'is_hidden': post['is_hidden'] != true}).eq('id', pid);
          if (mounted) showMessage(context, 'تم تحديث حالة المنشور');
          loadCommunity();
          break;
        case 'pin':
          await supabase.from('community_posts').update({'is_pinned': post['is_pinned'] != true}).eq('id', pid);
          if (mounted) showMessage(context, 'تم تحديث تثبيت المنشور');
          loadCommunity();
          break;
        case 'lock':
          await supabase.from('community_posts').update({'comments_enabled': post['comments_enabled'] == false}).eq('id', pid);
          if (mounted) showMessage(context, post['comments_enabled'] == false ? 'تم فتح التعليقات' : 'تم إغلاق التعليقات');
          loadCommunity();
          break;
      }
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = searchQuery.trim().isEmpty
        ? posts
        : posts.where((p) {
            final q = searchQuery.trim().toLowerCase();
            return p['title'].toString().toLowerCase().contains(q) ||
                p['body'].toString().toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('مجتمع لمحة'),
        actions: [
          IconButton(
            tooltip: 'المحظورون',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _BlockedUsersPage())),
            icon: const Icon(Icons.block_rounded),
          ),
          if (isAdmin)
            IconButton(
              tooltip: 'إشراف المجتمع',
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommunityAdminPage())),
              icon: const Icon(Icons.shield_rounded),
            ),
        ],
      ),
      floatingActionButton: canPost
          ? FloatingActionButton.extended(
              onPressed: openCreatePost,
              backgroundColor: LamhahColors.navy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.edit_rounded),
              label: const Text('منشور جديد'),
            )
          : null,
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadCommunity,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  // Search + sort
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: LamhahColors.navy.withValues(alpha: 0.12)),
                          ),
                          child: TextField(
                            onChanged: (v) => setState(() => searchQuery = v),
                            decoration: InputDecoration(
                              hintText: 'ابحث في المجتمع...',
                              prefixIcon: const Icon(Icons.search_rounded, color: LamhahColors.navy),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      PopupMenuButton<String>(
                        tooltip: 'الترتيب',
                        onSelected: (v) => setState(() {
                          sortMode = v;
                          loadCommunity();
                        }),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'newest', child: Text('الأحدث')),
                          PopupMenuItem(value: 'popular', child: Text('الأكثر تفاعلاً')),
                        ],
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: LamhahColors.navy.withValues(alpha: 0.12)),
                          ),
                          child: const Icon(Icons.sort_rounded, color: LamhahColors.navy),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Categories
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
                        child: Center(child: Text('لا توجد منشورات مطابقة حالياً. كن أول من يشارك!')),
                      ),
                    ),
                  ...filtered.map((post) => _buildPostCard(post)),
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
          loadCommunity();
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

  Widget _buildPostCard(Map<String, dynamic> post) {
    final pid = post['id'].toString();
    final author = authorNames[post['author_id'].toString()] ?? 'عضو';
    final liked = likedPostIds.contains(pid);
    final reposted = repostedPostIds.contains(pid);
    final pinned = post['is_pinned'] == true;
    final catName = ((post['community_categories'] as Map?)?['name'] ?? '').toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: LamhahColors.softBlue,
                  child: Text(
                    author.isNotEmpty ? author.characters.first : 'ع',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: LamhahColors.navy),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(author, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          ),
                          if (pinned)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: LamhahColors.gold.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.push_pin_rounded, size: 12, color: LamhahColors.goldDeep),
                                  SizedBox(width: 3),
                                  Text('مثبت', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: LamhahColors.goldDeep)),
                                ],
                              ),
                            ),
                          IconButton(
                            tooltip: 'خيارات',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => showPostMenu(post),
                            icon: const Icon(Icons.more_horiz_rounded),
                          ),
                        ],
                      ),
                      Text(
                        '${formatDateAr(post['created_at'])}${catName.isNotEmpty ? ' • $catName' : ''}',
                        style: const TextStyle(fontSize: 11.5, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (post['title'].toString().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                post['title'].toString(),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: LamhahColors.navy),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              post['body'].toString(),
              style: const TextStyle(fontSize: 14, height: 1.55, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => toggleLike(post),
                  icon: Icon(
                    liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: liked ? Colors.red : LamhahColors.navy,
                    size: 20,
                  ),
                  label: Text('${post['likes_count'] ?? 0}'),
                ),
                TextButton.icon(
                  onPressed: () => openComments(post),
                  icon: const Icon(Icons.mode_comment_outlined, size: 20, color: LamhahColors.navy),
                  label: Text('${post['comments_count'] ?? 0}'),
                ),
                TextButton.icon(
                  onPressed: () => toggleRepost(post),
                  icon: Icon(
                    Icons.repeat_rounded,
                    color: reposted ? LamhahColors.emerald : LamhahColors.navy,
                    size: 20,
                  ),
                  label: Text(reposted ? 'أُعيد نشره' : 'إعادة نشر'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Create Post ----------------

class _CreatePostPage extends StatefulWidget {
  final List<Map<String, dynamic>> categories;
  const _CreatePostPage({required this.categories});

  @override
  State<_CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<_CreatePostPage> {
  final titleCtrl = TextEditingController();
  final bodyCtrl = TextEditingController();
  String? categoryId;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    // Default-select first category so the post always has a category
    if (widget.categories.isNotEmpty) {
      categoryId = widget.categories.first['id'].toString();
    }
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final body = bodyCtrl.text.trim();
    if (body.isEmpty) {
      showMessage(context, 'اكتب نص المنشور أولاً', isError: true);
      return;
    }
    if (categoryId == null && widget.categories.isNotEmpty) {
      categoryId = widget.categories.first['id'].toString();
    }
    setState(() => saving = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      try {
        // Lamhah 2.0: members cannot self-grant posting rights — join only
        // inserts a passive membership (admins grant can_post).
        final existing = await supabase
            .from('community_memberships')
            .select('user_id')
            .eq('user_id', uid)
            .maybeSingle();
        if (existing == null) {
          await supabase.from('community_memberships').insert({
            'user_id': uid, 'can_post': false, 'suspended': false,
            'joined_at': DateTime.now().toUtc().toIso8601String(),
          });
        }
      } catch (_) {}
      final title = titleCtrl.text.trim().isEmpty
          ? (body.length > 40 ? '${body.substring(0, 40)}...' : body)
          : titleCtrl.text.trim();
      await supabase.from('community_posts').insert({
        'author_id': uid,
        'category_id': categoryId,
        'title': title,
        'body': body,
      });
      if (!mounted) return;
      showMessage(context, 'تم نشر منشورك في المجتمع ✓');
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
      appBar: AppBar(title: const Text('منشور جديد')),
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
                    TextField(controller: titleCtrl, decoration: appInput('عنوان المنشور (اختياري)', Icons.title)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: bodyCtrl,
                      maxLines: 6,
                      decoration: appInput('نص المنشور *', Icons.edit_note_outlined),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                        onPressed: saving ? null : save,
                        child: Text(saving ? 'جاري النشر...' : 'نشر المنشور'),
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

// ---------------- Comments ----------------

class _PostCommentsPage extends StatefulWidget {
  final Map<String, dynamic> post;
  final bool isAdmin;
  final bool locked;
  const _PostCommentsPage({required this.post, required this.isAdmin, this.locked = false});

  @override
  State<_PostCommentsPage> createState() => _PostCommentsPageState();
}

class _PostCommentsPageState extends State<_PostCommentsPage> {
  bool loading = true;
  List<Map<String, dynamic>> comments = [];
  Map<String, String> authorNames = {};
  final commentCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadComments();
  }

  @override
  void dispose() {
    commentCtrl.dispose();
    super.dispose();
  }

  Future<void> loadComments() async {
    setState(() => loading = true);
    try {
      final rows = await supabase
          .from('community_comments')
          .select('*')
          .eq('post_id', widget.post['id'].toString())
          .eq('is_hidden', false)
          .order('created_at');
      final list = List<Map<String, dynamic>>.from(rows);
      final ids = list.map((c) => c['author_id'].toString()).toSet().toList();
      final names = <String, String>{};
      if (ids.isNotEmpty) {
        try {
          final pRows = await supabase.rpc('get_public_profiles', params: {'p_ids': ids});
          if (pRows is List) {
            for (final p in pRows) {
              names[p['id'].toString()] = (p['full_name'] ?? 'عضو').toString();
            }
          }
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        comments = list;
        authorNames = names;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> addComment() async {
    if (commentCtrl.text.trim().isEmpty) return;
    final uid = supabase.auth.currentUser!.id;
    try {
      await supabase.from('community_comments').insert({
        'post_id': widget.post['id'].toString(),
        'author_id': uid,
        'body': commentCtrl.text.trim(),
      });
      commentCtrl.clear();
      loadComments();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التعليقات')),
      body: Column(
        children: [
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : comments.isEmpty
                    ? const Center(child: Text('لا توجد تعليقات بعد. شارك برأيك!'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                        itemCount: comments.length,
                        itemBuilder: (context, i) {
                          final c = comments[i];
                          final author = authorNames[c['author_id'].toString()] ?? 'عضو';
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: LamhahColors.softBlue,
                                child: Text(
                                  author.isNotEmpty ? author.characters.first : 'ع',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: LamhahColors.navy),
                                ),
                              ),
                              title: Text(author, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              subtitle: Text(c['body'].toString()),
                              trailing: widget.isAdmin
                                  ? IconButton(
                                      tooltip: 'إخفاء التعليق',
                                      onPressed: () async {
                                        await supabase.from('community_comments').update({'is_hidden': true}).eq('id', c['id'].toString());
                                        loadComments();
                                      },
                                      icon: const Icon(Icons.visibility_off_outlined, size: 18),
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: commentCtrl,
                      decoration: appInput('اكتب تعليقاً...', Icons.mode_comment_outlined),
                      onSubmitted: (_) => addComment(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                    onPressed: addComment,
                    child: const Text('إرسال'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Blocked Users ----------------

class _BlockedUsersPage extends StatefulWidget {
  const _BlockedUsersPage();

  @override
  State<_BlockedUsersPage> createState() => _BlockedUsersPageState();
}

class _BlockedUsersPageState extends State<_BlockedUsersPage> {
  bool loading = true;
  List<Map<String, dynamic>> blocked = [];
  Map<String, String> names = {};

  @override
  void initState() {
    super.initState();
    loadBlocked();
  }

  Future<void> loadBlocked() async {
    setState(() => loading = true);
    try {
      final uid = supabase.auth.currentUser!.id;
      final rows = await supabase.from('user_blocks').select('*').eq('blocker_id', uid);
      final list = List<Map<String, dynamic>>.from(rows);
      final ids = list.map((b) => b['blocked_id'].toString()).toSet().toList();
      final map = <String, String>{};
      if (ids.isNotEmpty) {
        try {
          final pRows = await supabase.rpc('get_public_profiles', params: {'p_ids': ids});
          if (pRows is List) {
            for (final p in pRows) {
              map[p['id'].toString()] = (p['full_name'] ?? 'مستخدم').toString();
            }
          }
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        blocked = list;
        names = map;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المستخدمون المحظورون')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : blocked.isEmpty
              ? const Center(child: Text('لا يوجد مستخدمون محظورون.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: blocked.length,
                  itemBuilder: (context, i) {
                    final b = blocked[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.block_rounded, color: Colors.red),
                        title: Text(names[b['blocked_id'].toString()] ?? 'مستخدم'),
                        subtitle: Text('منذ ${formatDateAr(b['created_at'])}'),
                        trailing: TextButton(
                          onPressed: () async {
                            await supabase.from('user_blocks').delete().eq('blocker_id', b['blocker_id'].toString()).eq('blocked_id', b['blocked_id'].toString());
                            if (mounted) showMessage(context, 'تم إلغاء الحظر ✓');
                            loadBlocked();
                          },
                          child: const Text('إلغاء الحظر'),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

// ======================================================
// COMMUNITY ADMIN — MODERATION CENTER
// ======================================================

class CommunityAdminPage extends StatefulWidget {
  final Map<String, dynamic>? permissions;
  const CommunityAdminPage({super.key, this.permissions});

  factory CommunityAdminPage.staffMode({required Map<String, dynamic> permissions}) =>
      CommunityAdminPage(permissions: permissions);

  @override
  State<CommunityAdminPage> createState() => _CommunityAdminPageState();
}

class _CommunityAdminPageState extends State<CommunityAdminPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _isAdmin = false;
  bool get _canDelete => _isAdmin || (widget.permissions?['delete_posts'] == true);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
        title: const Text('إشراف مجتمع لمحة'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.flag_rounded), text: 'البلاغات'),
            Tab(icon: Icon(Icons.people_rounded), text: 'الأعضاء'),
            Tab(icon: Icon(Icons.category_rounded), text: 'التصنيفات'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _ReportsTab(),
          _MembershipsTab(),
          _CommunityCategoriesTab(),
        ],
      ),
    );
  }
}

class _ReportsTab extends StatefulWidget {
  const _ReportsTab();

  @override
  State<_ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<_ReportsTab> {
  bool loading = true;
  List<Map<String, dynamic>> reports = [];
  Map<String, String> names = {};

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  Future<void> loadReports() async {
    setState(() => loading = true);
    try {
      final rows = await supabase
          .from('community_reports')
          .select('*')
          .order('created_at', ascending: false)
          .limit(100);
      final list = List<Map<String, dynamic>>.from(rows);
      final ids = list.map((r) => r['reporter_id'].toString()).toSet().toList();
      final map = <String, String>{};
      if (ids.isNotEmpty) {
        try {
          final pRows = await supabase.rpc('get_public_profiles', params: {'p_ids': ids});
          if (pRows is List) {
            for (final p in pRows) {
              map[p['id'].toString()] = (p['full_name'] ?? 'عضو').toString();
            }
          }
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        reports = list;
        names = map;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> reviewReport(Map<String, dynamic> r, String status) async {
    final uid = supabase.auth.currentUser!.id;
    await supabase.from('community_reports').update({
      'status': status,
      'reviewed_by': uid,
      'reviewed_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', r['id'].toString());
    await supabase.from('community_moderation_log').insert({
      'admin_id': uid,
      'action': 'مراجعة بلاغ: $status',
      'target_type': r['target_type'].toString(),
      'target_id': r['target_id'].toString(),
      'reason': (r['reason'] ?? '').toString(),
    });
    if (!mounted) return;
    showMessage(context, 'تم تحديث البلاغ ✓');
    loadReports();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (reports.isEmpty) {
      return const Center(child: Text('لا توجد بلاغات.'));
    }
    return RefreshIndicator(
      onRefresh: loadReports,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: reports.length,
        itemBuilder: (context, i) {
          final r = reports[i];
          final status = r['status'].toString();
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.flag_rounded, color: Colors.red, size: 18),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'بلاغ عن ${r['target_type'] == 'post' ? 'منشور' : 'تعليق'}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Chip(
                        label: Text(status, style: const TextStyle(fontSize: 11)),
                        backgroundColor: status == 'pending' ? Colors.orange.withValues(alpha: 0.15) : Colors.green.withValues(alpha: 0.12),
                        side: BorderSide.none,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('المُبلِّغ: ${names[r['reporter_id'].toString()] ?? 'عضو'} • ${formatDateAr(r['created_at'])}'),
                  if ((r['reason'] ?? '').toString().isNotEmpty)
                    Text('السبب: ${r['reason']}', style: const TextStyle(color: Colors.black54)),
                  if (status == 'pending') ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
                          onPressed: () => reviewReport(r, 'actioned'),
                          child: const Text('اتخاذ إجراء'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => reviewReport(r, 'dismissed'),
                          child: const Text('رفض البلاغ'),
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

class _MembershipsTab extends StatefulWidget {
  const _MembershipsTab();

  @override
  State<_MembershipsTab> createState() => _MembershipsTabState();
}

class _MembershipsTabState extends State<_MembershipsTab> {
  bool loading = true;
  List<Map<String, dynamic>> members = [];
  Map<String, String> names = {};

  @override
  void initState() {
    super.initState();
    loadMembers();
  }

  Future<void> loadMembers() async {
    setState(() => loading = true);
    try {
      final rows = await supabase.from('community_memberships').select('*').order('joined_at', ascending: false).limit(100);
      final list = List<Map<String, dynamic>>.from(rows);
      final ids = list.map((m) => m['user_id'].toString()).toSet().toList();
      final map = <String, String>{};
      if (ids.isNotEmpty) {
        try {
          final pRows = await supabase.rpc('get_public_profiles', params: {'p_ids': ids});
          if (pRows is List) {
            for (final p in pRows) {
              map[p['id'].toString()] = (p['full_name'] ?? 'عضو').toString();
            }
          }
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        members = list;
        names = map;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> updateMember(Map<String, dynamic> m, Map<String, dynamic> patch, String logAction) async {
    await supabase.from('community_memberships').update(patch).eq('user_id', m['user_id'].toString());
    await supabase.from('community_moderation_log').insert({
      'admin_id': supabase.auth.currentUser!.id,
      'action': logAction,
      'target_type': 'member',
      'target_id': m['user_id'].toString(),
    });
    if (!mounted) return;
    showMessage(context, 'تم تحديث العضوية ✓');
    loadMembers();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (members.isEmpty) {
      return const Center(child: Text('لا توجد عضويات مجتمع مسجلة بعد. تُنشأ تلقائياً عند أول منشور.'));
    }
    return RefreshIndicator(
      onRefresh: loadMembers,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: members.length,
        itemBuilder: (context, i) {
          final m = members[i];
          final suspended = m['suspended'] == true;
          final canPost = m['can_post'] == true;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: suspended ? Colors.red.withValues(alpha: 0.12) : LamhahColors.softBlue,
                child: Text(
                  (names[m['user_id'].toString()] ?? 'ع').characters.first,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: LamhahColors.navy),
                ),
              ),
              title: Text(names[m['user_id'].toString()] ?? 'عضو'),
              subtitle: Text(
                'تحذيرات: ${m['warnings_count'] ?? 0} • ${suspended ? 'موقوف' : canPost ? 'نشط' : 'مقيّد النشر'}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (v) {
                  switch (v) {
                    case 'warn':
                      updateMember(m, {'warnings_count': ((m['warnings_count'] ?? 0) as int) + 1}, 'تحذير عضو');
                      break;
                    case 'restrict':
                      updateMember(m, {'can_post': false}, 'تقييد النشر');
                      break;
                    case 'allow':
                      updateMember(m, {'can_post': true, 'suspended': false}, 'إلغاء التقييد');
                      break;
                    case 'suspend':
                      updateMember(m, {'suspended': true}, 'إيقاف عضوية المجتمع');
                      break;
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'warn', child: Text('تحذير العضو')),
                  PopupMenuItem(value: 'restrict', child: Text('تقييد النشر مؤقتاً')),
                  PopupMenuItem(value: 'allow', child: Text('إلغاء التقييد')),
                  PopupMenuItem(value: 'suspend', child: Text('إيقاف العضوية')),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CommunityCategoriesTab extends StatefulWidget {
  const _CommunityCategoriesTab();

  @override
  State<_CommunityCategoriesTab> createState() => _CommunityCategoriesTabState();
}

class _CommunityCategoriesTabState extends State<_CommunityCategoriesTab> {
  bool loading = true;
  List<Map<String, dynamic>> cats = [];

  @override
  void initState() {
    super.initState();
    loadCats();
  }

  Future<void> loadCats() async {
    setState(() => loading = true);
    try {
      final rows = await supabase.from('community_categories').select('*').order('sort_order');
      if (!mounted) return;
      setState(() {
        cats = List<Map<String, dynamic>>.from(rows);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> addCategory() async {
    final nameCtrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تصنيف جديد'),
        content: TextField(controller: nameCtrl, decoration: appInput('اسم التصنيف', Icons.category_outlined)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
            onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await supabase.from('community_categories').insert({'name': name, 'sort_order': cats.length + 1});
    if (mounted) showMessage(context, 'تمت إضافة التصنيف ✓');
    loadCats();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: loadCats,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
              onPressed: addCategory,
              icon: const Icon(Icons.add),
              label: const Text('إضافة تصنيف'),
            ),
          ),
          const SizedBox(height: 14),
          ...cats.map((c) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: SwitchListTile(
                  title: Text(c['name'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(c['description'].toString()),
                  value: c['is_active'] == true,
                  onChanged: (v) async {
                    await supabase.from('community_categories').update({'is_active': v}).eq('id', c['id'].toString());
                    loadCats();
                  },
                ),
              )),
        ],
      ),
    );
  }
}
