import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Luxury floating 🎧 Support button for Students & Instructors.
class SupportFloatingActionButton extends StatelessWidget {
  final VoidCallback onPressed;
  const SupportFloatingActionButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0A1931), Color(0xFF1A437A)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: const Color(0xFFD4AF37), width: 1.6),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0A1931).withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🎧', style: TextStyle(fontSize: 19)),
              SizedBox(width: 7),
              Text(
                'تواصل معنا',
                style: TextStyle(
                  color: Color(0xFFFDE68A),
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Luxury Direct Support Chat Page between Student/Instructor and Admin.
class SupportChatPage extends StatefulWidget {
  final String? conversationId;
  final String? peerTitle;
  final bool isAdminView;

  const SupportChatPage({
    super.key,
    this.conversationId,
    this.peerTitle,
    this.isAdminView = false,
  });

  @override
  State<SupportChatPage> createState() => _SupportChatPageState();
}

class _SupportChatPageState extends State<SupportChatPage> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _loading = true;
  bool _sending = false;
  String? _convId;
  String _status = 'open';
  List<Map<String, dynamic>> _messages = [];
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _initConversation();
  }

  @override
  void dispose() {
    if (_channel != null) {
      try {
        Supabase.instance.client.removeChannel(_channel!);
      } catch (_) {}
    }
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _initConversation() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      String? cid = widget.conversationId;
      if (cid == null && !widget.isAdminView) {
        final existing = await Supabase.instance.client
            .from('support_conversations')
            .select()
            .eq('user_id', user.id)
            .maybeSingle();
        if (existing != null) {
          cid = existing['id'].toString();
          _status = (existing['status'] ?? 'open').toString();
        } else {
          String uName = 'عضو';
          String uRole = 'student';
          try {
            final prof = await Supabase.instance.client
                .from('profiles')
                .select('full_name, role')
                .eq('id', user.id)
                .maybeSingle();
            if (prof != null) {
              final fn = (prof['full_name'] ?? '').toString().trim();
              if (fn.isNotEmpty) uName = fn;
              uRole = (prof['role'] ?? 'student').toString();
            }
          } catch (_) {}
          final created = await Supabase.instance.client
              .from('support_conversations')
              .insert({
                'user_id': user.id,
                'user_name': uName,
                'user_role': uRole,
                'status': 'open',
              })
              .select()
              .single();
          cid = created['id'].toString();
        }
      } else if (cid != null) {
        final row = await Supabase.instance.client
            .from('support_conversations')
            .select('status')
            .eq('id', cid)
            .maybeSingle();
        if (row != null) _status = (row['status'] ?? 'open').toString();
      }

      _convId = cid;
      if (cid != null) {
        // Clear unread counter for the current viewer
        try {
          await Supabase.instance.client
              .from('support_conversations')
              .update(widget.isAdminView
                  ? {'unread_for_admin': 0}
                  : {'unread_for_user': 0})
              .eq('id', cid);
        } catch (_) {}
        await _loadMessages();
        _subscribeRealtime(cid);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMessages() async {
    if (_convId == null) return;
    try {
      final rows = await Supabase.instance.client
          .from('support_messages')
          .select()
          .eq('conversation_id', _convId!)
          .order('created_at', ascending: true);
      if (mounted) {
        setState(() {
          _messages = List<Map<String, dynamic>>.from(rows as List);
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollCtrl.hasClients) {
            _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
          }
        });
      }
    } catch (_) {}
  }

  void _subscribeRealtime(String cid) {
    try {
      _channel = Supabase.instance.client
          .channel('support_msgs_$cid')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'support_messages',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'conversation_id',
              value: cid,
            ),
            callback: (_) => _loadMessages(),
          )
          .subscribe();
    } catch (_) {}
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _convId == null) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    setState(() => _sending = true);
    try {
      String senderName = widget.isAdminView ? 'إدارة أكاديمية لمحة' : 'عضو';
      try {
        final prof = await Supabase.instance.client
            .from('profiles')
            .select('full_name')
            .eq('id', user.id)
            .maybeSingle();
        final fn = (prof?['full_name'] ?? '').toString().trim();
        if (fn.isNotEmpty) senderName = fn;
      } catch (_) {}

      await Supabase.instance.client.from('support_messages').insert({
        'conversation_id': _convId!,
        'sender_id': user.id,
        'sender_name': senderName,
        'sender_role': widget.isAdminView ? 'admin' : 'user',
        'body': text,
      });
      _msgCtrl.clear();
      await _loadMessages();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إرسال الرسالة: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleResolved() async {
    if (_convId == null) return;
    final next = _status == 'resolved' ? 'open' : 'resolved';
    try {
      await Supabase.instance.client
          .from('support_conversations')
          .update({'status': next}).eq('id', _convId!);
      if (mounted) setState(() => _status = next);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = Supabase.instance.client.auth.currentUser == null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0A1931),
          foregroundColor: Colors.white,
          title: Row(
            children: [
              const Text('🎧', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.peerTitle ?? 'الدعم الفني — تواصل مع الإدارة',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15.5,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (widget.isAdminView && _convId != null)
              IconButton(
                tooltip: _status == 'resolved' ? 'إعادة فتح' : 'تم الحل',
                icon: Icon(
                  _status == 'resolved'
                      ? Icons.check_circle_rounded
                      : Icons.check_circle_outline_rounded,
                  color: _status == 'resolved'
                      ? const Color(0xFF34D399)
                      : const Color(0xFFFDE68A),
                ),
                onPressed: _toggleResolved,
              ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadMessages,
            ),
          ],
        ),
        body: isGuest
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0A1931), Color(0xFF173B6C)],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: const Color(0xFFD4AF37),
                        width: 1.5,
                      ),
                    ),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('🎧', style: TextStyle(fontSize: 44)),
                        SizedBox(height: 12),
                        Text(
                          'تواصل مباشرة مع إدارة أكاديمية لمحة',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'يرجى تسجيل الدخول أو إنشاء حساب مجاني أولاً لتتمكن من مراسلة الدعم الفني واستلام ردود وإشعارات الإدارة فوراً.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 13.5,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _messages.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text('🎧',
                                          style: TextStyle(fontSize: 48)),
                                      const SizedBox(height: 10),
                                      const Text(
                                        'أهلاً بك في الدعم الفني المباشر',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 16,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        'اكتب رسالتك للإدارة الآن وسنرد عليك في أقرب وقت مع إشعار فوري.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : ListView.builder(
                                controller: _scrollCtrl,
                                padding: const EdgeInsets.all(14),
                                itemCount: _messages.length,
                                itemBuilder: (_, i) {
                                  final m = _messages[i];
                                  final isAdminMsg = m['sender_role'] == 'admin';
                                  final isMe = widget.isAdminView
                                      ? isAdminMsg
                                      : !isAdminMsg;
                                  return Align(
                                    alignment: isMe
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Container(
                                      constraints: BoxConstraints(
                                        maxWidth:
                                            MediaQuery.of(context).size.width *
                                                0.78,
                                      ),
                                      margin: const EdgeInsets.only(bottom: 10),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 11),
                                      decoration: BoxDecoration(
                                        gradient: isMe
                                            ? const LinearGradient(
                                                colors: [
                                                  Color(0xFF0F2544),
                                                  Color(0xFF1D4E89)
                                                ],
                                              )
                                            : null,
                                        color: isMe ? null : Colors.white,
                                        borderRadius: BorderRadius.only(
                                          topLeft: const Radius.circular(18),
                                          topRight: const Radius.circular(18),
                                          bottomLeft: isMe
                                              ? const Radius.circular(18)
                                              : const Radius.circular(4),
                                          bottomRight: isMe
                                              ? const Radius.circular(4)
                                              : const Radius.circular(18),
                                        ),
                                        border: isMe
                                            ? Border.all(
                                                color: const Color(0xFFD4AF37)
                                                    .withValues(alpha: 0.5),
                                              )
                                            : Border.all(
                                                color: const Color(0xFFE2E8F0)),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.05),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            isAdminMsg
                                                ? '🎧 ${(m['sender_name'] ?? 'إدارة أكاديمية لمحة').toString()}'
                                                : (m['sender_name'] ?? 'عضو')
                                                    .toString(),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: isMe
                                                  ? const Color(0xFFFDE68A)
                                                  : const Color(0xFF0F766E),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            (m['body'] ?? '').toString(),
                                            style: TextStyle(
                                              fontSize: 13.8,
                                              color: isMe
                                                  ? Colors.white
                                                  : const Color(0xFF0F172A),
                                              height: 1.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                  ),
                  SafeArea(
                    top: false,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 10,
                            offset: const Offset(0, -3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _msgCtrl,
                              maxLines: 3,
                              minLines: 1,
                              decoration: InputDecoration(
                                hintText: 'اكتب رسالتك هنا...',
                                filled: true,
                                fillColor: const Color(0xFFF1F5F9),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _sending ? null : _send,
                              borderRadius: BorderRadius.circular(14),
                              child: Ink(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFF6D365),
                                      Color(0xFFD4AF37)
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: _sending
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFF0A1931),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.send_rounded,
                                        color: Color(0xFF0A1931),
                                        size: 20,
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Luxury Admin Support Inbox Page ("تواصل معنا والدعم الفني 🎧").
class AdminSupportInboxPage extends StatefulWidget {
  const AdminSupportInboxPage({super.key});

  @override
  State<AdminSupportInboxPage> createState() => _AdminSupportInboxPageState();
}

class _AdminSupportInboxPageState extends State<AdminSupportInboxPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _convs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await Supabase.instance.client
          .from('support_conversations')
          .select()
          .order('last_message_at', ascending: false);
      if (mounted) {
        setState(() {
          _convs = List<Map<String, dynamic>>.from(rows as List);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        appBar: AppBar(
          title: const Text(
            '🎧 تواصل معنا والدعم الفني',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          backgroundColor: const Color(0xFF0A1931),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load,
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _convs.isEmpty
                ? const Center(
                    child: Text(
                      'لا توجد محادثات دعم فني حالياً',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: _convs.length,
                      itemBuilder: (_, i) {
                        final c = _convs[i];
                        final unread =
                            int.tryParse('${c['unread_for_admin'] ?? 0}') ?? 0;
                        final isInstructor = c['user_role'] == 'instructor';
                        final resolved = c['status'] == 'resolved';
                        return InkWell(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SupportChatPage(
                                  conversationId: c['id'].toString(),
                                  peerTitle:
                                      '${c['user_name']} (${isInstructor ? 'مدرب' : 'طالب'})',
                                  isAdminView: true,
                                ),
                              ),
                            );
                            _load();
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: unread > 0
                                    ? const Color(0xFFD4AF37)
                                    : const Color(0xFFE2E8F0),
                                width: unread > 0 ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: isInstructor
                                      ? const Color(0xFFEDE9FE)
                                      : const Color(0xFFEFF6FF),
                                  child: Icon(
                                    isInstructor
                                        ? Icons.school_rounded
                                        : Icons.person_rounded,
                                    color: isInstructor
                                        ? const Color(0xFF6D28D9)
                                        : const Color(0xFF1D4ED8),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              (c['user_name'] ?? 'عضو')
                                                  .toString(),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 14.5,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: resolved
                                                  ? const Color(0xFFECFDF5)
                                                  : const Color(0xFFFFFBEB),
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              resolved ? 'تم الحل ✓' : 'مفتوحة',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: resolved
                                                    ? const Color(0xFF059669)
                                                    : const Color(0xFFD97706),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        (c['last_message_preview'] ?? '')
                                            .toString(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: Color(0xFF475569),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (unread > 0) ...[
                                  const SizedBox(width: 8),
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: const Color(0xFFDC2626),
                                    child: Text(
                                      '$unread',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
      ),
    );
  }
}
