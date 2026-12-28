import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_core.dart';
import 'payments_and_wallet_page.dart';
import '../career_tracks/career_tracks_admin_page.dart';

/// Unified Luxury Admin Financial & Payments Hub:
/// ONE single comprehensive screen for ALL Financial Management:
///   Tab 0: طلبات الدفع (Courses, AI, Medical Simulations, Clinical Cases, Drug Guide, Plans)
///   Tab 1: وسائل الدفع (Payment Methods CRUD + active toggle)
///   Tab 2: أسعار الصرف (Supported Currencies & Exchange Rates CRUD + default currency)
///   Tab 3: الاتفاقية والنسب (Academy Commission % & Instructor Partnership Agreement)
///   Tab 4: المحافظ والسحوبات (Instructor Wallets & Payout Requests)
class AdminUnifiedPaymentsHubPage extends StatefulWidget {
  final int initialTab;
  const AdminUnifiedPaymentsHubPage({super.key, this.initialTab = 0});

  @override
  State<AdminUnifiedPaymentsHubPage> createState() =>
      _AdminUnifiedPaymentsHubPageState();
}

class _AdminUnifiedPaymentsHubPageState
    extends State<AdminUnifiedPaymentsHubPage> {
  static const Color _navy = Color(0xFF0A1D3D);
  static const Color _navyMid = Color(0xFF15386B);
  static const Color _gold = Color(0xFFC9A227);
  static const Color _bg = Color(0xFFF4F6FA);

  late int _activeTab; // 0: Orders, 1: Methods, 2: Rates, 3: Agreement, 4: Wallets
  bool _loading = true;
  bool _savingAgreement = false;

  // Orders state
  String _statusFilter = 'pending'; // all | pending | approved | rejected
  String _sourceFilter = 'all'; // all | course | ai | simulation | plan
  List<_AdminUnifiedOrder> _orders = [];
  int _pendingDiplomaCount = 0;

  // Financial settings state
  List<Map<String, dynamic>> _methods = [];
  List<Map<String, dynamic>> _currencies = [];
  final _commissionCtrl = TextEditingController();
  final _agreementTitleCtrl = TextEditingController();
  final _agreementTermsCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 4);
    _loadAllData();
  }

  @override
  void dispose() {
    _commissionCtrl.dispose();
    _agreementTitleCtrl.dispose();
    _agreementTermsCtrl.dispose();
    super.dispose();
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

  Future<void> _loadAllData() async {
    setState(() => _loading = true);
    final List<_AdminUnifiedOrder> all = [];
    List<Map<String, dynamic>> methodsList = [];
    List<Map<String, dynamic>> currenciesList = [];

    // Preload pending diploma enrollments count
    int pendingDip = 0;
    try {
      final dRows = await supabase
          .from('career_track_enrollments')
          .select('id')
          .eq('status', 'pending');
      pendingDip = List.from(dRows).length;
    } catch (_) {}
    _pendingDiplomaCount = pendingDip;

    // Preload user profiles map for names/phones
    final Map<String, Map<String, dynamic>> profileMap = {};
    try {
      final pRows = await supabase
          .from('profiles')
          .select('id, full_name, phone')
          .limit(1000);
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
      // Platform config (agreement + commission)
      () async {
        try {
          await PlatformConfig.instance.refresh(includeInactive: true);
          final cfg = PlatformConfig.instance;
          _commissionCtrl.text =
              cfg.formatNumberSmart(cfg.defaultAcademyCommissionRate);
          _agreementTitleCtrl.text = cfg.agreementTitle;
          _agreementTermsCtrl.text = cfg.agreementTerms;
        } catch (_) {}
      }(),

      // Payment methods
      () async {
        try {
          final mRows = await supabase
              .from('payment_methods')
              .select('*')
              .order('sort_order');
          methodsList = List<Map<String, dynamic>>.from(mRows);
        } catch (_) {}
      }(),

      // Supported currencies
      () async {
        try {
          final cRows = await supabase
              .from('supported_currencies')
              .select('*')
              .order('sort_order');
          currenciesList = List<Map<String, dynamic>>.from(cRows);
        } catch (_) {}
      }(),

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
              receiptUrl: (r['receipt_path'] ?? r['receipt_url'] ?? '').toString(),
              note: [r['payment_method_name'], r['rejection_reason']]
                  .where((e) => e != null && e.toString().trim().isNotEmpty)
                  .join(' • '),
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
              note: (r['payment_method_name'] ?? '').toString(),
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
              categoryLabel: 'الباقة الشاملة VIP',
              icon: Icons.diamond_rounded,
              title: (r['plan_title'] ?? 'الباقة الشاملة VIP').toString(),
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

      // 4b. cv_template_orders (Paid Medical CV PDF single-download orders - 500 YER)
      () async {
        try {
          final rows = await supabase
              .from('cv_template_orders')
              .select('*')
              .order('created_at', ascending: false)
              .limit(100);
          for (final r in List<Map<String, dynamic>>.from(rows)) {
            final uid = r['user_id']?.toString();
            final amt = (r['amount_yer'] ?? 500).toString();
            final used = r['download_used'] == true;
            final extraNote = [
              if ((r['student_phone'] ?? '').toString().trim().isNotEmpty) 'هاتف: ${r['student_phone']}',
              if ((r['notes'] ?? '').toString().trim().isNotEmpty) (r['notes'] ?? '').toString(),
              used ? 'تم التنزيل ✓' : 'تنزيل واحد متاح بعد الموافقة',
            ].join(' • ');
            all.add(_AdminUnifiedOrder(
              id: r['id'].toString(),
              table: 'cv_template_orders',
              sourceGroup: 'plan',
              categoryLabel: 'سيرة ذاتية طبية PDF',
              icon: Icons.badge_rounded,
              title: 'قالب CV: ${r['template_title'] ?? 'قالب مدفوع'}',
              userName: userNameOf(
                uid,
                fallbackName: r['student_name']?.toString(),
                fallbackEmail: r['student_email']?.toString(),
              ),
              amountLabel: '$amt ريال',
              status: _normStatus((r['status'] ?? 'pending').toString()),
              createdAt: r['created_at']?.toString() ?? '',
              receiptUrl: (r['receipt_url'] ?? '').toString(),
              note: extraNote,
            ));
          }
        } catch (_) {}
      }(),

      // 5. subscription_requests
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
              categoryLabel: 'باقة شاملة',
              icon: Icons.workspace_premium_rounded,
              title: (r['plan_title'] ?? 'اشتراك باقة شاملة').toString(),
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

      // 8) Interactive Exam Retake Fee Requests
      () async {
        try {
          final rows = await supabase
              .from('interactive_exam_retake_requests')
              .select('id, user_id, course_id, amount_yer, payment_method, receipt_note, receipt_url, status, created_at, interactive_courses(title)')
              .order('created_at', ascending: false)
              .limit(100);
          for (final r in List<Map<String, dynamic>>.from(rows as List)) {
            final uid = r['user_id']?.toString();
            final courseMap = r['interactive_courses'] as Map<String, dynamic>?;
            final courseTitle = (courseMap?['title'] ?? 'دورة تفاعلية').toString();
            final amt = r['amount_yer'] ?? 0;
            final baseNote = '${r['payment_method'] ?? ''} ${r['receipt_note'] ?? ''}'.trim();
            all.add(_AdminUnifiedOrder(
              id: r['id'].toString(),
              table: 'interactive_exam_retake_requests',
              sourceGroup: 'courses',
              categoryLabel: 'رسوم إعادة اختبار',
              icon: Icons.quiz_rounded,
              title: 'إعادة اختبار: $courseTitle',
              userName: userNameOf(uid),
              amountLabel: '$amt ريال',
              status: _normStatus((r['status'] ?? 'pending').toString()),
              createdAt: r['created_at']?.toString() ?? '',
              receiptUrl: (r['receipt_url'] ?? '').toString(),
              note: baseNote,
            ));
          }
        } catch (e) {
          debugPrint('retake requests fetch error: $e');
        }
      }(),

      // 9) Interactive Course Enrollments (moved into Unified Payments)
      () async {
        try {
          final rows = await supabase
              .from('interactive_course_enrollments')
              .select('id, user_id, course_id, amount_usd, payment_method_name, receipt_url, status, created_at, interactive_courses(title)')
              .order('created_at', ascending: false)
              .limit(100);
          for (final r in List<Map<String, dynamic>>.from(rows as List)) {
            final methodNote = (r['payment_method_name'] ?? '').toString().trim();
            if (methodNote.startsWith('باقة دبلوم:')) continue;
            final uid = r['user_id']?.toString();
            final courseMap = r['interactive_courses'] as Map<String, dynamic>?;
            final courseTitle = (courseMap?['title'] ?? 'دورة تفاعلية').toString();
            final amt = r['amount_usd'] ?? 0;
            all.add(_AdminUnifiedOrder(
              id: r['id'].toString(),
              table: 'interactive_course_enrollments',
              sourceGroup: 'course',
              categoryLabel: 'اشتراك دورة تفاعلية',
              icon: Icons.auto_awesome_rounded,
              title: courseTitle,
              userName: userNameOf(uid),
              amountLabel: '$amt USD',
              status: _normStatus((r['status'] ?? 'pending').toString()),
              createdAt: r['created_at']?.toString() ?? '',
              receiptUrl: (r['receipt_url'] ?? '').toString(),
              note: methodNote,
            ));
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final tracksRes = await supabase.from('career_tracks').select('id, title');
          final trackMap = <String, String>{};
          for (final t in List<Map<String, dynamic>>.from(tracksRes as List)) {
            trackMap[t['id'].toString()] = (t['title'] ?? 'دبلوم معتمد').toString();
          }
          final dRows = await supabase
              .from('career_track_enrollments')
              .select('id, user_id, track_id, amount_yer, payment_method_name, receipt_url, status, created_at')
              .order('created_at', ascending: false)
              .limit(100);
          for (final r in List<Map<String, dynamic>>.from(dRows as List)) {
            final uid = r['user_id']?.toString();
            final tid = r['track_id']?.toString() ?? '';
            final trackTitle = trackMap[tid] ?? 'دبلوم مهني معتمد';
            final amtYer = r['amount_yer'] ?? 0;
            all.add(_AdminUnifiedOrder(
              id: r['id'].toString(),
              table: 'career_track_enrollments',
              sourceGroup: 'course',
              categoryLabel: '🎓 اشتراك دبلوم معتمد',
              icon: Icons.workspace_premium_rounded,
              title: '🎓 $trackTitle',
              userName: userNameOf(uid),
              amountLabel: '$amtYer YER',
              status: _normStatus((r['status'] ?? 'pending').toString()),
              createdAt: r['created_at']?.toString() ?? '',
              receiptUrl: (r['receipt_url'] ?? '').toString(),
              note: (r['payment_method_name'] ?? '').toString().trim(),
            ));
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final specs = await supabase
              .from('academic_specialties')
              .select('id, name_ar');
          final specMap = <String, String>{};
          for (final s in List<Map<String, dynamic>>.from(specs as List)) {
            specMap[s['id'].toString()] = (s['name_ar'] ?? '').toString();
          }
          final cRows = await supabase
              .from('academic_semester_enrollments')
              .select()
              .order('created_at', ascending: false)
              .limit(100);
          for (final r in List<Map<String, dynamic>>.from(cRows as List)) {
            final uid = r['user_id']?.toString();
            final specName = specMap[r['specialty_id']?.toString() ?? ''] ?? 'منهج جامعي';
            final lvl = r['level_number'] ?? 1;
            final sem = r['semester_number'] ?? 1;
            final pt = (r['payment_type'] ?? 'single_semester').toString();
            final typeLabel = pt == 'level_bundle'
                ? 'باقة المستوى (الترمين معاً)'
                : pt == 'exam_retake'
                    ? 'إعادة الاختبار الشامل — الترم $sem'
                    : 'الترم $sem';
            final amtYer = r['amount_yer'] ?? 0;
            all.add(_AdminUnifiedOrder(
              id: r['id'].toString(),
              table: 'academic_semester_enrollments',
              sourceGroup: 'course',
              categoryLabel: '🏛️ منهج جامعي / اختبار ترم',
              icon: Icons.account_balance_rounded,
              title: '🏛️ $specName — المستوى $lvl ($typeLabel)',
              userName: userNameOf(uid),
              amountLabel: '$amtYer YER',
              status: _normStatus((r['status'] ?? 'pending').toString()),
              createdAt: r['created_at']?.toString() ?? '',
              receiptUrl: (r['receipt_url'] ?? '').toString(),
              note: [
                (r['payment_method_name'] ?? '').toString().trim(),
                (r['payment_ref'] ?? '').toString().trim(),
              ].where((e) => e.isNotEmpty).join(' • '),
            ));
          }
        } catch (_) {}
      }(),
    ]);

    all.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (!mounted) return;
    setState(() {
      _orders = all;
      _methods = methodsList;
      _currencies = currenciesList;
      _loading = false;
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // ORDER ACTIONS (Approve / Reject / Receipt Preview)
  // ═══════════════════════════════════════════════════════════════

  Future<void> _approveOrder(_AdminUnifiedOrder order) async {
    try {
      final uid = supabase.auth.currentUser?.id;
      if (order.table == 'payment_orders') {
        try {
          if (order.sourceGroup == 'ai') {
            await supabase.rpc('approve_ai_subscription_order',
                params: {'p_order_id': order.id});
          } else {
            await supabase.rpc('approve_course_payment_order',
                params: {'p_order_id': order.id});
          }
        } catch (_) {
          await supabase
              .from('payment_orders')
              .update({'status': 'approved'})
              .eq('id', order.id);
        }
      } else if (order.table == 'medical_simulation_subscriptions') {
        await supabase.from('medical_simulation_subscriptions').update({
          'status': 'approved',
          if (uid != null) 'approved_by': uid,
          'starts_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', order.id);
      } else if (order.table == 'alt_subscription_requests') {
        final req = await supabase
            .from('alt_subscription_requests')
            .select('id, user_id, plan_id, plan_title, user_name, user_email, duration_minutes')
            .eq('id', order.id)
            .maybeSingle();
        if (req != null) {
          final mins = (req['duration_minutes'] as num?)?.toInt() ?? 43200;
          final exp = DateTime.now().toUtc().add(Duration(minutes: mins)).toIso8601String();
          await supabase.from('alt_user_subscriptions').insert({
            'user_id': req['user_id'],
            'plan_id': req['plan_id'],
            'plan_title': '${req['plan_title'] ?? 'الباقة الشاملة'} — ${req['user_name'] ?? ''}',
            'status': 'active',
            'expires_at': exp,
            'notes': req['user_email'] ?? '',
          });
        }
        await supabase
            .from('alt_subscription_requests')
            .update({'status': 'approved'})
            .eq('id', order.id);
      } else if (order.table == 'academic_semester_enrollments') {
        await supabase.from('academic_semester_enrollments').update({
          'status': 'approved',
          'approved_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', order.id);
      } else if (order.table == 'cv_template_orders') {
        await supabase
            .from('cv_template_orders')
            .update({
              'status': 'approved',
              'reviewed_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', order.id);
      } else {
        await supabase
            .from(order.table)
            .update({'status': 'approved'})
            .eq('id', order.id);
      }
      if (!mounted) return;
      showMessage(context, '✅ تم اعتماد الطلب بنجاح');
      _loadAllData();
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر الاعتماد: $e', isError: true);
    }
  }

  Future<void> _rejectOrder(_AdminUnifiedOrder order) async {
    final reasonCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('رفض الطلب',
              style: TextStyle(fontWeight: FontWeight.w800)),
          content: TextField(
            controller: reasonCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'سبب الرفض (اختياري)...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تأكيد الرفض'),
            ),
          ],
        ),
      ),
    );
    if (confirm != true) return;
    final reason = reasonCtrl.text.trim();
    try {
      if (order.table == 'payment_orders') {
        try {
          await supabase.rpc('reject_payment_order',
              params: {'p_order_id': order.id, 'p_reason': reason});
        } catch (_) {
          await supabase.from('payment_orders').update({
            'status': 'rejected',
            if (reason.isNotEmpty) 'rejection_reason': reason,
          }).eq('id', order.id);
        }
      } else if (order.table == 'medical_simulation_subscriptions') {
        await supabase.from('medical_simulation_subscriptions').update({
          'status': 'rejected',
          if (reason.isNotEmpty) 'rejection_reason': reason,
        }).eq('id', order.id);
      } else {
        await supabase
            .from(order.table)
            .update({'status': 'rejected'})
            .eq('id', order.id);
      }
      if (!mounted) return;
      showMessage(context, 'تم رفض الطلب');
      _loadAllData();
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر الرفض: $e', isError: true);
    }
  }

  Future<String> _resolveReceiptUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';

    // 1) If it's a Supabase Storage URL, try creating a fresh signed URL
    // so private buckets (e.g. receipts / payment-receipts / simulation-receipts) load reliably.
    final storageMatch = RegExp(
      r'/storage/v1/object/(?:public/|sign/|authenticated/)?([^/]+)/(.+)',
    ).firstMatch(trimmed);
    if (storageMatch != null) {
      final bucket = storageMatch.group(1)!;
      final objectPath = Uri.decodeComponent(storageMatch.group(2)!.split('?').first);
      try {
        final signed = await supabase.storage
            .from(bucket)
            .createSignedUrl(objectPath, 3600);
        if (signed.isNotEmpty) return signed;
      } catch (_) {}
      return trimmed;
    }

    // 2) If it's already a full http/https URL (external), return as-is.
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    // 3) Relative storage path (e.g. from medical_simulation_subscriptions.receipt_path)
    final cleanPath = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    const buckets = [
      'payment-receipts',
      'receipts',
      'simulation-receipts',
      'payment_receipts',
    ];
    for (final bucket in buckets) {
      try {
        final signed = await supabase.storage
            .from(bucket)
            .createSignedUrl(cleanPath, 3600);
        if (signed.isNotEmpty) return signed;
      } catch (_) {}
    }
    return supabase.storage.from('payment-receipts').getPublicUrl(cleanPath);
  }

  void _showReceiptPreview(String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF0B1120),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: const Color(0xFF22D3EE).withOpacity(0.45)),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340, maxHeight: 420),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: FutureBuilder<String>(
                  future: _resolveReceiptUrl(url),
                  builder: (ctx, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const SizedBox(
                        height: 220,
                        child: Center(
                          child: CircularProgressIndicator(color: Color(0xFF22D3EE)),
                        ),
                      );
                    }
                    final resolved = (snap.data ?? url).trim();
                    if (resolved.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('لا يوجد رابط إيصال مرفق',
                            style: TextStyle(color: Colors.white)),
                      );
                    }
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: InteractiveViewer(
                        child: Center(
                          child: Image.network(
                            resolved,
                            fit: BoxFit.contain,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return const SizedBox(
                                height: 220,
                                child: Center(
                                  child: CircularProgressIndicator(
                                      color: Color(0xFF22D3EE)),
                                ),
                              );
                            },
                            errorBuilder: (_, __, ___) => Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.broken_image_rounded,
                                color: Colors.white54, size: 48),
                            const SizedBox(height: 12),
                            const Text('تعذر تحميل صورة الإيصال',
                                style: TextStyle(color: Colors.white)),
                            const SizedBox(height: 8),
                            SelectableText(
                              resolved,
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 11),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                    );
              },
            ),
              ),
            Positioned(
              top: 6,
              right: 6,
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.black54,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.close, color: Colors.white, size: 18),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // PAYMENT METHODS ACTIONS
  // ═══════════════════════════════════════════════════════════════

  Future<void> _addOrEditMethod({Map<String, dynamic>? existing}) async {
    final nameCtrl = TextEditingController(text: (existing?['name'] ?? '').toString());
    final detailsCtrl = TextEditingController(text: (existing?['account_details'] ?? '').toString());
    final instCtrl = TextEditingController(text: (existing?['instructions'] ?? '').toString());
    String currencyCode = (existing?['currency'] ?? 'YER').toString();
    final availableCodes = PlatformConfig.instance.currencies.map((c) => c.code).toList();
    if (!availableCodes.contains(currencyCode)) {
      currencyCode = availableCodes.isNotEmpty ? availableCodes.first : 'USD';
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              existing == null ? 'إضافة وسيلة دفع جديدة' : 'تعديل وسيلة الدفع',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: appInput('اسم البنك / المحفظة (مثال: محفظة جيب)', Icons.account_balance_rounded),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: currencyCode,
                    decoration: appInput('عملة الحساب', Icons.currency_exchange_rounded),
                    items: PlatformConfig.instance.currencies
                        .map((c) => DropdownMenuItem(
                              value: c.code,
                              child: Text('${c.nameAr} (${c.code})'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDlg(() => currencyCode = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: detailsCtrl,
                    maxLines: 2,
                    decoration: appInput('رقم الحساب / الهاتف واسم المستلم', Icons.numbers_rounded),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: instCtrl,
                    maxLines: 2,
                    decoration: appInput('تعليمات التحويل (اختياري)', Icons.info_outline_rounded),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved != true || !mounted) return;
    if (nameCtrl.text.trim().isEmpty || detailsCtrl.text.trim().isEmpty) {
      showMessage(context, 'يرجى إدخال اسم الوسيلة وتفاصيل الحساب', isError: true);
      return;
    }

    final payload = {
      'name': nameCtrl.text.trim(),
      'account_details': detailsCtrl.text.trim(),
      'instructions': instCtrl.text.trim(),
      'currency': currencyCode,
      if (existing == null) 'is_active': true,
    };

    try {
      if (existing == null) {
        await supabase.from('payment_methods').insert(payload);
      } else {
        await supabase
            .from('payment_methods')
            .update(payload)
            .eq('id', existing['id'].toString());
      }
      if (!mounted) return;
      showMessage(context, '✅ تم حفظ وسيلة الدفع بنجاح');
      _loadAllData();
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر الحفظ: $e', isError: true);
    }
  }

  Future<void> _toggleMethod(Map<String, dynamic> m) async {
    try {
      await supabase
          .from('payment_methods')
          .update({'is_active': !(m['is_active'] == true)})
          .eq('id', m['id'].toString());
      _loadAllData();
    } catch (_) {}
  }

  Future<void> _deleteMethod(Map<String, dynamic> m) async {
    final ok = await confirmDeleteDialog(
      context,
      'حذف وسيلة الدفع: ${m['name']}',
      'سيتم حذف وسيلة الدفع نهائياً ولا يمكن التراجع.',
    );
    if (!ok) return;
    if (!await confirmPasswordForDestructiveAction(context)) return;
    try {
      await supabase.from('payment_methods').delete().eq('id', m['id'].toString());
      if (mounted) {
        showMessage(context, '✅ تم حذف وسيلة الدفع');
        _loadAllData();
      }
    } catch (e) {
      if (mounted) showMessage(context, 'خطأ: $e', isError: true);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // CURRENCIES & EXCHANGE RATES ACTIONS
  // ═══════════════════════════════════════════════════════════════

  Future<void> _addOrEditCurrency({Map<String, dynamic>? existing}) async {
    final editing = existing != null;
    final codeCtrl = TextEditingController(text: (existing?['code'] ?? 'YER').toString());
    final nameCtrl = TextEditingController(text: (existing?['name_ar'] ?? 'ريال يمني').toString());
    final symbolCtrl = TextEditingController(text: (existing?['symbol'] ?? 'ر.ي').toString());
    final rateCtrl = TextEditingController(text: (existing?['exchange_rate'] ?? '530').toString());
    bool isActive = existing?['is_active'] != false;
    bool makeDefault = existing?['is_default'] == true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              editing ? 'تحديث سعر الصرف' : 'إضافة عملة وسعر صرف',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: codeCtrl,
                    enabled: !editing,
                    decoration: appInput('رمز العملة (مثل: YER أو SAR)', Icons.flag_outlined),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: appInput('اسم العملة بالعربية', Icons.payments_outlined),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: symbolCtrl,
                    decoration: appInput('رمز العرض (مثل: ر.ي أو \$)', Icons.label_outline_rounded),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: rateCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: appInput('سعر الصرف مقابل 1 دولار USD', Icons.currency_exchange_rounded),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('عملة مفعّلة'),
                    value: isActive,
                    onChanged: (v) => setDlg(() => isActive = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('جعلها العملة الافتراضية للمنصة'),
                    value: makeDefault,
                    onChanged: (v) => setDlg(() => makeDefault = v),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved != true || !mounted) return;
    final rate = double.tryParse(rateCtrl.text.replaceAll(',', '').trim());
    if (codeCtrl.text.trim().isEmpty || rate == null || rate <= 0) {
      showMessage(context, 'يرجى إدخال رمز عملة وسعر صرف صحيح', isError: true);
      return;
    }

    try {
      final code = codeCtrl.text.trim().toUpperCase();
      final payload = {
        'code': code,
        'name_ar': nameCtrl.text.trim(),
        'symbol': symbolCtrl.text.trim(),
        'exchange_rate': rate,
        'is_active': isActive,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      await supabase.from('supported_currencies').upsert(payload, onConflict: 'code');
      if (makeDefault) {
        await supabase.from('supported_currencies').update({'is_default': false}).neq('code', code);
        await supabase.from('supported_currencies').update({
          'is_default': true,
          'sort_order': 1,
          'is_active': true,
        }).eq('code', code);
      }
      await PlatformConfig.instance.refresh(includeInactive: true);
      if (!mounted) return;
      showMessage(context, '✅ تم حفظ وتحديث سعر الصرف بنجاح');
      _loadAllData();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // AGREEMENT & COMMISSION ACTION
  // ═══════════════════════════════════════════════════════════════

  Future<void> _saveAgreementAndCommission() async {
    final rawRate = _commissionCtrl.text.replaceAll(',', '').trim();
    final rate = double.tryParse(rawRate);
    if (rate == null || rate < 0 || rate > 100) {
      showMessage(context, 'يرجى إدخال نسبة عمولة صحيحة بين 0 و 100', isError: true);
      return;
    }
    setState(() => _savingAgreement = true);
    try {
      await supabase.from('platform_settings').upsert({
        'id': 1,
        'default_academy_commission_rate': rate,
        'agreement_title': _agreementTitleCtrl.text.trim(),
        'agreement_terms': _agreementTermsCtrl.text.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      await PlatformConfig.instance.refresh();
      if (!mounted) return;
      showMessage(context, '✅ تم حفظ اتفاقية النسبة وتعميمها على المنصة بنجاح');
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _savingAgreement = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // BUILD UI
  // ═══════════════════════════════════════════════════════════════

  List<_AdminUnifiedOrder> get _filteredOrders {
    return _orders.where((o) {
      if (_statusFilter != 'all' && o.status != _statusFilter) return false;
      if (_sourceFilter != 'all' && o.sourceGroup != _sourceFilter) return false;
      return true;
    }).toList();
  }

  String _fmtDate(String iso) {
    if (iso.isEmpty) return '';
    try {
      final d = DateTime.parse(iso).toLocal();
      return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')} '
          '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _orders.where((e) => e.status == 'pending').length;
    final approvedCount = _orders.where((e) => e.status == 'approved').length;
    final rejectedCount = _orders.where((e) => e.status == 'rejected').length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _navy,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            'مركز المدفوعات والمالية الموحّد',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'تحديث البيانات',
              onPressed: _loadAllData,
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // 1. Luxury Executive KPI Header
                  Container(
                    margin: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_navy, _navyMid],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _gold.withValues(alpha: 0.45),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _navy.withValues(alpha: 0.22),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.account_balance_rounded, color: _gold, size: 22),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'الإدارة المالية الشاملة في بوابة واحدة',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _kpi('الكل', _orders.length, Colors.white),
                            _kpi('بانتظار المراجعة', pendingCount, const Color(0xFFFBBF24)),
                            _kpi('معتمد', approvedCount, const Color(0xFF34D399)),
                            _kpi('مرفوض', rejectedCount, const Color(0xFFF87171)),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // 2. Unified In-Page Financial Section Switcher (NO external ugly pages!)
                  SizedBox(
                    height: 50,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      children: [
                        _sectionPill(0, 'الطلبات ($pendingCount)', Icons.receipt_long_rounded),
                        _sectionPill(1, 'وسائل الدفع (${_methods.length})', Icons.account_balance_wallet_rounded),
                        _sectionPill(2, 'أسعار الصرف (${_currencies.length})', Icons.currency_exchange_rounded),
                        _sectionPill(3, 'الاتفاقية والنسب', Icons.handshake_rounded),
                        _sectionPill(4, 'المحافظ والسحوبات', Icons.savings_rounded),
                      ],
                    ),
                  ),

                  const SizedBox(height: 6),

                  // 3. Active Section Body
                  Expanded(
                    child: _activeTab == 0
                        ? _buildOrdersTab(pendingCount, approvedCount, rejectedCount)
                        : _activeTab == 1
                            ? _buildPaymentMethodsTab()
                            : _activeTab == 2
                                ? _buildCurrenciesTab()
                                : _activeTab == 3
                                    ? _buildAgreementTab()
                                    : const AdminWalletsSection(),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _kpi(String label, int val, Color color) {
    return Column(
      children: [
        Text(
          '$val',
          style: TextStyle(color: color, fontSize: 19, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 11),
        ),
      ],
    );
  }

  Widget _sectionPill(int index, String label, IconData icon) {
    final selected = _activeTab == index;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _activeTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? _navy : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _gold : Colors.grey.shade300,
              width: selected ? 1.4 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: _navy.withValues(alpha: 0.18),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: selected ? _gold : _navy),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : _navy,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // TAB 0: UNIFIED PAYMENT ORDERS
  // ═══════════════════════════════════════════════════════════════

  Widget _buildOrdersTab(int pendingCount, int approvedCount, int rejectedCount) {
    final items = _filteredOrders;
    return RefreshIndicator(
      onRefresh: _loadAllData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _statusChip('pending', 'قيد المراجعة ($pendingCount)'),
                _statusChip('all', 'الكل (${_orders.length})'),
                _statusChip('approved', 'معتمد ($approvedCount)'),
                _statusChip('rejected', 'مرفوض ($rejectedCount)'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _sourceChip('all', 'كل الأقسام'),
                _sourceChip('course', 'الدورات'),
                _sourceChip('simulation', 'المحاكاة'),
                _sourceChip('ai', 'الذكاء الاصطناعي'),
                _sourceChip('plan', 'الأدوية والباقات'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: 54, color: Colors.black26),
                  SizedBox(height: 10),
                  Text(
                    'لا توجد طلبات دفع في هذا التصنيف حالياً',
                    style: TextStyle(color: Colors.black54, fontSize: 14),
                  ),
                ],
              ),
            )
          else
            ...items.map(_buildOrderCard),
        ],
      ),
    );
  }

  Widget _statusChip(String key, String label) {
    final selected = _statusFilter == key;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _statusFilter = key),
        selectedColor: _navy,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(
          color: selected ? Colors.white : Colors.black87,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _sourceChip(String key, String label) {
    final selected = _sourceFilter == key;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _sourceFilter = key),
        selectedColor: _gold.withValues(alpha: 0.22),
        backgroundColor: Colors.white,
        checkmarkColor: _navy,
        labelStyle: TextStyle(
          color: _navy,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildOrderCard(_AdminUnifiedOrder o) {
    final Color statusColor;
    final String statusText;
    if (o.status == 'approved') {
      statusColor = const Color(0xFF059669);
      statusText = 'معتمد';
    } else if (o.status == 'rejected') {
      statusColor = const Color(0xFFDC2626);
      statusText = 'مرفوض';
    } else {
      statusColor = const Color(0xFFD97706);
      statusText = 'قيد المراجعة';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: o.status == 'pending'
              ? _gold.withValues(alpha: 0.5)
              : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: _navy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(o.icon, color: _navy, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${o.categoryLabel}  •  ${o.userName}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                o.amountLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: Color(0xFF059669),
                ),
              ),
              const Spacer(),
              Text(
                _fmtDate(o.createdAt),
                style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
              ),
            ],
          ),
          if (o.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'ملاحظة: ${o.note}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ],
          if (o.receiptUrl.isNotEmpty || o.status == 'pending') ...[
            const Divider(height: 18),
            Row(
              children: [
                if (o.receiptUrl.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _showReceiptPreview(o.receiptUrl),
                    icon: const Icon(Icons.receipt_long_rounded, size: 16),
                    label: const Text('الإيصال'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _navy,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    ),
                  ),
                const Spacer(),
                if (o.status == 'pending') ...[
                  TextButton.icon(
                    onPressed: () => _rejectOrder(o),
                    icon: const Icon(Icons.close_rounded, size: 17),
                    label: const Text('رفض'),
                    style: TextButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    onPressed: () => _approveOrder(o),
                    icon: const Icon(Icons.check_rounded, size: 17),
                    label: const Text('اعتماد'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // TAB 1: PAYMENT METHODS (Luxury In-Page CRUD)
  // ═══════════════════════════════════════════════════════════════

  Widget _buildPaymentMethodsTab() {
    return RefreshIndicator(
      onRefresh: _loadAllData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
        children: [
          ElevatedButton.icon(
            onPressed: () => _addOrEditMethod(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('إضافة وسيلة دفع جديدة',
                style: TextStyle(fontWeight: FontWeight.w800)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _navy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          if (_methods.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text('لا توجد وسائل دفع مضافة بعد.')),
            )
          else
            ..._methods.map((m) {
              final active = m['is_active'] == true;
              final details = (m['account_details'] ?? '').toString();
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: active ? _gold.withValues(alpha: 0.45) : Colors.grey.shade200,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: _navy.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.account_balance_rounded, color: _navy, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (m['name'] ?? '').toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                  color: _navy,
                                ),
                              ),
                              Text(
                                'العملة: ${m['currency'] ?? 'USD'}',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: active,
                          activeColor: const Color(0xFF059669),
                          onChanged: (_) => _toggleMethod(m),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              details,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy_rounded, size: 18, color: _navy),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: details));
                              showMessage(context, 'تم نسخ تفاصيل الحساب');
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => _addOrEditMethod(existing: m),
                          icon: const Icon(Icons.edit_rounded, size: 17),
                          label: const Text('تعديل'),
                        ),
                        TextButton.icon(
                          onPressed: () => _deleteMethod(m),
                          icon: const Icon(Icons.delete_outline_rounded, size: 17),
                          label: const Text('حذف'),
                          style: TextButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // TAB 2: EXCHANGE RATES & CURRENCIES (Luxury In-Page CRUD)
  // ═══════════════════════════════════════════════════════════════

  Widget _buildCurrenciesTab() {
    return RefreshIndicator(
      onRefresh: _loadAllData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
        children: [
          ElevatedButton.icon(
            onPressed: () => _addOrEditCurrency(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('إضافة عملة وسعر صرف جديد',
                style: TextStyle(fontWeight: FontWeight.w800)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _navy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          ..._currencies.map((c) {
            final isDefault = c['is_default'] == true;
            final isActive = c['is_active'] != false;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDefault ? _gold : Colors.grey.shade200,
                  width: isDefault ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _navy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      (c['code'] ?? '').toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _navy,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${c['name_ar'] ?? ''} (${c['symbol'] ?? ''})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: _navy,
                              ),
                            ),
                            if (isDefault) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _gold.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'افتراضية',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: _navy,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '1 USD = ${c['exchange_rate']} ${c['code']}  •  ${isActive ? 'مفعّلة' : 'موقوفة'}',
                          style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_rounded, color: _navy),
                    onPressed: () => _addOrEditCurrency(existing: c),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // TAB 3: INSTRUCTOR AGREEMENT & COMMISSION (Luxury In-Page Form)
  // ═══════════════════════════════════════════════════════════════

  Widget _buildAgreementTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.handshake_rounded, color: _gold, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'اتفاقية الشراكة ونسبة عمولة الأكاديمية',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: _navy,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'تُطبّق هذه النسبة وبنود الاتفاقية تلقائياً على جميع المدربين الجدد والحاليين في المنصة.',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _commissionCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: appInput(
                  'نسبة عمولة الأكاديمية (%) مثال: 20',
                  Icons.percent_rounded,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _agreementTitleCtrl,
                decoration: appInput(
                  'عنوان اتفاقية الشراكة',
                  Icons.title_rounded,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _agreementTermsCtrl,
                maxLines: 8,
                decoration: appInput(
                  'بنود وشروط اتفاقية المدربين',
                  Icons.description_rounded,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _savingAgreement ? null : _saveAgreementAndCommission,
                  icon: _savingAgreement
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    _savingAgreement ? 'جاري الحفظ...' : 'حفظ وتعميم الاتفاقية والنسبة',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
