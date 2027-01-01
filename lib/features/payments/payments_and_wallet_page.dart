import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';
import '../instructor_application/instructor_application_page.dart';
import '../career_tracks/career_tracks_admin_page.dart';

// ======================================================
// STUDENT CHECKOUT / PAYMENT RECEIPT SUBMISSION (MULTI-CURRENCY + ONE-TAP COPY)
// ======================================================

class CoursePaymentCheckoutPage extends StatefulWidget {
  final Map<String, dynamic> course;

  const CoursePaymentCheckoutPage({super.key, required this.course});

  @override
  State<CoursePaymentCheckoutPage> createState() =>
      _CoursePaymentCheckoutPageState();
}

class _CoursePaymentCheckoutPageState extends State<CoursePaymentCheckoutPage> {
  bool loading = true;
  bool submitting = false;
  List<Map<String, dynamic>> methods = [];
  String? selectedMethodId;
  late String payCurrencyCode;
  final referenceController = TextEditingController();
  PlatformFile? receiptFile;
  Map<String, dynamic>? existingOrder;

  @override
  void initState() {
    super.initState();
    payCurrencyCode = PlatformConfig.instance.selectedCurrencyCode;
    loadPaymentData();
  }

  @override
  void dispose() {
    referenceController.dispose();
    super.dispose();
  }

  Future<void> loadPaymentData() async {
    setState(() => loading = true);
    try {
      await PlatformConfig.instance.refresh();
      final uid = supabase.auth.currentUser!.id;
      final mRows = await supabase
          .from('payment_methods')
          .select('*')
          .eq('is_active', true)
          .order('sort_order');

      final orderRows = await supabase
          .from('payment_orders')
          .select('*')
          .eq('student_id', uid)
          .eq('course_id', widget.course['id'].toString())
          .order('created_at', ascending: false)
          .limit(1);

      final list = List<Map<String, dynamic>>.from(mRows);
      if (!mounted) return;
      setState(() {
        methods = list;
        if (list.isNotEmpty) {
          selectedMethodId = list.first['id'].toString();
          final methodCurr = (list.first['currency'] ?? '').toString();
          if (methodCurr.isNotEmpty &&
              PlatformConfig.instance.activeCurrencies
                  .any((c) => c.code == methodCurr)) {
            payCurrencyCode = methodCurr;
          }
        }
        if ((orderRows as List).isNotEmpty) {
          existingOrder = Map<String, dynamic>.from(orderRows.first);
        }
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل وسائل الدفع', isError: true);
    }
  }

  Future<void> pickReceiptImage() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (res != null && res.files.isNotEmpty) {
      setState(() => receiptFile = res.files.first);
    }
  }

  Future<void> submitOrder() async {
    if (selectedMethodId == null) {
      showMessage(context, 'اختر وسيلة الدفع أولاً', isError: true);
      return;
    }
    if (referenceController.text.trim().isEmpty && receiptFile == null) {
      showMessage(
        context,
        'يرجى إدخال رقم الحوالة/المرجع أو إرفاق صورة الإيصال',
        isError: true,
      );
      return;
    }

    setState(() => submitting = true);
    try {
      final cfg = PlatformConfig.instance;
      final uid = supabase.auth.currentUser!.id;
      final courseId = widget.course['id'].toString();

      // Prevent duplicate pending or already-approved payment orders for the same course
      final existingOrders = await supabase
          .from('payment_orders')
          .select('id, status')
          .eq('student_id', uid)
          .eq('course_id', courseId)
          .inFilter('status', ['pending', 'approved'])
          .limit(1);
      if (existingOrders.isNotEmpty) {
        final st = existingOrders.first['status']?.toString() ?? 'pending';
        if (mounted) {
          showMessage(
            context,
            st == 'approved'
                ? 'تمت الموافقة على اشتراكك في هذه الدورة مسبقاً.'
                : 'لديك بالفعل طلب دفع قيد المراجعة لهذه الدورة. يرجى انتظار موافقة الإدارة.',
            isError: true,
          );
        }
        return;
      }

      String? receiptPath;

      if (receiptFile != null && receiptFile!.bytes != null) {
        final ext = (receiptFile!.extension ?? 'jpg').toLowerCase();
        final fileName =
            '$uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
        await supabase.storage.from('receipts').uploadBinary(
              fileName,
              receiptFile!.bytes!,
              fileOptions: const FileOptions(upsert: true),
            );
        receiptPath = fileName;
      }

      final method = methods.firstWhere(
        (m) => m['id'].toString() == selectedMethodId,
      );

      final usdPrice =
          num.tryParse(widget.course['price'].toString()) ?? 0;
      final selectedCurr = cfg.currencyByCode(payCurrencyCode);
      final convertedAmount = double.parse(
        (usdPrice.toDouble() * selectedCurr.exchangeRate).toStringAsFixed(2),
      );

      await supabase.from('payment_orders').insert({
        'student_id': uid,
        'course_id': widget.course['id'].toString(),
        'amount': usdPrice,
        'currency': widget.course['currency'] ?? 'USD',
        'paid_currency': selectedCurr.code,
        'exchange_rate': selectedCurr.exchangeRate,
        'paid_amount': convertedAmount,
        'payment_method_id': selectedMethodId,
        'payment_method': method['name'],
        'payment_reference': referenceController.text.trim(),
        'receipt_path': receiptPath,
        'status': 'pending',
      });

      if (!mounted) return;
      showMessage(context, 'تم إرسال طلب الاشتراك والدفع للمراجعة بنجاح ✓');
      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر إرسال الطلب: ${e.message}', isError: true);
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'حدث خطأ أثناء رفع الإيصال', isError: true);
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = PlatformConfig.instance;
    final usdPrice = num.tryParse(widget.course['price'].toString()) ?? 0;
    final origPrice = widget.course['original_price'] != null
        ? num.tryParse(widget.course['original_price'].toString())
        : null;
    final discountPct = calculateDiscountPercent(usdPrice, origPrice);

    final matchingMethods =
        methods.where((m) => m['id'].toString() == selectedMethodId).toList();
    final selectedMethod =
        matchingMethods.isNotEmpty ? matchingMethods.first : null;
    final payCurr = cfg.currencyByCode(payCurrencyCode);
    final dueInSelected =
        cfg.formatPriceUsd(usdPrice, currencyCode: payCurr.code);

    return Scaffold(
      appBar: AppBar(
        title: const Text('إتمام الاشتراك في الدورة'),
        actions: const [CurrencySelectorAction()],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Luxury Summary Banner with Multi-Currency Equivalents
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              LamhahColors.royalDark,
                              LamhahColors.navy,
                              LamhahColors.blue,
                            ],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: LamhahColors.royalDark
                                  .withValues(alpha: 0.22),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (discountPct > 0)
                              Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: LamhahColors.crimson,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'عرض خاص • خصم $discountPct%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            Text(
                              widget.course['title'].toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color:
                                      LamhahColors.gold.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Text(
                                        'المبلغ المطلوب تحويله:',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (discountPct > 0 && origPrice != null)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(left: 8),
                                          child: Text(
                                            cfg.formatPriceUsd(
                                              origPrice,
                                              currencyCode: payCurr.code,
                                            ),
                                            style: const TextStyle(
                                              color: Colors.white54,
                                              fontSize: 13,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                              decorationColor: Colors.white70,
                                            ),
                                          ),
                                        ),
                                      Text(
                                        dueInSelected,
                                        style: const TextStyle(
                                          color: LamhahColors.gold,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (payCurr.code != 'USD') ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'يعادل \$${cfg.formatNumberSmart(usdPrice.toDouble())} دولار أمريكي (سعر الصرف المعتمد: 1\$ = ${cfg.formatNumberSmart(payCurr.exchangeRate)} ${payCurr.symbol})',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (existingOrder != null &&
                          existingOrder!['status'] == 'pending')
                        Card(
                          color: Colors.amber.shade50,
                          margin: const EdgeInsets.only(bottom: 16),
                          child: const Padding(
                            padding: EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(Icons.hourglass_top, color: Colors.orange),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'لديك طلب دفع قيد المراجعة لهذه الدورة بالفعل.',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      if (methods.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'لم تقم الإدارة بتفعيل وسائل الدفع بعد. يرجى التواصل مع إدارة الأكاديمية.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      else
                        Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  '1. اختر عملة التحويل المناسبة لك:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15.5,
                                    color: LamhahColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: cfg.activeCurrencies.map((c) {
                                    final sel = c.code == payCurrencyCode;
                                    final amt = cfg.formatPriceUsd(
                                      usdPrice,
                                      currencyCode: c.code,
                                    );
                                    return ChoiceChip(
                                      selected: sel,
                                      selectedColor: LamhahColors.navy,
                                      labelStyle: TextStyle(
                                        color: sel
                                            ? Colors.white
                                            : LamhahColors.navy,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      label: Text('${c.nameAr} ($amt)'),
                                      onSelected: (_) => setState(
                                        () => payCurrencyCode = c.code,
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const Divider(height: 28),
                                const Text(
                                  '2. اختر الحساب البنكي أو المحفظة وانسخ الرقم:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15.5,
                                    color: LamhahColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                DropdownButtonFormField<String>(
                                  value: selectedMethodId,
                                  decoration: appInput(
                                    'وسيلة الدفع المعتمدة',
                                    Icons.account_balance_wallet_outlined,
                                  ),
                                  items: methods.map((m) {
                                    return DropdownMenuItem(
                                      value: m['id'].toString(),
                                      child: Text(m['name'].toString()),
                                    );
                                  }).toList(),
                                  onChanged: (v) {
                                    setState(() {
                                      selectedMethodId = v;
                                      final matching =
                                          methods
                                              .where((x) =>
                                                  x['id'].toString() == v)
                                              .toList();
                                      final m = matching.isNotEmpty
                                          ? matching.first
                                          : null;
                                      final mc =
                                          (m?['currency'] ?? '').toString();
                                      if (mc.isNotEmpty &&
                                          cfg.activeCurrencies
                                              .any((c) => c.code == mc)) {
                                        payCurrencyCode = mc;
                                      }
                                    });
                                  },
                                ),
                                if (selectedMethod != null) ...[
                                  const SizedBox(height: 14),
                                  buildCopyableAccountBox(
                                    context,
                                    title:
                                        'بيانات ورقم حساب (${selectedMethod['name']})',
                                    value: selectedMethod['account_details']
                                        .toString(),
                                    subtitle: selectedMethod['instructions']
                                        .toString(),
                                    copyLabel: 'رقم الحساب',
                                  ),
                                ],
                                const Divider(height: 28),
                                const Text(
                                  '3. أدخل بيانات الحوالة أو أرفق الإيصال:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15.5,
                                    color: LamhahColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: referenceController,
                                  decoration: appInput(
                                    'رقم الحوالة أو رقم العملية المرجعي',
                                    Icons.confirmation_number_outlined,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: pickReceiptImage,
                                  icon: const Icon(Icons.upload_file),
                                  label: Text(
                                    receiptFile == null
                                        ? 'إرفاق صورة إشعار الحوالة / الإيصال'
                                        : 'تم اختيار الإيصال: ${receiptFile!.name}',
                                  ),
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  height: 52,
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: LamhahColors.navy,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: submitting ? null : submitOrder,
                                    icon: const Icon(
                                      Icons.verified_rounded,
                                      color: LamhahColors.gold,
                                    ),
                                    label: Text(
                                      submitting
                                          ? 'جاري إرسال الإيصال...'
                                          : 'إرسال الإيصال لتفعيل الاشتراك ($dueInSelected)',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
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
              ),
            ),
    );
  }
}

// ======================================================
// ADMIN PAYMENT METHODS, ORDERS, CURRENCIES & COMMISSION AGREEMENT
// ======================================================

class AdminPaymentsPage extends StatefulWidget {
  final int initialTab;

  const AdminPaymentsPage({super.key, this.initialTab = 0});

  @override
  State<AdminPaymentsPage> createState() => _AdminPaymentsPageState();
}

class _AdminPaymentsPageState extends State<AdminPaymentsPage> {
  bool loading = true;
  bool savingSettings = false;
  List<Map<String, dynamic>> orders = [];
  List<Map<String, dynamic>> methods = [];
  List<Map<String, dynamic>> currencies = [];
  Map<String, String> userNames = {};

  final commissionCtrl = TextEditingController();
  final agreementTitleCtrl = TextEditingController();
  final agreementTermsCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadAll();
  }

  @override
  void dispose() {
    commissionCtrl.dispose();
    agreementTitleCtrl.dispose();
    agreementTermsCtrl.dispose();
    super.dispose();
  }

  Future<void> loadAll() async {
    setState(() => loading = true);
    try {
      await PlatformConfig.instance.refresh(includeInactive: true);
      final cfg = PlatformConfig.instance;
      commissionCtrl.text =
          cfg.formatNumberSmart(cfg.defaultAcademyCommissionRate);
      agreementTitleCtrl.text = cfg.agreementTitle;
      agreementTermsCtrl.text = cfg.agreementTerms;

      final oRows = await supabase
          .from('payment_orders')
          .select('*, courses(title)')
          .order('created_at', ascending: false);

      final mRows = await supabase
          .from('payment_methods')
          .select('*')
          .order('sort_order');

      final cRows = await supabase
          .from('supported_currencies')
          .select('*')
          .order('sort_order');

      final oList = List<Map<String, dynamic>>.from(oRows);
      // Collect user IDs (handle both student_id and user_id for AI subscription orders)
      final uids = <String>{};
      for (final o in oList) {
        final sid = o['student_id']?.toString();
        final uid = o['user_id']?.toString();
        if (sid != null && sid.isNotEmpty && sid != 'null') uids.add(sid);
        if (uid != null && uid.isNotEmpty && uid != 'null') uids.add(uid);
      }
      final names = <String, String>{};

      if (uids.isNotEmpty) {
        final pRows = await supabase
            .from('profiles')
            .select('id, full_name, phone')
            .inFilter('id', uids.toList());
        for (final p in (pRows as List)) {
          names[p['id'].toString()] =
              '${p['full_name'] ?? 'طالب'} (${p['phone'] ?? '-'})';
        }
      }

      if (!mounted) return;
      setState(() {
        orders = oList;
        methods = List<Map<String, dynamic>>.from(mRows);
        currencies = List<Map<String, dynamic>>.from(cRows);
        userNames = names;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل بيانات المدفوعات', isError: true);
    }
  }

  Future<void> _approveOrder(Map<String, dynamic> order) async {
    try {
      final otype = order['order_type']?.toString() ?? '';
      if (otype == 'ai_subscription') {
        // Use SECURITY DEFINER RPC that activates subscription automatically
        await supabase.rpc('approve_ai_subscription_order', params: {'p_order_id': order['id'].toString()});
        if (!mounted) return;
        showMessage(context, '✅ تم اعتماد الدفع وتفعيل اشتراك الذكاء الاصطناعي للمستخدم لمدة 30 يوماً');
      } else {
        // Lamhah 2.0: approval is server-side — the amount is recomputed
        // from the course price, enrollment is created atomically, and the
        // decision is audit-logged. Direct status writes are revoked.
        final res = await supabase.rpc('approve_course_payment_order',
            params: {'p_order_id': order['id'].toString()});
        if (!mounted) return;
        final mismatch = (res is Map) ? res['price_mismatch'] : null;
        showMessage(context, mismatch != null
            ? '✅ تم الاعتماد — تنبيه: المبلغ المدفوع يخالف السعر المحتسب من الخادم (${mismatch})'
            : '✅ تم اعتماد الدفع وتفعيل تسجيل الطالب في الدورة');
      }
      loadAll();
    } catch(e) {
      showMessage(context, 'خطأ: $e', isError: true);
    }
  }

  Future<void> _rejectOrder(Map<String, dynamic> order) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c)=>AlertDialog(
      title: const Text('سبب الرفض (اختياري)'),
      content: TextField(controller: reasonCtrl, decoration: const InputDecoration(hintText: 'مثال: صورة الإيصال غير واضحة'), maxLines: 2),
      actions:[TextButton(onPressed: ()=>Navigator.pop(c,false), child: const Text('إلغاء')), TextButton(onPressed: ()=>Navigator.pop(c,true), style: TextButton.styleFrom(foregroundColor:Colors.red), child: const Text('تأكيد الرفض'))],
    ));
    if (ok!=true) return;
    try {
      final otype = order['order_type']?.toString() ?? '';
      if (otype == 'ai_subscription') {
        await supabase.rpc('reject_payment_order', params: {'p_order_id': order['id'].toString(), 'p_reason': reasonCtrl.text});
      } else {
        // Lamhah 2.0: rejection goes through the guarded RPC (audit logged).
        await supabase.rpc('reject_payment_order', params: {'p_order_id': order['id'].toString(), 'p_reason': reasonCtrl.text});
      }
      if (!mounted) return;
      showMessage(context, 'تم رفض الطلب');
      loadAll();
    } catch(e) {
      showMessage(context, 'خطأ: $e', isError: true);
    }
  }

  Future<void> updateOrderStatus(
    Map<String, dynamic> order,
    String status,
  ) async {
    // Lamhah 2.0: compatibility wrapper — all status changes go through
    // the server-side RPCs (no direct client writes on payment_orders).
    try {
      if (status == 'paid') {
        await supabase.rpc('approve_course_payment_order',
            params: {'p_order_id': order['id'].toString()});
      } else {
        await supabase.rpc('reject_payment_order',
            params: {'p_order_id': order['id'].toString(), 'p_reason': null});
      }

      if (!mounted) return;
      showMessage(
        context,
        status == 'paid'
            ? 'تم اعتماد الدفع وتفعيل اشتراك الطالب وإيداع حصة المدرّب ✓'
            : 'تم رفض طلب الدفع',
      );
      await loadAll();
    } on PostgrestException catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر التحديث: ${e.message}', isError: true);
      }
    }
  }

  Future<void> viewReceipt(String pathOrUrl) async {
    try {
      String url;
      if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
        url = pathOrUrl;
      } else {
        // Try receipts bucket first; fallback to payment-receipts
        try {
          url = await supabase.storage.from('receipts').createSignedUrl(pathOrUrl, 600);
        } catch (_) {
          url = await supabase.storage.from('payment-receipts').createSignedUrl(pathOrUrl, 600);
        }
      }
      if (!mounted) return;
      // Show image INSIDE the app with a fullscreen viewer (no external browser)
      _showReceiptViewer(context, url);
    } catch (_) {
      if (mounted) {
        showMessage(context, 'تعذر فتح صورة الإيصال', isError: true);
      }
    }
  }

  void _showReceiptViewer(BuildContext context, String url) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: const Text('صورة الإيصال'),
          centerTitle: true,
        ),
        body: Center(
          child: InteractiveViewer(
            panEnabled: true,
            boundaryMargin: const EdgeInsets.all(20),
            minScale: 0.5,
            maxScale: 4.0,
            child: Image.network(
              url,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(child: CircularProgressIndicator(color: Colors.white));
              },
              errorBuilder: (_, __, ___) => const Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.broken_image_outlined, color: Colors.white54, size: 64),
                  SizedBox(height: 12),
                  Text('تعذر تحميل الصورة', style: TextStyle(color: Colors.white70)),
                ]),
              ),
            ),
          ),
        ),
      ),
    ));
  }

  Future<void> addOrEditPaymentMethod({Map<String, dynamic>? existing}) async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _PaymentMethodDialog(existing: existing),
    );
    if (data == null || !mounted) return;
    try {
      if (existing == null) {
        await supabase.from('payment_methods').insert(data);
      } else {
        await supabase
            .from('payment_methods')
            .update(data)
            .eq('id', existing['id'].toString());
      }
      await loadAll();
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر حفظ وسيلة الدفع', isError: true);
    }
  }

  Future<void> toggleMethod(Map<String, dynamic> m) async {
    try {
      await supabase
          .from('payment_methods')
          .update({'is_active': !(m['is_active'] == true)})
          .eq('id', m['id'].toString());
      await loadAll();
    } catch (_) {}
  }

  Future<void> _deleteDirect(String table, String id, String label) async {
    final ok = await confirmDeleteDialog(context, 'حذف: $label', 'سيتم الحذف نهائياً ولا يمكن التراجع.');
    if (!ok) return;
    if (!await confirmPasswordForDestructiveAction(context)) return;
    try {
      await supabase.from(table).delete().eq('id', id);
      if (mounted) { showMessage(context, '✅ تم الحذف بنجاح'); await loadAll(); }
    } catch (e) {
      if (mounted) showMessage(context, 'خطأ: $e', isError: true);
    }
  }

  Future<void> addOrEditCurrency({Map<String, dynamic>? existing}) async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _CurrencyRateDialog(existing: existing),
    );
    if (data == null || !mounted) return;
    try {
      final makeDefault = data['is_default'] == true;
      final payload = Map<String, dynamic>.from(data)..remove('is_default');
      payload['updated_at'] = DateTime.now().toUtc().toIso8601String();
      await supabase.from('supported_currencies').upsert(payload, onConflict: 'code');
      if (makeDefault) {
        // Clear all defaults, then set this one
        await supabase.from('supported_currencies').update({'is_default': false}).neq('code', data['code']);
        await supabase.from('supported_currencies').update({'is_default': true, 'sort_order': 1, 'is_active': true}).eq('code', data['code']);
        // Push others down a bit
        await supabase.from('supported_currencies').update({'sort_order': 2}).eq('code', 'USD');
        await supabase.from('supported_currencies').update({'sort_order': 3}).eq('code', 'SAR');
      }
      await PlatformConfig.instance.refresh(includeInactive: true);
      if (!mounted) return;
      showMessage(context, makeDefault ? 'تم حفظ العملة وجعلها الافتراضية بنجاح ✓' : 'تم حفظ وتحديث سعر الصرف بنجاح ✓');
      await loadAll();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  Future<void> saveAgreementAndCommission() async {
    final rawRate = commissionCtrl.text.replaceAll(',', '').trim();
    final rate = double.tryParse(rawRate);
    if (rate == null || rate < 0 || rate > 100) {
      showMessage(
        context,
        'يرجى إدخال نسبة عمولة صحيحة بين 0 و 100',
        isError: true,
      );
      return;
    }

    setState(() => savingSettings = true);
    try {
      await supabase.from('platform_settings').upsert({
        'id': 1,
        'default_academy_commission_rate': rate,
        'agreement_title': agreementTitleCtrl.text.trim(),
        'agreement_terms': agreementTermsCtrl.text.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      await PlatformConfig.instance.refresh();
      if (!mounted) return;
      showMessage(
        context,
        'تم حفظ اتفاقية النسبة وتعميمها على المنصة بنجاح ✓',
      );
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => savingSettings = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = PlatformConfig.instance;

    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialTab.clamp(0, 3),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('المدفوعات وأسعار الصرف والاتفاقية'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'طلبات الدفع'),
              Tab(text: 'وسائل الدفع'),
              Tab(text: 'العملات وسعر الصرف'),
              Tab(text: 'اتفاقية النسبة'),
            ],
          ),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  // TAB 0: PAYMENT ORDERS
                  RefreshIndicator(
                    onRefresh: loadAll,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0B1120), Color(0xFF1E1B4B)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF22D3EE).withOpacity(0.5)),
                          ),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFF22D3EE),
                              child: Icon(Icons.workspace_premium_rounded, color: Color(0xFF0B1120)),
                            ),
                            title: const Text(
                              '🎓 طلبات اشتراك الدبلومات والمسارات',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                            ),
                            subtitle: const Text(
                              'مراجعة الإيصالات والموافقة بضغطة زر لفتح جميع دورات الدبلوم تلقائياً',
                              style: TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF22D3EE), size: 16),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CareerTracksAdminPage(enrollmentsOnly: true),
                              ),
                            ),
                          ),
                        ),
                        if (orders.isEmpty)
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(28),
                              child: Center(
                                child: Text('لا توجد طلبات دفع حتى الآن.'),
                              ),
                            ),
                          ),
                        ...orders.map((o) {
                          final status = o['status'].toString();
                          final orderType = o['order_type']?.toString() ?? 'course_enrollment';
                          final meta = (o['metadata'] is Map) ? o['metadata'] as Map<String,dynamic> : {};
                          String courseTitle;
                          String receipt;
                          // Handle AI subscription orders
                          if (orderType == 'ai_subscription') {
                            courseTitle = '🤖 اشتراك ذكاء اصطناعي: ${meta['plan_name'] ?? 'باقة'}';
                            receipt = (o['receipt_url'] ?? '').toString();
                          } else {
                            courseTitle = ((o['courses'] as Map?)?['title'] ?? 'دورة').toString();
                            receipt = (o['receipt_path'] ?? '').toString();
                          }
                          final ref = (o['payment_reference'] ?? '').toString();
                          final paidCurr = (o['paid_currency'] ?? o['currency'] ?? 'USD').toString();
                          final paidAmt = o['paid_amount'] != null ? num.tryParse(o['paid_amount'].toString()) : null;
                          final usdAmt = num.tryParse(o['amount'].toString()) ?? 0;
                          // Resolve user name (student_id for courses, user_id for AI)
                          final userId = o['student_id']?.toString() ?? o['user_id']?.toString() ?? '';

                          return Card(
                            margin: const EdgeInsets.only(bottom: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          courseTitle,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16.5,
                                            color: LamhahColors.navy,
                                          ),
                                        ),
                                      ),
                                      _statusBadge(status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    orderType == 'ai_subscription' ? 'المشترك: ${userNames[userId] ?? 'مستخدم'}' : 'الطالب: ${userNames[userId] ?? 'طالب'}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    paidAmt != null && paidCurr != 'USD'
                                        ? 'المبلغ المحوّل: ${cfg.formatDirectAmount(paidAmt, paidCurr)} (يعادل \$${cfg.formatNumberSmart(usdAmt.toDouble())}) • الوسيلة: ${o['payment_method'] ?? '-'}'
                                        : 'المبلغ: \$${cfg.formatNumberSmart(usdAmt.toDouble())} • الوسيلة: ${o['payment_method'] ?? '-'}',
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  if (ref.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    buildCopyableAccountBox(
                                      context,
                                      title: 'رقم الحوالة / المرجع للمطابقة',
                                      value: ref,
                                      copyLabel: 'رقم الحوالة',
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      if (receipt.isNotEmpty)
                                        OutlinedButton.icon(
                                          onPressed: () => viewReceipt(receipt),
                                          icon: const Icon(Icons.receipt_long),
                                          label: const Text('عرض صورة الإيصال'),
                                        ),
                                      if (status == 'pending' ||
                                          status == 'under_review') ...[
                                        FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                                Colors.green.shade700,
                                          ),
                                          onPressed: () => _approveOrder(o),
                                          icon: const Icon(Icons.check),
                                          label: Text(orderType=='ai_subscription'?'اعتماد وتفعيل الاشتراك':'اعتماد وتفعيل'),
                                        ),
                                        TextButton.icon(
                                          onPressed: () =>
                                              _rejectOrder(o),
                                          icon: const Icon(
                                            Icons.close,
                                            color: Colors.red,
                                          ),
                                          label: const Text(
                                            'رفض',
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ),
                                      ],
                                      TextButton.icon(
                                        style: TextButton.styleFrom(foregroundColor: Colors.red.shade900),
                                        onPressed: () => _deleteDirect('payment_orders', o['id'].toString(), 'أمر الدفع'),
                                        icon: const Icon(Icons.delete_outline_rounded, size: 16),
                                        label: const Text('حذف'),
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

                  // TAB 1: PAYMENT METHODS WITH ONE-TAP COPY & EDIT
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: LamhahColors.navy,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () => addOrEditPaymentMethod(),
                        icon: const Icon(Icons.add_card_rounded),
                        label: const Text(
                          'إضافة حساب بنكي أو محفظة دفع جديدة',
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...methods.map((m) {
                        final active = m['is_active'] == true;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${m['name']} (${m['currency'] ?? 'USD'})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: LamhahColors.navy,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'تعديل الحساب',
                                      onPressed: () =>
                                          addOrEditPaymentMethod(existing: m),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        color: LamhahColors.blue,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'حذف الحساب',
                                      onPressed: () => _deleteDirect('payment_methods', m['id'].toString(), 'وسيلة الدفع: ${m['name']}'),
                                      icon: Icon(Icons.delete_outline_rounded, color: Colors.red.shade700),
                                    ),
                                    Switch(
                                      value: active,
                                      onChanged: (_) => toggleMethod(m),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                buildCopyableAccountBox(
                                  context,
                                  title: 'رقم الحساب وتفاصيل المستفيد',
                                  value: m['account_details'].toString(),
                                  subtitle: m['instructions'].toString(),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),

                  // TAB 2: MULTI-CURRENCY & EXCHANGE RATES CONTROL (e.g. USD = 530 YER)
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      buildGradientBanner(
                        title: 'إدارة العملات وأسعار الصرف الحية',
                        subtitle:
                            'تحكم بسعر صرف الدولار مقابل الريال اليمني والعملات الأخرى؛ تنعكس الأسعار فوراً على جميع الدورات وصفحة الدفع.',
                        badge: 'العملة الافتراضية: الريال اليمني (ر.ي) • العملة المرجعية: USD',
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: LamhahColors.navy,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        onPressed: () => addOrEditCurrency(),
                        icon: const Icon(
                          Icons.currency_exchange_rounded,
                          color: LamhahColors.gold,
                        ),
                        label: const Text('إضافة عملة جديدة للمنصة'),
                      ),
                      const SizedBox(height: 14),
                      ...currencies.map((c) {
                        final code = c['code'].toString();
                        final bool isAnchor = code == 'USD'; // USD stays anchor for exchange rate math
                        final bool isDefault = c['is_default'] == true;
                        final rate = num.tryParse(
                              c['exchange_rate'].toString(),
                            ) ??
                            1;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            leading: Container(
                              width: 50,
                              height: 50,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    LamhahColors.royalDark,
                                    LamhahColors.navy,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                code,
                                style: const TextStyle(
                                  color: LamhahColors.gold,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            title: Text(
                              '${c['name_ar']} (${c['symbol']})',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: LamhahColors.navy,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                isAnchor
                                    ? 'العملة المرجعية لحساب أسعار الصرف'
                                    : 'سعر الصرف الحالي: 1 دولار = ${cfg.formatNumberSmart(rate.toDouble())} ${c['symbol']}',
                                style: TextStyle(
                                  color: isAnchor
                                      ? Colors.black54
                                      : LamhahColors.emerald,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            trailing: isDefault
                                ? Chip(label: const Text('الافتراضية'), backgroundColor: LamhahColors.gold.withValues(alpha: 0.2), labelStyle: const TextStyle(color: LamhahColors.navy, fontWeight: FontWeight.bold))
                                : isAnchor
                                ? const Chip(label: Text('مرجعية'))
                                : FilledButton.tonalIcon(
                                    onPressed: () =>
                                        addOrEditCurrency(existing: c),
                                    icon: const Icon(Icons.edit, size: 17),
                                    label: const Text('تعديل الصرف'),
                                  ),
                          ),
                        );
                      }),
                    ],
                  ),

                  // TAB 3: COMMISSION AGREEMENT BETWEEN INSTRUCTOR & ADMIN
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      buildGradientBanner(
                        title: 'اتفاقية نسبة الأرباح بين المدرب والإدارة',
                        subtitle:
                            'تُعرض هذه الاتفاقية رسمياً للمدربين عند طلب الانضمام وفي استوديو إنشاء الدورات ومحفظة الأرباح.',
                        badge:
                            'النسبة الحالية: المدرب ${cfg.formatNumberSmart(cfg.instructorShareRate)}% • الإدارة ${cfg.formatNumberSmart(cfg.defaultAcademyCommissionRate)}%',
                      ),
                      const SizedBox(height: 16),
                      Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextField(
                                controller: commissionCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: appInput(
                                  'نسبة إدارة الأكاديمية الافتراضية (%) — الباقي للمدرب',
                                  Icons.percent_rounded,
                                  hint: 'مثال: 20 تعني 20% للإدارة و 80% للمدرب',
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: agreementTitleCtrl,
                                decoration: appInput(
                                  'عنوان الاتفاقية الرسمي',
                                  Icons.handshake_outlined,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: agreementTermsCtrl,
                                maxLines: 8,
                                decoration: appInput(
                                  'بنود وشروط الاتفاقية بين المدرب وإدارة الأكاديمية',
                                  Icons.gavel_rounded,
                                ),
                              ),
                              const SizedBox(height: 18),
                              SizedBox(
                                height: 52,
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: LamhahColors.navy,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  onPressed: savingSettings
                                      ? null
                                      : saveAgreementAndCommission,
                                  icon: const Icon(
                                    Icons.save_rounded,
                                    color: LamhahColors.gold,
                                  ),
                                  label: Text(
                                    savingSettings
                                        ? 'جاري الحفظ...'
                                        : 'حفظ واعتماد الاتفاقية ونسبة الأرباح',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15.5,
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
                ],
              ),
      ),
    );
  }

  Widget _statusBadge(String st) {
    final (label, color) = switch (st) {
      'paid' => ('معتمد ومدفوع ✓', Colors.green),
      'rejected' => ('مرفوض', Colors.red),
      'under_review' => ('قيد الفحص', Colors.orange),
      _ => ('بانتظار المراجعة', LamhahColors.blue),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _PaymentMethodDialog extends StatefulWidget {
  final Map<String, dynamic>? existing;

  const _PaymentMethodDialog({this.existing});

  @override
  State<_PaymentMethodDialog> createState() => _PaymentMethodDialogState();
}

class _PaymentMethodDialogState extends State<_PaymentMethodDialog> {
  late final TextEditingController nameCtrl;
  late final TextEditingController detailsCtrl;
  late final TextEditingController instCtrl;
  late String currencyCode;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    nameCtrl = TextEditingController(text: (e?['name'] ?? '').toString());
    detailsCtrl = TextEditingController(
      text: (e?['account_details'] ?? '').toString(),
    );
    instCtrl = TextEditingController(
      text: (e?['instructions'] ?? '').toString(),
    );
    currencyCode = (e?['currency'] ?? 'YER').toString();
    if (!PlatformConfig.instance.currencies.any((c) => c.code == currencyCode)) {
      currencyCode = 'USD';
    }
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    detailsCtrl.dispose();
    instCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'إضافة وسيلة دفع' : 'تعديل وسيلة الدفع',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: appInput(
                'اسم البنك / المحفظة (مثال: بنك الكريمي)',
                Icons.account_balance_rounded,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: currencyCode,
              decoration: appInput(
                'عملة الحساب الافتراضية',
                Icons.currency_exchange_rounded,
              ),
              items: PlatformConfig.instance.currencies
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.code,
                      child: Text('${c.nameAr} (${c.code})'),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => currencyCode = v ?? 'USD'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: detailsCtrl,
              maxLines: 2,
              decoration: appInput(
                'رقم الحساب واسم المستفيد (سيظهر زر نسخ فوري للطالب)',
                Icons.numbers,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: instCtrl,
              maxLines: 2,
              decoration: appInput('تعليمات الدفع للطالب', Icons.info_outline),
            ),
          ],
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
            if (nameCtrl.text.trim().isEmpty ||
                detailsCtrl.text.trim().isEmpty) {
              return;
            }
            Navigator.pop(context, {
              'name': nameCtrl.text.trim(),
              'currency': currencyCode,
              'account_details': detailsCtrl.text.trim(),
              'instructions': instCtrl.text.trim(),
              'is_active': widget.existing?['is_active'] ?? true,
            });
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}

class _CurrencyRateDialog extends StatefulWidget {
  final Map<String, dynamic>? existing;

  const _CurrencyRateDialog({this.existing});

  @override
  State<_CurrencyRateDialog> createState() => _CurrencyRateDialogState();
}

class _CurrencyRateDialogState extends State<_CurrencyRateDialog> {
  late final TextEditingController codeCtrl;
  late final TextEditingController nameCtrl;
  late final TextEditingController symbolCtrl;
  late final TextEditingController rateCtrl;
  bool isActive = true;
  bool makeDefault = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    codeCtrl = TextEditingController(text: (e?['code'] ?? 'YER').toString());
    nameCtrl =
        TextEditingController(text: (e?['name_ar'] ?? 'ريال يمني').toString());
    symbolCtrl =
        TextEditingController(text: (e?['symbol'] ?? 'ر.ي').toString());
    rateCtrl = TextEditingController(
      text: (e?['exchange_rate'] ?? '530').toString(),
    );
    isActive = e?['is_active'] != false;
    makeDefault = e?['is_default'] == true;
  }

  @override
  void dispose() {
    codeCtrl.dispose();
    nameCtrl.dispose();
    symbolCtrl.dispose();
    rateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return AlertDialog(
      title: Text(editing ? 'تحديث سعر الصرف' : 'إضافة عملة وسعر صرف'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              enabled: !editing,
              decoration: appInput(
                'رمز العملة (مثل: YER أو SAR)',
                Icons.flag_outlined,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameCtrl,
              decoration: appInput(
                'اسم العملة بالعربية (مثال: ريال يمني)',
                Icons.payments_outlined,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: symbolCtrl,
              decoration: appInput(
                'الرمز المختصر (مثال: ر.ي)',
                Icons.attach_money,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: rateCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: appInput(
                'كم تساوي مقابل 1 دولار؟ (مثال: 530)',
                Icons.currency_exchange_rounded,
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('تفعيل العملة للطلاب في المنصة'),
              value: isActive,
              onChanged: (v) => setState(() => isActive = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('اجعلها العملة الافتراضية للمنصة'),
              subtitle: const Text('ستظهر أولاً لجميع المستخدمين عند فتح التطبيق', style: TextStyle(fontSize: 12)),
              value: makeDefault,
              onChanged: (v) => setState(() => makeDefault = v),
            ),
          ],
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
            final code = codeCtrl.text.trim().toUpperCase();
            final rate =
                double.tryParse(rateCtrl.text.replaceAll(',', '').trim());
            if (code.isEmpty ||
                nameCtrl.text.trim().isEmpty ||
                symbolCtrl.text.trim().isEmpty ||
                rate == null ||
                rate <= 0) {
              return;
            }
            // If making this default, clear all defaults first via post-update trigger in DB? We do it in addOrEditCurrency.
            Navigator.pop(context, {
              'code': code,
              'name_ar': nameCtrl.text.trim(),
              'symbol': symbolCtrl.text.trim(),
              'exchange_rate': rate,
              'is_active': isActive,
              'is_default': makeDefault,
              'sort_order': widget.existing?['sort_order'] ?? 5,
            });
          },
          child: const Text('حفظ واعتماد الصرف'),
        ),
      ],
    );
  }
}

// ======================================================
// INSTRUCTOR WALLET & PAYOUTS (WITH AGREEMENT + MULTI-CURRENCY + COPY ACCOUNT)
// ======================================================

class InstructorWalletPage extends StatefulWidget {
  const InstructorWalletPage({super.key});

  @override
  State<InstructorWalletPage> createState() => _InstructorWalletPageState();
}

class _InstructorWalletPageState extends State<InstructorWalletPage> {
  bool loading = true;
  Map<String, dynamic>? wallet;
  List<Map<String, dynamic>> transactions = [];
  List<Map<String, dynamic>> payouts = [];

  @override
  void initState() {
    super.initState();
    loadWallet();
  }

  Future<void> loadWallet() async {
    setState(() => loading = true);
    try {
      await PlatformConfig.instance.refresh();
      final uid = supabase.auth.currentUser!.id;
      final w = await supabase
          .from('instructor_wallets')
          .select('*')
          .eq('instructor_id', uid)
          .maybeSingle();

      final tx = await supabase
          .from('wallet_transactions')
          .select('*')
          .eq('instructor_id', uid)
          .order('created_at', ascending: false);

      final p = await supabase
          .from('payout_requests')
          .select('*')
          .eq('instructor_id', uid)
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        wallet = w != null ? Map<String, dynamic>.from(w) : null;
        transactions = List<Map<String, dynamic>>.from(tx);
        payouts = List<Map<String, dynamic>>.from(p);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل بيانات المحفظة', isError: true);
    }
  }

  Future<void> requestPayout() async {
    final available = num.tryParse(
          (wallet?['available_balance'] ?? '0').toString(),
        ) ??
        0;

    if (available <= 0) {
      showMessage(context, 'لا يوجد رصيد متاح للسحب حالياً', isError: true);
      return;
    }

    final req = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _PayoutRequestDialog(maxAmount: available),
    );
    if (req == null || !mounted) return;

    try {
      await supabase.from('payout_requests').insert({
        'instructor_id': supabase.auth.currentUser!.id,
        'amount': req['amount'],
        'currency': wallet?['currency'] ?? 'USD',
        'payout_method': req['method'],
        'payout_details': req['details'],
        'status': 'pending',
      });
      if (!mounted) return;
      showMessage(context, 'تم إرسال طلب السحب للمراجعة بنجاح ✓');
      await loadWallet();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PlatformConfig.instance,
      builder: (context, _) {
        final cfg = PlatformConfig.instance;
        final avail =
            num.tryParse((wallet?['available_balance'] ?? 0).toString()) ?? 0;
        final pending =
            num.tryParse((wallet?['pending_balance'] ?? 0).toString()) ?? 0;
        final total =
            num.tryParse((wallet?['total_earned'] ?? 0).toString()) ?? 0;

        return Scaffold(
          appBar: AppBar(
            title: const Text('محفظة الأرباح والسحوبات'),
            actions: [
              const CurrencySelectorAction(),
              IconButton(
                tooltip: 'اتفاقية النسبة',
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => PartnershipAgreementSheet(
                      academyRate: cfg.defaultAcademyCommissionRate,
                    ),
                  );
                },
                icon: const Icon(Icons.handshake_outlined),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: requestPayout,
            backgroundColor: LamhahColors.navy,
            foregroundColor: LamhahColors.gold,
            icon: const Icon(Icons.payments_outlined),
            label: const Text(
              'طلب سحب الأرباح',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: loadWallet,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    children: [
                      buildGradientBanner(
                        title:
                            'الرصيد المتاح للسحب: ${cfg.formatPriceUsd(avail)}',
                        subtitle:
                            'الرصيد المعلّق: ${cfg.formatPriceUsd(pending)} • إجمالي الأرباح: ${cfg.formatPriceUsd(total)}',
                        badge:
                            'اتفاقية النسبة المعتمدة: ${cfg.formatNumberSmart(cfg.instructorShareRate)}% للمدرب • ${cfg.formatNumberSmart(cfg.defaultAcademyCommissionRate)}% للأكاديمية',
                      ),
                      const SizedBox(height: 18),
                      if (payouts.isNotEmpty) ...[
                        const Text(
                          'طلبات السحب وحسابات الاستلام',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: LamhahColors.navy,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...payouts.map((p) {
                          final amt =
                              num.tryParse(p['amount'].toString()) ?? 0;
                          final details = p['payout_details'].toString();
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${cfg.formatPriceUsd(amt)} (${p['payout_method']})',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: LamhahColors.navy,
                                          ),
                                        ),
                                      ),
                                      Chip(
                                        label: Text(p['status'].toString()),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'تاريخ الطلب: ${formatDateAr(p['created_at'])}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  buildCopyableAccountBox(
                                    context,
                                    title: 'رقم وتفاصيل حساب السحب المسجّل',
                                    value: details,
                                    copyLabel: 'حساب السحب',
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 16),
                      ],
                      const Text(
                        'سجل الحركات المالية التفصيلي',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: LamhahColors.navy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (transactions.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(
                              child: Text('لا توجد حركات مالية مسجّلة بعد.'),
                            ),
                          ),
                        ),
                      ...transactions.map((tx) {
                        final instAmt = num.tryParse(
                              tx['instructor_amount'].toString(),
                            ) ??
                            0;
                        final rate = num.tryParse(
                              (tx['academy_rate'] ?? '0').toString(),
                            ) ??
                            0;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(
                              tx['note'].toString(),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${formatDateAr(tx['created_at'])}'
                              '${tx['kind'] == 'sale_credit' ? ' • حصة المدرب ${100 - rate}%' : ''}',
                            ),
                            trailing: Text(
                              cfg.formatPriceUsd(instAmt),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: instAmt >= 0
                                    ? LamhahColors.emerald
                                    : Colors.red,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class _PayoutRequestDialog extends StatefulWidget {
  final num maxAmount;

  const _PayoutRequestDialog({required this.maxAmount});

  @override
  State<_PayoutRequestDialog> createState() => _PayoutRequestDialogState();
}

class _PayoutRequestDialogState extends State<_PayoutRequestDialog> {
  late final TextEditingController amountCtrl;
  final methodCtrl = TextEditingController();
  final detailsCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    amountCtrl = TextEditingController(text: widget.maxAmount.toString());
  }

  @override
  void dispose() {
    amountCtrl.dispose();
    methodCtrl.dispose();
    detailsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = PlatformConfig.instance;
    final enteredUsd = num.tryParse(amountCtrl.text.trim()) ?? 0;

    return AlertDialog(
      title: const Text('طلب سحب أرباح'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: appInput(
                'المبلغ المطلوب سحبه بالدولار (USD)',
                Icons.attach_money,
              ),
            ),
            if (enteredUsd > 0 && cfg.selectedCurrencyCode != 'USD') ...[
              const SizedBox(height: 6),
              Text(
                'يعادل تقريباً: ${cfg.formatPriceUsd(enteredUsd)} حسب سعر الصرف المعتمد',
                style: const TextStyle(
                  fontSize: 12,
                  color: LamhahColors.emerald,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: methodCtrl,
              decoration: appInput(
                'طريقة الاستلام (مثال: الكريمي / ون كاش)',
                Icons.payment,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: detailsCtrl,
              maxLines: 2,
              decoration: appInput(
                'رقم الحساب واسم المستلم الثلاثي',
                Icons.account_balance_rounded,
              ),
            ),
          ],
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
            final amt = num.tryParse(amountCtrl.text.trim()) ?? 0;
            if (amt <= 0 ||
                amt > widget.maxAmount ||
                methodCtrl.text.trim().isEmpty ||
                detailsCtrl.text.trim().isEmpty) {
              return;
            }
            Navigator.pop(context, {
              'amount': amt,
              'method': methodCtrl.text.trim(),
              'details': detailsCtrl.text.trim(),
            });
          },
          child: const Text('إرسال طلب السحب'),
        ),
      ],
    );
  }
}

// ======================================================
// ADMIN USERS, ANNOUNCEMENTS & INSTRUCTOR PAYOUTS (WITH ONE-TAP COPY)
// ======================================================

class AdminUsersAndFinancePage extends StatefulWidget {
  final Map<String, dynamic>? permissions;
  final String initialTab; // 'users', 'payments', 'announcements'
  const AdminUsersAndFinancePage({
    super.key,
    this.permissions,
    this.initialTab = 'users',
  });

  /// وضع الموظف: يمرر صلاحياته لتقييد الواجهة
  factory AdminUsersAndFinancePage.staffMode({
    required Map<String, dynamic> permissions,
    String initialTab = 'users',
  }) {
    return AdminUsersAndFinancePage(
      permissions: permissions,
      initialTab: initialTab,
    );
  }

  @override
  State<AdminUsersAndFinancePage> createState() =>
      _AdminUsersAndFinancePageState();
}

class _AdminUsersAndFinancePageState extends State<AdminUsersAndFinancePage> {
  bool loading = true;
  List<Map<String, dynamic>> users = [];
  bool _isAdmin = false;

  bool _has(String perm) => widget.permissions?[perm] == true;

  // الصلاحيات المشتقة
  bool get _canViewUsers =>
      _isAdmin ||
      _has('view_users') ||
      _has('view_enrollments') ||
      _has('view_progress');
  bool get _canManageUsers => _isAdmin || _has('manage_users');
  bool get _canToggleStatus => _isAdmin; // إيقاف/تفعيل للحسابات الخاصة بالإدارة العامة
  bool get _canDeleteAnything => _isAdmin; // الحذف للإدارة العامة فقط
  bool get _canViewPayments =>
      _isAdmin ||
      _has('view_payments') ||
      _has('review_payments') ||
      _has('view_payouts');
  bool get _canManageAnnouncements => _isAdmin;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _isAdmin = await appPermCache.isAdmin();
    if (mounted) setState(() {});
    await loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      // Wallets, payouts and announcements are loaded by their shared
      // section widgets themselves — only the members list here.
      final List<Future> futures = [PlatformConfig.instance.refresh()];
      Future<List<Map<String, dynamic>>>? uFuture;
      if (_canViewUsers) {
        uFuture = supabase.rpc('admin_list_users').then<List<Map<String, dynamic>>>((r) => List<Map<String, dynamic>>.from(r ?? [])).catchError((_) => <Map<String, dynamic>>[]);
        futures.add(uFuture);
      }
      await Future.wait(futures);

      if (!mounted) return;
      final usersList = uFuture != null ? await uFuture! : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        users = usersList;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل بيانات المستخدمين', isError: true);
    }
  }

  Future<void> toggleUserStatus(Map<String, dynamic> u) async {
    if (!_canToggleStatus) {
      showMessage(context, 'ليس لديك صلاحية تغيير حالة الحسابات.',
          isError: true);
      return;
    }
    final uid = supabase.auth.currentUser?.id;
    if (u['id'] == uid) {
      showMessage(context, 'لا يمكنك إيقاف حسابك الشخصي', isError: true);
      return;
    }
    final active = u['account_status'] == 'active';
    final next = active ? 'suspended' : 'active';
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(active ? 'إيقاف الحساب' : 'تفعيل الحساب'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(active
                ? 'سيتم إيقاف حساب المستخدم ومنعه من تسجيل الدخول.'
                : 'سيتمكن المستخدم من تسجيل الدخول واستخدام المنصة مجدداً.'),
            if (active) ...[
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'سبب الإيقاف (اختياري)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: active ? Colors.orange : Colors.green),
            onPressed: () => Navigator.pop(c, true),
            child: Text(active ? 'إيقاف' : 'تفعيل'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await supabase.rpc('admin_set_user_status', params: {
        'p_user_id': u['id'].toString(),
        'p_status': next,
        'p_reason': (active && reasonCtrl.text.trim().isNotEmpty)
            ? reasonCtrl.text.trim()
            : null,
      });
      if (mounted) {
        showMessage(context, active ? 'تم إيقاف الحساب' : 'تم تفعيل الحساب');
        await loadData();
      }
    } catch (e) {
      if (mounted) showMessage(context, 'خطأ: $e', isError: true);
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> u) async {
    if (!_canDeleteAnything) {
      showMessage(context, 'ليس لديك صلاحية الحذف.', isError: true);
      return;
    }
    if (u['id'] == supabase.auth.currentUser?.id) {
      showMessage(context, 'لا يمكنك حذف حسابك الشخصي', isError: true);
      return;
    }
    final name = u['full_name']?.toString() ?? 'المستخدم';
    final role = (u['role'] ?? 'student').toString();
    final ok = await confirmDeleteDialog(
      context,
      'حذف المستخدم: $name',
      'سيتم حذف حساب "$role" نهائياً مع جميع بياناته. لا يمكن التراجع عن هذا الإجراء.',
    );
    if (!ok) return;
    if (!await confirmPasswordForDestructiveAction(context)) return;
    try {
      await supabase
          .rpc('admin_hard_delete_user', params: {'p_user_id': u['id'].toString(), 'p_confirm': true, 'p_cascade': true});
      if (mounted) {
        showMessage(context, '✅ تم حذف المستخدم بنجاح');
        await loadData();
      }
    } catch (e) {
      if (mounted) showMessage(context, 'خطأ: $e', isError: true);
    }
  }

  Widget _buildUsersTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: users.length,
      itemBuilder: (context, index) {
        final u = users[index];
        final active = u['account_status'] == 'active';
        final role = (u['role'] ?? 'student').toString();
        final roleLabel =
            role == 'instructor' ? 'مدرّب' : (role == 'student' ? 'طالب' : role);
        final email = (u['email'] ?? '').toString();
        final phone = (u['phone'] ?? '').toString();
        final canToggle = _canToggleStatus;
        final canDelete = _canDeleteAnything;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: active ? Colors.green.shade100 : Colors.red.shade100,
              width: 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: role == 'instructor'
                    ? LamhahColors.gold.withValues(alpha: 0.2)
                    : LamhahColors.softBlue,
                child: Text(
                  role.substring(0, 1).toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: role == 'instructor'
                        ? const Color(0xFFB7791F)
                        : LamhahColors.navy,
                  ),
                ),
              ),
              title: Text(
                (u['full_name'] ?? 'مستخدم').toString(),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: LamhahColors.navy,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Row(children: [
                    Icon(Icons.verified_user_rounded,
                        size: 13, color: active ? Colors.green : Colors.red),
                    const SizedBox(width: 4),
                    Text(
                      '$roleLabel • ${active ? 'نشط' : 'موقوف'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: active
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ]),
                  if (email.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(children: [
                        const Icon(Icons.email_rounded,
                            size: 12, color: Colors.black54),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            email,
                            style: const TextStyle(
                                fontSize: 11.5, color: Colors.black54),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ]),
                    ),
                  if (phone.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Row(children: [
                        const Icon(Icons.phone_rounded,
                            size: 12, color: Colors.black54),
                        const SizedBox(width: 4),
                        Text(phone,
                            style: const TextStyle(
                                fontSize: 11.5, color: Colors.black54)),
                      ]),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        final uid = u['id']?.toString() ?? '';
                        Clipboard.setData(ClipboardData(text: uid));
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content:
                              Text('✅ تم نسخ المعرف: ${uid.substring(0, 8)}...'),
                          duration: const Duration(seconds: 2),
                          backgroundColor: LamhahColors.emerald,
                        ));
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: LamhahColors.navy.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: LamhahColors.navy.withValues(alpha: 0.1)),
                        ),
                        child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.fingerprint_rounded,
                                  size: 11,
                                  color:
                                      LamhahColors.navy.withValues(alpha: 0.6)),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'ID: ${(u['id']?.toString() ?? '').substring(0, (u['id']?.toString() ?? '').length > 13 ? 13 : (u['id']?.toString() ?? '').length)}...',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontFamily: 'monospace',
                                    color: LamhahColors.navy
                                        .withValues(alpha: 0.7),
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.copy_rounded,
                                  size: 11,
                                  color:
                                      LamhahColors.navy.withValues(alpha: 0.6)),
                            ]),
                      ),
                    ),
                  ),
                ],
              ),
              isThreeLine: true,
              trailing: (canToggle || canDelete)
                  ? PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert_rounded),
                      onSelected: (v) {
                        if (v == 'toggle') toggleUserStatus(u);
                        if (v == 'delete') _deleteUser(u);
                      },
                      itemBuilder: (ctx) => [
                        if (canToggle)
                          PopupMenuItem(
                            value: 'toggle',
                            child: Row(children: [
                              Icon(
                                active
                                    ? Icons.block_rounded
                                    : Icons.check_circle_rounded,
                                color: active ? Colors.orange : Colors.green,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(active ? 'إيقاف الحساب' : 'تفعيل الحساب'),
                            ]),
                          ),
                        if (canDelete)
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(children: [
                              Icon(Icons.delete_forever_rounded,
                                  color: Colors.red.shade700, size: 18),
                              const SizedBox(width: 8),
                              Text('حذف نهائي',
                                  style:
                                      TextStyle(color: Colors.red.shade700)),
                            ]),
                          ),
                      ],
                    )
                  : null,
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaymentsTab() => AdminWalletsSection(permissions: widget.permissions);

  Widget _buildAnnouncementsTab() => AdminAnnouncementsSection(permissions: widget.permissions);

  @override
  Widget build(BuildContext context) {
    final tabList = <_AdminTab>[];
    if (_canViewUsers) {
      tabList.add(_AdminTab(label: 'المستخدمون', builder: () => _buildUsersTab()));
    }
    if (_canViewPayments) {
      tabList.add(_AdminTab(
          label: 'أرباح وسحوبات المدرّبين',
          builder: () => _buildPaymentsTab()));
    }
    if (_canManageAnnouncements) {
      tabList.add(
          _AdminTab(label: 'الإعلانات', builder: () => _buildAnnouncementsTab()));
    }

    if (tabList.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('لوحة الإدارة')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'ليس لديك صلاحيات كافية لعرض هذه الصفحة.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, fontSize: 15),
            ),
          ),
        ),
      );
    }

    int initialIdx = 0;
    if (widget.initialTab == 'payments') {
      initialIdx = tabList.indexWhere((t) => t.label == 'أرباح وسحوبات المدرّبين');
    } else if (widget.initialTab == 'announcements') {
      initialIdx = tabList.indexWhere((t) => t.label == 'الإعلانات');
    }
    if (initialIdx < 0) initialIdx = 0;

    final safeIdx = initialIdx < 0 ? 0 : (initialIdx >= tabList.length ? tabList.length - 1 : initialIdx);
    return DefaultTabController(
      length: tabList.length,
      initialIndex: safeIdx,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('لوحة الإدارة'),
          actions: const [CurrencySelectorAction()],
          bottom: TabBar(
            tabs: [for (final t in tabList) Tab(text: t.label)],
          ),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [for (final t in tabList) t.builder()],
              ),
      ),
    );
  }
}


// ======================================================
// SHARED ADMIN WIDGETS — reused by the main admin surface (user_dashboard_page).
// ======================================================

class AdminWalletsSection extends StatefulWidget {
  final Map<String, dynamic>? permissions;
  const AdminWalletsSection({super.key, this.permissions});

  @override
  State<AdminWalletsSection> createState() => _AdminWalletsSectionState();
}

class _AdminWalletsSectionState extends State<AdminWalletsSection> {
  List<Map<String, dynamic>> wallets = [];
  List<Map<String, dynamic>> payouts = [];
  Map<String, String> nameById = {};
  bool loading = true;
  bool updating = false;
  bool _isAdmin = false;

  bool _has(String perm) => widget.permissions?[perm] == true;
  bool get _canViewUsers =>
      _isAdmin || _has('view_users') || _has('view_enrollments') || _has('view_progress');
  bool get _canManagePayments =>
      _isAdmin || _has('review_payments') || _has('manage_payments');

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _isAdmin = await appPermCache.isAdmin();
    if (mounted) setState(() {});
    await _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    // Follows the same permission-gated loading the staff view used:
    // wallets/payouts are always loaded for reviewers; user names only when
    // the viewer can view users.
    final wFuture = supabase
        .from('instructor_wallets')
        .select('*')
        .then<List<Map<String, dynamic>>>((r) => List<Map<String, dynamic>>.from(r))
        .catchError((_) => <Map<String, dynamic>>[]);
    final pFuture = supabase
        .from('payout_requests')
        .select('*')
        .order('created_at', ascending: false)
        .then<List<Map<String, dynamic>>>((r) => List<Map<String, dynamic>>.from(r))
        .catchError((_) => <Map<String, dynamic>>[]);
    final uFuture = _canViewUsers
        ? supabase.rpc('admin_list_users').then<List<Map<String, dynamic>>>((r) => List<Map<String, dynamic>>.from(r ?? [])).catchError((_) => <Map<String, dynamic>>[])
        : Future<List<Map<String, dynamic>>?>.value(null);

    final w = await wFuture;
    final p = await pFuture;
    final u = await uFuture;
    if (!mounted) return;
    setState(() {
      wallets = w;
      payouts = p;
      nameById = {
        if (u != null)
          for (final row in u)
            (row['id'] ?? '').toString(): (row['full_name'] ?? 'مستخدم').toString(),
      };
      loading = false;
    });
  }

  Future<void> releasePendingEarnings(Map<String, dynamic> w) async {
    if (!_canManagePayments) {
      showMessage(context, 'ليس لديك صلاحية إدارة المدفوعات.', isError: true);
      return;
    }
    final pending = num.tryParse(w['pending_balance'].toString()) ?? 0;
    if (pending <= 0) return;

    setState(() => updating = true);
    try {
      await supabase.rpc(
        'admin_release_instructor_earnings',
        params: {
          'p_instructor_id': w['instructor_id']?.toString() ?? '',
          'p_amount': pending,
        },
      );
      if (!mounted) return;
      showMessage(context, 'تم تحرير الأرباح المعلقة إلى الرصيد المتاح ✓');
      await _load();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => updating = false);
    }
  }

  Future<void> processPayout(Map<String, dynamic> p, String newStatus) async {
    if (!_canManagePayments) {
      showMessage(context, 'ليس لديك صلاحية مراجعة السحوبات.', isError: true);
      return;
    }
    setState(() => updating = true);
    try {
      // Lamhah 2.0: payout processing is server-side with a balance guard
      // and an idempotent debit record.
      await supabase.rpc('process_payout_request', params: {
        'p_request_id': p['id'].toString(),
        'p_decision': newStatus,
      });
      if (!mounted) return;
      showMessage(
        context,
        newStatus == 'paid'
            ? 'تم تأكيد صرف وتحويل مستحقات المدرّب ✓'
            : 'تم رفض طلب السحب',
      );
      await _load();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = PlatformConfig.instance;
    if (loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Icon(Icons.account_balance_wallet_rounded, color: LamhahColors.navy),
              SizedBox(width: 8),
              Expanded(child: Text('محافظ المدرّبين والأرصدة',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: LamhahColors.navy))),
            ]),
          ),
          ...wallets.map((w) {
            final id = w['instructor_id']?.toString() ?? '';
            final pending = num.tryParse(w['pending_balance'].toString()) ?? 0;
            final avail = num.tryParse(w['available_balance'].toString()) ?? 0;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(
                  nameById[id] ?? 'مدرّب',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'معلق: ${cfg.formatPriceUsd(pending)}  •  متاح للسحب: ${cfg.formatPriceUsd(avail)}',
                ),
                trailing: (pending > 0 && _canManagePayments && !updating)
                    ? FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: LamhahColors.emerald,
                        ),
                        onPressed: () => releasePendingEarnings(w),
                        child: const Text('اعتماد المعلق'),
                      )
                    : null,
              ),
            );
          }),
          const Divider(height: 28),
          const Text(
            'طلبات سحب الأرباح (مع نسخ رقم حساب المدرب):',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: LamhahColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          if (payouts.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text('لا توجد طلبات سحب حالياً.'),
                ),
              ),
            ),
          ...payouts.map((p) {
            final st = p['status'].toString();
            final amt = num.tryParse(p['amount'].toString()) ?? 0;
            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${nameById[p['instructor_id'].toString()] ?? 'مدرّب'} • ${cfg.formatPriceUsd(amt)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: LamhahColors.navy,
                            ),
                          ),
                        ),
                        Chip(label: Text(st)),
                      ],
                    ),
                    Text(
                      'طريقة التحويل المطلوبة: ${p['payout_method']}',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 10),
                    buildCopyableAccountBox(
                      context,
                      title: 'رقم حساب المدرّب للتحويل (${p['payout_method']})',
                      value: p['payout_details'].toString(),
                      copyLabel: 'رقم حساب المدرب',
                    ),
                    if (st == 'pending' && _canManagePayments) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                            ),
                            onPressed: updating ? null : () => processPayout(p, 'paid'),
                            icon: const Icon(Icons.check_circle),
                            label: const Text('تأكيد التحويل والصرف'),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: updating ? null : () => processPayout(p, 'rejected'),
                            icon: const Icon(
                              Icons.cancel,
                              color: Colors.red,
                            ),
                            label: const Text(
                              'رفض',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ],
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

class AdminAnnouncementsSection extends StatefulWidget {
  final Map<String, dynamic>? permissions;
  const AdminAnnouncementsSection({super.key, this.permissions});

  @override
  State<AdminAnnouncementsSection> createState() => _AdminAnnouncementsSectionState();
}

class _AdminAnnouncementsSectionState extends State<AdminAnnouncementsSection> {
  List<Map<String, dynamic>> announcements = [];
  bool loading = true;
  bool _isAdmin = false;

  bool _has(String perm) => widget.permissions?[perm] == true;
  bool get _canManageAnnouncements => _isAdmin; // announcements are admin-only, same as before

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    _isAdmin = await appPermCache.isAdmin();
    if (!mounted) return;
    setState(() => loading = true);
    try {
      final a = await supabase
          .from('announcements')
          .select('*')
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        announcements = List<Map<String, dynamic>>.from(a);
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _addAnnouncement() async {
    if (!_canManageAnnouncements) {
      showMessage(context, 'ليس لديك صلاحية إدارة الإعلانات.', isError: true);
      return;
    }
    final res = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const AdminAnnouncementDialog(),
    );
    if (res == null || !mounted) return;
    try {
      await supabase.from('announcements').insert({
        ...res,
        'created_by': supabase.auth.currentUser!.id,
      });
      await _load();
    } catch (_) {}
  }

  Future<void> _toggleAnnouncement(Map<String, dynamic> a) async {
    if (!_canManageAnnouncements) return;
    final newV = !(a['is_published'] == true);
    await supabase.from('announcements').update({'is_published': newV}).eq('id', a['id']);
    _load();
  }

  Future<void> _deleteAnnouncement(Map<String, dynamic> a) async {
    if (!_canManageAnnouncements) return;
    final ok = await confirmDeleteDialog(context, 'حذف الإعلان', 'سيتم حذف هذا الإعلان نهائياً.');
    if (!ok) return;
    await supabase.from('announcements').delete().eq('id', a['id']);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (!_canManageAnnouncements) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'ليس لديك صلاحية إدارة الإعلانات.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 15),
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
        children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
            onPressed: _addAnnouncement,
            icon: const Icon(Icons.campaign_rounded),
            label: const Text('نشر إعلان جديد للطلاب والمدرّبين'),
          ),
          const SizedBox(height: 12),
          if (announcements.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('لا توجد إعلانات.')),
              ),
            )
          else
            ...announcements.map((a) {
              final published = a['is_published'] == true;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                color: published ? Colors.white : Colors.grey.shade50,
                child: ListTile(
                  leading: Icon(
                    published ? Icons.campaign_rounded : Icons.campaign_outlined,
                    color: published ? LamhahColors.navy : Colors.grey,
                    size: 22,
                  ),
                  title: Text(
                    (a['title'] ?? '').toString(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text((a['body'] ?? '').toString()),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: published ? 'إخفاء' : 'نشر',
                        icon: Icon(
                          published ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                          size: 20,
                          color: published ? Colors.grey : LamhahColors.emerald,
                        ),
                        onPressed: () => _toggleAnnouncement(a),
                      ),
                      IconButton(
                        tooltip: 'حذف',
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                        onPressed: () => _deleteAnnouncement(a),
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

class _AdminTab {
  final String label;
  final Widget Function() builder;
  const _AdminTab({required this.label, required this.builder});
}

class AdminAnnouncementDialog extends StatefulWidget {
  const AdminAnnouncementDialog();

  @override
  State<AdminAnnouncementDialog> createState() => _AdminAnnouncementDialogState();
}

class _AdminAnnouncementDialogState extends State<AdminAnnouncementDialog> {
  final titleCtrl = TextEditingController();
  final bodyCtrl = TextEditingController();

  @override
  void dispose() {
    titleCtrl.dispose();
    bodyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إعلان جديد'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: titleCtrl,
            decoration: appInput('عنوان الإعلان', Icons.campaign_outlined),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: bodyCtrl,
            maxLines: 3,
            decoration: appInput('نص الإعلان', Icons.notes),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
          onPressed: () {
            if (titleCtrl.text.trim().isEmpty || bodyCtrl.text.trim().isEmpty) {
              return;
            }
            Navigator.pop(context, {
              'title': titleCtrl.text.trim(),
              'body': bodyCtrl.text.trim(),
              'is_published': true,
            });
          },
          child: const Text('نشر'),
        ),
      ],
    );
  }
}
