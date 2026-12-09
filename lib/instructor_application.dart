import 'package:flutter/material.dart';
import 'package:lamhah_academy/main.dart';

class InstructorApplicationPage extends StatefulWidget {
  const InstructorApplicationPage({super.key});
  @override
  State<InstructorApplicationPage> createState() => _InstructorApplicationPageState();
}

class _InstructorApplicationPageState extends State<InstructorApplicationPage> {
  final bio = TextEditingController();
  final expertise = TextEditingController();
  final phone = TextEditingController();
  final qualifications = TextEditingController();
  final experience = TextEditingController();
  final portfolio = TextEditingController();
  final linkedin = TextEditingController();
  final sample = TextEditingController();
  bool terms = false;
  bool busy = false;
  Map<String, dynamic>? existing;

  @override
  void initState() {
    super.initState();
    loadExisting();
  }

  Future<void> loadExisting() async {
    final uid = db.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final r = await db
          .from('instructor_applications')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (mounted && r != null) setState(() => existing = r);
    } catch (_) {}
  }

  Future<void> submit() async {
    final uid = db.auth.currentUser?.id;
    if (uid == null) {
      snack(context, 'سجّل الدخول أولاً لتقديم الطلب.');
      return;
    }
    if (!terms) {
      snack(context, 'يجب الموافقة على الشروط.');
      return;
    }
    if (bio.text.trim().isEmpty || qualifications.text.trim().isEmpty) {
      snack(context, 'الرجاء تعبئة النبذة والمؤهلات.');
      return;
    }
    setState(() => busy = true);
    try {
      final expList = expertise.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final data = {
        'user_id': uid,
        'bio': bio.text.trim(),
        'expertise': expList,
        'phone': phone.text.trim(),
        'qualifications': qualifications.text.trim(),
        'experience_years': int.tryParse(experience.text.trim()) ?? 0,
        'portfolio_url': portfolio.text.trim().isEmpty ? null : portfolio.text.trim(),
        'linkedin_url': linkedin.text.trim().isEmpty ? null : linkedin.text.trim(),
        'sample_work_url': sample.text.trim().isEmpty ? null : sample.text.trim(),
        'terms_accepted': true,
        'status': 'pending',
      };
      await db.from('instructor_applications').insert(data);
      if (mounted) snack(context, 'تم إرسال طلبك للمراجعة. سنعاود التواصل معك.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) snack(context, errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (db.auth.currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('الانضمام كمدرب')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('سجّل الدخول لتقديم طلب الانضمام كمدرب.'),
              const SizedBox(height: 12),
              FilledButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthPage())), child: const Text('تسجيل الدخول')),
            ],
          ),
        ),
      );
    }
    final status = existing?['status'];
    return Scaffold(
      appBar: AppBar(title: const Text('الانضمام كمدرب')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          if (status != null)
            Card(
              color: status == 'pending' ? Colors.amber.shade50 : status == 'approved' ? Colors.green.shade50 : Colors.red.shade50,
              child: ListTile(
                leading: Icon(status == 'pending' ? Icons.hourglass_top : status == 'approved' ? Icons.check_circle : Icons.info),
                title: Text('حالة طلبك الحالي: ${status == 'pending' ? 'قيد المراجعة' : status == 'approved' ? 'مقبول' : status}'),
                subtitle: existing?['admin_note'] != null ? Text(existing!['admin_note']) : null,
              ),
            ),
          TextField(controller: bio, maxLines: 3, decoration: const InputDecoration(labelText: 'نبذة تعريفية')),
          const SizedBox(height: 12),
          TextField(controller: expertise, decoration: const InputDecoration(labelText: 'التخصصات (افصل بفاصلة)')),
          const SizedBox(height: 12),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الهاتف')),
          const SizedBox(height: 12),
          TextField(controller: qualifications, maxLines: 2, decoration: const InputDecoration(labelText: 'المؤهلات')),
          const SizedBox(height: 12),
          TextField(controller: experience, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'سنوات الخبرة')),
          const SizedBox(height: 12),
          TextField(controller: portfolio, decoration: const InputDecoration(labelText: 'رابط الأعمال السابقة')),
          const SizedBox(height: 12),
          TextField(controller: linkedin, decoration: const InputDecoration(labelText: 'رابط LinkedIn')),
          const SizedBox(height: 12),
          TextField(controller: sample, decoration: const InputDecoration(labelText: 'رابط نموذج عمل')),
          const SizedBox(height: 12),
          CheckboxListTile(
            value: terms,
            onChanged: (v) => setState(() => terms = v ?? false),
            title: const Text('أوافق على شروط الانضمام كمدرب'),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'جارٍ الإرسال' : 'إرسال الطلب')),
        ],
      ),
    );
  }
}
