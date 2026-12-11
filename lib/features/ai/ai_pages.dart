import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

// ======================================================
// LAMHAH AI — مساعد لمحة الذكي + لوحة إدارة الذكاء الاصطناعي
// Security model:
//   - API key lives ONLY as a Supabase secret (AI_API_KEY).
//   - Flutter NEVER sees the raw key — only a masked preview.
//   - Saving a new key is done via the Supabase connector
//     (server-side secret), then the admin page runs an
//     Edge Function test. AI cannot be enabled until the
//     test succeeds (ai_connected = true).
//   - Every chat call goes through Edge Function ai-chat
//     which re-checks entitlement + limits server-side.
// ======================================================

// ---------------- ASSISTANT CHAT ----------------

class AiAssistantPage extends StatefulWidget {
  const AiAssistantPage({super.key});

  @override
  State<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends State<AiAssistantPage> {
  final controller = TextEditingController();
  final scroll = ScrollController();
  List<Map<String, dynamic>> messages = [];
  bool sending = false;
  bool? enabled;
  bool? connected;
  int dailyUsed = 0;
  int dailyCap = 10;
  String? planName;
  List<Map<String, dynamic>> plans = [];
  bool canSend = true;
  bool loadingEntitlement = true;
  bool _firstLoad = true;

  // Conversations
  List<Map<String, dynamic>> _conversations = [];
  String? _currentConversationId;
  bool _loadingConversations = false;

  StreamSubscription<dynamic>? _authSub;

  @override
  void initState() {
    super.initState();
    _authSub = supabase.auth.onAuthStateChange.listen((data) {
      final session = data.session;
      setState(() {
        messages = [];
        dailyUsed = 0;
        dailyCap = 10;
        planName = null;
        loadingEntitlement = true;
        _firstLoad = true;
        _conversations = [];
        _currentConversationId = null;
      });
      if (session != null) {
        loadStatus();
        loadConversationsAndHistory();
        loadPlans();
      } else {
        setState(() {
          loadingEntitlement = false;
          messages = [];
          _conversations = [];
          _currentConversationId = null;
        });
      }
    });
    loadStatus();
    loadConversationsAndHistory();
    loadPlans();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    controller.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> loadPlans() async {
    try {
      final rows = await supabase.from('ai_subscription_plans')
          .select().eq('is_active', true).order('sort_order');
      if (!mounted) return;
      setState(() { plans = List<Map<String,dynamic>>.from(rows); });
    } catch(_) {}
  }

  Future<void> loadStatus() async {
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) {
        if (mounted) setState(() {
          loadingEntitlement = false;
          dailyUsed = 0;
          dailyCap = 10;
          planName = null;
          canSend = false;
        });
        return;
      }
      setState(() { loadingEntitlement = true; });
      final ps = await supabase.from('platform_settings')
          .select('ai_connected')
          .eq('id', 1).maybeSingle();
      final tog = await supabase.from('system_toggles').select('is_enabled').eq('key', 'ai_enabled').maybeSingle();
      final entRows = await supabase.rpc('get_ai_entitlement', params: {'p_uid': uid});
      final ent = (entRows is List && entRows.isNotEmpty) ? entRows.first : null;
      if (!mounted) return;
      final serverUsed = ((ent?['daily_used'] as num?) ?? 0).toInt();
      final serverCap = ((ent?['daily_cap'] as num?) ?? 10).toInt();
      final serverPlan = ent?['plan_slug']?.toString();
      final isFirst = _firstLoad;
      setState(() {
        connected = ps?['ai_connected'] == true;
        enabled = tog?['is_enabled'] == true;
        // On first load, trust server value. On subsequent refreshes (after send),
        // take max(local, server) so locally counted messages don't disappear
        // while the server is still committing the increment.
        dailyUsed = isFirst ? serverUsed : (dailyUsed > serverUsed ? dailyUsed : serverUsed);
        dailyCap = serverCap;
        planName = serverPlan;
        canSend = ent?['can_send'] == true;
        loadingEntitlement = false;
        _firstLoad = false;
      });
    } catch (_) {
      if (mounted) setState(() { loadingEntitlement = false; _firstLoad = false; });
    }
  }

  Future<void> loadConversationsAndHistory() async {
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) return;
      setState(() => _loadingConversations = true);
      // Load user's non-deleted conversations, most recent first
      final convRows = await supabase.from('ai_conversations')
          .select('id, title, created_at, updated_at')
          .eq('user_id', uid)
          .eq('is_deleted', false)
          .order('updated_at', ascending: false)
          .limit(50);
      final convs = List<Map<String, dynamic>>.from(convRows);
      String? convId;
      if (convs.isNotEmpty) {
        convId = convs.first['id'].toString();
      } else {
        // No conversations yet — create one
        try {
          final newId = await supabase.rpc('ai_get_or_create_conversation', params: {'p_title': 'محادثة جديدة'});
          convId = newId.toString();
          convs.insert(0, {'id': convId, 'title': 'محادثة جديدة', 'created_at': DateTime.now().toIso8601String(), 'updated_at': DateTime.now().toIso8601String()});
        } catch (_) {}
      }
      // Load messages for selected conversation
      List<Map<String, dynamic>> msgs = [];
      if (convId != null) {
        final rows = await supabase.from('ai_chat_messages')
            .select('role, content, created_at')
            .eq('user_id', uid)
            .eq('conversation_id', convId)
            .order('created_at', ascending: true)
            .limit(200);
        msgs = List<Map<String, dynamic>>.from(rows);
      }
      if (!mounted) return;
      setState(() {
        _conversations = convs;
        _currentConversationId = convId;
        messages = msgs;
        _loadingConversations = false;
      });
      _scrollToBottom();
    } catch (e) {
      debugPrint('loadConversations error: $e');
      if (!mounted) return;
      setState(() => _loadingConversations = false);
    }
  }

  Future<void> _loadMessagesForConversation(String convId) async {
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) return;
      final rows = await supabase.from('ai_chat_messages')
          .select('role, content, created_at')
          .eq('user_id', uid)
          .eq('conversation_id', convId)
          .order('created_at', ascending: true)
          .limit(200);
      final list = List<Map<String, dynamic>>.from(rows);
      if (!mounted) return;
      setState(() {
        _currentConversationId = convId;
        messages = list;
      });
      _scrollToBottom();
    } catch (e) {
      debugPrint('loadMessages error: $e');
    }
  }

  Future<void> _newConversation() async {
    try {
      final newId = await supabase.rpc('ai_get_or_create_conversation', params: {'p_title': 'محادثة جديدة'});
      final convId = newId.toString();
      if (!mounted) return;
      setState(() {
        _conversations.insert(0, {'id': convId, 'title': 'محادثة جديدة', 'created_at': DateTime.now().toIso8601String(), 'updated_at': DateTime.now().toIso8601String()});
        _currentConversationId = convId;
        messages = [];
        controller.clear();
      });
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'تعذر إنشاء محادثة جديدة', isError: true);
    }
  }

  Future<void> _deleteConversation(String convId) async {
    final ok = await confirmDeleteDialog(context, 'حذف المحادثة',
      'سيتم حذف هذه المحادثة وسجل رسائلها بشكل نهائي ولا يمكن استرجاعها.');
    if (!ok) return;
    try {
      await supabase.from('ai_conversations')
          .update({'is_deleted': true}).eq('id', convId);
      // Also delete messages (policy enforces ownership via FK cascade + trigger)
      await supabase.from('ai_chat_messages').delete().eq('conversation_id', convId);
      if (!mounted) return;
      setState(() {
        _conversations.removeWhere((c) => c['id'].toString() == convId);
      });
      if (_currentConversationId == convId) {
        // Load or create another
        if (_conversations.isNotEmpty) {
          _loadMessagesForConversation(_conversations.first['id'].toString());
        } else {
          _newConversation();
        }
      }
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'تعذر حذف المحادثة', isError: true);
    }
  }

  Future<void> _renameConversationIfNeeded(String firstMessage) async {
    if (_currentConversationId == null) return;
    try {
      final conv = _conversations.firstWhere((c) => c['id'].toString() == _currentConversationId, orElse: () => {});
      if (conv.isNotEmpty && (conv['title'] == 'محادثة جديدة' || conv['title'] == null)) {
        final title = firstMessage.length > 40 ? firstMessage.substring(0, 40) + '…' : firstMessage;
        await supabase.from('ai_conversations').update({'title': title}).eq('id', _currentConversationId);
        if (!mounted) return;
        setState(() => conv['title'] = title);
      }
    } catch (_) {}
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
    });
  }

  Future<void> _refreshConversationsListOnly() async {
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) return;
      final rows = await supabase.from('ai_conversations')
          .select('id, title, created_at, updated_at')
          .eq('user_id', uid)
          .eq('is_deleted', false)
          .order('updated_at', ascending: false)
          .limit(50);
      if (!mounted) return;
      setState(() => _conversations = List<Map<String, dynamic>>.from(rows));
    } catch (_) {}
  }

  Future<void> send() async {
    final text = controller.text.trim();
    if (text.isEmpty || sending || loadingEntitlement) return;

    // Refresh entitlement before sending to ensure we have the latest cap (e.g., after approving subscription)
    if (planName == null) await loadStatus();

    // Check daily limit
    if (dailyCap > 0 && dailyUsed >= dailyCap) {
      _showUpgradeDialog();
      return;
    }

    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;

    setState(() {
      messages.add({'role': 'user', 'content': text});
      sending = true;
      controller.clear();
    });
    _scrollToBottom();
    try {
      final history = messages.length > 1
          ? messages.sublist(0, messages.length - 1)
              .map((m) => {'role': m['role'], 'content': m['content'].toString()}).toList()
          : <Map<String, String>>[];

      // Fetch AI config via RPC (SECURITY DEFINER)
      Map<String, dynamic>? aiCfg;
      String cfgErr = '';
      try {
        final cfgRes = await supabase.rpc('get_ai_config_for_request').timeout(const Duration(seconds:10));
        if (cfgRes is List && cfgRes.isNotEmpty) {
          aiCfg = Map<String, dynamic>.from(cfgRes.first as Map);
        } else if (cfgRes is Map) {
          aiCfg = Map<String, dynamic>.from(cfgRes);
        }
      } catch (ce) {
        cfgErr = ce.toString();
      }

      if (aiCfg == null) {
        if (!mounted) return;
        setState(() => sending = false);
        showMessage(context, 'فشل جلب الإعدادات: $cfgErr', isError: true);
        return;
      }
      if (aiCfg['api_key'] == null || aiCfg['api_key'].toString().isEmpty) {
        if (!mounted) return;
        setState(() => sending = false);
        showMessage(context, 'لا يوجد مفتاح AI محفوظ. الرجاء إضافة مفتاح في صفحة الإدارة.', isError: true);
        return;
      }
      if (aiCfg['connected'] != true) {
        if (!mounted) return;
        setState(() => sending = false);
        showMessage(context, 'لم يتم تفعيل الاتصال بالمزود. الرجاء اختبار الاتصال في الإدارة أولاً.', isError: true);
        return;
      }
      if (aiCfg['enabled'] == false) {
        if (!mounted) return;
        setState(() => sending = false);
        showMessage(context, 'الذكاء الاصطناعي متوقف من الإدارة.', isError: true);
        return;
      }

      final data = await invokeEdgeFunction('ai-chat', body: {
        'message': text,
        'history': history,
        'api_key': aiCfg['api_key'],
        'provider': aiCfg['provider'] ?? 'gemini',
        'model': aiCfg['model'] ?? 'gemini-2.5-flash',
        'base_url': aiCfg['base_url'] ?? '',
      }).timeout(const Duration(seconds:30));

      final reply = data['reply']?.toString();
      final errMsg = data['error']?.toString();
      if (!mounted) return;
      setState(() {
        sending = false;
        if (reply != null && reply.isNotEmpty) {
          messages.add({'role': 'assistant', 'content': reply});
          dailyUsed = dailyUsed + 1; // Increment local counter immediately
        } else if (errMsg != null && errMsg.isNotEmpty) {
          messages.add({'role': 'assistant', 'content': '⚠️ $errMsg'});
        } else {
          messages.add({'role': 'assistant', 'content': 'تعذر الحصول على رد. حاول مرة أخرى.'});
        }
      });
      _scrollToBottom();
      // Save messages and increment usage counter
      if (reply != null && reply.isNotEmpty) {
        // Ensure we have a conversation
        String? convId = _currentConversationId;
        if (convId == null) {
          try {
            final newId = await supabase.rpc('ai_get_or_create_conversation', params: {'p_title': 'محادثة جديدة'});
            convId = newId.toString();
            if (mounted) setState(() => _currentConversationId = convId);
          } catch (_) {}
        }
        try {
          await supabase.from('ai_chat_messages').insert([
            {'user_id': uid, 'role': 'user', 'content': text, 'conversation_id': convId},
            {'user_id': uid, 'role': 'assistant', 'content': reply, 'model': (data['model'] ?? '').toString(), 'conversation_id': convId},
          ]);
          // Rename first conversation from default title
          _renameConversationIfNeeded(text);
          // Refresh conversations list to update ordering
          _refreshConversationsListOnly();
        } catch (e) { debugPrint('save messages error: $e'); }
        // Atomic increment (returns false if limit reached)
        try {
          await supabase.rpc('increment_ai_usage', params: {
            'p_uid': uid,
            'p_model': (data['model'] ?? aiCfg?['model'] ?? '').toString(),
            'p_tokens': 0, 'p_cost': 0,
          });
        } catch(_) {}
      }
      // Refresh status from server
      loadStatus();
    } catch (e) {
      if (!mounted) return;
      setState(() => sending = false);
      String msg = 'تعذر الاتصال بالمساعد الذكي. تحقق من الاتصال.';
      try {
        final msgStr = e.toString();
        if (msgStr.contains('daily_limit_reached')) msg = 'لقد وصلت للحد اليومي من الرسائل. اشترك في باقة أعلى أو حاول غداً.';
        else if (msgStr.contains('ai_disabled')) msg = 'نظام الذكاء الاصطناعي مغلق من الإدارة حالياً.';
        else if (msgStr.contains('ai_not_connected')) msg = 'لم يتم ربط مزود الذكاء الاصطناعي بعد.';
        else if (msgStr.length < 200) msg = msgStr;
      } catch (_) {}
      if (mounted) showMessage(context, msg, isError: true);
      // If limit reached, show upgrade
      if (msg.contains('الحد اليومي') || e.toString().contains('daily_limit')) {
        _showUpgradeDialog();
      }
    }
  }

  void _showUpgradeDialog() {
    // Show ALL active plans except free (tier 0), sorted by tier
    final paidPlans = plans.where((p) => (p['tier'] ?? 0) > 0 && p['is_active'] == true).toList()
      ..sort((a,b) => ((a['tier']??0) as num).compareTo((b['tier']??0) as num));
    final freePlan = plans.firstWhere((p) => (p['tier'] ?? 0) == 0, orElse: () => {});
    final curPlanColor = planName == 'free' ? Colors.green : LamhahColors.blue;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 16),
            const Icon(Icons.rocket_launch_rounded, size: 48, color: LamhahColors.gold),
            const SizedBox(height: 10),
            const Text('ترقية الباقة', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(
              freePlan.isNotEmpty ? 'باقتك الحالية: ${freePlan['name_ar']} ($dailyUsed/$dailyCap رسالة)' : 'لقد استنفذت رسائلك اليومية',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: paidPlans.length,
                itemBuilder: (c, i) {
                  final p = paidPlans[i];
                  final dc = ((p['daily_cap'] ?? 0) as num).toInt();
                  // Build dynamic features from actual plan data
                  final features = [
                    '${dc <= 0 ? '∞' : dc} رسالة يومياً',
                    if (dc >= 50) 'ردود أطول وأكثر تفصيلاً',
                    if (dc >= 100) 'جميع النماذج المتقدمة',
                    if (dc >= 200) 'تحليل المحتوى التعليمي',
                    if (dc >= 500) 'ميزات حصرية ودعم سريع',
                    'أولوية في وقت الرد',
                  ];
                  final color = _planColor(p['color']?.toString());
                  final icon = _planIcon(p['icon']?.toString());
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: color.withOpacity(0.3))),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(backgroundColor: color.withOpacity(0.15), child: Icon(icon, color: color, size: 22)),
                              const SizedBox(width: 10),
                              Expanded(child: Text(p['name_ar']?.toString() ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('${p['price_yer'] ?? p['price_usd'] ?? 0} ${p['currency'] == 'YER' ? 'ريال' : '\$'}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
                                  if (p['daily_cap'] != null && p['daily_cap'] > 0) Text('${p['daily_cap']} رسالة/يوم', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                                ],
                              ),
                            ],
                          ),
                          if ((p['description'] ?? '').toString().isNotEmpty) Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(p['description'].toString(), style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700)),
                          ),
                          if (features.isNotEmpty) Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Wrap(
                              spacing: 6, runSpacing: 4,
                              children: features.map<Widget>((f) => Chip(
                                label: Text(f.toString(), style: const TextStyle(fontSize: 10.5)),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                backgroundColor: color.withOpacity(0.08),
                                side: BorderSide(color: color.withOpacity(0.2)),
                              )).toList(),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 10)),
                              onPressed: () => _subscribe(p),
                              child: Text('اشترك الآن', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepRow(String num, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width:22,height:22,alignment:Alignment.center,decoration:BoxDecoration(color:LamhahColors.blue,borderRadius:BorderRadius.circular(11)),child:Text(num,style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.bold))),
        const SizedBox(width:8),
        Expanded(child: Text(text, style: TextStyle(fontSize:12.5, color:Colors.grey.shade800, height:1.5))),
      ]),
    );
  }

  void _showOrderSuccessDialog(String planName) {
    showDialog(context: context, barrierDismissible: false, builder: (c) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize:MainAxisSize.min, children:[
          Container(width:80,height:80,decoration:BoxDecoration(color:Colors.green.shade100,shape:BoxShape.circle),child:const Icon(Icons.check_circle_rounded, color:Colors.green, size:56)),
          const SizedBox(height:16),
          const Text('تم استلام طلبك بنجاح! 🎉', style: TextStyle(fontSize:20, fontWeight:FontWeight.bold), textAlign: TextAlign.center),
          const SizedBox(height:10),
          Text('باقتك: $planName\n\nتم استلام إيصال الدفع وسيتم مراجعته من الإدارة خلال 24 ساعة. سيتم تفعيل اشتراكك فوراً بعد التأكيد من صفحة طلباتي.', style: const TextStyle(fontSize:13.5, color:Colors.black54, height:1.7), textAlign: TextAlign.center),
          const SizedBox(height:20),
          SizedBox(width:double.infinity, child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical:12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () => Navigator.pop(c),
            child: const Text('حسناً', style: TextStyle(fontWeight:FontWeight.bold)),
          )),
        ]),
      ),
    ));
  }

  Color _planColor(String? c) {
    switch(c) {
      case 'green': return Colors.green;
      case 'amber': return Colors.amber.shade700;
      case 'purple': return Colors.purple;
      case 'red': return Colors.red;
      case 'blue':
      default: return LamhahColors.blue;
    }
  }

  IconData _planIcon(String? ic) {
    switch(ic) {
      case 'school': return Icons.school_rounded;
      case 'workspace_premium': return Icons.workspace_premium_rounded;
      case 'diamond': return Icons.diamond_rounded;
      case 'gift': return Icons.card_giftcard_rounded;
      default: return Icons.star_rounded;
    }
  }

  String _planLabel(String? slug) {
    switch(slug) {
      case 'free': return 'المجانية';
      case 'basic': return 'الأساسية';
      case 'pro': return 'المحترفين';
      case 'premium': return 'المميزة';
      case 'ultimate': return 'الاحترافية';
      default: return slug ?? 'المجانية';
    }
  }

  void _showMySubscriptions() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) {
      return _MySubscriptionsSheet(uid: uid, onUpgrade: () { Navigator.pop(ctx); _showUpgradeDialog(); });
    });
  }

  Future<void> _subscribe(Map<String, dynamic> plan) async {
    Navigator.pop(context);
    try {
      final payMethods = await supabase.from('payment_methods').select().eq('is_active', true).order('sort_order');
      if (!mounted) return;
      if (payMethods.isEmpty) {
        showMessage(context, 'لا توجد طرق دفع مفعلة حالياً. تواصل مع الإدارة.', isError: true);
        return;
      }
      // Show full payment screen
      int selectedMethod = -1;
      String? receiptUrl;
      bool uploadingReceipt = false;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
          return Container(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 20, right: 20, top: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width:40,height:4,decoration:BoxDecoration(color:Colors.grey.shade300,borderRadius:BorderRadius.circular(4)))),
                const SizedBox(height: 14),
                Text('الاشتراك في ${plan['name_ar']}', style: const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
                const SizedBox(height:6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    const Icon(Icons.info_outline, color:Colors.blue, size:20),
                    const SizedBox(width:8),
                    Expanded(child: Text('المبلغ المطلوب: ${plan['price_yer'] ?? plan['price_usd'] ?? 0} ${plan['currency']=='YER'?'ريال يمني':'دولار'}', style: const TextStyle(fontWeight:FontWeight.bold))),
                  ]),
                ),
                const SizedBox(height:14),
                const Text('اختر طريقة الدفع:', style: TextStyle(fontSize:15, fontWeight:FontWeight.w600)),
                const SizedBox(height:8),
                ...payMethods.asMap().entries.map((entry) {
                  final idx = entry.key; final pm = entry.value;
                  final isSel = selectedMethod == idx;
                  return Card(
                    margin: const EdgeInsets.only(bottom:8),
                    elevation: isSel ? 3 : 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: isSel ? LamhahColors.blue : Colors.grey.shade200, width: isSel?2:1)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setS(()=>selectedMethod=idx),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children:[
                          Icon(Icons.account_balance_wallet_rounded, color: isSel?LamhahColors.blue:Colors.grey),
                          const SizedBox(width:10),
                          Expanded(child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
                            Text(pm['name']?.toString() ?? 'طريقة دفع', style: TextStyle(fontWeight:FontWeight.bold, color:isSel?LamhahColors.blue:Colors.black87)),
                            const SizedBox(height:4),
                            Row(children:[
                              Text(pm['account_details']?.toString() ?? '', style: const TextStyle(fontSize:16,fontFamily:'monospace',fontWeight:FontWeight.w600)),
                              const SizedBox(width:6),
                              IconButton(
                                icon: const Icon(Icons.copy_rounded, size:18, color:LamhahColors.blue),
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: pm['account_details']?.toString() ?? ''));
                                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('✅ تم نسخ رقم الحساب'), duration: Duration(seconds:2), backgroundColor: Colors.green));
                                },
                                padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                              ),
                            ]),
                          ])),
                          if ((pm['instructions'] ?? '').toString().isNotEmpty) Tooltip(
                            message: pm['instructions'].toString(),
                            child: const Icon(Icons.help_outline, size:18, color:Colors.grey),
                          ),
                        ]),
                      ),
                    ),
                  );
                }),
                if (selectedMethod >= 0) ...[
                  const SizedBox(height:8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color:Colors.amber.shade50, borderRadius:BorderRadius.circular(10), border: Border.all(color:Colors.amber.shade200)),
                    child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
                      const Row(children:[Icon(Icons.receipt_long_rounded, color:Colors.amber, size:20), SizedBox(width:6), Text('خطوات الدفع:', style: TextStyle(fontWeight:FontWeight.bold))]),
                      const SizedBox(height:8),
                      _stepRow('1', 'انسخ رقم الحساب أعلاه بالضغط على أيقونة النسخ'),
                      _stepRow('2', 'حوّل ${plan['price_yer'] ?? plan['price_usd'] ?? 0} ${plan['currency']=='YER'?'ريال يمني':'دولار'} عبر ${payMethods[selectedMethod]['name']}'),
                      _stepRow('3', 'ارفع صورة/لقطة شاشة لإيصال الدفع أدناه'),
                      _stepRow('4', 'اضغط "تأكيد الطلب" — ستتم المراجعة والتفعيل خلال 24 ساعة'),
                      const SizedBox(height:12),
                      Center(
                        child: uploadingReceipt
                          ? const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())
                          : InkWell(
                              onTap: () async {
                                try {
                                  final result = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
                                  if (result == null || result.files.isEmpty || result.files.first.bytes == null) return;
                                  setS(() => uploadingReceipt = true);
                                  final file = result.files.first;
                                  final uid = supabase.auth.currentUser!.id;
                                  final ext = (file.extension ?? 'jpg').toLowerCase();
                                  final ts = DateTime.now().millisecondsSinceEpoch;
                                  final path = '$uid/ai_sub_$ts.$ext';
                                  final contentType = ext == 'png' ? 'image/png' : 'image/jpeg';
                                  await supabase.storage.from('payment-receipts').uploadBinary(path, file.bytes!, fileOptions: FileOptions(contentType: contentType));
                                  final url = supabase.storage.from('payment-receipts').getPublicUrl(path);
                                  setS(() { receiptUrl = url; uploadingReceipt = false; });
                                } catch(e) {
                                  setS(() => uploadingReceipt = false);
                                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
                                }
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical:16),
                                decoration: BoxDecoration(
                                  border:Border.all(color: receiptUrl!=null?Colors.green:Colors.amber.shade700, width: receiptUrl!=null?2:1.5),
                                  borderRadius: BorderRadius.circular(12),
                                  color: receiptUrl!=null ? Colors.green.shade50 : Colors.white,
                                ),
                                child: Column(children:[
                                  Icon(receiptUrl!=null?Icons.check_circle_rounded:Icons.add_photo_alternate_rounded, color: receiptUrl!=null?Colors.green:Colors.amber.shade800, size:40),
                                  const SizedBox(height:6),
                                  Text(receiptUrl!=null?'✅ تم رفع إيصال الدفع':'اضغط لرفع صورة إيصال الدفع', style: TextStyle(fontWeight:FontWeight.bold, fontSize:14, color: receiptUrl!=null?Colors.green.shade800:Colors.black87)),
                                  if (receiptUrl==null) Padding(padding:const EdgeInsets.only(top:4), child: Text('PNG, JPG - صورة واضحة لإشعار التحويل', style: TextStyle(fontSize:11, color:Colors.grey.shade600))),
                                ]),
                              ),
                            ),
                      ),
                    ]),
                  ),
                ],
                const SizedBox(height:14),
                SizedBox(width:double.infinity, child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical:14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), disabledBackgroundColor: Colors.grey.shade300),
                  onPressed: (selectedMethod < 0 || receiptUrl == null) ? null : () async {
                    final pm = payMethods[selectedMethod];
                    try {
                      await supabase.from('payment_orders').insert({
                        'order_type': 'ai_subscription',
                        'amount': plan['price_yer'] ?? plan['price_usd'] ?? 0,
                        'paid_amount': plan['price_yer'] ?? plan['price_usd'] ?? 0,
                        'currency': plan['currency'] ?? 'YER',
                        'paid_currency': plan['currency'] ?? 'YER',
                        'metadata': {'plan_slug': plan['slug'], 'plan_name': plan['name_ar'], 'daily_cap': plan['daily_cap']},
                        'payment_method_id': pm['id'],
                        'payment_method': pm['name']?.toString() ?? '',
                        'receipt_url': receiptUrl,
                        'status': 'pending',
                        'user_id': supabase.auth.currentUser!.id,
                      });
                      if (!mounted) return;
                      Navigator.pop(ctx);
                      _showOrderSuccessDialog(plan['name_ar'].toString());
                    } catch(e) {
                      showMessage(context, 'خطأ: $e', isError: true);
                    }
                  },
                  child: Text(receiptUrl==null ? 'ارفع الإيصال أولاً' : 'تأكيد الطلب وإرسال الإيصال', style: const TextStyle(fontWeight:FontWeight.bold, fontSize:15)),
                )),
                const SizedBox(height:10),
              ],
            ),
          );
        }),
      );
    } catch(e) {
      showMessage(context, 'خطأ: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool disabled = enabled != true || connected != true;
    return Scaffold(
      appBar: AppBar(
        title: const Text('مساعد لمحة الذكي'),
        actions: [
          IconButton(
            icon: const Icon(Icons.subscriptions_rounded),
            tooltip: 'اشتراكي وطلباتي',
            onPressed: _showMySubscriptions,
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'مسح المحادثة',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('مسح المحادثة'),
                  content: const Text('هل تريد مسح جميع الرسائل السابقة؟ لا يمكن التراجع عن هذا.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
                    TextButton(onPressed: () => Navigator.pop(c, true), style: TextButton.styleFrom(foregroundColor: Colors.red), child: const Text('مسح')),
                  ],
                ),
              );
              if (ok == true && _currentConversationId != null) {
                await _deleteConversation(_currentConversationId!);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_comment_rounded),
            tooltip: 'محادثة جديدة',
            onPressed: _newConversation,
          ),
          Builder(builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            tooltip: 'المحادثات السابقة',
            onPressed: () => Scaffold.of(context).openEndDrawer(),
          )),
        ],
      ),
      endDrawer: _buildConversationsDrawer(),
      body: Column(
        children: [
          if (disabled)
            Container(
              color: Colors.orange.shade50,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Colors.orange),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'المساعد الذكي غير متاح حالياً (لم يتم تفعيله أو ربطه بمزود خدمة بنجاح).',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: LamhahColors.softBlue,
              child: Row(
                children: [
                  const Icon(Icons.bolt_rounded, size: 18, color: LamhahColors.blue),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      loadingEntitlement
                        ? 'جاري تحميل الباقة...'
                        : 'الباقة: ${_planLabel(planName)} • رسائل اليوم: $dailyUsed / ${dailyCap <= 0 ? '∞' : dailyCap}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: LamhahColors.navy),
                    ),
                  ),
                  if (!loadingEntitlement && dailyCap > 0 && dailyUsed >= dailyCap)
                    TextButton.icon(
                      onPressed: _showUpgradeDialog,
                      icon: const Icon(Icons.upgrade_rounded, size: 16),
                      label: const Text('ترقية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      style: TextButton.styleFrom(foregroundColor: Colors.white, backgroundColor: LamhahColors.goldDeep, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), visualDensity: VisualDensity.compact),
                    )
                  else if (!loadingEntitlement && (planName ?? 'free') == 'free')
                    TextButton(
                      onPressed: _showUpgradeDialog,
                      child: const Text('ترقية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: LamhahColors.goldDeep)),
                    ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: scroll,
              padding: const EdgeInsets.all(12),
              itemCount: messages.length + (sending ? 1 : 0),
              itemBuilder: (context, i) {
                if (i == messages.length && sending) {
                  return const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                  );
                }
                final m = messages[i];
                final isUser = m['role'] == 'user';
                return Align(
                  alignment: isUser ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                  child: Container(
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isUser ? LamhahColors.navy : Colors.grey.shade100,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isUser ? 16 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 16),
                      ),
                    ),
                    child: isUser
                        ? Text(
                            m['content'].toString(),
                            style: const TextStyle(color: Colors.white, fontSize: 14.5, height: 1.6),
                          )
                        : MarkdownBody(
                            data: m['content'].toString(),
                            selectable: true,
                            styleSheet: MarkdownStyleSheet(
                              p: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 14.5, height: 1.7),
                              h1: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0A1F3D), height: 1.5),
                              h2: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0A1F3D), height: 1.5),
                              h3: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF123B70), height: 1.4),
                              strong: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF0A1F3D)),
                              em: const TextStyle(fontStyle: FontStyle.italic, color: Color(0xFF444444)),
                              listBullet: const TextStyle(color: Color(0xFF123B70), fontSize: 14),
                              code: TextStyle(backgroundColor: Colors.blue.shade50, color: const Color(0xFF123B70), fontSize: 13, fontFamily: 'monospace'),
                              codeblockDecoration: BoxDecoration(color: const Color(0xFFF5F7FA), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
                              blockquote: TextStyle(color: Colors.grey.shade700, fontStyle: FontStyle.italic, fontSize: 14),
                              blockquoteDecoration: BoxDecoration(border: const Border(left: BorderSide(color: Color(0xFF2475B9), width: 3)), color: Colors.blue.shade50, borderRadius: BorderRadius.circular(4)),
                            ),
                          ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.black12)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      enabled: !disabled && !sending,
                      maxLines: 4,
                      minLines: 1,
                      decoration: InputDecoration(
                        hintText: disabled ? 'المساعد غير متاح حالياً' : 'اسأل عن درس، مصطلح طبي، أو شرح حالة...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      ),
                      onSubmitted: (_) => send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: disabled ? Colors.grey : LamhahColors.navy,
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white),
                      onPressed: disabled || sending ? null : send,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationsDrawer() {
    return Drawer(
      child: SafeArea(child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: LamhahColors.navy,
            width: double.infinity,
            child: const Text('سجل المحادثات', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: LamhahColors.emerald),
                icon: const Icon(Icons.add_rounded),
                label: const Text('محادثة جديدة'),
                onPressed: () { Navigator.pop(context); _newConversation(); },
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(child: _loadingConversations
            ? const Center(child: CircularProgressIndicator())
            : _conversations.isEmpty
              ? const Center(child: Text('لا توجد محادثات سابقة', style: TextStyle(color: Colors.black54)))
              : ListView.separated(
                  itemCount: _conversations.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final c = _conversations[i];
                    final cid = c['id'].toString();
                    final isCurrent = cid == _currentConversationId;
                    final title = (c['title']?.toString() ?? 'محادثة').trim();
                    final date = c['updated_at']?.toString() ?? '';
                    return ListTile(
                      leading: Icon(isCurrent ? Icons.chat_bubble_rounded : Icons.chat_bubble_outline_rounded,
                                   color: isCurrent ? LamhahColors.emerald : Colors.black45),
                      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal)),
                      subtitle: date.length > 9 ? Text(date.substring(0, 10).replaceAll('-', '/'), style: const TextStyle(fontSize: 11)) : null,
                      selected: isCurrent,
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                        onPressed: () { Navigator.pop(context); _deleteConversation(cid); },
                      ),
                      onTap: () { Navigator.pop(context); _loadMessagesForConversation(cid); },
                    );
                  },
                ),
          ),
        ],
      )),
    );
  }
}

// ---------------- AI ADMIN PAGE ----------------

class AiAdminPage extends StatefulWidget {
  final bool embedded;
  const AiAdminPage({super.key, this.embedded = false});

  @override
  State<AiAdminPage> createState() => _AiAdminPageState();
}

class _AiAdminPageState extends State<AiAdminPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final tabs = const [
      Tab(icon: Icon(Icons.settings_rounded), text: 'الإعدادات'),
      Tab(icon: Icon(Icons.api_rounded), text: 'الاتصال'),
      Tab(icon: Icon(Icons.subscriptions_rounded), text: 'الباقات'),
      Tab(icon: Icon(Icons.analytics_outlined), text: 'السجل والإحصائيات'),
    ];
    final children = const [
      _AiSettingsTab(),
      _AiConnectionTab(),
      _AiPlansTab(),
      _AiUsageTab(),
    ];
    if (widget.embedded) {
      return Column(children: [
        Material(
          color: Theme.of(context).appBarTheme.backgroundColor ?? LamhahColors.navy,
          child: TabBar(controller: _tab, isScrollable: true, tabs: tabs),
        ),
        Expanded(child: TabBarView(controller: _tab, children: children)),
      ]);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة الذكاء الاصطناعي'),
        bottom: TabBar(controller: _tab, isScrollable: true, tabs: tabs),
      ),
      body: TabBarView(controller: _tab, children: children),
    );
  }
}

class _AiSettingsTab extends StatefulWidget {
  const _AiSettingsTab();
  @override
  State<_AiSettingsTab> createState() => _AiSettingsTabState();
}

class _AiSettingsTabState extends State<_AiSettingsTab> {
  bool loading = true;
  bool saving = false;
  final sysPromptCtrl = TextEditingController();
  final dailyFreeCtrl = TextEditingController();
  double temp = 0.3;
  int maxTokens = 800;

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { sysPromptCtrl.dispose(); dailyFreeCtrl.dispose(); super.dispose(); }

  Future<void> load() async {
    try {
      final r = await supabase.from('platform_settings')
          .select(PlatformConfig.safeSettingsColumns)
          .eq('id', 1).maybeSingle();
      if (r == null || !mounted) { if (mounted) setState(() => loading = false); return; }
      setState(() {
        sysPromptCtrl.text = (r['ai_system_prompt'] ?? '').toString();
        dailyFreeCtrl.text = ((r['ai_daily_free_messages'] ?? 10) as num).toString();
        temp = ((r['ai_temperature'] ?? 0.3) as num).toDouble();
        maxTokens = ((r['ai_max_tokens'] ?? 800) as num).toInt();
        loading = false;
      });
    } catch (e) {
      if (mounted) { setState(() => loading = false); showMessage(context, 'تعذر تحميل إعدادات الذكاء الاصطناعي', isError: true); }
    }
  }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      await supabase.from('platform_settings').update({
        'ai_temperature': temp,
        'ai_max_tokens': maxTokens,
        'ai_daily_free_messages': int.tryParse(dailyFreeCtrl.text.trim()) ?? 10,
        'ai_system_prompt': sysPromptCtrl.text.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', 1);
      if (!mounted) return;
      showMessage(context, 'تم حفظ إعدادات الذكاء الاصطناعي ✓');
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Colors.green.shade50, Colors.teal.shade50]),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.auto_fix_high_rounded, color: Colors.green.shade700, size: 22),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('إعدادات ذكية — النظام يتعرف على المزود تلقائياً',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1B5E20))),
                        const SizedBox(height: 4),
                        const Text(
                          'لا تحتاج لتحديد المزود أو اسم النموذج. فقط الصق المفتاح في تبويب "الاتصال" وسيكتشف النظام كل شيء تلقائياً.',
                          style: TextStyle(fontSize: 11, color: Color(0xFF2E7D32), height: 1.5),
                        ),
                      ])),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  TextField(controller: dailyFreeCtrl, keyboardType: TextInputType.number,
                      decoration: appInput('عدد الرسائل المجانية اليومية للمستخدمين', Icons.free_cancellation_rounded)),
                  const SizedBox(height: 14),
                  Text('درجة الإبداع (Temperature): ${temp.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('0 = إجابات دقيقة ومحددة، 1.5 = إجابات إبداعية ومتنوعة', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                  Slider(value: temp, min: 0, max: 1.5, divisions: 30,
                      label: temp.toStringAsFixed(2), onChanged: (v) => setState(() => temp = v)),
                  const SizedBox(height: 8),
                  Text('الحد الأقصى لطول الرد (tokens): $maxTokens', style: const TextStyle(fontWeight: FontWeight.w600)),
                  Slider(value: maxTokens.toDouble(), min: 100, max: 4000, divisions: 39,
                      label: '$maxTokens', onChanged: (v) => setState(() => maxTokens = v.round())),
                  const SizedBox(height: 12),
                  TextField(controller: sysPromptCtrl, maxLines: 5,
                      decoration: appInput('System Prompt (تعليمات المساعد الشخصي)', Icons.psychology_alt_rounded)),
                  const SizedBox(height: 20),
                  SizedBox(height: 48, child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
                    onPressed: saving ? null : save,
                    child: Text(saving ? 'جاري الحفظ...' : 'حفظ الإعدادات'),
                  )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AiConnectionTab extends StatefulWidget {
  const _AiConnectionTab();
  @override
  State<_AiConnectionTab> createState() => _AiConnectionTabState();
}

class _AiConnectionTabState extends State<_AiConnectionTab> {
  bool loading = true;
  bool testing = false;
  bool connected = false;
  String maskedKey = '';
  String lastTest = '';
  String lastError = '';
  String model = '';
  String provider = '';
  final keyCtrl = TextEditingController();
  bool aiEnabled = false;

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { keyCtrl.dispose(); super.dispose(); }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final ps = await supabase.from('platform_settings')
          .select(PlatformConfig.safeSettingsColumns)
          .eq('id', 1).maybeSingle();
      final tog = await supabase.from('system_toggles').select('is_enabled').eq('key', 'ai_enabled').maybeSingle();
      if (!mounted) return;
      setState(() {
        connected = ps?['ai_connected'] == true;
        maskedKey = (ps?['ai_key_masked'] ?? '').toString();
        lastTest = (ps?['ai_last_test_at'] ?? '').toString();
        lastError = (ps?['ai_last_error'] ?? '').toString();
        model = (ps?['ai_model'] ?? '').toString();
        provider = (ps?['ai_provider'] ?? 'xai').toString();
        aiEnabled = tog?['is_enabled'] == true;
        loading = false;
      });
    } catch (e) {
      if (mounted) { setState(() => loading = false); showMessage(context, 'تعذر تحميل حالة الاتصال', isError: true); }
    }
  }

  Future<void> saveKeyAndTest() async {
    final newKey = keyCtrl.text.trim();
    if (newKey.isEmpty) { showMessage(context, 'أدخل مفتاح API', isError: true); return; }
    setState(() => testing = true);
    try {
      // Step 1: Universal auto-detect via v22 edge function
      final data = await invokeEdgeFunction('ai-test-connection', body: {
        'api_key': newKey,
      });
      final ok = data['success'] == true;
      final providerId = (data['provider'] ?? '').toString();
      final providerName = (data['providerName'] ?? providerId).toString();
      final detectedModel = (data['model'] ?? '').toString();
      final baseUrl = (data['baseUrl'] ?? '').toString();
      final fmt = (data['format'] ?? 'openai').toString();
      final message = (data['message'] ?? data['error'] ?? '').toString();
      final errors = data['errors'];
      if (!mounted) return;
      // Step 2: Save result to DB via RPC
      if (ok) {
        try {
          await supabase.rpc('admin_set_ai_status', params: {
            'p_api_key': newKey,
            'p_connected': true,
            'p_provider': providerId,
            'p_model': detectedModel,
            'p_base_url': baseUrl,
            'p_format': fmt,
            'p_last_error': '',
          });
        } catch (dbErr) {
          await supabase.from('platform_settings').update({
            'ai_api_key': newKey,
            'ai_connected': true,
            'ai_provider': providerId,
            'ai_model': detectedModel,
            'ai_base_url': baseUrl,
            'ai_last_error': '',
            'ai_key_masked': newKey.length > 12 ? (newKey.substring(0, 8) + '...' + newKey.substring(newKey.length - 4)) : newKey,
            'ai_last_test_at': DateTime.now().toUtc().toIso8601String(),
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }).eq('id', 1);
        }
        showMessage(context, '✅ تم الاتصال بنجاح!\nالمزود: $providerName\nالنموذج: $detectedModel');
        keyCtrl.clear();
        await _toggleSystem('ai_enabled', true);
        await load();
      } else {
        String errMsg = message;
        if (errors is List && errors.isNotEmpty) {
          errMsg = (errors as List).map((e) => '• ${e['provider']}: ${e['error']}').join('\n');
        }
        showMessage(context, '❌ فشل الاتصال:\n$errMsg\n\nتأكد من لصق المفتاح كاملاً وصحيحاً من صفحة المزود.', isError: true);
        await load();
      }
    } catch (e) {
      String msg = e.toString();
      try {
        final dynamic err = e;
        if (err is FunctionException) {
          final det = err.details;
          msg = '${err.status ?? ''} ${err.reasonPhrase ?? ''}: ${det?.toString() ?? err.toString()}';
        }
      } catch (_) {}
      if (mounted) showMessage(context, 'تعذر الاتصال: $msg', isError: true);
    } finally {
      if (mounted) setState(() => testing = false);
    }
  }

  Future<void> testConnection() async {
    setState(() => testing = true);
    try {
      var curKey = keyCtrl.text.trim();
      final testedNewKey = curKey.isNotEmpty;
      Map<String, dynamic>? s;
      if (curKey.isEmpty) {
        s = await supabase.from('platform_settings')
            .select('ai_api_key, ai_model')
            .eq('id', 1).maybeSingle();
        curKey = (s?['ai_api_key'] ?? '').toString();
      }
      if (curKey.isEmpty) {
        if (mounted) showMessage(context, 'لا يوجد مفتاح محفوظ. الصق المفتاح أولاً.', isError: true);
        setState(() => testing = false);
        return;
      }
      final data = await invokeEdgeFunction('ai-test-connection', body: {'api_key': curKey});
      final ok = data['success'] == true;
      if (!mounted) return;
      final providerId = (data['provider'] ?? '').toString();
      final providerName = (data['providerName'] ?? providerId).toString();
      final detectedModel = (data['model'] ?? '').toString();
      final baseUrl = (data['baseUrl'] ?? '').toString();
      final fmt = (data['format'] ?? 'openai').toString();
      final message = (data['message'] ?? data['error'] ?? '').toString();
      try {
        await supabase.rpc('admin_set_ai_status', params: {
          'p_api_key': testedNewKey ? curKey : null,
          'p_connected': ok,
          'p_provider': ok ? providerId : null,
          'p_model': ok ? detectedModel : null,
          'p_base_url': ok ? baseUrl : null,
          'p_format': ok ? fmt : null,
          'p_last_error': ok ? '' : message,
        });
      } catch (_) {
        final updates = <String, dynamic>{
          'ai_connected': ok,
          'ai_last_error': ok ? '' : message,
          'ai_last_test_at': DateTime.now().toUtc().toIso8601String(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        };
        if (ok && testedNewKey) {
          updates['ai_api_key'] = curKey;
          updates['ai_provider'] = providerId;
          updates['ai_model'] = detectedModel;
          updates['ai_base_url'] = baseUrl;
        }
        await supabase.from('platform_settings').update(updates).eq('id', 1);
      }
      if (ok) {
        showMessage(context, '✅ تم الاتصال بنجاح!\nالمزود: $providerName\nالنموذج: $detectedModel');
        await load();
        await _toggleSystem('ai_enabled', true);
      } else {
        showMessage(context, 'فشل الاتصال: $message', isError: true);
        await load();
      }
    } catch (e) {
      String msg = e.toString();
      try {
        final dynamic err = e;
        if (err is FunctionException) {
          final det = err.details;
          msg = '${err.status ?? ''} ${err.reasonPhrase ?? ''}: ${det?.toString() ?? err.toString()}';
        }
      } catch (_) {}
      if (mounted) showMessage(context, 'فشل اختبار الاتصال: $msg', isError: true);
    } finally {
      if (mounted) setState(() => testing = false);
    }
  }

  Future<void> _toggleSystem(String key, bool value) async {
    await supabase.from('system_toggles').update({'is_enabled': value}).eq('key', key);
    await PlatformConfig.instance.refresh();
    setState(() => aiEnabled = value);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(connected ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                              color: connected ? Colors.green : Colors.red, size: 30),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(connected ? 'متصل بنجاح' : 'غير متصل',
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: connected ? Colors.green : Colors.red)),
                                const SizedBox(height: 2),
                                Text(connected ? 'المزود: $provider • النموذج: $model' : 'لم يتم اختبار الاتصال بنجاح بعد',
                                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (maskedKey.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
                          child: Row(children: [
                            const Icon(Icons.key_rounded, size: 18, color: Colors.black54),
                            const SizedBox(width: 8),
                            Text('المفتاح الحالي: $maskedKey', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                          ]),
                        ),
                      ],
                      if (lastError.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('آخر خطأ: $lastError', style: const TextStyle(color: Colors.red, fontSize: 11.5)),
                      ],
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.purple.shade50, Colors.indigo.shade50],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.purple.shade200),
                        ),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Icon(Icons.auto_awesome_rounded, color: Colors.purple.shade700, size: 22),
                          const SizedBox(width: 10),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('🚀 الصق أي مفتاح والذكاء يعمل فوراً — كشف شامل',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF4A148C))),
                            const SizedBox(height: 6),
                            const Text('🆓 OrcaRouter (مجاناً - جميع المزودين): orcarouter.ai (يبدأ بـ sk-orca-)', style: TextStyle(fontSize: 11, color: Color(0xFF4A148C), height: 1.5)),
                            const Text('🆓 OpenRouter (مئات النماذج): openrouter.ai (يبدأ بـ sk-or-v1-)', style: TextStyle(fontSize: 11, color: Color(0xFF4A148C), height: 1.5)),
                            const Text('🆓 Groq (الأسرع): console.groq.com (يبدأ بـ gsk_)', style: TextStyle(fontSize: 11, color: Color(0xFF4A148C), height: 1.5)),
                            const Text('🆓 Google Gemini: aistudio.google.com/apikey (يبدأ بـ AIza/AQ.)', style: TextStyle(fontSize: 11, color: Color(0xFF4A148C), height: 1.5)),
                            const Text('🔄 يدعم أيضاً: OpenAI, DeepSeek, Fireworks, Perplexity, Together, Qwen, xAI', style: TextStyle(fontSize: 10.5, color: Color(0xFF6A1B9A), height: 1.5)),
                            const SizedBox(height: 4),
                            Text('النظام يكتشف المزود تلقائياً من المفتاح ويجرب النماذج المجانية.',
                                style: TextStyle(fontSize: 10.5, color: Colors.purple.shade900, fontStyle: FontStyle.italic)),
                          ])),
                        ]),
                      ),
                      TextField(controller: keyCtrl, obscureText: false,
                          decoration: appInput('مفتاح AI (أي مزود — الصق هنا مباشرة)', Icons.vpn_key_rounded)),
                      Padding(
                        padding: const EdgeInsets.only(top: 4, right: 4),
                        child: Text(
                          'الصق المفتاح كاملاً ولا تعدل شيئاً — النظام يكتشف المزود تلقائياً.',
                          style: TextStyle(fontSize: 11, color: LamhahColors.navy.withOpacity(0.6)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: testing ? null : saveKeyAndTest,
                              icon: const Icon(Icons.save_rounded),
                              label: const Text('حفظ المفتاح'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(backgroundColor: connected ? Colors.green.shade700 : LamhahColors.navy),
                              onPressed: testing ? null : testConnection,
                              icon: const Icon(Icons.network_check_rounded),
                              label: Text(testing ? 'جاري الاختبار...' : 'اختبار الاتصال'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: SwitchListTile(
                  title: const Text('تفعيل الذكاء الاصطناعي للمستخدمين', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(connected
                      ? 'النظام متصل وجاهز للاستخدام'
                      : 'يجب نجاح اختبار الاتصال أولاً', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  value: aiEnabled,
                  onChanged: connected ? (v) => _toggleSystem('ai_enabled', v) : null,
                ),
              ),
              Card(
                child: SwitchListTile(
                  title: const Text('تفعيل باقات الاشتراك المدفوعة', style: TextStyle(fontWeight: FontWeight.bold)),
                  value: PlatformConfig.instance.isSystemEnabled('ai_subscriptions_enabled'),
                  onChanged: connected ? (v) => _toggleSystem('ai_subscriptions_enabled', v) : null,
                  subtitle: const Text('السماح بالاشتراك في باقات مدفوعة لحدود رسائل أعلى', style: TextStyle(fontSize: 12, color: Colors.black54)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiPlansTab extends StatefulWidget {
  const _AiPlansTab();
  @override
  State<_AiPlansTab> createState() => _AiPlansTabState();
}

class _AiPlansTabState extends State<_AiPlansTab> {
  bool loading = true;
  List<Map<String, dynamic>> plans = [];
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() => loading = true);
    final rows = await supabase.from('ai_subscription_plans').select('*').order('sort_order');
    if (!mounted) return;
    setState(() { plans = List<Map<String, dynamic>>.from(rows); loading = false; });
  }

  Color _planColor(String? c) {
    switch(c) { case 'green': return Colors.green; case 'amber': return Colors.amber.shade700; case 'purple': return Colors.purple; case 'red': return Colors.red; default: return LamhahColors.blue; }
  }

  IconData _planIcon(String? ic) {
    switch(ic) { case 'school': return Icons.school_rounded; case 'workspace_premium': return Icons.workspace_premium_rounded; case 'diamond': return Icons.diamond_rounded; case 'gift': return Icons.card_giftcard_rounded; default: return Icons.star_rounded; }
  }

  Future<void> toggleActive(Map<String, dynamic> p) async {
    await supabase.from('ai_subscription_plans').update({'is_active': !(p['is_active'] == true)}).eq('id', p['id'].toString());
    load();
  }

  Future<void> deletePlan(Map<String, dynamic> p) async {
    if ((p['tier'] ?? 0) == 0) { showMessage(context, 'لا يمكن حذف الباقة المجانية.', isError: true); return; }
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('حذف الباقة'),
      content: Text('هل أنت متأكد من حذف باقة "${p['name_ar']}"؟'),
      actions: [TextButton(onPressed: ()=>Navigator.pop(c,false), child: const Text('إلغاء')), TextButton(onPressed: ()=>Navigator.pop(c,true), style: TextButton.styleFrom(foregroundColor: Colors.red), child: const Text('حذف'))],
    ));
    if (ok==true) { await supabase.from('ai_subscription_plans').delete().eq('id', p['id'].toString()); load(); }
  }

  void showPlanEditor([Map<String, dynamic>? existing]) {
    final nameAr = TextEditingController(text: existing?['name_ar']?.toString() ?? '');
    final nameEn = TextEditingController(text: existing?['name_en']?.toString() ?? '');
    final desc = TextEditingController(text: existing?['description']?.toString() ?? '');
    final priceYer = TextEditingController(text: (existing?['price_yer'] ?? 0).toString());
    final priceUsd = TextEditingController(text: (existing?['price_usd'] ?? 0).toString());
    final dailyCap = TextEditingController(text: ((existing?['daily_cap'] ?? 10) as num).toInt().toString());
    final monthlyMsg = TextEditingController(text: ((existing?['monthly_messages'] ?? 0) as num).toInt().toString());
    final tier = ((existing?['tier'] ?? 1) as num).toInt();
    final sortOrder = ((existing?['sort_order'] ?? plans.length) as num).toInt();
    String slug = existing?['slug']?.toString() ?? '';
    bool isActive = existing?['is_active'] == true;
    String color = existing?['color']?.toString() ?? 'blue';
    String icon = existing?['icon']?.toString() ?? 'star';
    String currency = existing?['currency']?.toString() ?? 'YER';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 20, right: 20, top: 20),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width:40,height:4,decoration: BoxDecoration(color:Colors.grey.shade300,borderRadius:BorderRadius.circular(4)))),
                const SizedBox(height: 16),
                Text(existing==null ? 'إضافة باقة جديدة' : 'تعديل الباقة', style: const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
                const SizedBox(height: 16),
                TextFormField(controller: nameAr, decoration: const InputDecoration(labelText: 'اسم الباقة بالعربية*', border: OutlineInputBorder()), validator: (v)=>v==null||v.isEmpty?'مطلوب':null),
                const SizedBox(height: 10),
                TextFormField(controller: desc, decoration: const InputDecoration(labelText: 'وصف الباقة', border: OutlineInputBorder()), maxLines: 2),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: TextFormField(controller: priceYer, decoration: const InputDecoration(labelText:'السعر بالريال اليمني', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
                  const SizedBox(width:8),
                  Expanded(child: TextFormField(controller: dailyCap, decoration: const InputDecoration(labelText:'الحد اليومي', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: TextFormField(controller: monthlyMsg, decoration: const InputDecoration(labelText:'الرسائل الشهرية (0=غير محدود)', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
                  const SizedBox(width:8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: color,
                      decoration: const InputDecoration(labelText:'اللون', border: OutlineInputBorder()),
                      items: const [DropdownMenuItem(value:'green',child:Text('أخضر')),DropdownMenuItem(value:'blue',child:Text('أزرق')),DropdownMenuItem(value:'amber',child:Text('ذهبي')),DropdownMenuItem(value:'purple',child:Text('بنفسجي')),DropdownMenuItem(value:'red',child:Text('أحمر'))],
                      onChanged: (v)=>setS(()=>color=v??'blue'),
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: SwitchListTile(value: isActive, onChanged: (v)=>setS(()=>isActive=v), title: const Text('مفعلة'), contentPadding: EdgeInsets.zero)),
                ]),
                const SizedBox(height: 16),
                SizedBox(width:double.infinity, child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical:12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    if (existing == null) slug = nameAr.text.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'),'_');
                    final data = {
                      'name_ar': nameAr.text.trim(),
                      'name_en': nameEn.text.trim().isEmpty ? nameAr.text.trim() : nameEn.text.trim(),
                      'description': desc.text.trim(),
                      'price_yer': int.tryParse(priceYer.text) ?? 0,
                      'price_usd': double.tryParse(priceUsd.text) ?? 0,
                      'daily_cap': int.tryParse(dailyCap.text) ?? 10,
                      'monthly_messages': int.tryParse(monthlyMsg.text) ?? 0,
                      'currency': 'YER',
                      'color': color,
                      'icon': icon,
                      'is_active': isActive,
                      'tier': tier,
                      'sort_order': sortOrder,
                      'features': existing?['features'] ?? jsonEncode([]),
                      'allowed_models': existing?['allowed_models'] ?? jsonEncode(['gemini-2.0-flash']),
                      'updated_at': DateTime.now().toUtc().toIso8601String(),
                    };
                    try {
                      if (existing == null) {
                        data['slug'] = slug;
                        data['is_default'] = false;
                        await supabase.from('ai_subscription_plans').insert(data);
                      } else {
                        await supabase.from('ai_subscription_plans').update(data).eq('id', existing['id'].toString());
                      }
                      if (!mounted) return;
                      Navigator.pop(ctx);
                      load();
                      showMessage(context, existing==null ? 'تمت إضافة الباقة بنجاح' : 'تم تحديث الباقة');
                    } catch(e) {
                      showMessage(context, 'خطأ: $e', isError: true);
                    }
                  },
                  child: Text(existing==null ? 'إضافة الباقة' : 'حفظ التغييرات', style: const TextStyle(fontWeight:FontWeight.bold)),
                )),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showPlanEditor(),
        icon: const Icon(Icons.add),
        label: const Text('إضافة باقة'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(onRefresh: load, child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.blue.shade50,borderRadius:BorderRadius.circular(10)),child:const Row(children:[Icon(Icons.info_outline,color:Colors.blue,size:20),SizedBox(width:8),Expanded(child:Text('اضغط على الباقة لتعديلها، أو استخدم زر التفعيل. الباقة المجانية لا يمكن حذفها.',style:TextStyle(fontSize:12)))] )),
          const SizedBox(height: 12),
          ...plans.map((p) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: _planColor(p['color']?.toString()).withOpacity(0.3))),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => showPlanEditor(p),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(backgroundColor: _planColor(p['color']?.toString()).withOpacity(0.15), child: Icon(_planIcon(p['icon']?.toString()), color:_planColor(p['color']?.toString()), size:22)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
                      Row(children: [
                        Text(p['name_ar'].toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(width:6),
                        if (p['is_default'] == true) Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:1),decoration:BoxDecoration(color:Colors.amber.shade100,borderRadius:BorderRadius.circular(4)),child:const Text('افتراضي',style:TextStyle(fontSize:9,color:Colors.brown))),
                      ]),
                      if ((p['description'] ?? '').toString().isNotEmpty) Text(p['description'].toString(), style: TextStyle(fontSize:11.5, color:Colors.grey.shade700), maxLines:2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height:4),
                      Wrap(spacing: 8, children: [
                        Text('💰 ${p['price_yer'] ?? p['price_usd'] ?? 0} ${p['currency']=='YER'?'ريال':'\$'}', style: TextStyle(fontSize:12, fontWeight:FontWeight.w600, color:_planColor(p['color']?.toString()))),
                        Text('📩 ${(p['daily_cap'] as num).toInt() <= 0 ? '∞' : p['daily_cap']}/يوم', style: const TextStyle(fontSize:11.5, color:Colors.black54)),
                        if ((p['monthly_messages'] as num).toInt() > 0) Text('📊 ${p['monthly_messages']}/شهر', style: const TextStyle(fontSize:11.5, color:Colors.black54)),
                      ]),
                    ])),
                    Switch(value: p['is_active']==true, onChanged: (_)=>toggleActive(p)),
                    if ((p['tier'] ?? 0) > 0) IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red, size:20), onPressed: ()=>deletePlan(p), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                  ],
                ),
              ),
            ),
          )),
          const SizedBox(height: 80),
        ],
      )),
    );
  }
}

class _AiUsageTab extends StatefulWidget {
  const _AiUsageTab();
  @override
  State<_AiUsageTab> createState() => _AiUsageTabState();
}

class _AiUsageTabState extends State<_AiUsageTab> {
  bool loading = true;
  List<Map<String, dynamic>> logs = [];
  int totalToday = 0;
  int totalTokens = 0;
  double totalCost = 0;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final rows = await supabase.from('ai_usage_log').select('*').order('requested_at', ascending: false).limit(200);
      final list = List<Map<String, dynamic>>.from(rows);
      final today = DateTime.now().toUtc();
      final todayKey = DateTime(today.year, today.month, today.day);
      int tt = 0, tk = 0; double tc = 0;
      for (final l in list) {
        final d = DateTime.tryParse(l['requested_at'].toString())?.toUtc();
        if (d != null && DateTime(d.year, d.month, d.day) == todayKey && l['success'] == true) tt++;
        tk += ((l['total_tokens'] ?? 0) as num).toInt();
        tc += ((l['estimated_cost_usd'] ?? 0) as num).toDouble();
      }
      if (!mounted) return;
      setState(() { logs = list; totalToday = tt; totalTokens = tk; totalCost = tc; loading = false; });
    } catch (_) { if (mounted) setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return pageLoading();
    return RefreshIndicator(onRefresh: load, child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children: [
          Expanded(child: _stat('رسائل اليوم', '$totalToday', Icons.today_rounded)),
          const SizedBox(width: 10),
          Expanded(child: _stat('إجمالي Tokens', PlatformConfig.instance.formatNumberSmart(totalTokens), Icons.numbers_rounded)),
          const SizedBox(width: 10),
          Expanded(child: _stat('تكلفة تقريبية', '\$${totalCost.toStringAsFixed(4)}', Icons.attach_money_rounded)),
        ]),
        const SizedBox(height: 16),
        const Text('آخر الاستخدامات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
        const SizedBox(height: 10),
        if (logs.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا يوجد سجل بعد.')))),
        ...logs.take(50).map((l) => Card(
          margin: const EdgeInsets.only(bottom: 6),
          child: ListTile(
            leading: Icon(l['success'] == true ? Icons.check_circle : Icons.error, color: l['success'] == true ? Colors.green : Colors.red, size: 20),
            title: Text('${l['model']} • ${l['total_tokens']} tokens', style: const TextStyle(fontSize: 13)),
            subtitle: Text(formatDateAr(l['requested_at']), style: const TextStyle(fontSize: 11)),
            trailing: Text('\$${((l['estimated_cost_usd'] ?? 0) as num).toStringAsFixed(4)}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ),
        )),
      ],
    ));
  }

  Widget _stat(String label, String value, IconData icon) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(children: [
        Icon(icon, color: LamhahColors.navy),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
      ]),
    ),
  );
}

// ======================================================
// MY SUBSCRIPTIONS SHEET — status + order history
// ======================================================
class _MySubscriptionsSheet extends StatefulWidget {
  final String uid;
  final VoidCallback onUpgrade;
  const _MySubscriptionsSheet({required this.uid, required this.onUpgrade});

  @override
  State<_MySubscriptionsSheet> createState() => _MySubscriptionsSheetState();
}

class _MySubscriptionsSheetState extends State<_MySubscriptionsSheet> {
  bool loading = true;
  Map<String, dynamic>? subscription;
  List<Map<String, dynamic>> orders = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final subList = await supabase.from('ai_subscriptions')
        .select('*, ai_subscription_plans(slug,name_ar)')
        .eq('user_id', widget.uid)
        .order('created_at', ascending: false)
        .limit(10);
      Map<String,dynamic>? active;
      if (subList is List && subList.isNotEmpty) {
        // prefer active first, else latest
        for (final s in subList) {
          if (s['status']=='active') { active = Map<String,dynamic>.from(s); break; }
        }
        active ??= Map<String,dynamic>.from(subList.first);
      }
      final ords = await supabase.from('payment_orders').select('*').eq('user_id', widget.uid).eq('order_type', 'ai_subscription').order('created_at', ascending: false).limit(20);
      if (!mounted) return;
      setState(() {
        subscription = active;
        orders = List<Map<String,dynamic>>.from(ords);
        loading = false;
      });
    } catch(e) {
      if (mounted) setState(() => loading = false);
    }
  }

  String _fmtDate(String? s) {
    if (s==null) return '-';
    final d = DateTime.tryParse(s)?.toLocal();
    if (d==null) return s;
    return '${d.year}/${d.month.toString().padLeft(2,'0')}/${d.day.toString().padLeft(2,'0')}';
  }

  Color _statusColor(String status) {
    switch(status) {
      case 'active': return Colors.green.shade700;
      case 'paid': return Colors.green.shade600;
      case 'pending':
      case 'under_review': return Colors.orange.shade700;
      case 'rejected': return Colors.red.shade700;
      case 'expired': return Colors.grey;
      default: return Colors.blueGrey;
    }
  }

  String _statusText(String status) {
    switch(status) {
      case 'active': return 'نشط';
      case 'paid': return 'مفعل';
      case 'pending': return 'قيد المراجعة';
      case 'under_review': return 'قيد المراجعة';
      case 'rejected': return 'مرفوض';
      case 'expired': return 'منتهي';
      default: return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sub = subscription;
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 12),
          const Padding(padding: EdgeInsets.symmetric(horizontal:20), child: Row(children: [
            Icon(Icons.subscriptions_rounded, color: LamhahColors.goldDeep, size:28),
            SizedBox(width:10),
            Text('اشتراكي وطلباتي', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: LamhahColors.navy)),
          ])),
          const Divider(height: 24),
          Expanded(child: loading ? const Center(child: CircularProgressIndicator()) :
            RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: [
              // Current subscription card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: sub!=null && sub['status']=='active'
                    ? [const Color(0xFF1a2942), LamhahColors.blue, LamhahColors.goldDeep]
                    : [LamhahColors.navy, LamhahColors.blue]),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(sub!=null && sub['status']=='active' ? Icons.verified_rounded : Icons.loyalty_rounded, color: Colors.white, size: 28),
                    const SizedBox(width: 10),
                    Text(sub!=null && sub['status']=='active' ? 'الاشتراك نشط' : 'لا يوجد اشتراك نشط', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 12),
                  if (sub!=null) ...[
                    Builder(builder: (_){
                      final planData = sub!['ai_subscription_plans'];
                      final planName = (planData is Map ? planData['name_ar'] : null)?.toString() ?? 'باقة';
                      return Text('الباقة: $planName', style: const TextStyle(color: Colors.white, fontSize: 14));
                    }),
                    const SizedBox(height: 4),
                    Text('ينتهي في: ${_fmtDate(sub!['expires_at']?.toString())}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ] else const Text('اختر باقة للاستمتاع بتجربة ذكاء اصطناعي بلا حدود.', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 14),
                  if (sub==null || sub['status']!='active')
                    FilledButton.icon(onPressed: widget.onUpgrade, icon: const Icon(Icons.upgrade_rounded), label: const Text('ترقية الباقة'), style: FilledButton.styleFrom(backgroundColor: LamhahColors.goldDeep, foregroundColor: Colors.white)),
                ]),
              ),
              const SizedBox(height: 20),
              const Padding(padding: EdgeInsets.symmetric(horizontal:4), child: Text('سجل الطلبات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: LamhahColors.navy))),
              const SizedBox(height: 10),
              if (orders.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد طلبات سابقة.')))),
              ...orders.map((o){
                final meta = (o['metadata'] is Map) ? o['metadata'] as Map : {};
                final status = o['status']?.toString() ?? 'pending';
                final amount = o['paid_amount'] ?? o['amount'] ?? '';
                final curr = o['paid_currency'] ?? o['currency'] ?? 'YER';
                final receipt = (o['receipt_url'] ?? '').toString();
                final rejectReason = o['rejection_reason']?.toString() ?? '';
                return Card(
                  margin: const EdgeInsets.only(bottom:10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(Icons.smart_toy_rounded, color: _statusColor(status), size: 20),
                      const SizedBox(width:8),
                      Expanded(child: Text('باقة: ${meta['plan_name'] ?? meta['plan_slug'] ?? '-'}', style: const TextStyle(fontWeight: FontWeight.bold))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal:10, vertical:4),
                        decoration: BoxDecoration(color: _statusColor(status).withValues(alpha:0.12), borderRadius: BorderRadius.circular(20)),
                        child: Text(_statusText(status), style: TextStyle(color: _statusColor(status), fontSize:11, fontWeight: FontWeight.bold)),
                      ),
                    ]),
                    const SizedBox(height:6),
                    Text('المبلغ: $amount $curr', style: const TextStyle(fontSize: 13, color: Colors.black87)),
                    Text('التاريخ: ${_fmtDate(o['created_at']?.toString())}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                    if (rejectReason.isNotEmpty) Padding(padding: const EdgeInsets.only(top:6), child: Text('سبب الرفض: $rejectReason', style: TextStyle(fontSize: 12, color: Colors.red.shade800))),
                    if (receipt.isNotEmpty) Align(alignment: AlignmentDirectional.centerEnd, child: TextButton.icon(
                      onPressed: (){
                        Navigator.of(context).push(MaterialPageRoute(builder: (_)=>Scaffold(
                          backgroundColor: Colors.black,
                          appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: const Text('صورة الإيصال'), centerTitle: true),
                          body: Center(child: InteractiveViewer(
                            panEnabled: true,
                            minScale: 0.5, maxScale: 4.0,
                            child: Image.network(receipt, fit: BoxFit.contain,
                              loadingBuilder: (c,child,p)=>p==null?child:const Center(child: CircularProgressIndicator(color: Colors.white)),
                              errorBuilder: (_,__,___)=>const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 64)),
                            ),
                          )),
                        )));
                      },
                      icon: const Icon(Icons.receipt_long_rounded, size:16),
                      label: const Text('عرض الإيصال', style: TextStyle(fontSize:12)),
                    )),
                  ])),
                );
              }),
            ])),
          ),
        ],
      ),
    );
  }
}
