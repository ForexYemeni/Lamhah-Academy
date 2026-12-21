import 'package:flutter/material.dart';
import '../../core/app_core.dart';
import 'payments_and_wallet_page.dart';

/// Unified Luxury Admin Financial & Payments Hub:
/// Brings ALL payment requests across the entire platform (Courses, AI,
/// Interactive Courses, Medical Simulations, Clinical Cases, Comprehensive Plans,
/// Drug Guide / Subscriptions) into ONE single unified screen with instant
/// approve/reject, receipt preview, and quick access to Payment Methods,
/// Exchange Rates, and Instructor Agreements.
class AdminUnifiedPaymentsHubPage extends StatefulWidget {
  final int initialTab;
  const AdminUnifiedPaymentsHubPage({super.key, this.initialTab = 0});

  @override
  State<AdminUnifiedPaymentsHubPage> createState() =>
      _AdminUnifiedPaymentsHubPageState();
}

class _AdminUnifiedPaymentsHubPageState
    extends State<AdminUnifiedPaymentsHubPage> {
  bool _loading = true;
  String _statusFilter = 'pending'; // all | pending | approved | rejected
  String _sourceFilter = 'all'; // all | course | ai | simulation | plan
  List<_AdminUnifiedOrder> _orders = [];

  @override
  void initState() {
    super.initState();
    _loadAllOrders();
  }

  String _normStatus(String raw) {
    final s = raw.toLowerCase().trim();
    if (s == 'approved' || s == 'active' || s == 'paid' || s == 'completed') {
      return 'approved';
    }
    if (s == 'rejected' || s == 'cancelled' || s == 'canceled' || s == 'failed') {
      return 'rejected';
    }
    return 'pending';
  }

  String _simName(String key) {
    switch (key) {
      case 'virtual_hospital':
        return 'مستشفى لمحة التفاعلي المتكامل';
      case 'emergency_center':
        return 'مركز الطوارئ والإنعاش';
      case 'icu_simulation':
        return 'محاكي العناية المركزة ICU';
      default:
        return 'محاكاة طبية ($key)';
    }
  }

  Future<void> _loadAllOrders() async {
    setState(() => _loading = true);
    final List<_AdminUnifiedOrder> all = [];

    // Preload user profiles map for names/emails
    final Map<String, Map<String, dynamic>> profileMap = {};
    try {
      final pRows = await supabase
          .from('profiles')
          .select('id, full_name, email')
          .limit(500);
      for (final p in List<Map<String, dynamic>>.from(pRows)) {
        profileMap[p['id'].toString()] = p;
      }
    } catch (_) {}

    String userNameOf(String? uid, {String? fallbackName, String? fallbackEmail}) {
      if (fallbackName != null && fallbackName.trim().isNotEmpty) {
        return fallbackName.trim();
      }
      final p = uid != null ? profileMap[uid] : null;
      final n = p?['full_name']?.toString().trim();
      if (n != null && n.isNotEmpty) return n;
      final e = p?['email']?.toString().trim() ?? fallbackEmail?.trim();
      if (e != null && e.isNotEmpty) return e;
      return 'مستخدم';
    }

    await Future.wait([
      // 1. payment_orders (Courses + AI + Interactive)
      () async {
        try {
          final rows = await supabase
              .from('payment_orders')
              .select('*, courses(title)')
              .order('created_at', ascending: false)
              .limit(120);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final uid = (r['student_id'] ?? r['user_id'])?.toString();
            final orderType = (r['order_type'] ?? 'course').toString();
            final isAi = orderType.contains('ai');
            final meta = r['metadata'] is Map
                ? Map<String, dynamic>.from(r['metadata'])
                : <String, dynamic>{};
            final courseMap = r['courses'];
            final cTitle = (courseMap is Map ? courseMap['title'] : null)?.toString();
            final title = isAi
                ? (meta['plan_name'] ?? meta['plan_title'] ?? 'اشتراك الذكاء الاصطناعي AI').toString()
                : (cTitle ?? meta['course_title'] ?? meta['title'] ?? 'طلب دورة تدريبية').toString();
            final amt = (r['paid_amount'] ?? r['amount'] ?? 0).toString();
            final cur = (r['paid_currency'] ?? r['currency'] ?? 'USD').toString();
            all.add(_AdminUnifiedOrder(
              id: r['id'].toString(),
              table: 'payment_orders',
              sourceGroup: isAi ? 'ai' : 'course',
              categoryLabel: isAi ? 'الذكاء الاصطناعي' : 'دورة تدريبية',
              icon: isAi ? Icons.auto_awesome_rounded : Icons.school_rounded,
              title: title,
              userName: userNameOf(uid),
              amountLabel: '$amt $cur',
              status: _normStatus((r['status'] ?? 'pending').toString()),
              createdAt: r['created_at']?.toString() ?? '',
              receiptUrl: (r['receipt_url'] ?? '').toString(),
              note: (r['rejection_reason'] ?? '').toString(),
            ));
          }
        } catch (_) {}
      }(),

      // 2. medical_simulation_subscriptions
      () async {
        try {
          final rows = await supabase
              .from('medical_simulation_subscriptions')
              .select('*')
              .order('created_at', ascending: false)
              .limit(100);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final uid = r['user_id']?.toString();
            final key = (r['simulation_id'] ?? '').toString();
            final amt = (r['amount'] ?? 0).toString();
            final cur = (r['currency'] ?? 'USD').toString();
            all.add(_AdminUnifiedOrder(
              id: r['id'].toString(),
              table: 'medical_simulation_subscriptions',
              sourceGroup: 'simulation',
              categoryLabel: 'محاكاة طبية',
              icon: Icons.monitor_heart_rounded,
              title: _simName(key),
              userName: userNameOf(uid),
              amountLabel: '$amt $cur',
              status: _normStatus((r['status'] ?? 'pending').toString()),
              createdAt: r['created_at']?.toString() ?? '',
              receiptUrl: '',
              note: (r['rejection_reason'] ?? '').toString(),
            ));
          }
        } catch (_) {}
      }(),

      // 3. clinical_cases_subscriptions
      () async {
        try {
          final rows = await supabase
              .from('clinical_cases_subscriptions')
              .select('*')
              .order('created_at', ascending: false)
              .limit(80);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final uid = r['user_id']?.toString();
            final amt = (r['amount_usd'] ?? 0).toString();
            all.add(_AdminUnifiedOrder(
              id: r['id'].toString(),
              table: 'clinical_cases_subscriptions',
              sourceGroup: 'simulation',
              categoryLabel: 'محاكاة سريرية',
              icon: Icons.medical_information_rounded,
              title: 'محاكي الحالات السريرية',
              userName: userNameOf(uid),
              amountLabel: '$amt USD',
              status: _normStatus((r['status'] ?? 'pending').toString()),
              createdAt: r['created_at']?.toString() ?? '',
              receiptUrl: (r['receipt_url'] ?? '').toString(),
              note: '',
            ));
          }
        } catch (_) {}
      }(),

      // 4. alt_subscription_requests
      () async {
        try {
          final rows = await supabase
              .from('alt_subscription_requests')
              .select('*')
              .order('created_at', ascending: false)
              .limit(80);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final uid = r['user_id']?.toString();
            final amt = (r['price_usd'] ?? 0).toString();
            all.add(_AdminUnifiedOrder(
              id: r['id'].toString(),
              table: 'alt_subscription_requests',
              sourceGroup: 'plan',
              categoryLabel: 'باقة شاملة',
              icon: Icons.workspace_premium_rounded,
              title: (r['plan_title'] ?? 'باقة اشتراك شاملة').toString(),
              userName: userNameOf(
                uid,
                fallbackName: r['user_name']?.toString(),
                fallbackEmail: r['user_email']?.toString(),
              ),
              amountLabel: '$amt USD',
              status: _normStatus((r['status'] ?? 'pending').toString()),
              createdAt: r['created_at']?.toString() ?? '',
              receiptUrl: (r['receipt_url'] ?? '').toString(),
              note: (r['reference_note'] ?? '').toString(),
            ));
          }
        } catch (_) {}
      }(),

      // 5. subscription_requests (Drug Guide / Platform Plans)
      () async {
        try {
          final rows = await supabase
              .from('subscription_requests')
              .select('*')
              .order('created_at', ascending: false)
              .limit(80);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final uid = r['user_id']?.toString();
            final amt = (r['price_usd'] ?? 0).toString();
            all.add(_AdminUnifiedOrder(
              id: r['id'].toString(),
              table: 'subscription_requests',
              sourceGroup: 'plan',
              categoryLabel: 'الأدوية والباقات',
              icon: Icons.medication_rounded,
              title: (r['plan_title'] ?? 'اشتراك دليل الأدوية / المنصة').toString(),
              userName: userNameOf(
                uid,
                fallbackName: r['user_name']?.toString(),
                fallbackEmail: r['user_email']?.toString(),
              ),
              amountLabel: '$amt USD',
              status: _normStatus((r['status'] ?? 'pending').toString()),
              createdAt: r['created_at']?.toString() ?? '',
              receiptUrl: (r['receipt_url'] ?? '').toString(),
              note: (r['reference_note'] ?? '').toString(),
            ));
          }
        } catch (_) {}
      }(),
    ]);

    all.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (!mounted) return;
    setState(() {
      _orders = all;
      _loading = false;
    });
  }

  Future<void> _updateOrderStatus(_AdminUnifiedOrder order, String nextStatus) async {
    String? reason;
    if (nextStatus == 'rejected') {
      final ctrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('رفض طلب الدفع'),
            content: TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                labelText: 'سبب الرفض (اختياري)',
                hintText: 'مثلاً: الإيصال غير واضح أو المبلغ غير مطابق',
              ),
              maxLines: 2,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('تأكيد الرفض'),
              ),
            ],
          ),
        ),
      );
      if (ok != true) return;
      reason = ctrl.text.trim();
    }

    try {
      final Map<String, dynamic> patch = {'status': nextStatus};
      if (nextStatus == 'rejected' && reason != null && reason.isNotEmpty) {
        if (order.table == 'payment_orders' ||
            order.table == 'medical_simulation_subscriptions') {
          patch['rejection_reason'] = reason;
        }
      }
      if (order.table == 'medical_simulation_subscriptions' &&
          nextStatus == 'approved') {
        patch['approved_by'] = supabase.auth.currentUser?.id;
        patch['starts_at'] = DateTime.now().toUtc().toIso8601String();
      }
      await supabase.from(order.table).update(patch).eq('id', order.id);
      if (!mounted) return;
      showMessage(
        context,
        nextStatus == 'approved'
            ? 'تم اعتماد الطلب وتفعيله بنجاح ✓'
            : 'تم رفض الطلب وتحديث حالته',
      );
      await _loadAllOrders();
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'تعذر تحديث الطلب: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _orders.length;
    final pending = _orders.where((o) => o.status == 'pending').length;
    final approved = _orders.where((o) => o.status == 'approved').length;
    final rejected = _orders.where((o) => o.status == 'rejected').length;

    final filtered = _orders.where((o) {
      final matchStatus = _statusFilter == 'all' || o.status == _statusFilter;
      final matchSource =
          _sourceFilter == 'all' || o.sourceGroup == _sourceFilter;
      return matchStatus && matchSource;
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        appBar: AppBar(
          title: const Text('مركز المدفوعات والمالية الموحّد'),
          backgroundColor: LamhahColors.navy,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              tooltip: 'تحديث',
              onPressed: _loadAllOrders,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadAllOrders,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Luxury Executive Financial Header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [LamhahColors.navy, Color(0xFF1D4F8C)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: LamhahColors.gold.withValues(alpha: 0.65),
                          width: 1.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: LamhahColors.navy.withValues(alpha: 0.22),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.account_balance_rounded,
                                  color: LamhahColors.gold, size: 22),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'جميع مدفوعات المنصة في بوابة واحدة',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'الدورات • المحاكاة الطبية • الذكاء الاصطناعي • دليل الأدوية • الباقات الشاملة',
                            style: TextStyle(
                              color: Color(0xFFCFE2FF),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              _kpi('الكل', total, Colors.white),
                              _kpi('بانتظار المراجعة', pending, LamhahColors.gold),
                              _kpi('معتمد', approved, const Color(0xFF4ADE80)),
                              _kpi('مرفوض', rejected, const Color(0xFFFCA5A5)),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Quick Luxury Shortcuts: Exchange Rates, Agreements, Payment Methods
                    Row(
                      children: [
                        Expanded(
                          child: _quickActionCard(
                            icon: Icons.currency_exchange_rounded,
                            title: 'أسعار الصرف',
                            color: const Color(0xFF0D9488),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const AdminPaymentsPage(initialTab: 2),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _quickActionCard(
                            icon: Icons.handshake_rounded,
                            title: 'الاتفاقية والنسب',
                            color: const Color(0xFFB45309),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const AdminPaymentsPage(initialTab: 3),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _quickActionCard(
                            icon: Icons.account_balance_wallet_rounded,
                            title: 'وسائل الدفع',
                            color: LamhahColors.navy,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const AdminPaymentsPage(initialTab: 1),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Status Filter
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _statusChip('pending', 'قيد المراجعة ($pending)'),
                          const SizedBox(width: 8),
                          _statusChip('all', 'الكل ($total)'),
                          const SizedBox(width: 8),
                          _statusChip('approved', 'معتمد ($approved)'),
                          const SizedBox(width: 8),
                          _statusChip('rejected', 'مرفوض ($rejected)'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Source Filter
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _sourceChip('all', 'كل الأقسام'),
                          const SizedBox(width: 6),
                          _sourceChip('course', 'الدورات'),
                          const SizedBox(width: 6),
                          _sourceChip('simulation', 'المحاكاة'),
                          const SizedBox(width: 6),
                          _sourceChip('ai', 'الذكاء الاصطناعي'),
                          const SizedBox(width: 6),
                          _sourceChip('plan', 'الأدوية والباقات'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    if (filtered.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 55),
                        alignment: Alignment.center,
                        child: const Column(
                          children: [
                            Icon(Icons.check_circle_outline_rounded,
                                size: 54, color: Colors.black26),
                            SizedBox(height: 10),
                            Text(
                              'لا توجد طلبات دفع في هذا التصنيف حالياً',
                              style: TextStyle(color: Colors.black54),
                            ),
                          ],
                        ),
                      )
                    else
                      ...filtered.map(_buildOrderCard),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _kpi(String label, int val, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$val',
            style: TextStyle(
              color: color,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFD6E6FA), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _quickActionCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String key, String label) {
    final active = _statusFilter == key;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: active ? Colors.white : LamhahColors.navy,
          fontWeight: FontWeight.bold,
          fontSize: 12.5,
        ),
      ),
      selected: active,
      selectedColor: LamhahColors.navy,
      backgroundColor: Colors.white,
      onSelected: (_) => setState(() => _statusFilter = key),
    );
  }

  Widget _sourceChip(String key, String label) {
    final active = _sourceFilter == key;
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          color: active ? LamhahColors.navy : Colors.black54,
          fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          fontSize: 12,
        ),
      ),
      selected: active,
      selectedColor: LamhahColors.gold.withValues(alpha: 0.35),
      backgroundColor: Colors.white,
      onSelected: (_) => setState(() => _sourceFilter = key),
    );
  }

  Widget _buildOrderCard(_AdminUnifiedOrder order) {
    final isPending = order.status == 'pending';
    final isApproved = order.status == 'approved';
    final badgeBg = isApproved
        ? const Color(0xFFDCFCE7)
        : isPending
            ? const Color(0xFFFEF3C7)
            : const Color(0xFFFEE2E2);
    final badgeFg = isApproved
        ? const Color(0xFF15803D)
        : isPending
            ? const Color(0xFFB45309)
            : const Color(0xFFB91C1C);
    final statusLabel =
        isApproved ? 'معتمد' : isPending ? 'قيد المراجعة' : 'مرفوض';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPending
              ? LamhahColors.gold.withValues(alpha: 0.65)
              : const Color(0xFFE3EAF4),
        ),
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
                child: Icon(order.icon, color: LamhahColors.navy, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: LamhahColors.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.userName} • ${order.categoryLabel}',
                      style: const TextStyle(
                        fontSize: 12.5,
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
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: badgeFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'المبلغ: ${order.amountLabel}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: LamhahColors.blue,
                  fontSize: 14,
                ),
              ),
              Text(
                formatDateAr(order.createdAt),
                style: const TextStyle(fontSize: 12, color: Colors.black45),
              ),
            ],
          ),
          if (order.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'ملاحظة: ${order.note}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
          if (isPending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF15803D),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _updateOrderStatus(order, 'approved'),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('اعتماد وتفعيل'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      side: BorderSide(color: Colors.red.shade300),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _updateOrderStatus(order, 'rejected'),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('رفض'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AdminUnifiedOrder {
  final String id;
  final String table;
  final String sourceGroup;
  final String categoryLabel;
  final IconData icon;
  final String title;
  final String userName;
  final String amountLabel;
  final String status;
  final String createdAt;
  final String receiptUrl;
  final String note;

  const _AdminUnifiedOrder({
    required this.id,
    required this.table,
    required this.sourceGroup,
    required this.categoryLabel,
    required this.icon,
    required this.title,
    required this.userName,
    required this.amountLabel,
    required this.status,
    required this.createdAt,
    required this.receiptUrl,
    required this.note,
  });
}
