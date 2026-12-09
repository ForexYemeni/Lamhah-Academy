import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

class InstructorApplicationPage extends StatefulWidget {
  const InstructorApplicationPage({super.key});

  @override
  State<InstructorApplicationPage> createState() =>
      _InstructorApplicationPageState();
}

class _InstructorApplicationPageState extends State<InstructorApplicationPage> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final specialtyController = TextEditingController();
  final qualificationsController = TextEditingController();
  final experienceController = TextEditingController();
  final bioController = TextEditingController();
  final portfolioController = TextEditingController();
  final linkedinController = TextEditingController();
  final sampleController = TextEditingController();

  bool acceptedTerms = false;
  bool loading = false;
  bool initialLoading = true;
  Map<String, dynamic>? existingApp;

  @override
  void initState() {
    super.initState();
    _prefillFromAccount();
  }

  Future<void> _prefillFromAccount() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      setState(() => initialLoading = false);
      return;
    }

    try {
      final profile = await supabase
          .from('profiles')
          .select('full_name, phone')
          .eq('id', user.id)
          .maybeSingle();

      final app = await supabase
          .from('instructor_applications')
          .select('*')
          .eq('user_id', user.id)
          .maybeSingle();

      if (!mounted) return;

      if (profile != null) {
        nameController.text = (profile['full_name'] ?? '').toString();
        phoneController.text = (profile['phone'] ?? '').toString();
      }

      if (app != null) {
        existingApp = Map<String, dynamic>.from(app);
        if ((app['phone'] ?? '').toString().isNotEmpty) {
          phoneController.text = app['phone'].toString();
        }
        final exp = app['expertise'];
        if (exp is List && exp.isNotEmpty) {
          specialtyController.text = exp.join('، ');
        }
        qualificationsController.text =
            (app['qualifications'] ?? '').toString();
        experienceController.text =
            (app['experience_years'] ?? 0).toString();
        bioController.text = (app['bio'] ?? '').toString();
        portfolioController.text = (app['portfolio_url'] ?? '').toString();
        linkedinController.text = (app['linkedin_url'] ?? '').toString();
        sampleController.text = (app['sample_work_url'] ?? '').toString();
        acceptedTerms = app['terms_accepted'] == true;
      }
    } catch (_) {
      // Ignore prefill errors silently
    } finally {
      if (mounted) setState(() => initialLoading = false);
    }
  }

  Future<void> submitApplication() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      showMessage(context, 'يجب إنشاء حساب وتسجيل الدخول أولاً', isError: true);
      return;
    }

    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        specialtyController.text.trim().isEmpty ||
        qualificationsController.text.trim().isEmpty ||
        bioController.text.trim().isEmpty) {
      showMessage(context, 'يرجى تعبئة جميع الحقول الأساسية', isError: true);
      return;
    }

    if (!acceptedTerms) {
      showMessage(context, 'يجب الموافقة على شروط الانضمام', isError: true);
      return;
    }

    final years = int.tryParse(experienceController.text.trim()) ?? 0;
    if (years < 0 || years > 60) {
      showMessage(context, 'أدخل عدد سنوات خبرة صحيحاً (0 - 60)', isError: true);
      return;
    }

    final specialties = specialtyController.text
        .split(RegExp(r'[,،]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    setState(() => loading = true);

    try {
      final existing = await supabase
          .from('instructor_applications')
          .select('id,status')
          .eq('user_id', user.id)
          .maybeSingle();

      final data = {
        'user_id': user.id,
        'bio': bioController.text.trim(),
        'expertise':
            specialties.isEmpty ? [specialtyController.text.trim()] : specialties,
        'phone': phoneController.text.trim(),
        'qualifications': qualificationsController.text.trim(),
        'experience_years': years,
        'portfolio_url': _nullable(portfolioController.text),
        'linkedin_url': _nullable(linkedinController.text),
        'sample_work_url': _nullable(sampleController.text),
        'terms_accepted': true,
        'status': 'pending',
      };

      if (existing != null) {
        final status = existing['status']?.toString();
        if (status == 'approved') {
          throw Exception('تمت الموافقة على طلبك مسبقاً');
        }
        await supabase
            .from('instructor_applications')
            .update(data)
            .eq('id', existing['id'].toString());
      } else {
        await supabase.from('instructor_applications').insert(data);
      }

      await supabase.from('profiles').update({
        'full_name': nameController.text.trim(),
        'phone': phoneController.text.trim(),
      }).eq('id', user.id);

      if (!mounted) return;
      showMessage(context, 'تم إرسال طلب الانضمام للمراجعة بنجاح');
      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر إرسال الطلب: ${e.message}', isError: true);
      }
    } catch (e) {
      if (mounted) {
        showMessage(
          context,
          e.toString().replaceFirst('Exception: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String? _nullable(String value) {
    final v = value.trim();
    return v.isEmpty ? null : v;
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    specialtyController.dispose();
    qualificationsController.dispose();
    experienceController.dispose();
    bioController.dispose();
    portfolioController.dispose();
    linkedinController.dispose();
    sampleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (initialLoading) {
      return pageLoading(label: 'جاري تحميل بياناتك...');
    }

    final adminNote = existingApp?['admin_note']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('طلب الانضمام كمدرّس')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                if (adminNote.isNotEmpty)
                  Card(
                    color: Colors.amber.shade50,
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, color: Colors.orange),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'ملاحظة الإدارة على طلبك السابق:',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(adminNote),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.workspace_premium,
                          color: LamhahColors.gold,
                          size: 55,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          existingApp != null
                              ? 'تحديث طلب الانضمام كمدرّس'
                              : 'انضم إلى نخبة مدرّسي لمحة',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: LamhahColors.navy,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'أرسل بياناتك المهنية وسيقوم فريق الأكاديمية بمراجعتها.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 22),
                        _field(nameController, 'الاسم الكامل *', Icons.person),
                        _field(
                          phoneController,
                          'رقم الهاتف *',
                          Icons.phone,
                          keyboard: TextInputType.phone,
                        ),
                        _field(
                          specialtyController,
                          'التخصص أو المجال (افصل بفاصلة لعدة مجالات) *',
                          Icons.school,
                        ),
                        _field(
                          qualificationsController,
                          'المؤهلات والشهادات *',
                          Icons.workspace_premium,
                          maxLines: 3,
                        ),
                        _field(
                          experienceController,
                          'سنوات الخبرة',
                          Icons.timeline,
                          keyboard: TextInputType.number,
                        ),
                        _field(
                          bioController,
                          'نبذة مهنية عنك *',
                          Icons.description,
                          maxLines: 4,
                        ),
                        _field(
                          portfolioController,
                          'رابط معرض الأعمال (اختياري)',
                          Icons.link,
                          keyboard: TextInputType.url,
                        ),
                        _field(
                          linkedinController,
                          'رابط LinkedIn (اختياري)',
                          Icons.business,
                          keyboard: TextInputType.url,
                        ),
                        _field(
                          sampleController,
                          'رابط نموذج من أعمالك (اختياري)',
                          Icons.video_library,
                          keyboard: TextInputType.url,
                        ),
                        const SizedBox(height: 12),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: acceptedTerms,
                          onChanged: (v) {
                            setState(() => acceptedTerms = v ?? false);
                          },
                          title: const Text(
                            'أقر بصحة البيانات وأوافق على مراجعة طلبي وشروط الأكاديمية.',
                          ),
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: loading ? null : submitApplication,
                            style: FilledButton.styleFrom(
                              backgroundColor: LamhahColors.navy,
                            ),
                            child: loading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : Text(
                                    existingApp != null
                                        ? 'حفظ وإعادة إرسال للمراجعة'
                                        : 'إرسال طلب الانضمام',
                                  ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'إرسال الطلب لا يمنح صلاحية المدرّس تلقائياً. '
                          'تفعيل الصلاحية يتطلب موافقة إدارة الأكاديمية.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black54, fontSize: 12),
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

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
    TextInputType? keyboard,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboard,
        decoration: appInput(label, icon),
      ),
    );
  }
}

class ApplicationStatusCard extends StatelessWidget {
  final Map<String, dynamic> application;

  const ApplicationStatusCard({
    super.key,
    required this.application,
  });

  @override
  Widget build(BuildContext context) {
    final status = application['status']?.toString() ?? 'pending';

    final info = switch (status) {
      'approved' => (
          'تمت الموافقة على طلبك',
          'أصبحت صلاحية المدرّس مفعّلة في حسابك. اسحب الشاشة للتحديث.',
          Colors.green,
          Icons.check_circle,
        ),
      'rejected' => (
          'لم تتم الموافقة على الطلب',
          'يمكنك مراجعة الملاحظة وتحديث بياناتك للتقديم مجدداً.',
          Colors.red,
          Icons.cancel,
        ),
      'needs_more_info' => (
          'الطلب يحتاج إلى استكمال',
          'يرجى مراجعة ملاحظة الإدارة وتحديث بياناتك.',
          Colors.orange,
          Icons.info,
        ),
      _ => (
          'طلبك قيد المراجعة',
          'سيقوم فريق الأكاديمية بمراجعة بياناتك وإشعارك بالنتيجة.',
          LamhahColors.blue,
          Icons.hourglass_top,
        ),
    };

    final note = application['admin_note']?.toString() ?? '';

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(info.$4, color: info.$3),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    info.$1,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: info.$3,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(info.$2),
            if (note.isNotEmpty) ...[
              const Divider(height: 24),
              const Text(
                'ملاحظة الإدارة:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              Text(note),
            ],
          ],
        ),
      ),
    );
  }
}

class AdminApplicationsPage extends StatefulWidget {
  const AdminApplicationsPage({super.key});

  @override
  State<AdminApplicationsPage> createState() => _AdminApplicationsPageState();
}

class _AdminApplicationsPageState extends State<AdminApplicationsPage> {
  List<Map<String, dynamic>> applications = [];
  Map<String, Map<String, dynamic>> profiles = {};

  bool loading = true;
  bool saving = false;
  String statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    loadApplications();
  }

  Future<void> loadApplications() async {
    setState(() => loading = true);

    try {
      final rows = await supabase
          .from('instructor_applications')
          .select('*')
          .order('created_at', ascending: false);

      final list = List<Map<String, dynamic>>.from(rows);
      final ids = list.map((e) => e['user_id'].toString()).toList();

      final profileMap = <String, Map<String, dynamic>>{};
      if (ids.isNotEmpty) {
        final profileRows = await supabase
            .from('profiles')
            .select('id,full_name,phone,role,account_status')
            .inFilter('id', ids);

        for (final row in profileRows) {
          final item = Map<String, dynamic>.from(row);
          profileMap[item['id'].toString()] = item;
        }
      }

      if (!mounted) return;
      setState(() {
        applications = list;
        profiles = profileMap;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(
        context,
        'تعذر تحميل الطلبات. تحقق من صلاحيات قاعدة البيانات.',
        isError: true,
      );
    }
  }

  Future<String?> askAdminNote(String initial, String decisionTitle) async {
    return showDialog<String>(
      context: context,
      builder: (_) => _AdminNoteDialog(
        initialNote: initial,
        title: decisionTitle,
      ),
    );
  }

  Future<void> review(
    Map<String, dynamic> application,
    String newStatus,
  ) async {
    final decisionTitle = switch (newStatus) {
      'approved' => 'قبول المتقدم وتفعيل صلاحية مدرّس',
      'needs_more_info' => 'طلب استكمال البيانات',
      'rejected' => 'رفض الطلب',
      _ => 'مراجعة الطلب',
    };

    final note = await askAdminNote(
      application['admin_note']?.toString() ?? '',
      decisionTitle,
    );

    if (note == null || !mounted) return;

    setState(() => saving = true);

    try {
      await supabase.rpc(
        'admin_review_instructor_application',
        params: {
          'p_application_id': application['id'].toString(),
          'p_status': newStatus,
          'p_note': note,
        },
      );

      if (!mounted) return;
      showMessage(context, 'تم تحديث حالة الطلب وإشعار المتقدم بنجاح');
      await loadApplications();
    } on PostgrestException catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر تحديث الطلب: ${e.message}', isError: true);
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'حدث خطأ أثناء مراجعة الطلب', isError: true);
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String statusLabel(String status) {
    return switch (status) {
      'approved' => 'مقبول',
      'rejected' => 'مرفوض',
      'needs_more_info' => 'يحتاج استكمال',
      _ => 'قيد المراجعة',
    };
  }

  Color statusColor(String status) {
    return switch (status) {
      'approved' => Colors.green,
      'rejected' => Colors.red,
      'needs_more_info' => Colors.orange,
      _ => LamhahColors.blue,
    };
  }

  @override
  Widget build(BuildContext context) {
    final filtered = statusFilter == 'all'
        ? applications
        : applications.where((a) => a['status'] == statusFilter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('طلبات المدرّسين'),
        actions: [
          IconButton(
            onPressed: loading ? null : loadApplications,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadApplications,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  buildGradientBanner(
                    title: 'إدارة طلبات الانضمام',
                    subtitle: 'إجمالي الطلبات: ${applications.length}',
                    badge:
                        'قيد المراجعة: ${applications.where((a) => a['status'] == 'pending').length}',
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip('all', 'الكل'),
                        _filterChip('pending', 'قيد المراجعة'),
                        _filterChip('needs_more_info', 'يحتاج استكمال'),
                        _filterChip('approved', 'المقبولة'),
                        _filterChip('rejected', 'المرفوضة'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(
                        child: Text('لا توجد طلبات مطابقة للتصفية الحالية'),
                      ),
                    ),
                  ...filtered.map((application) {
                    final userId = application['user_id'].toString();
                    final profile = profiles[userId] ?? {};
                    final status =
                        application['status']?.toString() ?? 'pending';
                    final expertise = application['expertise'];

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(bottom: 15),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const CircleAvatar(
                                  backgroundColor: LamhahColors.softBlue,
                                  child: Icon(
                                    Icons.person,
                                    color: LamhahColors.navy,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        profile['full_name']?.toString() ??
                                            'مستخدم',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 17,
                                        ),
                                      ),
                                      Text(
                                        'تاريخ التقديم: ${formatDateAr(application['created_at'])}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor(status)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    statusLabel(status),
                                    style: TextStyle(
                                      color: statusColor(status),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 25),
                            _detail('الهاتف', application['phone']),
                            _detail(
                              'التخصص',
                              expertise is List
                                  ? expertise.join('، ')
                                  : expertise?.toString(),
                            ),
                            _detail('المؤهلات', application['qualifications']),
                            _detail(
                              'سنوات الخبرة',
                              application['experience_years']?.toString(),
                            ),
                            _detail('النبذة', application['bio']),
                            _linkDetail(
                              'معرض الأعمال',
                              application['portfolio_url'],
                            ),
                            _linkDetail(
                              'LinkedIn',
                              application['linkedin_url'],
                            ),
                            _linkDetail(
                              'نموذج الأعمال',
                              application['sample_work_url'],
                            ),
                            if ((application['admin_note'] ?? '')
                                .toString()
                                .isNotEmpty)
                              _detail(
                                'ملاحظة الإدارة',
                                application['admin_note'],
                              ),
                            const Divider(height: 25),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (status != 'approved')
                                  FilledButton.icon(
                                    onPressed: saving
                                        ? null
                                        : () => review(application, 'approved'),
                                    icon: const Icon(Icons.check),
                                    label: const Text('قبول'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.green,
                                    ),
                                  ),
                                if (status != 'needs_more_info')
                                  OutlinedButton.icon(
                                    onPressed: saving
                                        ? null
                                        : () => review(
                                              application,
                                              'needs_more_info',
                                            ),
                                    icon: const Icon(Icons.edit_note),
                                    label: const Text('طلب استكمال'),
                                  ),
                                if (status != 'rejected')
                                  TextButton.icon(
                                    onPressed: saving
                                        ? null
                                        : () => review(application, 'rejected'),
                                    icon: const Icon(
                                      Icons.close,
                                      color: Colors.red,
                                    ),
                                    label: Text(
                                      status == 'approved'
                                          ? 'إلغاء الاعتماد / رفض'
                                          : 'رفض',
                                      style: const TextStyle(color: Colors.red),
                                    ),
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
    );
  }

  Widget _filterChip(String key, String label) {
    final selected = statusFilter == key;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => statusFilter = key),
      ),
    );
  }

  Widget _detail(String label, dynamic value) {
    final text = value?.toString() ?? '';
    if (text.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: LamhahColors.navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          SelectableText(text),
        ],
      ),
    );
  }

  Widget _linkDetail(String label, dynamic value) {
    final text = value?.toString() ?? '';
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              color: LamhahColors.navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => openExternalLink(context, text),
              child: Text(
                text,
                style: const TextStyle(
                  color: LamhahColors.blue,
                  decoration: TextDecoration.underline,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminNoteDialog extends StatefulWidget {
  final String initialNote;
  final String title;

  const _AdminNoteDialog({
    required this.initialNote,
    required this.title,
  });

  @override
  State<_AdminNoteDialog> createState() => _AdminNoteDialogState();
}

class _AdminNoteDialogState extends State<_AdminNoteDialog> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: controller,
        maxLines: 4,
        decoration: const InputDecoration(
          labelText: 'ملاحظة للمتقدم (اختياري)',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: LamhahColors.navy),
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: const Text('تأكيد'),
        ),
      ],
    );
  }
}
