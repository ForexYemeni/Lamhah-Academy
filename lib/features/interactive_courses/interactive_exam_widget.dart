import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_core.dart';
import '../certificates/certificate_view_page.dart';

class InteractiveExamWidget extends StatefulWidget {
  final Map<String, dynamic> course;
  final List<Map<String, dynamic>> exam;
  final String certificateNote;
  final void Function(int scorePct)? onExamPassed;
  final void Function(int scorePct, String? certCode, String studentName)?
      onExamPassedWithCertificate;

  const InteractiveExamWidget({
    super.key,
    required this.course,
    required this.exam,
    this.certificateNote = 'أكاديمية لمحة الطبية — LAMHAH ACADEMY',
    this.onExamPassed,
    this.onExamPassedWithCertificate,
  });

  @override
  State<InteractiveExamWidget> createState() => _InteractiveExamWidgetState();
}

class _InteractiveExamWidgetState extends State<InteractiveExamWidget>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  @override
  bool get wantKeepAlive => true;
  static const _navyDark = Color(0xFF07162B);
  static const _navy = Color(0xFF0F2A43);
  static const _blue = Color(0xFF173B5E);
  static const _gold = Color(0xFF06B6D4);
  static const _goldLight = Color(0xFF22D3EE);

  final Map<int, int> _answers = {};
  List<Map<String, dynamic>> _shuffledExam = [];
  Timer? _examTimer;
  int _remainingSeconds = 0;
  DateTime? _cooldownUntil;
  bool _examStarted = false;
  bool _handlingViolation = false;
  String? _activeAttemptId;
  String? _failureReason;
  bool _loadingInit = false;
  bool _submitted = false;
  bool _examLocked = false;
  bool _passedPersisted = false;
  int _lastScorePct = 0;
  String? _certCode;
  String _studentName = 'الطالب';
  String? _latestAttemptId;
  String? _retakeStatus; // null | pending | approved | rejected
  String? _approvedRequestId;

  int get _passPct => (widget.course['pass_percentage'] as num?)?.toInt() ?? 70;
  int get _retakeFeeYer =>
      (widget.course['retake_fee_yer'] as num?)?.toInt() ?? 0;
  String get _courseId => (widget.course['id'] ?? '').toString();

  /// Clean course title for certificate WITHOUT "دورة تفاعلية" / "التفاعلية"
  String get _cleanCertCourseTitle {
    final raw = (widget.course['title'] ?? '').toString();
    return raw
        .replaceAll('دورة تفاعلية', '')
        .replaceAll('التفاعلية', '')
        .replaceAll('التفاعلي', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _prepareShuffledExam();
    _loadState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _examTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_examStarted || _submitted || _passedPersisted || _examLocked || _handlingViolation) {
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _failForCheating('الخروج من شاشة الاختبار أو تبديل التطبيق/التبويب (محاولة غش)');
    }
  }

  Future<void> _startStrictExam() async {
    final uid = supabase.auth.currentUser?.id;
    _prepareShuffledExam(startTimer: true);
    String? insertedId;
    if (uid != null && _courseId.isNotEmpty) {
      try {
        final row = await supabase
            .from('interactive_exam_attempts')
            .insert({
              'user_id': uid,
              'course_id': _courseId,
              'score_pct': 0,
              'passed': false,
              'locked': false,
              'status': 'in_progress',
            })
            .select('id')
            .single();
        insertedId = row['id']?.toString();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _activeAttemptId = insertedId;
      _examStarted = true;
      _submitted = false;
      _failureReason = null;
      _answers.clear();
    });
  }

  Future<void> _failForCheating(String reason) async {
    if (_handlingViolation || _submitted || _passedPersisted) return;
    _handlingViolation = true;
    _examTimer?.cancel();
    final uid = supabase.auth.currentUser?.id;
    final shouldLock = _retakeFeeYer > 0;
    try {
      if (uid != null && _courseId.isNotEmpty) {
        if (_activeAttemptId != null) {
          await supabase
              .from('interactive_exam_attempts')
              .update({
                'score_pct': 0,
                'passed': false,
                'locked': shouldLock,
                'status': 'cheating_violation',
                'failure_reason': reason,
              })
              .eq('id', _activeAttemptId!);
        } else {
          final row = await supabase
              .from('interactive_exam_attempts')
              .insert({
                'user_id': uid,
                'course_id': _courseId,
                'score_pct': 0,
                'passed': false,
                'locked': shouldLock,
                'status': 'cheating_violation',
                'failure_reason': reason,
              })
              .select('id')
              .single();
          _latestAttemptId = row['id']?.toString();
        }
        if (_approvedRequestId != null) {
          await supabase
              .from('interactive_exam_retake_requests')
              .update({'used': true})
              .eq('id', _approvedRequestId!);
        }
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _examStarted = false;
      _submitted = true;
      _passedPersisted = false;
      _lastScorePct = 0;
      _examLocked = shouldLock;
      _failureReason = reason;
      _latestAttemptId = _activeAttemptId ?? _latestAttemptId;
      _activeAttemptId = null;
      _handlingViolation = false;
    });
  }

  void _prepareShuffledExam({bool startTimer = false}) {
    final rng = Random();
    final copy = widget.exam.map((q) {
      final opts = List<String>.from((q['options'] as List?) ?? const []);
      final qText = (q['question'] ?? q['q'] ?? q['prompt'] ?? q['stem'] ?? q['title'] ?? '').toString().trim();
      final origCorrect = ((q['correct_index'] ?? q['correct'] ?? q['correctIndex'] ?? q['answer'] ?? 0) as num).toInt();
      final indexed = opts.asMap().entries.toList()..shuffle(rng);
      final newOpts = indexed.map((e) => e.value).toList();
      final newCorrect = indexed.indexWhere((e) => e.key == origCorrect);
      return {
        ...q,
        'question': qText,
        'options': newOpts,
        'correct_index': newCorrect >= 0 ? newCorrect : 0,
      };
    }).toList()
      ..shuffle(rng);
    _shuffledExam = copy;
    final customMins = (widget.course['exam_duration_minutes'] as num?)?.toInt();
    final totalSecs = (customMins != null && customMins > 0)
        ? customMins * 60
        : _shuffledExam.length * 60;
    _remainingSeconds = totalSecs.clamp(60, 10800);
    _examTimer?.cancel();
    if (startTimer && _shuffledExam.isNotEmpty) {
      _examTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || !_examStarted || _submitted || _passedPersisted || _examLocked || _cooldownUntil != null) {
          return;
        }
        if (_remainingSeconds <= 1) {
          t.cancel();
          setState(() => _remainingSeconds = 0);
          _submitExam(forceTimeout: true);
        } else {
          setState(() => _remainingSeconds--);
        }
      });
    }
  }

  Future<void> _loadState() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null || _courseId.isEmpty) {
      if (mounted) setState(() => _loadingInit = false);
      return;
    }
    try {
      final prof = await supabase
          .from('profiles')
          .select('full_name')
          .eq('id', uid)
          .maybeSingle();
      if (prof != null && (prof['full_name'] ?? '').toString().trim().isNotEmpty) {
        _studentName = prof['full_name'].toString().trim();
      }

      final attRows = await supabase
          .from('interactive_exam_attempts')
          .select('id, score_pct, passed, locked, certificate_code, created_at, status, failure_reason')
          .eq('user_id', uid)
          .eq('course_id', _courseId)
          .order('created_at', ascending: false)
          .limit(1);
      final attList = List<Map<String, dynamic>>.from(attRows as List);

      // Detect abandoned / refreshed in_progress exam attempt -> auto-fail!
      if (attList.isNotEmpty && (attList.first['status'] ?? '') == 'in_progress') {
        final abandonedId = attList.first['id'].toString();
        const reason = 'إغلاق أو تحديث صفحة الاختبار أثناء الحل (محاولة غش)';
        final shouldLock = _retakeFeeYer > 0;
        try {
          await supabase
              .from('interactive_exam_attempts')
              .update({
                'score_pct': 0,
                'passed': false,
                'locked': shouldLock,
                'status': 'cheating_violation',
                'failure_reason': reason,
              })
              .eq('id', abandonedId);
          attList[0]['score_pct'] = 0;
          attList[0]['passed'] = false;
          attList[0]['locked'] = shouldLock;
          attList[0]['status'] = 'cheating_violation';
          attList[0]['failure_reason'] = reason;
        } catch (_) {}
      }

      final reqRows = await supabase
          .from('interactive_exam_retake_requests')
          .select('id, status, used')
          .eq('user_id', uid)
          .eq('course_id', _courseId)
          .eq('used', false)
          .order('created_at', ascending: false)
          .limit(1);
      final reqList = List<Map<String, dynamic>>.from(reqRows as List);

      if (!mounted) return;
      setState(() {
        _cooldownUntil = null;
        if (attList.isNotEmpty) {
          final a = attList.first;
          _latestAttemptId = a['id'].toString();
          _lastScorePct = (a['score_pct'] as num?)?.toInt() ?? 0;
          _passedPersisted = a['passed'] == true;
          _examLocked = a['locked'] == true && !_passedPersisted;
          _certCode = a['certificate_code']?.toString();
          _failureReason = a['failure_reason']?.toString();
          if (!_passedPersisted && !_examLocked) {
            final dt = DateTime.tryParse((a['created_at'] ?? '').toString());
            if (dt != null) {
              final until = dt.toLocal().add(const Duration(hours: 24));
              if (until.isAfter(DateTime.now())) {
                _cooldownUntil = until;
              }
            }
          }
        }
        if (reqList.isNotEmpty) {
          _retakeStatus = (reqList.first['status'] ?? '').toString();
          _approvedRequestId =
              _retakeStatus == 'approved' ? reqList.first['id'].toString() : null;
        } else {
          _retakeStatus = null;
          _approvedRequestId = null;
        }
        _loadingInit = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingInit = false);
    }
  }

  Future<void> _submitExam({bool forceTimeout = false}) async {
    final activeExam = _shuffledExam.isNotEmpty ? _shuffledExam : widget.exam;
    if (!forceTimeout && _answers.length < activeExam.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'يرجى الإجابة على جميع الأسئلة أولاً (${_answers.length}/${activeExam.length})',
          ),
        ),
      );
      return;
    }

    _examTimer?.cancel();
    var correctCount = 0;
    for (var i = 0; i < activeExam.length; i++) {
      final ans = _answers[i];
      final corr = (activeExam[i]['correct_index'] as num?)?.toInt() ?? 0;
      if (ans != null && ans == corr) correctCount++;
    }
    final pct = activeExam.isEmpty
        ? 0
        : ((correctCount / activeExam.length) * 100).round();
    final passed = pct >= _passPct;
    final shouldLock = !passed && _retakeFeeYer > 0;
    final code = passed
        ? 'LMH-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}'
        : null;

    final uid = supabase.auth.currentUser?.id;
    final failReason = passed
        ? null
        : (forceTimeout
            ? 'انتهاء الوقت المحدد للاختبار'
            : 'درجة أقل من شرط النجاح ($_passPct%)');
    if (uid != null && _courseId.isNotEmpty) {
      try {
        if (_activeAttemptId != null) {
          await supabase
              .from('interactive_exam_attempts')
              .update({
                'score_pct': pct,
                'passed': passed,
                'locked': shouldLock,
                'certificate_code': code,
                'status': passed ? 'passed' : 'failed',
                'failure_reason': failReason,
              })
              .eq('id', _activeAttemptId!);
          _latestAttemptId = _activeAttemptId;
        } else {
          final inserted = await supabase
              .from('interactive_exam_attempts')
              .insert({
                'user_id': uid,
                'course_id': _courseId,
                'score_pct': pct,
                'passed': passed,
                'locked': shouldLock,
                'certificate_code': code,
                'status': passed ? 'passed' : 'failed',
                'failure_reason': failReason,
              })
              .select('id')
              .single();
          _latestAttemptId = inserted['id'].toString();
        }
      } catch (e) {
        debugPrint('interactive_exam_attempts save error: $e');
      }
    }

    if (passed) {
      widget.onExamPassed?.call(pct);
      widget.onExamPassedWithCertificate?.call(pct, certCode, _studentName);
    }

    if (!mounted) return;
    setState(() {
      _examStarted = false;
      _activeAttemptId = null;
      _submitted = true;
      _lastScorePct = pct;
      _passedPersisted = passed;
      _examLocked = shouldLock;
      _certCode = code;
      _failureReason = failReason;
    });
  }

  Future<void> _openRetakePaymentSheet() async {
    List<Map<String, dynamic>> methods = [];
    try {
      final rows = await supabase
          .from('payment_methods')
          .select()
          .eq('is_active', true)
          .order('sort_order');
      methods = List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {}

    if (!mounted) return;
    String selectedMethod = methods.isNotEmpty
        ? '${methods.first['name'] ?? ''} — ${methods.first['account_details'] ?? ''}'
        : 'تحويل بنكي / محفظة إلكترونية';
    final noteCtrl = TextEditingController();
    Uint8List? receiptBytes;
    String? receiptName;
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
                colors: [_navyDark, _navy],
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
                    'رسوم إعادة المحاولة: $_retakeFeeYer ريال يمني. اختر وسيلة الدفع المعتمدة، ارفع صورة إيصال الدفع، وسيتم إشعار الإدارة فوراً لفتح الاختبار.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (methods.isNotEmpty)
                    for (final m in methods)
                      Builder(
                        builder: (_) {
                          final accNum =
                              (m['account_details'] ?? m['account_number'] ?? '')
                                  .toString()
                                  .trim();
                          final holder =
                              (m['instructions'] ?? m['account_holder'] ?? '')
                                  .toString()
                                  .trim();
                          final val = '${m['name'] ?? ''} — $accNum';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selectedMethod == val
                                    ? _gold
                                    : Colors.white24,
                              ),
                            ),
                            child: RadioListTile<String>(
                              dense: true,
                              value: val,
                              groupValue: selectedMethod,
                              activeColor: _gold,
                              onChanged: (v) =>
                                  setModal(() => selectedMethod = v!),
                              title: Text(
                                '${m['name'] ?? ''}${holder.isNotEmpty ? ' — $holder' : ''}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: SelectableText(
                                        'رقم الحساب: $accNum',
                                        style: const TextStyle(
                                          color: _goldLight,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (accNum.isNotEmpty)
                                      InkWell(
                                        onTap: () {
                                          Clipboard.setData(
                                            ClipboardData(text: accNum),
                                          );
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'تم نسخ رقم الحساب ($accNum) ✓',
                                              ),
                                            ),
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _gold,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.copy_rounded,
                                                size: 13,
                                                color: _navyDark,
                                              ),
                                              SizedBox(width: 4),
                                              Text(
                                                'نسخ',
                                                style: TextStyle(
                                                  color: _navyDark,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w900,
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
                          );
                        },
                      ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final res = await FilePicker.platform.pickFiles(
                        type: FileType.image,
                        withData: true,
                      );
                      if (res != null &&
                          res.files.isNotEmpty &&
                          res.files.first.bytes != null) {
                        setModal(() {
                          receiptBytes = res.files.first.bytes;
                          receiptName = res.files.first.name;
                        });
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _goldLight,
                      side: const BorderSide(color: _gold),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: Icon(
                      receiptBytes != null
                          ? Icons.check_circle_rounded
                          : Icons.upload_file_rounded,
                    ),
                    label: Text(
                      receiptBytes != null
                          ? 'تم إرفاق الإيصال: $receiptName ✓'
                          : 'رفع صورة إيصال الدفع (مطلوب)',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'رقم الحوالة / اسم المحوّل (اختياري)',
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
                            if (receiptBytes == null &&
                                noteCtrl.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'يرجى رفع صورة إيصال الدفع أو إدخال رقم الحوالة',
                                  ),
                                ),
                              );
                              return;
                            }
                            final uid = supabase.auth.currentUser?.id;
                            if (uid == null) return;
                            setModal(() => saving = true);
                            try {
                              String? receiptUrl;
                              if (receiptBytes != null) {
                                final path =
                                    '$uid/retake_${_courseId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
                                await supabase.storage
                                    .from('receipts')
                                    .uploadBinary(
                                      path,
                                      receiptBytes!,
                                      fileOptions: const FileOptions(
                                        upsert: true,
                                        contentType: 'image/jpeg',
                                      ),
                                    );
                                receiptUrl = supabase.storage
                                    .from('receipts')
                                    .getPublicUrl(path);
                              }
                              await supabase
                                  .from('interactive_exam_retake_requests')
                                  .insert({
                                'user_id': uid,
                                'course_id': _courseId,
                                'amount_yer': _retakeFeeYer,
                                'payment_method': selectedMethod,
                                'receipt_note': noteCtrl.text.trim(),
                                'receipt_url': receiptUrl,
                                'status': 'pending',
                              });
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              await _loadState();
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'تم إرسال إيصال الدفع وإشعار الإدارة — سيُفتح الاختبار فور الموافقة',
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
                          ? 'جاري رفع الإيصال والإرسال...'
                          : 'إرسال إيصال الدفع ($_retakeFeeYer ريال)',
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

  Future<void> _consumeApprovedRetakeAndUnlock() async {
    try {
      if (_approvedRequestId != null) {
        await supabase
            .from('interactive_exam_retake_requests')
            .update({'used': true})
            .eq('id', _approvedRequestId!);
      }
      if (_latestAttemptId != null) {
        await supabase
            .from('interactive_exam_attempts')
            .update({'locked': false})
            .eq('id', _latestAttemptId!);
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _examLocked = false;
      _submitted = false;
      _answers.clear();
      _retakeStatus = null;
      _approvedRequestId = null;
    });
  }

  Widget _buildRoyalCertificate() {
    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_gold, _goldLight, _gold]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _navyDark.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_navyDark, _navy, _blue],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _gold.withValues(alpha: 0.65),
            width: 1.2,
          ),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.workspace_premium_rounded,
              color: _goldLight,
              size: 52,
            ),
            const SizedBox(height: 8),
            const Text(
              'أكاديمية لمحة الطبية • LAMHAH ACADEMY',
              style: TextStyle(
                color: _goldLight,
                fontWeight: FontWeight.w900,
                fontSize: 12.5,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'شهادة إتمام وتفوق',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'تشهد أكاديمية لمحة الطبية بأن',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _studentName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _goldLight,
                fontWeight: FontWeight.w900,
                fontSize: 21,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'قد أتمّ بنجاح متطلبات واجتاز اختبار دورة:',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _gold.withValues(alpha: 0.5)),
              ),
              child: Text(
                _cleanCertCourseTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15.5,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Text('النتيجة',
                        style: TextStyle(color: Colors.white60, fontSize: 11)),
                    Text('$_lastScorePct%',
                        style: const TextStyle(
                            color: _goldLight,
                            fontWeight: FontWeight.w900,
                            fontSize: 15)),
                  ],
                ),
                Column(
                  children: [
                    const Text('تاريخ الإصدار',
                        style: TextStyle(color: Colors.white60, fontSize: 11)),
                    Text(dateStr,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13)),
                  ],
                ),
                Column(
                  children: [
                    const Text('رقم الشهادة',
                        style: TextStyle(color: Colors.white60, fontSize: 11)),
                    Text(_certCode ?? 'LMH-VERIFIED',
                        style: const TextStyle(
                            color: _goldLight,
                            fontWeight: FontWeight.w800,
                            fontSize: 12)),
                  ],
                ),
              ],
            ),
            if ((_certCode ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CertificateViewPage(code: _certCode!.trim()),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _goldLight,
                    foregroundColor: const Color(0xFF0B1F3A),
                    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.workspace_premium_rounded, size: 20),
                  label: const Text(
                    'عرض وتحميل الشهادة الملكية (PDF + QR)',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _certCode!.trim()));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('تم نسخ رقم الشهادة: ${_certCode!.trim()} ✅'),
                      backgroundColor: const Color(0xFF0F766E),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 16, color: Colors.white70),
                label: const Text(
                  'نسخ رقم التحقق من الشهادة',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLockedExamScreen() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_navyDark, _navy, _blue],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _gold, width: 1.6),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock_rounded, color: _goldLight, size: 54),
              const SizedBox(height: 12),
              const Text(
                'قسم الاختبار مغلق بعد عدم النجاح',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
              if (_failureReason != null && _failureReason!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF991B1B).withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.7)),
                  ),
                  child: Text(
                    '🚫 سبب الرسوب: $_failureReason',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'نتيجتك السابقة: $_lastScorePct% (شرط النجاح وإصدار الشهادة: $_passPct% فأعلى).\nلإعادة فتح الاختبار، يرجى دفع رسوم الإعادة ($_retakeFeeYer ريال) وانتظار موافقة الإدارة.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 13,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 18),
              if (_retakeStatus == 'approved')
                ElevatedButton.icon(
                  onPressed: _consumeApprovedRetakeAndUnlock,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.lock_open_rounded),
                  label: const Text(
                    'تمت موافقة الإدارة ✓ — فتح الاختبار الآن',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                )
              else if (_retakeStatus == 'pending')
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    '⏳ طلب رسوم إعادة الاختبار قيد المراجعة — بانتظار موافقة الإدارة لفتح الاختبار.',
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
                    'دفع رسوم إعادة الاختبار ($_retakeFeeYer ريال)',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdminExamPreview() {
    final qs = widget.exam;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      itemCount: qs.length + 1,
      itemBuilder: (_, idx) {
        if (idx == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0A1628), Color(0xFFB45309)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '🛡️ وضع معاينة الإدارة للاختبار النهائي',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'عرض كامل لـ ${qs.length} سؤالاً مع كشف الإجابات الصحيحة 100% للمراجعة الإدارية (بدون مؤقت أو تسجيل محاولة)',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        final i = idx - 1;
        final q = qs[i];
        final qText = (q['question'] ?? q['q'] ?? q['prompt'] ?? q['stem'] ?? q['title'] ?? '').toString().trim();
        final opts = List<String>.from((q['options'] as List?) ?? const []);
        final correctIdx = ((q['correct_index'] ?? q['correct'] ?? q['correctIndex'] ?? q['answer'] ?? 0) as num).toInt();
        final explain = (q['explanation'] ?? q['explain'] ?? '').toString().trim();

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'س${i + 1}. $qText',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: _navyDark, height: 1.4),
              ),
              const SizedBox(height: 10),
              for (int j = 0; j < opts.length; j++)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: j == correctIdx ? const Color(0xFFDCFCE7) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: j == correctIdx ? const Color(0xFF10B981) : const Color(0xFFE2E8F0),
                      width: j == correctIdx ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        j == correctIdx ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        size: 17,
                        color: j == correctIdx ? const Color(0xFF059669) : Colors.black38,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          opts[j],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: j == correctIdx ? FontWeight.w900 : FontWeight.w600,
                            color: j == correctIdx ? const Color(0xFF065F46) : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (explain.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '💡 التعليل: $explain',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF0F766E), fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (widget.course['is_admin_preview'] == true) {
      return _buildAdminExamPreview();
    }
    if (_loadingInit) {
      return const Center(
        child: CircularProgressIndicator(color: _navyDark),
      );
    }

    // 1. PERSISTENT LOCK ON FAILURE UNTIL PAYMENT & ADMIN APPROVAL
    if (_examLocked) {
      return _buildLockedExamScreen();
    }

    // 2. PASSED -> SHOW ROYAL LUXURY CERTIFICATE
    if (_passedPersisted) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _buildRoyalCertificate(),
        ],
      );
    }

    // 3. PRE-EXAM STRICT PROCTORING GATE
    if (!_examStarted &&
        (_cooldownUntil == null || !_cooldownUntil!.isAfter(DateTime.now()))) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0B1120), Color(0xFF172554)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _gold.withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.shield_rounded, color: Color(0xFF22D3EE), size: 46),
                const SizedBox(height: 10),
                const Text(
                  'الاختبار النهائي المراقَب إلكترونياً 🔒',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'عدد الأسئلة: ${widget.exam.length} • المدة: ${((widget.course['exam_duration_minutes'] as num?)?.toInt() ?? widget.exam.length)} دقيقة • النجاح: $_passPct% فأعلى${_retakeFeeYer > 0 ? ' • رسوم الإعادة: $_retakeFeeYer ريال' : ''}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF991B1B).withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.7)),
                  ),
                  child: const Text(
                    '⚠️ تنبيه صارم — نظام منع الغش:\n'
                    '• فعّل وضع عدم الإزعاج قبل البدء.\n'
                    '• أي خروج من التطبيق (زر الهوم) أو تبديل تبويب/تطبيق أو إغلاق/تحديث للصفحة أو رجوع للخلف سيُنهي الاختبار فوراً ويُسجّلك راسباً بسبب الخروج/محاولة الغش.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      height: 1.55,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _startStrictExam,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF06B6D4),
                    foregroundColor: const Color(0xFF0B1120),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text(
                    'أوافق — ابدأ الاختبار الآن 🔒',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    // 4. ACTIVE EXAM (PROTECTED WITH PopScope AGAINST BACK BUTTON)
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || !_examStarted || _submitted || _passedPersisted) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('⚠️ تحذير: مغادرة الاختبار'),
            content: const Text(
              'الخروج الآن سيُنهي الاختبار فوراً ويُسجّلك راسباً بسبب الخروج من الاختبار. هل تريد المغادرة فعلاً؟',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('البقاء وإكمال الاختبار'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('خروج وتسجيل الرسوب', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
        if (leave == true) {
          await _failForCheating('الخروج من الاختبار عبر زر الرجوع أثناء الحل (محاولة غش)');
        }
      },
      child: SelectionContainer.disabled(
        child: ListView(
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
        if (_cooldownUntil != null && _cooldownUntil!.isAfter(DateTime.now())) ...[
          Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.7)),
            ),
            child: Column(
              children: [
                const Icon(Icons.lock_clock_rounded, color: Colors.amber, size: 42),
                const SizedBox(height: 10),
                const Text(
                  'فترة مراجعة إلزامية (24 ساعة) — نظام منع التخمين',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Builder(
                  builder: (_) {
                    final diff = _cooldownUntil!.difference(DateTime.now());
                    final hrs = diff.inHours;
                    final mins = diff.inMinutes.remainder(60);
                    return Text(
                      'نتيجتك السابقة $_lastScorePct% (المطلوب $_passPct%). يُرجى مراجعة الدروس ثم إعادة المحاولة بعد: $hrs ساعة و $mins دقيقة.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    );
                  },
                ),
              ],
            ),
          ),
        ] else ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: _remainingSeconds < 120
                  ? const Color(0xFF991B1B)
                  : const Color(0xFF0B1120),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF22D3EE).withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.timer_rounded, color: Color(0xFF22D3EE), size: 18),
                const SizedBox(width: 8),
                Text(
                  'الوقت المتبقي: ${(_remainingSeconds ~/ 60).toString().padLeft(2, '0')}:${(_remainingSeconds % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                const Text(
                  'الأسئلة والخيارات مخلوطة عشوائياً 🔒',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                ),
              ],
            ),
          ),
          if (_submitted && !_passedPersisted && _retakeFeeYer <= 0)
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF991B1B),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'لم تجتز الاختبار — نتيجتك $_lastScorePct% (شرط النجاح $_passPct% فأعلى). لا تُعرض الإجابات الصحيحة عند الرسوب، وتُفتح الإعادة بعد 24 ساعة.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                ),
              ),
            ),
          for (var i = 0; i < (_shuffledExam.isNotEmpty ? _shuffledExam.length : widget.exam.length); i++)
            Builder(
              builder: (_) {
                final q = _shuffledExam.isNotEmpty ? _shuffledExam[i] : widget.exam[i];
                final opts =
                    List<String>.from((q['options'] as List?) ?? const []);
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
                            style: const TextStyle(fontSize: 12.5),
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
            onPressed: _submitExam,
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
        else
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                _submitted = false;
                _answers.clear();
              });
              _prepareShuffledExam();
              _loadState();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _navyDark,
              foregroundColor: _goldLight,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text(
              'تحديث حالة الاختبار',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ],
        ),
      ),
    );
  }
}
