import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Luxury 4-step Admission & Entrance Exam Wizard for Lamhah Medical College
/// (كلية لمحة الطبية) — zero references to any external university.
class LamhahCollegeAdmissionWizard extends StatefulWidget {
  final List<Map<String, dynamic>> specialties;
  final void Function(Map<String, dynamic> profile) onAdmitted;

  const LamhahCollegeAdmissionWizard({
    super.key,
    required this.specialties,
    required this.onAdmitted,
  });

  @override
  State<LamhahCollegeAdmissionWizard> createState() =>
      _LamhahCollegeAdmissionWizardState();
}

class _LamhahCollegeAdmissionWizardState
    extends State<LamhahCollegeAdmissionWizard> {
  static const _navyDark = Color(0xFF071327);
  static const _navy = Color(0xFF132F5C);
  static const _gold = Color(0xFFD4AF37);
  static const _goldSoft = Color(0xFFF3E5AB);
  static const _emerald = Color(0xFF059669);
  static const _crimson = Color(0xFFDC2626);

  int _step = 0; // 0: Name, 1: Specialty+Track, 2: Entrance Exam, 3: Student ID Card
  final _nameCtrl = TextEditingController();
  Map<String, dynamic>? _selectedSpecialty;
  String _track = 'bachelor';

  // Entrance exam state
  bool _loadingQuestions = false;
  List<Map<String, dynamic>> _questions = [];
  int _qIndex = 0;
  final Map<int, int> _answers = {};
  bool _examSubmitted = false;
  int _scorePercent = 0;
  bool _passed = false;
  bool _savingProfile = false;
  Map<String, dynamic>? _createdProfile;

  @override
  void initState() {
    super.initState();
    final user = Supabase.instance.client.auth.currentUser;
    final metaName =
        (user?.userMetadata?['full_name'] ?? user?.userMetadata?['name'] ?? '')
            .toString()
            .trim();
    if (metaName.isNotEmpty) {
      _nameCtrl.text = metaName;
    }
    final activeSpecs =
        widget.specialties.where((s) => s['is_active'] == true).toList();
    if (activeSpecs.isNotEmpty) {
      _selectedSpecialty = activeSpecs.first;
    } else if (widget.specialties.isNotEmpty) {
      _selectedSpecialty = widget.specialties.first;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  IconData _specIcon(String slug) {
    switch (slug) {
      case 'nursing':
        return Icons.local_hospital_rounded;
      case 'midwifery':
        return Icons.pregnant_woman_rounded;
      case 'pharmacy':
        return Icons.medication_rounded;
      case 'medical-labs':
        return Icons.biotech_rounded;
      case 'anesthesia':
        return Icons.monitor_heart_rounded;
      default:
        return Icons.school_rounded;
    }
  }

  Future<void> _startEntranceExam() async {
    if (_selectedSpecialty == null) return;
    setState(() {
      _loadingQuestions = true;
      _qIndex = 0;
      _answers.clear();
      _examSubmitted = false;
      _step = 2;
    });
    try {
      final rows = await Supabase.instance.client
          .from('academic_entrance_questions')
          .select()
          .eq('specialty_id', _selectedSpecialty!['id'])
          .eq('is_active', true)
          .limit(5);
      final list = List<Map<String, dynamic>>.from(rows as List);
      if (mounted) {
        setState(() {
          _questions = list;
          _loadingQuestions = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _questions = [];
          _loadingQuestions = false;
        });
      }
    }
  }

  Future<void> _submitExam() async {
    if (_questions.isEmpty) {
      _scorePercent = 100;
      _passed = true;
    } else {
      int correct = 0;
      for (int i = 0; i < _questions.length; i++) {
        final cIdx = (_questions[i]['correct_index'] as num?)?.toInt() ?? 0;
        if (_answers[i] == cIdx) correct++;
      }
      _scorePercent = ((correct / _questions.length) * 100).round();
      _passed = _scorePercent >= 60;
    }
    setState(() => _examSubmitted = true);
    if (_passed) {
      await _saveStudentProfile();
    }
  }

  Future<void> _saveStudentProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null || _selectedSpecialty == null) return;
    setState(() => _savingProfile = true);
    try {
      final inserted = await Supabase.instance.client
          .from('academic_student_profiles')
          .upsert(
            {
              'user_id': user.id,
              'full_name': _nameCtrl.text.trim(),
              'specialty_id': _selectedSpecialty!['id'],
              'degree_track': _track,
              'current_level': 1,
              'current_semester': 1,
              'entrance_exam_score': _scorePercent,
              'entrance_exam_passed': true,
            },
            onConflict: 'user_id',
          )
          .select()
          .single();
      if (mounted) {
        setState(() {
          _createdProfile = Map<String, dynamic>.from(inserted);
          _savingProfile = false;
          _step = 3;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _savingProfile = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حفظ القيد الجامعي: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          backgroundColor: _navyDark,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            '🏛️ بوابة القبول — كلية لمحة الطبية',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5),
          ),
        ),
        body: Column(
          children: [
            // Royal Stepper Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_navyDark, _navy],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
                border: Border(
                  bottom: BorderSide(color: _gold, width: 1.6),
                ),
              ),
              child: Row(
                children: [
                  _stepChip(0, 'البيانات'),
                  _stepLine(0),
                  _stepChip(1, 'التخصص'),
                  _stepLine(1),
                  _stepChip(2, 'اختبار القبول'),
                  _stepLine(2),
                  _stepChip(3, 'البطاقة'),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: _buildCurrentStep(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepChip(int idx, String label) {
    final active = _step == idx;
    final done = _step > idx;
    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: done
                ? _emerald
                : (active ? _gold : Colors.white.withValues(alpha: 0.14)),
            shape: BoxShape.circle,
          ),
          child: done
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
              : Text(
                  '${idx + 1}',
                  style: TextStyle(
                    color: active ? _navyDark : Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: active || done
                ? _goldSoft
                : Colors.white.withValues(alpha: 0.6),
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _stepLine(int idx) {
    final done = _step > idx;
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 16, left: 4, right: 4),
        color: done ? _emerald : Colors.white.withValues(alpha: 0.2),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_step) {
      case 0:
        return _buildStepName();
      case 1:
        return _buildStepSpecialty();
      case 2:
        return _buildStepExam();
      default:
        return _buildStepStudentCard();
    }
  }

  Widget _buildStepName() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _gold.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_navyDark, _navy]),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _gold, width: 1.6),
              ),
              child: const Icon(Icons.school_rounded, color: _goldSoft, size: 36),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'أهلاً بك في كلية لمحة الطبية',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 19,
                color: _navyDark,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text(
              'أكمل تسجيلك الأكاديمي واجتز اختبار القبول التخصصي لإصدار بطاقتك الجامعية والدخول الفوري — المستوى الأول مجاني 100%',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: Color(0xFF475569),
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'الاسم الكامل للطالب (يظهر على البطاقة الجامعية والشهادات)',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: _navyDark,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              hintText: 'اكتب اسمك الكامل هنا...',
              prefixIcon: const Icon(Icons.person_rounded, color: _navyDark),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _navyDark,
                foregroundColor: _goldSoft,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                if (_nameCtrl.text.trim().length < 3) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('يرجى إدخال اسمك الكامل أولاً'),
                    ),
                  );
                  return;
                }
                setState(() => _step = 1);
              },
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text(
                'التالي: اختيار القسم الطبي',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepSpecialty() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'اختر القسم الطبي الذي ترغب بالالتحاق به:',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 15,
            color: _navyDark,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.1,
          ),
          itemCount: widget.specialties.length,
          itemBuilder: (_, i) {
            final sp = widget.specialties[i];
            final sel = _selectedSpecialty?['id'] == sp['id'];
            return InkWell(
              onTap: () => setState(() => _selectedSpecialty = sp),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: sel ? _navyDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: sel ? _gold : const Color(0xFFE2E8F0),
                    width: sel ? 1.8 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _specIcon((sp['slug'] ?? '').toString()),
                      color: sel ? _gold : _navyDark,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        (sp['name_ar'] ?? '').toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          color: sel ? Colors.white : _navyDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        const Text(
          'اختر الدرجة العلمية:',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 15,
            color: _navyDark,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _trackCard('diploma', 'دبلوم طبي', '3 مستويات • 6 أترام'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child:
                  _trackCard('bachelor', 'بكالوريوس', '4 مستويات • 8 أترام'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _emerald.withValues(alpha: 0.4)),
          ),
          child: const Row(
            children: [
              Icon(Icons.verified_rounded, color: _emerald, size: 22),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'المستوى الأول (الترم 1 و 2) مجاني 100% لجميع طلاب كلية لمحة الطبية فور اجتياز اختبار القبول.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF065F46),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            OutlinedButton(
              onPressed: () => setState(() => _step = 0),
              child: const Text('السابق'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navyDark,
                  foregroundColor: _goldSoft,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _startEntranceExam,
                icon: const Icon(Icons.quiz_rounded),
                label: const Text(
                  'بدء اختبار القبول التخصصي',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _trackCard(String id, String title, String sub) {
    final sel = _track == id;
    return InkWell(
      onTap: () => setState(() => _track = id),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: sel ? _navyDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: sel ? _gold : const Color(0xFFE2E8F0),
            width: sel ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                color: sel ? Colors.white : _navyDark,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              sub,
              style: TextStyle(
                fontSize: 11.5,
                color: sel ? _goldSoft : const Color(0xFF64748B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepExam() {
    if (_loadingQuestions || _savingProfile) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_examSubmitted && !_passed) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _crimson.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            const Icon(Icons.refresh_rounded, color: _crimson, size: 54),
            const SizedBox(height: 12),
            Text(
              'درجتك في اختبار القبول: $_scorePercent%',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: _crimson,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'درجة القبول المطلوبة هي 60% فأكثر. يمكنك إعادة المحاولة الآن بسهولة!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navyDark,
                  foregroundColor: _goldSoft,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _startEntranceExam,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('إعادة اختبار القبول الآن',
                    style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        ),
      );
    }

    if (_questions.isEmpty) {
      return Center(
        child: ElevatedButton(
          onPressed: _submitExam,
          child: const Text('إتمام القبول'),
        ),
      );
    }

    final q = _questions[_qIndex];
    final opts = (q['options'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final picked = _answers[_qIndex];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _navyDark,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'سؤال ${_qIndex + 1} من ${_questions.length}',
                  style: const TextStyle(
                    color: _goldSoft,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'قسم ${_selectedSpecialty?['name_ar'] ?? ''}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: (_qIndex + 1) / _questions.length,
            backgroundColor: const Color(0xFFE2E8F0),
            color: _gold,
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
          ),
          const SizedBox(height: 16),
          Text(
            (q['question_text'] ?? '').toString(),
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 15,
              color: _navyDark,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          ...List.generate(opts.length, (i) {
            final isSel = picked == i;
            return InkWell(
              onTap: () => setState(() => _answers[_qIndex] = i),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSel ? _navyDark : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSel ? _gold : const Color(0xFFE2E8F0),
                    width: isSel ? 1.8 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSel
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: isSel ? _gold : const Color(0xFF94A3B8),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        opts[i],
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: isSel ? Colors.white : _navyDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          Row(
            children: [
              if (_qIndex > 0)
                OutlinedButton(
                  onPressed: () => setState(() => _qIndex--),
                  child: const Text('السابق'),
                ),
              const Spacer(),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navyDark,
                  foregroundColor: _goldSoft,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: picked == null
                    ? null
                    : () {
                        if (_qIndex < _questions.length - 1) {
                          setState(() => _qIndex++);
                        } else {
                          _submitExam();
                        }
                      },
                child: Text(
                  _qIndex < _questions.length - 1
                      ? 'السؤال التالي'
                      : 'اعتماد الإجابات وإظهار النتيجة',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepStudentCard() {
    final p = _createdProfile ?? {};
    final specName = (_selectedSpecialty?['name_ar'] ?? '').toString();
    return Column(
      children: [
        const Icon(Icons.verified_rounded, color: _emerald, size: 52),
        const SizedBox(height: 8),
        const Text(
          'مبارك! تم قبولك رسمياً في كلية لمحة الطبية',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 18,
            color: _navyDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'درجة اختبار القبول: ${p['entrance_exam_score'] ?? _scorePercent}%',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: _emerald,
          ),
        ),
        const SizedBox(height: 16),
        LamhahStudentIdCardWidget(
          studentName: (p['full_name'] ?? _nameCtrl.text).toString(),
          academicId: (p['student_academic_id'] ?? 'LMC-2026-NEW').toString(),
          specialtyName: specName,
          degreeTrack: _track,
          entranceScore: (p['entrance_exam_score'] as num?)?.toInt() ?? _scorePercent,
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _navyDark,
              foregroundColor: _goldSoft,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: () {
              if (_createdProfile != null) {
                widget.onAdmitted(_createdProfile!);
              }
            },
            icon: const Icon(Icons.meeting_room_rounded),
            label: const Text(
              'الدخول إلى قاعتي الدراسية الآن',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }
}

/// Official Royal Digital Student ID Card for Lamhah Medical College.
class LamhahStudentIdCardWidget extends StatelessWidget {
  final String studentName;
  final String academicId;
  final String specialtyName;
  final String degreeTrack;
  final int entranceScore;

  const LamhahStudentIdCardWidget({
    super.key,
    required this.studentName,
    required this.academicId,
    required this.specialtyName,
    required this.degreeTrack,
    required this.entranceScore,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF071327), Color(0xFF132F5C), Color(0xFF0B2245)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFD4AF37), width: 1.8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF071327).withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFD4AF37).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFD4AF37)),
                ),
                child: const Icon(Icons.school_rounded,
                    color: Color(0xFFF3E5AB), size: 22),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'كلية لمحة الطبية',
                      style: TextStyle(
                        color: Color(0xFFF3E5AB),
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'البطاقة الجامعية الرقمية المعتمدة',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFD4AF37),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  academicId,
                  style: const TextStyle(
                    color: Color(0xFF071327),
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white24, height: 22),
          Text(
            studentName,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _idBadge('القسم: $specialtyName'),
              _idBadge(degreeTrack == 'diploma'
                  ? 'الدرجة: دبلوم'
                  : 'الدرجة: بكالوريوس'),
              _idBadge('درجة القبول: $entranceScore%'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _idBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFF3E5AB),
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Admin sheet to view all admitted students in Lamhah Medical College.
Future<void> showAdminCollegeStudentsSheet(
  BuildContext context,
  List<Map<String, dynamic>> specialties,
) async {
  final specMap = {
    for (final s in specialties) s['id'].toString(): (s['name_ar'] ?? '').toString()
  };
  List<Map<String, dynamic>> students = [];
  try {
    final rows = await Supabase.instance.client
        .from('academic_student_profiles')
        .select()
        .order('enrolled_at', ascending: false);
    students = List<Map<String, dynamic>>.from(rows as List);
  } catch (_) {}

  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.82,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
              child: Row(
                children: [
                  const Icon(Icons.groups_rounded, color: Color(0xFF071327)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'طلاب كلية لمحة الطبية (${students.length})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: Color(0xFF071327),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: students.isEmpty
                  ? const Center(
                      child: Text(
                        'لا يوجد طلاب مسجّلون في كلية لمحة الطبية بعد',
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: students.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final st = students[i];
                        final spName =
                            specMap[st['specialty_id']?.toString()] ?? 'غير محدد';
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFD4AF37)
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: Color(0xFF071327),
                                child: Icon(Icons.person_rounded,
                                    color: Color(0xFFF3E5AB), size: 20),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (st['full_name'] ?? '').toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14,
                                        color: Color(0xFF071327),
                                      ),
                                    ),
                                    Text(
                                      '${st['student_academic_id']} • $spName • ${st['degree_track'] == 'diploma' ? 'دبلوم' : 'بكالوريوس'}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFF64748B),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'قبول ${st['entrance_exam_score'] ?? 0}%',
                                  style: const TextStyle(
                                    color: Color(0xFF059669),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11.5,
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
    ),
  );
}
