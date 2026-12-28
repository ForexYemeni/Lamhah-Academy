import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../interactive_courses/interactive_exam_widget.dart';

/// Comprehensive End-of-Semester Exam + 4K Accredited Semester Certificate
class AcademicSemesterExamPage extends StatefulWidget {
  final Map<String, dynamic> specialty;
  final int levelNumber;
  final int semesterNumber;
  final Map<String, dynamic> pricing;

  const AcademicSemesterExamPage({
    super.key,
    required this.specialty,
    required this.levelNumber,
    required this.semesterNumber,
    required this.pricing,
  });

  @override
  State<AcademicSemesterExamPage> createState() =>
      _AcademicSemesterExamPageState();
}

class _AcademicSemesterExamPageState extends State<AcademicSemesterExamPage> {
  static const _navyDark = Color(0xFF0A1931);
  static const _gold = Color(0xFFD4AF37);
  static const _goldSoft = Color(0xFFF3E5AB);
  static const _crimson = Color(0xFFDC2626);

  bool _loading = true;
  bool _needsRetakePayment = false;
  bool _retakePending = false;
  List<Map<String, dynamic>> _questions = [];

  @override
  void initState() {
    super.initState();
    _loadExam();
  }

  Future<void> _loadExam() async {
    setState(() => _loading = true);
    try {
      final client = Supabase.instance.client;
      final uid = client.auth.currentUser?.id;

      // 1. Check previous failed attempts & retake approval
      if (uid != null) {
        final attempts = await client
            .from('academic_semester_exam_attempts')
            .select()
            .eq('user_id', uid)
            .eq('specialty_id', widget.specialty['id'])
            .eq('level_number', widget.levelNumber)
            .eq('semester_number', widget.semesterNumber)
            .order('created_at', ascending: false);
        final list = List<Map<String, dynamic>>.from(attempts as List);
        final hasFailed = list.isNotEmpty && list.first['passed'] != true;
        final retakeFee = int.tryParse('${widget.pricing['retake_fee_yer'] ?? 0}') ?? 0;

        if (hasFailed && retakeFee > 0) {
          final retakes = await client
              .from('academic_semester_enrollments')
              .select()
              .eq('user_id', uid)
              .eq('specialty_id', widget.specialty['id'])
              .eq('level_number', widget.levelNumber)
              .eq('semester_number', widget.semesterNumber)
              .eq('payment_type', 'retake')
              .order('created_at', ascending: false);
          final rList = List<Map<String, dynamic>>.from(retakes as List);
          final latestRetake = rList.isNotEmpty ? rList.first : null;
          final approvedAfterFail = latestRetake != null &&
              latestRetake['status'] == 'approved' &&
              (latestRetake['created_at'] ?? '')
                  .toString()
                  .compareTo((list.first['created_at'] ?? '').toString()) >
                  0;
          if (!approvedAfterFail) {
            _needsRetakePayment = true;
            _retakePending = latestRetake != null && latestRetake['status'] == 'pending';
          }
        }
      }

      // 2. Gather MCQs from all active subjects of this semester
      final subs = await client
          .from('academic_subjects')
          .select('id, name_ar')
          .eq('specialty_id', widget.specialty['id'])
          .eq('level_number', widget.levelNumber)
          .eq('semester_number', widget.semesterNumber);
      final subIds = (subs as List).map((e) => e['id'].toString()).toList();
      final collected = <Map<String, dynamic>>[];

      if (subIds.isNotEmpty) {
        final units = await client
            .from('academic_subject_units')
            .select('quiz_json')
            .inFilter('subject_id', subIds);
        for (final u in (units as List)) {
          final qj = u['quiz_json'];
          if (qj is List) {
            for (final item in qj) {
              if (item is Map) {
                final qText = (item['question'] ?? item['q'] ?? '').toString();
                final opts = (item['options'] as List?)?.map((e) => e.toString()).toList() ?? [];
                final ans = int.tryParse('${item['correct_index'] ?? item['correct'] ?? item['answer'] ?? 0}') ?? 0;
                final exp = (item['rationale'] ?? item['explanation'] ?? '').toString();
                if (qText.isNotEmpty && opts.length >= 2) {
                  collected.add({
                    'q': qText,
                    'options': opts,
                    'answer': ans,
                    'explanation': exp,
                  });
                }
              }
            }
          }
        }
      }
      collected.shuffle();
      if (mounted) {
        setState(() {
          _questions = collected.take(25).toList();
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _requestRetake() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('طلب سداد رسوم إعادة الاختبار'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('رسوم إعادة الاختبار: ${widget.pricing['retake_fee_yer'] ?? 500} ريال يمني'),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'رقم الحوالة / ملاحظة الدفع',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إرسال الطلب')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await Supabase.instance.client.from('academic_semester_enrollments').insert({
      'user_id': uid,
      'specialty_id': widget.specialty['id'],
      'level_number': widget.levelNumber,
      'semester_number': widget.semesterNumber,
      'status': 'pending',
      'payment_type': 'retake',
      'amount_yer': int.tryParse('${widget.pricing['retake_fee_yer'] ?? 500}') ?? 500,
      'receipt_note': noteCtrl.text.trim(),
    });
    await _loadExam();
  }

  @override
  Widget build(BuildContext context) {
    final specName = (widget.specialty['name_ar'] ?? 'التمريض').toString();
    final semLabel = widget.semesterNumber == 1 ? 'الترم الأول' : 'الترم الثاني';
    final passPct = int.tryParse('${widget.pricing['pass_percentage'] ?? 70}') ?? 70;
    final durMin = int.tryParse('${widget.pricing['exam_duration_minutes'] ?? 35}') ?? 35;

    final pseudoCourse = <String, dynamic>{
      'id': 'sem_${widget.specialty['id']}_L${widget.levelNumber}_S${widget.semesterNumber}',
      'title': 'إتمام $semLabel — المستوى ${widget.levelNumber} (تخصص $specName)',
      'pass_percentage': passPct,
      'exam_duration_minutes': durMin,
    };

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF2F6FB),
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          title: Text(
            '🎓 الاختبار الشامل — مستوى ${widget.levelNumber} ($semLabel)',
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _needsRetakePayment
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _gold, width: 1.5),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.lock_clock_rounded, color: _crimson, size: 48),
                            const SizedBox(height: 12),
                            const Text('مطلوب سداد رسوم إعادة الاختبار',
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: _navyDark)),
                            const SizedBox(height: 8),
                            Text(
                              _retakePending
                                  ? 'طلب إعادة الاختبار قيد المراجعة من الإدارة، سيتم فتح المحاولة فور الموافقة.'
                                  : 'لم تحقق نسبة النجاح المطلوبة ($passPct%) في المحاولة السابقة. يمكنك طلب فتح محاولة جديدة برسوم ${widget.pricing['retake_fee_yer'] ?? 500} ريال.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 13, height: 1.5),
                            ),
                            const SizedBox(height: 16),
                            if (!_retakePending)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _navyDark,
                                  foregroundColor: _goldSoft,
                                ),
                                onPressed: _requestRetake,
                                icon: const Icon(Icons.payment_rounded),
                                label: const Text('سداد رسوم إعادة الاختبار'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  )
                : _questions.isEmpty
                    ? const Center(child: Text('لا توجد أسئلة مضافة لمقررات هذا الترم بعد.'))
                    : InteractiveExamWidget(
                        course: pseudoCourse,
                        exam: _questions,
                        certificateNote:
                            'أكمل الطالب $semLabel — المستوى ${widget.levelNumber} من تخصص $specName بنجاح وتفوق — أكاديمية لمحة الطبية',
                        onExamPassed: (scorePct) async {
                          final uid = Supabase.instance.client.auth.currentUser?.id;
                          if (uid == null) return;
                          await Supabase.instance.client
                              .from('academic_semester_exam_attempts')
                              .insert({
                            'user_id': uid,
                            'specialty_id': widget.specialty['id'],
                            'level_number': widget.levelNumber,
                            'semester_number': widget.semesterNumber,
                            'score_pct': scorePct,
                            'passed': scorePct >= passPct,
                          });
                        },
                      ),
      ),
    );
  }
}

/// Luxury Paywall Card with Single Semester + Discounted Level Bundle (20–35% OFF)
class AcademicSemesterPaywallCard extends StatelessWidget {
  final Map<String, dynamic> specialty;
  final int levelNumber;
  final int semesterNumber;
  final Map<String, dynamic> pricing;
  final bool hasPendingRequest;
  final VoidCallback onSubmitted;

  const AcademicSemesterPaywallCard({
    super.key,
    required this.specialty,
    required this.levelNumber,
    required this.semesterNumber,
    required this.pricing,
    required this.hasPendingRequest,
    required this.onSubmitted,
  });

  static const _navyDark = Color(0xFF0A1931);
  static const _navy = Color(0xFF132F5C);
  static const _gold = Color(0xFFD4AF37);
  static const _goldSoft = Color(0xFFF3E5AB);

  Future<void> _openPaymentDialog(BuildContext context, String type, int amount) async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تسجيل الدخول أولاً لفتح الترم')),
      );
      return;
    }
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(type == 'level_bundle'
              ? 'فتح باقة المستوى $levelNumber كاملاً (الترمين)'
              : 'فتح الترم $semesterNumber — المستوى $levelNumber'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('المبلغ المطلوب: $amount ريال يمني',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'رقم الحوالة / اسم المودع',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إرسال طلب التفعيل')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await Supabase.instance.client.from('academic_semester_enrollments').insert({
      'user_id': uid,
      'specialty_id': specialty['id'],
      'level_number': levelNumber,
      'semester_number': semesterNumber,
      'status': 'pending',
      'payment_type': type,
      'amount_yer': amount,
      'receipt_note': noteCtrl.text.trim(),
    });
    onSubmitted();
  }

  @override
  Widget build(BuildContext context) {
    final price = int.tryParse('${pricing['price_yer'] ?? 1500}') ?? 1500;
    final disc = int.tryParse('${pricing['level_bundle_discount_pct'] ?? 30}') ?? 30;
    final bundleFull = price * 2;
    final bundleDiscounted = (bundleFull * (100 - disc) / 100).round();

    return Container(
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_navyDark, _navy]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold, width: 1.5),
      ),
      child: Column(
        children: [
          const Icon(Icons.workspace_premium_rounded, color: _goldSoft, size: 44),
          const SizedBox(height: 10),
          Text(
            'المستوى $levelNumber — الترم $semesterNumber (${specialty['name_ar']})',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            hasPendingRequest
                ? '⏳ طلب التفعيل الخاص بك قيد المراجعة من الإدارة، سيتم فتح المقررات والاختبار فور الموافقة.'
                : 'افتح جميع محاضرات ومقررات الترم + الاختبار الشامل + شهادة الإتمام المعتمدة 4K',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.5),
          ),
          if (!hasPendingRequest) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: _navyDark,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _openPaymentDialog(context, 'semester', price),
                child: Text('فتح هذا الترم فقط — $price ريال يمني',
                    style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: _navyDark,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _openPaymentDialog(context, 'level_bundle', bundleDiscounted),
                child: Text(
                  '🔥 فتح الترمين معاً (خصم $disc%) — $bundleDiscounted ريال بدلاً من $bundleFull',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Admin Pricing, Offers & Enrollment Approval Sheet
class AdminSemesterPricingPage extends StatefulWidget {
  final List<Map<String, dynamic>> specialties;
  const AdminSemesterPricingPage({super.key, required this.specialties});

  @override
  State<AdminSemesterPricingPage> createState() =>
      _AdminSemesterPricingPageState();
}

class _AdminSemesterPricingPageState extends State<AdminSemesterPricingPage> {
  static const Color _navy = Color(0xFF0A1931);
  static const Color _navyMid = Color(0xFF132F5C);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _goldSoft = Color(0xFFF3E5AB);
  static const Color _emerald = Color(0xFF059669);

  bool _loading = true;
  String? _errorMsg;
  String? _specId;
  List<Map<String, dynamic>> _pricing = [];

  @override
  void initState() {
    super.initState();
    _specId = widget.specialties.isNotEmpty
        ? widget.specialties.first['id'].toString()
        : null;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final client = Supabase.instance.client;
      if (_specId != null) {
        final pr = await client
            .from('academic_semester_pricing')
            .select()
            .eq('specialty_id', _specId!)
            .order('level_number')
            .order('semester_number');
        _pricing = List<Map<String, dynamic>>.from(pr as List);
      }
    } catch (e) {
      _errorMsg = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _quickToggleFree(Map<String, dynamic> row, bool makeFree) async {
    try {
      await Supabase.instance.client
          .from('academic_semester_pricing')
          .update({'is_free': makeFree})
          .eq('id', row['id']);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: makeFree ? _emerald : _navy,
            content: Text(makeFree
                ? '🎁 تم تحويل المستوى ${row['level_number']} الترم ${row['semester_number']} إلى عرض مجاني 100%'
                : '💳 تم تحويل المستوى ${row['level_number']} الترم ${row['semester_number']} إلى ترم مدفوع'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('تعذر التحديث: $e')));
      }
    }
  }

  Future<void> _editPricing(Map<String, dynamic> row) async {
    bool isFree = row['is_free'] == true;
    final priceCtrl = TextEditingController(text: '${row['price_yer'] ?? 1500}');
    final discCtrl = TextEditingController(text: '${row['level_bundle_discount_pct'] ?? 30}');
    final passCtrl = TextEditingController(text: '${row['pass_percentage'] ?? 70}');
    final retakeCtrl = TextEditingController(text: '${row['retake_fee_yer'] ?? 500}');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: _gold, width: 1.5),
            ),
            title: Row(
              children: [
                const Icon(Icons.tune_rounded, color: _gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'المستوى ${row['level_number']} — الترم ${row['semester_number']}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _navy,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: isFree
                          ? _emerald.withValues(alpha: 0.08)
                          : _gold.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isFree ? _emerald : _gold,
                      ),
                    ),
                    child: SwitchListTile(
                      value: isFree,
                      activeColor: _emerald,
                      title: Text(
                        isFree ? '🎁 عرض مجاني 100%' : '💳 ترم مدفوع',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 13.5),
                      ),
                      onChanged: (v) => setS(() => isFree = v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'سعر الترم الواحد (ريال يمني)',
                      prefixIcon: const Icon(Icons.payments_outlined, color: _gold),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: discCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'نسبة خصم باقة الترمين معاً (%)',
                      prefixIcon: const Icon(Icons.local_offer_outlined, color: _gold),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: passCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'نسبة النجاح في الاختبار الشامل (%)',
                      prefixIcon: const Icon(Icons.verified_outlined, color: _emerald),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: retakeCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'رسوم إعادة الاختبار عند الرسوب (ريال)',
                      prefixIcon: const Icon(Icons.refresh_rounded, color: _navy),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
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
                  foregroundColor: _goldSoft,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حفظ التعديلات',
                    style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) {
      await Supabase.instance.client
          .from('academic_semester_pricing')
          .update({
            'is_free': isFree,
            'price_yer': int.tryParse(priceCtrl.text.trim()) ?? 1500,
            'level_bundle_discount_pct': int.tryParse(discCtrl.text.trim()) ?? 30,
            'pass_percentage': int.tryParse(passCtrl.text.trim()) ?? 70,
            'retake_fee_yer': int.tryParse(retakeCtrl.text.trim()) ?? 500,
          })
          .eq('id', row['id']);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final freeCount = _pricing.where((e) => e['is_free'] == true).length;
    final paidCount = _pricing.length - freeCount;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          backgroundColor: _navy,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text(
            '👑 إدارة التسعير والعروض الجامعية',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: _goldSoft),
              onPressed: _load,
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_navy, _navyMid],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.specialties.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final s = widget.specialties[i];
                        final id = s['id'].toString();
                        final selected = id == _specId;
                        return InkWell(
                          onTap: () {
                            setState(() => _specId = id);
                            _load();
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: selected
                                  ? const LinearGradient(
                                      colors: [_gold, Color(0xFFB8860B)])
                                  : null,
                              color: selected
                                  ? null
                                  : Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected
                                    ? _goldSoft
                                    : Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Text(
                              (s['name_ar'] ?? '').toString(),
                              style: TextStyle(
                                color: selected ? _navy : Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _statPill('🎁 مجاني', '$freeCount أترم', _emerald),
                      const SizedBox(width: 8),
                      _statPill('💳 مدفوع', '$paidCount أترم', _gold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: _gold.withValues(alpha: 0.4)),
                          ),
                          child: const Text(
                            '💳 طلبات الدفع تصل لقسم المدفوعات المركزي',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _goldSoft,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMsg != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.error_outline,
                                    color: Colors.red, size: 42),
                                const SizedBox(height: 8),
                                Text('تعذر تحميل التسعير: $_errorMsg',
                                    textAlign: TextAlign.center),
                                const SizedBox(height: 10),
                                ElevatedButton(
                                  onPressed: _load,
                                  child: const Text('إعادة المحاولة'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _pricing.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('لا توجد سجلات تسعير لهذا التخصص'),
                                  const SizedBox(height: 10),
                                  ElevatedButton(
                                    onPressed: _load,
                                    child: const Text('تحديث'),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(14),
                              itemCount: _pricing.length,
                              itemBuilder: (_, i) {
                                final row = _pricing[i];
                                final free = row['is_free'] == true;
                                final price = (row['price_yer'] as num?)?.toInt() ?? 1500;
                                final disc = (row['level_bundle_discount_pct'] as num?)?.toInt() ?? 30;
                                final bundle = ((price * 2) * (100 - disc) / 100).round();
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: free
                                          ? _emerald.withValues(alpha: 0.7)
                                          : _gold.withValues(alpha: 0.8),
                                      width: 1.4,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: _navy.withValues(alpha: 0.06),
                                        blurRadius: 12,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                  colors: [_navy, _navyMid]),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              'المستوى ${row['level_number']} — الترم ${row['semester_number']}',
                                              style: const TextStyle(
                                                color: _goldSoft,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            free ? 'مجاني 🎁' : 'مدفوع 💳',
                                            style: TextStyle(
                                              color: free ? _emerald : _navy,
                                              fontWeight: FontWeight.w900,
                                              fontSize: 12,
                                            ),
                                          ),
                                          Switch(
                                            value: free,
                                            activeColor: _emerald,
                                            onChanged: (v) =>
                                                _quickToggleFree(row, v),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          _infoChip(
                                            free
                                                ? '🎁 السعر: مجاني 100%'
                                                : '💳 الترم: $price ريال',
                                            free ? _emerald : _navy,
                                          ),
                                          if (!free)
                                            _infoChip(
                                              '🔥 باقة الترمين (-$disc%): $bundle ريال',
                                              const Color(0xFFB45309),
                                            ),
                                          _infoChip(
                                            '🎯 النجاح: ${row['pass_percentage']}%',
                                            const Color(0xFF1D4ED8),
                                          ),
                                          _infoChip(
                                            '🔄 الإعادة: ${row['retake_fee_yer']} ريال',
                                            const Color(0xFF475569),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: _navy,
                                            foregroundColor: _goldSoft,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 11),
                                            shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12)),
                                          ),
                                          onPressed: () => _editPricing(row),
                                          icon: const Icon(Icons.tune_rounded,
                                              size: 18),
                                          label: const Text(
                                            'تخصيص السعر والخصم والاختبار',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w900),
                                          ),
                                        ),
                                      ),
                                    ],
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

  Widget _statPill(String title, String val, Color c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withValues(alpha: 0.6)),
      ),
      child: Text(
        '$title: $val',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 11.5,
        ),
      ),
    );
  }

  Widget _infoChip(String text, Color c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.withValues(alpha: 0.28)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: c,
          fontWeight: FontWeight.w800,
          fontSize: 11.5,
        ),
      ),
    );
  }
}
