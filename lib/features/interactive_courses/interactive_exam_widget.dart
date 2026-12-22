import 'package:flutter/material.dart';
import '../../core/app_core.dart';

class InteractiveExamWidget extends StatefulWidget {
  final Map<String, dynamic> course;
  final List<Map<String, dynamic>> exam;
  final String certificateNote;

  const InteractiveExamWidget({
    super.key,
    required this.course,
    required this.exam,
    this.certificateNote = 'شهادة إتمام تعليمية — أكاديمية لمحة الطبية',
  });

  @override
  State<InteractiveExamWidget> createState() => _InteractiveExamWidgetState();
}

class _InteractiveExamWidgetState extends State<InteractiveExamWidget> {
  static const _navyDark = Color(0xFF07162B);
  static const _gold = Color(0xFFD4AF37);
  static const _goldLight = Color(0xFFF5D76E);

  final Map<int, int> _answers = {};
  bool _submitted = false;
  String? _retakeStatus; // null | pending | approved | rejected
  String? _approvedRequestId;
  bool _loadingRetake = false;

  int get _passPct => (widget.course['pass_percentage'] as num?)?.toInt() ?? 70;
  int get _retakeFeeYer =>
      (widget.course['retake_fee_yer'] as num?)?.toInt() ?? 0;
  String get _courseId => (widget.course['id'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    _loadRetakeStatus();
  }

  Future<void> _loadRetakeStatus() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null || _courseId.isEmpty) return;
    setState(() => _loadingRetake = true);
    try {
      final rows = await supabase
          .from('interactive_exam_retake_requests')
          .select('id, status, used')
          .eq('user_id', uid)
          .eq('course_id', _courseId)
          .eq('used', false)
          .order('created_at', ascending: false)
          .limit(1);
      final list = List<Map<String, dynamic>>.from(rows as List);
      if (!mounted) return;
      setState(() {
        if (list.isNotEmpty) {
          _retakeStatus = (list.first['status'] ?? '').toString();
          _approvedRequestId =
              _retakeStatus == 'approved' ? list.first['id'].toString() : null;
        } else {
          _retakeStatus = null;
          _approvedRequestId = null;
        }
        _loadingRetake = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingRetake = false);
    }
  }

  Future<void> _openRetakePaymentSheet() async {
    List<Map<String, dynamic>> methods = [];
    try {
      final rows = await supabase
          .from('payment_accounts')
          .select('id, bank_name, account_name, account_number')
          .eq('is_active', true);
      methods = List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {}

    if (!mounted) return;
    String selectedMethod = methods.isNotEmpty
        ? '${methods.first['bank_name']} — ${methods.first['account_number']}'
        : 'تحويل بنكي / محفظة إلكترونية';
    final noteCtrl = TextEditingController();
    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            margin: EdgeInsets.fromLTRB(
              12,
              48,
              12,
              MediaQuery.of(ctx).viewInsets.bottom + 12,
            ),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF07162B), Color(0xFF0F2A43)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _gold, width: 1.5),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'دفع رسوم إعادة الاختبار',
                    style: TextStyle(
                      color: _goldLight,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'رسوم إعادة المحاولة المحددة من الإدارة: $_retakeFeeYer ريال يمني. اختر طريقة الدفع وأدخل رقم الحوالة/إثبات الدفع، وسيتم فتح إعادة الاختبار فور موافقة الإدارة.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (methods.isNotEmpty) ...[
                    const Text(
                      'طرق الدفع المعتمدة:',
                      style: TextStyle(
                        color: _goldLight,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final m in methods)
                      RadioListTile<String>(
                        dense: true,
                        value: '${m['bank_name']} — ${m['account_number']}',
                        groupValue: selectedMethod,
                        activeColor: _gold,
                        onChanged: (v) => setModal(() => selectedMethod = v!),
                        title: Text(
                          '${m['bank_name']} (${m['account_name'] ?? ''})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        subtitle: Text(
                          'رقم الحساب: ${m['account_number']}',
                          style: const TextStyle(
                            color: _goldLight,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'رقم الحوالة / إثبات الدفع / اسم المحوّل',
                      labelStyle: const TextStyle(color: Colors.white70),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.08),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            if (noteCtrl.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'يرجى إدخال رقم الحوالة أو تفاصيل إثبات الدفع',
                                  ),
                                ),
                              );
                              return;
                            }
                            final uid = supabase.auth.currentUser?.id;
                            if (uid == null) return;
                            setModal(() => saving = true);
                            try {
                              await supabase
                                  .from('interactive_exam_retake_requests')
                                  .insert({
                                'user_id': uid,
                                'course_id': _courseId,
                                'amount_yer': _retakeFeeYer,
                                'payment_method': selectedMethod,
                                'receipt_note': noteCtrl.text.trim(),
                                'status': 'pending',
                              });
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              await _loadRetakeStatus();
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'تم إرسال إثبات الدفع بنجاح — بانتظار موافقة الإدارة',
                                  ),
                                ),
                              );
                            } catch (e) {
                              setModal(() => saving = false);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('خطأ: $e')),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: _navyDark,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    icon: const Icon(Icons.send_rounded),
                    label: Text(
                      saving
                          ? 'جاري الإرسال...'
                          : 'إرسال إثبات الدفع ($_retakeFeeYer ريال)',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _consumeApprovedRetakeAndReset() async {
    if (_approvedRequestId != null) {
      try {
        await supabase
            .from('interactive_exam_retake_requests')
            .update({'used': true})
            .eq('id', _approvedRequestId!);
      } catch (_) {}
    }
    setState(() {
      _submitted = false;
      _answers.clear();
      _retakeStatus = null;
      _approvedRequestId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    var correctCount = 0;
    for (var i = 0; i < widget.exam.length; i++) {
      final ans = _answers[i];
      final corr = (widget.exam[i]['correct_index'] as num?)?.toInt() ?? 0;
      if (ans != null && ans == corr) correctCount++;
    }
    final pct =
        widget.exam.isEmpty ? 0.0 : (correctCount / widget.exam.length) * 100;
    final passed = _submitted && pct >= _passPct;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _navyDark.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _gold.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              const Icon(Icons.verified_user_rounded, color: _navyDark, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'شرط النجاح وإصدار الشهادة: $_passPct% فأعلى • أُجيب: ${_answers.length}/${widget.exam.length}${_retakeFeeYer > 0 ? ' • رسوم الإعادة: $_retakeFeeYer ريال' : ''}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: _navyDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_submitted) ...[
          Container(
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: passed
                    ? const [Color(0xFF064E3B), Color(0xFF047857)]
                    : const [Color(0xFF7F1D1D), Color(0xFF991B1B)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _gold, width: 1.5),
            ),
            child: Column(
              children: [
                Icon(
                  passed
                      ? Icons.workspace_premium_rounded
                      : Icons.cancel_rounded,
                  color: _goldLight,
                  size: 42,
                ),
                const SizedBox(height: 8),
                Text(
                  passed
                      ? 'مبروك! اجتزت الاختبار بنسبة ${pct.toStringAsFixed(0)}% ($correctCount/${widget.exam.length})'
                      : 'لم تجتز الاختبار — نتيجتك ${pct.toStringAsFixed(0)}% (شرط النجاح $_passPct% فأعلى)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  passed
                      ? widget.certificateNote
                      : 'للحفاظ على نزاهة الاختبار، لا تُعرض الإجابات الصحيحة عند الرسوب.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _goldLight, fontSize: 11.8),
                ),
              ],
            ),
          ),
        ],
        for (var i = 0; i < widget.exam.length; i++)
          Builder(
            builder: (_) {
              final q = widget.exam[i];
              final opts =
                  List<String>.from((q['options'] as List?) ?? const []);
              final corr = (q['correct_index'] as num?)?.toInt() ?? 0;
              final sel = _answers[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${i + 1}. ${q['question'] ?? ''}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _navyDark,
                          fontSize: 13.5,
                        ),
                      ),
                      for (var oi = 0; oi < opts.length; oi++)
                        RadioListTile<int>(
                          dense: true,
                          value: oi,
                          groupValue: sel,
                          activeColor: _navyDark,
                          onChanged: _submitted
                              ? null
                              : (v) => setState(() => _answers[i] = v!),
                          title: Text(
                            opts[oi],
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: passed && oi == corr
                                  ? FontWeight.w900
                                  : FontWeight.normal,
                              color: passed && oi == corr
                                  ? const Color(0xFF047857)
                                  : null,
                            ),
                          ),
                        ),
                      if (passed)
                        Text(
                          'التفسير: ${q['explanation'] ?? ''}',
                          style: const TextStyle(
                            fontSize: 11.8,
                            color: Colors.black87,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: 6),
        if (!_submitted)
          ElevatedButton.icon(
            onPressed: () {
              if (_answers.length < widget.exam.length) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'يرجى الإجابة على جميع الأسئلة أولاً (${_answers.length}/${widget.exam.length})',
                    ),
                  ),
                );
                return;
              }
              setState(() => _submitted = true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _navyDark,
              foregroundColor: _goldLight,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.check_circle_rounded),
            label: const Text(
              'اعتماد الإجابات وإصدار النتيجة',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
            ),
          )
        else if (!passed) ...[
          if (_retakeFeeYer <= 0)
            ElevatedButton.icon(
              onPressed: () => setState(() {
                _submitted = false;
                _answers.clear();
              }),
              style: ElevatedButton.styleFrom(
                backgroundColor: _navyDark,
                foregroundColor: _goldLight,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text(
                'إعادة الاختبار',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            )
          else if (_loadingRetake)
            const Center(child: CircularProgressIndicator())
          else if (_retakeStatus == 'approved')
            ElevatedButton.icon(
              onPressed: _consumeApprovedRetakeAndReset,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF047857),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.lock_open_rounded),
              label: const Text(
                'تمت موافقة الإدارة ✓ — ابدأ إعادة الاختبار الآن',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            )
          else if (_retakeStatus == 'pending')
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: const Text(
                '⏳ طلب رسوم إعادة الاختبار قيد المراجعة — سيتم فتح الإعادة تلقائياً فور موافقة الإدارة.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF92400E),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: _openRetakePaymentSheet,
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: _navyDark,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.receipt_long_rounded),
              label: Text(
                'دفع رسوم إعادة الاختبار ($_retakeFeeYer ريال) لإعادة المحاولة',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
        ],
      ],
    );
  }
}
