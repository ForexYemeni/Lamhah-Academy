import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

// ======================================================
// STUDENT CHECKOUT / PAYMENT RECEIPT SUBMISSION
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
  final referenceController = TextEditingController();
  PlatformFile? receiptFile;
  Map<String, dynamic>? existingOrder;

  @override
  void initState() {
    super.initState();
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
      final uid = supabase.auth.currentUser!.id;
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

      await supabase.from('payment_orders').insert({
        'student_id': uid,
        'course_id': widget.course['id'].toString(),
        'amount': widget.course['price'],
        'currency': widget.course['currency'] ?? 'USD',
        'payment_method_id': selectedMethodId,
        'payment_method': method['name'],
        'payment_reference': referenceController.text.trim(),
        'receipt_path': receiptPath,
        'status': 'pending',
      });

      if (!mounted) return;
      showMessage(context, 'تم إرسال طلب الاشتراك والدفع للمراجعة بنجاح');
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
    final selectedMethod = methods
        .where((m) => m['id'].toString() == selectedMethodId)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('إتمام الاشتراك في الدورة')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      buildGradientBanner(
                        title: widget.course['title'].toString(),
                        subtitle:
                            'رسوم الاشتراك: ${widget.course['price']} ${widget.course['currency'] ?? 'USD'}',
                        badge:
                            'يُفعّل اشتراكك تلقائياً فور اعتماد الإدارة للإيصال.',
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
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  '1. اختر وسيلة الدفع:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                DropdownButtonFormField<String>(
                                  value: selectedMethodId,
                                  decoration: appInput(
                                    'وسيلة الدفع',
                                    Icons.account_balance_wallet_outlined,
                                  ),
                                  items: methods.map((m) {
                                    return DropdownMenuItem(
                                      value: m['id'].toString(),
                                      child: Text(m['name'].toString()),
                                    );
                                  }).toList(),
                                  onChanged: (v) =>
                                      setState(() => selectedMethodId = v),
                                ),
                                if (selectedMethod != null) ...[
                                  const SizedBox(height: 14),
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: LamhahColors.softBlue,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SelectableText(
                                          selectedMethod['account_details']
                                              .toString(),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: LamhahColors.navy,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          selectedMethod['instructions']
                                              .toString(),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 18),
                                const Text(
                                  '2. بيانات الحوالة / الإيصال:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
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
                                  onPressed: pickReceiptImage,
                                  icon: const Icon(Icons.upload_file),
                                  label: Text(
                                    receiptFile == null
                                        ? 'إرفاق صورة الإيصال (اختياري)'
                                        : 'تم اختيار: ${receiptFile!.name}',
                                  ),
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  height: 50,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: LamhahColors.navy,
                                    ),
                                    onPressed: submitting ? null : submitOrder,
                                    child: Text(
                                      submitting
                                          ? 'جاري الإرسال...'
                                          : 'إرسال طلب تفعيل الاشتراك',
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
// ADMIN PAYMENT METHODS & ORDERS MANAGEMENT
// ======================================================

class AdminPaymentsPage extends StatefulWidget {
  const AdminPaymentsPage({super.key});

  @override
  State<AdminPaymentsPage> createState() => _AdminPaymentsPageState();
}

class _AdminPaymentsPageState extends State<AdminPaymentsPage> {
  bool loading = true;
  List<Map<String, dynamic>> orders = [];
  List<Map<String, dynamic>> methods = [];
  Map<String, String> userNames = {};

  @override
  void initState() {
    super.initState();
    loadAll();
  }

  Future<void> loadAll() async {
    setState(() => loading = true);
    try {
      final oRows = await supabase
          .from('payment_orders')
          .select('*, courses(title)')
          .order('created_at', ascending: false);

      final mRows = await supabase
          .from('payment_methods')
          .select('*')
          .order('sort_order');

      final oList = List<Map<String, dynamic>>.from(oRows);
      final uids = oList.map((o) => o['student_id'].toString()).toSet().toList();
      final names = <String, String>{};

      if (uids.isNotEmpty) {
        final pRows = await supabase
            .from('profiles')
            .select('id, full_name, phone')
            .inFilter('id', uids);
        for (final p in (pRows as List)) {
          names[p['id'].toString()] =
              '${p['full_name'] ?? 'طالب'} (${p['phone'] ?? '-'})';
        }
      }

      if (!mounted) return;
      setState(() {
        orders = oList;
        methods = List<Map<String, dynamic>>.from(mRows);
        userNames = names;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل بيانات المدفوعات', isError: true);
    }
  }

  Future<void> updateOrderStatus(Map<String, dynamic> order, String status) async {
    try {
      await supabase
          .from('payment_orders')
          .update({
            'status': status,
            'reviewed_by': supabase.auth.currentUser!.id,
            'reviewed_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', order['id'].toString());

      if (!mounted) return;
      showMessage(
        context,
        status == 'paid'
            ? 'تم اعتماد الدفع وتفعيل اشتراك الطالب وإيداع حصة المدرّس!'
            : 'تم رفض طلب الدفع',
      );
      await loadAll();
    } on PostgrestException catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر التحديث: ${e.message}', isError: true);
      }
    }
  }

  Future<void> viewReceipt(String path) async {
    try {
      final signedUrl =
          await supabase.storage.from('receipts').createSignedUrl(path, 600);
      if (!mounted) return;
      await openExternalLink(context, signedUrl);
    } catch (_) {
      if (mounted) {
        showMessage(context, 'تعذر فتح صورة الإيصال', isError: true);
      }
    }
  }

  Future<void> addPaymentMethod() async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _PaymentMethodDialog(),
    );
    if (data == null || !mounted) return;
    try {
      await supabase.from('payment_methods').insert(data);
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

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة المدفوعات والاشتراكات'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'طلبات الدفع'),
              Tab(text: 'وسائل الدفع'),
            ],
          ),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  RefreshIndicator(
                    onRefresh: loadAll,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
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
                          final courseTitle =
                              ((o['courses'] as Map?)?['title'] ?? 'دورة')
                                  .toString();
                          final receipt =
                              (o['receipt_path'] ?? '').toString();

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(15),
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
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                      Chip(label: Text(status)),
                                    ],
                                  ),
                                  Text(
                                    'الطالب: ${userNames[o['student_id'].toString()] ?? 'طالب'}',
                                  ),
                                  Text(
                                    'المبلغ: ${o['amount']} ${o['currency']}  •  الوسيلة: ${o['payment_method'] ?? '-'}',
                                  ),
                                  if ((o['payment_reference'] ?? '')
                                      .toString()
                                      .isNotEmpty)
                                    SelectableText(
                                      'رقم المرجع/الحوالة: ${o['payment_reference']}',
                                    ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      if (receipt.isNotEmpty)
                                        OutlinedButton.icon(
                                          onPressed: () => viewReceipt(receipt),
                                          icon: const Icon(Icons.receipt_long),
                                          label: const Text('عرض الإيصال'),
                                        ),
                                      if (status == 'pending' ||
                                          status == 'under_review') ...[
                                        FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: Colors.green,
                                          ),
                                          onPressed: () =>
                                              updateOrderStatus(o, 'paid'),
                                          icon: const Icon(Icons.check),
                                          label: const Text('اعتماد وتفعيل'),
                                        ),
                                        TextButton.icon(
                                          onPressed: () =>
                                              updateOrderStatus(o, 'rejected'),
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
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: LamhahColors.navy,
                        ),
                        onPressed: addPaymentMethod,
                        icon: const Icon(Icons.add),
                        label: const Text('إضافة وسيلة دفع جديدة'),
                      ),
                      const SizedBox(height: 14),
                      ...methods.map((m) {
                        final active = m['is_active'] == true;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: SwitchListTile(
                            value: active,
                            onChanged: (_) => toggleMethod(m),
                            title: Text(
                              m['name'].toString(),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${m['account_details']}\n${m['instructions']}',
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _PaymentMethodDialog extends StatefulWidget {
  const _PaymentMethodDialog();

  @override
  State<_PaymentMethodDialog> createState() => _PaymentMethodDialogState();
}

class _PaymentMethodDialogState extends State<_PaymentMethodDialog> {
  final nameCtrl = TextEditingController();
  final detailsCtrl = TextEditingController();
  final instCtrl = TextEditingController();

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
      title: const Text('إضافة وسيلة دفع'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: appInput('اسم الوسيلة (مثال: الكريمي)', Icons.payment),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: detailsCtrl,
              maxLines: 2,
              decoration: appInput('رقم الحساب واسم المستفيد', Icons.numbers),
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
            if (nameCtrl.text.trim().isEmpty) return;
            Navigator.pop(context, {
              'name': nameCtrl.text.trim(),
              'account_details': detailsCtrl.text.trim(),
              'instructions': instCtrl.text.trim(),
              'is_active': true,
            });
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}

// ======================================================
// INSTRUCTOR WALLET & PAYOUTS + ADMIN PAYOUT RELEASE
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
      showMessage(context, 'تم إرسال طلب السحب للمراجعة');
      await loadWallet();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avail = wallet?['available_balance'] ?? 0;
    final pending = wallet?['pending_balance'] ?? 0;
    final total = wallet?['total_earned'] ?? 0;
    final curr = wallet?['currency'] ?? 'USD';

    return Scaffold(
      appBar: AppBar(title: const Text('محفظة الأرباح')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: requestPayout,
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.payments_outlined),
        label: const Text('طلب سحب رصيد'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadWallet,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  buildGradientBanner(
                    title: 'الرصيد المتاح للسحب: $avail $curr',
                    subtitle: 'الرصيد المعلّق قيد المراجعة: $pending $curr',
                    badge: 'إجمالي الأرباح المحققة: $total $curr',
                  ),
                  const SizedBox(height: 18),
                  if (payouts.isNotEmpty) ...[
                    const Text(
                      'طلبات السحب',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: LamhahColors.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...payouts.map(
                      (p) => Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.outbound_outlined,
                            color: LamhahColors.blue,
                          ),
                          title: Text('${p['amount']} ${p['currency']}'),
                          subtitle: Text(
                            '${p['payout_method']} • ${formatDateAr(p['created_at'])}',
                          ),
                          trailing: Chip(label: Text(p['status'].toString())),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const Text(
                    'سجل الحركات المالية',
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
                  ...transactions.map(
                    (tx) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(tx['note'].toString()),
                        subtitle: Text(formatDateAr(tx['created_at'])),
                        trailing: Text(
                          '${tx['instructor_amount']} ${tx['currency']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: LamhahColors.navy,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
    return AlertDialog(
      title: const Text('طلب سحب أرباح'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: appInput('المبلغ المطلوب سحبه', Icons.attach_money),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: methodCtrl,
              decoration: appInput('طريقة الاستلام (بنك/حوالة)', Icons.payment),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: detailsCtrl,
              maxLines: 2,
              decoration: appInput('تفاصيل الحساب المستلم', Icons.notes),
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
          child: const Text('إرسال الطلب'),
        ),
      ],
    );
  }
}

// ======================================================
// ADMIN USERS, ANNOUNCEMENTS & INSTRUCTOR PAYOUTS
// ======================================================

class AdminUsersAndFinancePage extends StatefulWidget {
  const AdminUsersAndFinancePage({super.key});

  @override
  State<AdminUsersAndFinancePage> createState() =>
      _AdminUsersAndFinancePageState();
}

class _AdminUsersAndFinancePageState extends State<AdminUsersAndFinancePage> {
  bool loading = true;
  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> wallets = [];
  List<Map<String, dynamic>> payouts = [];
  List<Map<String, dynamic>> announcements = [];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      final uRows = await supabase
          .from('profiles')
          .select('*')
          .order('created_at', ascending: false);
      final wRows = await supabase.from('instructor_wallets').select('*');
      final pRows = await supabase
          .from('payout_requests')
          .select('*')
          .order('created_at', ascending: false);
      final aRows = await supabase
          .from('announcements')
          .select('*')
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        users = List<Map<String, dynamic>>.from(uRows);
        wallets = List<Map<String, dynamic>>.from(wRows);
        payouts = List<Map<String, dynamic>>.from(pRows);
        announcements = List<Map<String, dynamic>>.from(aRows);
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'تعذر تحميل بيانات المستخدمين', isError: true);
    }
  }

  Future<void> toggleUserStatus(Map<String, dynamic> u) async {
    if (u['id'] == supabase.auth.currentUser?.id) {
      showMessage(context, 'لا يمكنك إيقاف حسابك الشخصي', isError: true);
      return;
    }
    final next = u['account_status'] == 'active' ? 'suspended' : 'active';
    try {
      await supabase
          .from('profiles')
          .update({'account_status': next})
          .eq('id', u['id'].toString());
      await loadData();
    } catch (_) {}
  }

  Future<void> releasePendingEarnings(Map<String, dynamic> w) async {
    final pending = num.tryParse(w['pending_balance'].toString()) ?? 0;
    if (pending <= 0) return;

    try {
      await supabase.rpc(
        'admin_release_instructor_earnings',
        params: {
          'p_instructor_id': w['instructor_id'].toString(),
          'p_amount': pending,
        },
      );
      if (!mounted) return;
      showMessage(context, 'تم تحرير الأرباح المعلقة إلى الرصيد المتاح!');
      await loadData();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  Future<void> processPayout(Map<String, dynamic> p, String newStatus) async {
    try {
      await supabase
          .from('payout_requests')
          .update({
            'status': newStatus,
            'reviewed_by': supabase.auth.currentUser!.id,
            'reviewed_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', p['id'].toString());
      await loadData();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    }
  }

  Future<void> addAnnouncement() async {
    final res = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _AnnouncementDialog(),
    );
    if (res == null || !mounted) return;
    try {
      await supabase.from('announcements').insert({
        ...res,
        'created_by': supabase.auth.currentUser!.id,
      });
      await loadData();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final nameById = {
      for (final u in users)
        u['id'].toString(): (u['full_name'] ?? 'مستخدم').toString(),
    };

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('المستخدمون والمحافظ والإعلانات'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'المستخدمون'),
              Tab(text: 'أرباح المدرّسين'),
              Tab(text: 'الإعلانات'),
            ],
          ),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final u = users[index];
                      final active = u['account_status'] == 'active';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: LamhahColors.softBlue,
                            child: Text(
                              (u['role'] ?? 'S')
                                  .toString()
                                  .substring(0, 1)
                                  .toUpperCase(),
                            ),
                          ),
                          title: Text(
                            (u['full_name'] ?? 'مستخدم').toString(),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'الصلاحية: ${u['role']}  •  الهاتف: ${u['phone'] ?? '-'}',
                          ),
                          trailing: TextButton(
                            onPressed: () => toggleUserStatus(u),
                            child: Text(
                              active ? 'نشط (إيقاف)' : 'موقوف (تفعيل)',
                              style: TextStyle(
                                color: active ? Colors.green : Colors.red,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      const Text(
                        'محافظ المدرّسين (تحرير الأرباح المعلقة):',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...wallets.map((w) {
                        final id = w['instructor_id'].toString();
                        final pending =
                            num.tryParse(w['pending_balance'].toString()) ?? 0;
                        return Card(
                          child: ListTile(
                            title: Text(nameById[id] ?? 'مدرّس'),
                            subtitle: Text(
                              'معلق: ${w['pending_balance']}  •  متاح: ${w['available_balance']} ${w['currency']}',
                            ),
                            trailing: pending > 0
                                ? FilledButton(
                                    onPressed: () => releasePendingEarnings(w),
                                    child: const Text('اعتماد المعلق'),
                                  )
                                : null,
                          ),
                        );
                      }),
                      const Divider(height: 28),
                      const Text(
                        'طلبات سحب الأرباح:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...payouts.map((p) {
                        final st = p['status'].toString();
                        return Card(
                          child: ListTile(
                            title: Text(
                              '${nameById[p['instructor_id'].toString()] ?? 'مدرّس'} - ${p['amount']} ${p['currency']}',
                            ),
                            subtitle: Text(
                              '${p['payout_method']}: ${p['payout_details']}\nالحالة: $st',
                            ),
                            isThreeLine: true,
                            trailing: st == 'pending'
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'تم التحويل',
                                        onPressed: () =>
                                            processPayout(p, 'paid'),
                                        icon: const Icon(
                                          Icons.check_circle,
                                          color: Colors.green,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'رفض',
                                        onPressed: () =>
                                            processPayout(p, 'rejected'),
                                        icon: const Icon(
                                          Icons.cancel,
                                          color: Colors.red,
                                        ),
                                      ),
                                    ],
                                  )
                                : null,
                          ),
                        );
                      }),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: LamhahColors.navy,
                        ),
                        onPressed: addAnnouncement,
                        icon: const Icon(Icons.campaign),
                        label: const Text('نشر إعلان جديد للطلاب والمدرّسين'),
                      ),
                      const SizedBox(height: 12),
                      ...announcements.map((a) {
                        return Card(
                          child: ListTile(
                            title: Text(
                              a['title'].toString(),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(a['body'].toString()),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () async {
                                await supabase
                                    .from('announcements')
                                    .delete()
                                    .eq('id', a['id'].toString());
                                loadData();
                              },
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _AnnouncementDialog extends StatefulWidget {
  const _AnnouncementDialog();

  @override
  State<_AnnouncementDialog> createState() => _AnnouncementDialogState();
}

class _AnnouncementDialogState extends State<_AnnouncementDialog> {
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
