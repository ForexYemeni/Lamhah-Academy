import 'package:flutter/material.dart';
import '../../core/app_core.dart';

class StudentMyRequestsPage extends StatefulWidget {
  const StudentMyRequestsPage({super.key});

  @override
  State<StudentMyRequestsPage> createState() => _StudentMyRequestsPageState();
}

class _StudentMyRequestsPageState extends State<StudentMyRequestsPage> {
  bool _loading = true;
  String _filter = 'all'; // all | pending | approved | rejected
  List<_UnifiedRequest> _requests = [];

  @override
  void initState() {
    super.initState();
    _loadAllRequests();
  }

  String _normalizeStatus(String raw) {
    final s = raw.toLowerCase().trim();
    if (s == 'approved' || s == 'active' || s == 'paid' || s == 'completed') {
      return 'approved';
    }
    if (s == 'rejected' || s == 'cancelled' || s == 'canceled' || s == 'failed') {
      return 'rejected';
    }
    return 'pending';
  }

  String _simTitleAr(String key) {
    switch (key) {
      case 'virtual_hospital':
        return 'مستشفى لمحة التفاعلي المتكامل';
      case 'emergency_center':
        return 'مركز الطوارئ والإنعاش';
      case 'icu_simulation':
        return 'محاكي العناية المركزة ICU';
      default:
        return 'المحاكاة الطبية ($key)';
    }
  }

  Future<void> _loadAllRequests() async {
    setState(() => _loading = true);
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final List<_UnifiedRequest> all = [];

    await Future.wait([
      // 1. Course Payment Orders
      () async {
        try {
          final rows = await supabase
              .from('payment_orders')
              .select('id, course_id, amount, currency, status, admin_note, created_at, courses(title)')
              .eq('student_id', uid)
              .order('created_at', ascending: false)
              .limit(50);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final courseMap = r['courses'];
            final courseTitle = (courseMap is Map ? courseMap['title'] : null)?.toString() ?? 'دورة تدريبية';
            final amt = r['amount']?.toString() ?? '0';
            final cur = (r['currency'] ?? 'USD').toString();
            all.add(_UnifiedRequest(
              id: r['id'].toString(),
              category: 'دورة تدريبية',
              icon: Icons.school_rounded,
              title: courseTitle,
              amountLabel: '$amt $cur',
              status: _normalizeStatus((r['status'] ?? 'pending').toString()),
              rawStatus: (r['status'] ?? 'pending').toString(),
              note: (r['admin_note'] ?? '').toString(),
              createdAt: r['created_at']?.toString() ?? '',
            ));
          }
        } catch (_) {}
      }(),

      // 2. Medical Simulation Subscriptions
      () async {
        try {
          final rows = await supabase
              .from('medical_simulation_subscriptions')
              .select('id, simulation_key, amount, currency, status, admin_note, created_at')
              .eq('user_id', uid)
              .order('created_at', ascending: false)
              .limit(50);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final key = (r['simulation_key'] ?? '').toString();
            final amt = r['amount']?.toString() ?? '0';
            final cur = (r['currency'] ?? 'USD').toString();
            all.add(_UnifiedRequest(
              id: r['id'].toString(),
              category: 'محاكاة طبية',
              icon: Icons.monitor_heart_rounded,
              title: _simTitleAr(key),
              amountLabel: '$amt $cur',
              status: _normalizeStatus((r['status'] ?? 'pending').toString()),
              rawStatus: (r['status'] ?? 'pending').toString(),
              note: (r['admin_note'] ?? '').toString(),
              createdAt: r['created_at']?.toString() ?? '',
            ));
          }
        } catch (_) {}
      }(),

      // 3. Clinical Cases Subscriptions
      () async {
        try {
          final rows = await supabase
              .from('clinical_cases_subscriptions')
              .select('id, amount, currency, status, admin_note, created_at')
              .eq('user_id', uid)
              .order('created_at', ascending: false)
              .limit(30);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final amt = r['amount']?.toString() ?? '0';
            final cur = (r['currency'] ?? 'USD').toString();
            all.add(_UnifiedRequest(
              id: r['id'].toString(),
              category: 'محاكاة طبية',
              icon: Icons.medical_information_rounded,
              title: 'محاكي الحالات السريرية',
              amountLabel: '$amt $cur',
              status: _normalizeStatus((r['status'] ?? 'pending').toString()),
              rawStatus: (r['status'] ?? 'pending').toString(),
              note: (r['admin_note'] ?? '').toString(),
              createdAt: r['created_at']?.toString() ?? '',
            ));
          }
        } catch (_) {}
      }(),

      // 4. Alt Subscription Requests (Comprehensive Plans)
      () async {
        try {
          final rows = await supabase
              .from('alt_subscription_requests')
              .select('id, plan_name, amount, currency, status, admin_note, created_at')
              .eq('user_id', uid)
              .order('created_at', ascending: false)
              .limit(30);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final amt = r['amount']?.toString() ?? '0';
            final cur = (r['currency'] ?? 'USD').toString();
            all.add(_UnifiedRequest(
              id: r['id'].toString(),
              category: 'باقة شاملة',
              icon: Icons.workspace_premium_rounded,
              title: (r['plan_name'] ?? 'باقة اشتراك شاملة').toString(),
              amountLabel: '$amt $cur',
              status: _normalizeStatus((r['status'] ?? 'pending').toString()),
              rawStatus: (r['status'] ?? 'pending').toString(),
              note: (r['admin_note'] ?? '').toString(),
              createdAt: r['created_at']?.toString() ?? '',
            ));
          }
        } catch (_) {}
      }(),

      // 5. General Subscription Requests
      () async {
        try {
          final rows = await supabase
              .from('subscription_requests')
              .select('id, amount, currency, status, admin_note, created_at')
              .eq('user_id', uid)
              .order('created_at', ascending: false)
              .limit(30);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final amt = r['amount']?.toString() ?? '0';
            final cur = (r['currency'] ?? 'USD').toString();
            all.add(_UnifiedRequest(
              id: r['id'].toString(),
              category: 'اشتراك أكاديمي',
              icon: Icons.card_membership_rounded,
              title: 'طلب اشتراك في المنصة',
              amountLabel: '$amt $cur',
              status: _normalizeStatus((r['status'] ?? 'pending').toString()),
              rawStatus: (r['status'] ?? 'pending').toString(),
              note: (r['admin_note'] ?? '').toString(),
              createdAt: r['created_at']?.toString() ?? '',
            ));
          }
        } catch (_) {}
      }(),

      // 6. AI Subscriptions
      () async {
        try {
          final rows = await supabase
              .from('ai_subscriptions')
              .select('id, status, amount, currency, created_at')
              .eq('user_id', uid)
              .order('created_at', ascending: false)
              .limit(30);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final amt = r['amount']?.toString() ?? '';
            final cur = (r['currency'] ?? 'USD').toString();
            all.add(_UnifiedRequest(
              id: r['id'].toString(),
              category: 'الذكاء الاصطناعي',
              icon: Icons.auto_awesome_rounded,
              title: 'اشتراك المساعد الطبي الذكي AI',
              amountLabel: amt.isNotEmpty ? '$amt $cur' : 'اشتراك AI',
              status: _normalizeStatus((r['status'] ?? 'pending').toString()),
              rawStatus: (r['status'] ?? 'pending').toString(),
              note: '',
              createdAt: r['created_at']?.toString() ?? '',
            ));
          }
        } catch (_) {}
      }(),
    ]);

    all.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (!mounted) return;
    setState(() {
      _requests = all;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = _requests.length;
    final approved = _requests.where((r) => r.status == 'approved').length;
    final pending = _requests.where((r) => r.status == 'pending').length;
    final rejected = _requests.where((r) => r.status == 'rejected').length;

    final filtered = _filter == 'all'
        ? _requests
        : _requests.where((r) => r.status == _filter).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          title: const Text('طلباتي ومدفوعاتي'),
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadAllRequests,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Summary Header
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [LamhahColors.navy, Color(0xFF1D4F8C)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: LamhahColors.gold.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        children: [
                          _statTile('الإجمالي', total, Colors.white),
                          _statTile('معتمد', approved, const Color(0xFF4ADE80)),
                          _statTile('مراجعة', pending, LamhahColors.gold),
                          _statTile('مرفوض', rejected, const Color(0xFFFCA5A5)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Filter Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filterChip('all', 'الكل ($total)'),
                          const SizedBox(width: 8),
                          _filterChip('pending', 'قيد المراجعة ($pending)'),
                          const SizedBox(width: 8),
                          _filterChip('approved', 'معتمد ($approved)'),
                          const SizedBox(width: 8),
                          _filterChip('rejected', 'مرفوض ($rejected)'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (filtered.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 60),
                        alignment: Alignment.center,
                        child: Column(
                          children: const [
                            Icon(Icons.receipt_long_rounded,
                                size: 58, color: Colors.black26),
                            SizedBox(height: 12),
                            Text(
                              'لا توجد طلبات أو مدفوعات في هذا التصنيف',
                              style: TextStyle(color: Colors.black54),
                            ),
                          ],
                        ),
                      )
                    else
                      ...filtered.map(_buildRequestCard),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _statTile(String label, int count, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(color: Color(0xFFD6E6FA), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String key, String label) {
    final active = _filter == key;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: active ? Colors.white : LamhahColors.navy,
          fontWeight: FontWeight.bold,
        ),
      ),
      selected: active,
      selectedColor: LamhahColors.navy,
      backgroundColor: Colors.white,
      onSelected: (_) => setState(() => _filter = key),
    );
  }

  Widget _buildRequestCard(_UnifiedRequest req) {
    Color badgeBg;
    Color badgeFg;
    String statusText;
    IconData statusIcon;

    switch (req.status) {
      case 'approved':
        badgeBg = const Color(0xFFDCFCE7);
        badgeFg = const Color(0xFF15803D);
        statusText = 'معتمد ومفعّل';
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'rejected':
        badgeBg = const Color(0xFFFEE2E2);
        badgeFg = const Color(0xFFB91C1C);
        statusText = 'مرفوض';
        statusIcon = Icons.cancel_rounded;
        break;
      default:
        badgeBg = const Color(0xFFFEF3C7);
        badgeFg = const Color(0xFFB45309);
        statusText = 'قيد المراجعة';
        statusIcon = Icons.hourglass_top_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE3EAF4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: LamhahColors.softBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(req.icon, color: LamhahColors.navy, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: LamhahColors.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      req.category,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: badgeFg),
                    const SizedBox(width: 4),
                    Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: badgeFg,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'المبلغ: ${req.amountLabel}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: LamhahColors.blue,
                  fontSize: 13.5,
                ),
              ),
              Text(
                formatDateAr(req.createdAt),
                style: const TextStyle(fontSize: 12, color: Colors.black45),
              ),
            ],
          ),
          if (req.note.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                'ملاحظة الإدارة: ${req.note}',
                style: const TextStyle(fontSize: 12.5, color: Colors.black87),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UnifiedRequest {
  final String id;
  final String category;
  final IconData icon;
  final String title;
  final String amountLabel;
  final String status;
  final String rawStatus;
  final String note;
  final String createdAt;

  const _UnifiedRequest({
    required this.id,
    required this.category,
    required this.icon,
    required this.title,
    required this.amountLabel,
    required this.status,
    required this.rawStatus,
    required this.note,
    required this.createdAt,
  });
}
