import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

final supabase = Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    runApp(const LamhahApp(configError: true));
    return;
  }

  try {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseKey,
    );
    runApp(const LamhahApp());
  } catch (e) {
    runApp(const LamhahApp(configError: true));
  }
}

class LamhahApp extends StatelessWidget {
  final bool configError;

  const LamhahApp({super.key, this.configError = false});

  static const navy = Color(0xFF123B70);
  static const blue = Color(0xFF2475B9);
  static const gold = Color(0xFFE7C77A);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'أكاديمية لمحة',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Arial',
        colorScheme: ColorScheme.fromSeed(seedColor: navy),
        scaffoldBackgroundColor: const Color(0xFFF5F7FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: navy,
          centerTitle: true,
        ),
      ),
      home: configError ? const ErrorPage() : const AuthGate(),
    );
  }
}

// ======================================================
// AUTH GATE
// ======================================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = supabase.auth.currentSession;

        if (session == null) {
          return const LoginPage();
        }

        return UserDashboard(
          key: ValueKey(session.user.id),
        );
      },
    );
  }
}

// ======================================================
// LOGIN PAGE
// ======================================================

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool loading = false;
  bool hidePassword = true;

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      message('أدخل البريد الإلكتروني وكلمة المرور');
      return;
    }

    setState(() => loading = true);

    try {
      await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } on AuthException catch (e) {
      if (mounted) message(e.message);
    } catch (_) {
      if (mounted) {
        message('تعذر تسجيل الدخول. تحقق من اتصالك بالإنترنت.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          LamhahApp.blue,
                          LamhahApp.navy,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: LamhahApp.navy.withOpacity(.2),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      size: 48,
                      color: LamhahApp.gold,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'أكاديمية لمحة',
                    style: TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.bold,
                      color: LamhahApp.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'تعلّم اليوم… واصنع مستقبلك',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 35),
                  Card(
                    elevation: 2,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'تسجيل الدخول',
                            style: TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                              color: LamhahApp.navy,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'أدخل بيانات حسابك للمتابعة',
                            style: TextStyle(color: Colors.black54),
                          ),
                          const SizedBox(height: 25),
                          TextField(
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: inputDecoration(
                              'البريد الإلكتروني',
                              Icons.email_outlined,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: passwordController,
                            obscureText: hidePassword,
                            onSubmitted: (_) => login(),
                            decoration: inputDecoration(
                              'كلمة المرور',
                              Icons.lock_outline,
                            ).copyWith(
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    hidePassword = !hidePassword;
                                  });
                                },
                                icon: Icon(
                                  hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 25),
                          SizedBox(
                            height: 54,
                            child: FilledButton(
                              onPressed: loading ? null : login,
                              style: FilledButton.styleFrom(
                                backgroundColor: LamhahApp.navy,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: loading
                                  ? const CircularProgressIndicator(
                                      color: Colors.white,
                                    )
                                  : const Text(
                                      'دخول إلى الأكاديمية',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'منصة تعليمية تصنع مستقبلك',
                    style: TextStyle(color: Colors.black45),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: LamhahApp.blue),
      filled: true,
      fillColor: const Color(0xFFF7F9FC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }
}

// ======================================================
// USER DASHBOARD
// ======================================================

class UserDashboard extends StatefulWidget {
  const UserDashboard({super.key});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  Map<String, dynamic>? profile;

  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) return;

      final result = await supabase
          .from('profiles')
          .select('full_name, role, account_status')
          .eq('id', user.id)
          .single();

      if (result['account_status'] != 'active') {
        await supabase.auth.signOut();
        return;
      }

      if (mounted) {
        setState(() {
          profile = result;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = 'تعذر تحميل بيانات الحساب. تحقق من صلاحيات قاعدة البيانات.';
          loading = false;
        });
      }
    }
  }

  Future<void> logout() async {
    await supabase.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (error != null || profile == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(25),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 55,
                  color: Colors.red,
                ),
                const SizedBox(height: 15),
                Text(
                  error ?? 'تعذر تحميل الحساب',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: logout,
                  child: const Text('العودة إلى تسجيل الدخول'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final role = profile!['role'] as String;
    final name = (profile!['full_name'] ?? '').toString();

    final title = switch (role) {
      'admin' => 'لوحة المدير',
      'instructor' => 'لوحة المدرب',
      _ => 'لوحة الطالب',
    };

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'أكاديمية لمحة',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'تسجيل الخروج',
              onPressed: logout,
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    LamhahApp.blue,
                    LamhahApp.navy,
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'مرحباً ${name.isEmpty ? 'بك' : name}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'تعلّم اليوم… واصنع مستقبلك',
                    style: TextStyle(color: LamhahApp.gold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: LamhahApp.navy,
              ),
            ),
            const SizedBox(height: 15),

            if (role == 'admin') ...[
              dashboardItem(
                Icons.menu_book_rounded,
                'إدارة الدورات',
                'إضافة الدورات ومراجعتها ونشرها',
              ),
              dashboardItem(
                Icons.people_alt_rounded,
                'إدارة المستخدمين',
                'متابعة الطلاب والمدربين',
              ),
              dashboardItem(
                Icons.category_rounded,
                'التصنيفات',
                'تنظيم المجالات التعليمية',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CategoriesPage(),
                    ),
                  );
                },
              ),
              dashboardItem(
                Icons.payments_rounded,
                'طلبات الدفع',
                'مراجعة طلبات الاشتراك',
              ),
            ] else if (role == 'instructor') ...[
              dashboardItem(
                Icons.menu_book_rounded,
                'دوراتي',
                'إدارة المحتوى التعليمي',
              ),
              dashboardItem(
                Icons.people_alt_rounded,
                'الطلاب',
                'متابعة المتعلمين',
              ),
            ] else ...[
              dashboardItem(
                Icons.school_rounded,
                'الدورات التعليمية',
                'اكتشف الدورات المتاحة',
              ),
              dashboardItem(
                Icons.video_library_rounded,
                'مكتبتي التعليمية',
                'تابع المواد والدروس',
              ),
              dashboardItem(
                Icons.quiz_rounded,
                'الاختبارات',
                'اختبر معلوماتك',
              ),
              dashboardItem(
                Icons.workspace_premium_rounded,
                'شهاداتي',
                'شهاداتك وإنجازاتك',
              ),
            ],

            const SizedBox(height: 20),
            const Center(
              child: Text(
                'أكاديمية لمحة ©',
                style: TextStyle(color: Colors.black45),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget dashboardItem(
    IconData icon,
    String title,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFEAF1FA),
          child: Icon(icon, color: LamhahApp.navy),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'سيتم تفعيل هذه الوظيفة في المرحلة التالية',
                  ),
                ),
              );
            },
      ),
    );
  }
}

// ======================================================
// CATEGORIES MANAGEMENT
// ======================================================

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  List<Map<String, dynamic>> categories = [];

  bool loading = true;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  Future<void> loadCategories() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final result = await supabase
          .from('categories')
          .select(
            'id, name, slug, description, is_active, sort_order',
          )
          .order('sort_order')
          .order('name');

      if (!mounted) return;

      setState(() {
        categories = List<Map<String, dynamic>>.from(result);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = 'تعذر تحميل التصنيفات. تحقق من الاتصال والصلاحيات.';
      });
    }
  }

  Future<Map<String, dynamic>?> showCategoryForm({
    Map<String, dynamic>? category,
  }) async {
    final isEdit = category != null;

    final nameController = TextEditingController(
      text: category?['name']?.toString() ?? '',
    );

    final slugController = TextEditingController(
      text: category?['slug']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: category?['description']?.toString() ?? '',
    );

    final orderController = TextEditingController(
      text: (category?['sort_order'] ?? 0).toString(),
    );

    bool active = category?['is_active'] ?? true;

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, refreshDialog) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                title: Text(
                  isEdit ? 'تعديل التصنيف' : 'إضافة تصنيف جديد',
                  style: const TextStyle(
                    color: LamhahApp.navy,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'اسم التصنيف',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'أدخل اسم التصنيف';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: slugController,
                          decoration: const InputDecoration(
                            labelText: 'الرابط المختصر',
                            hintText: 'medical-science',
                            prefixIcon: Icon(Icons.link),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'أدخل رابطاً مختصراً';
                            }

                            if (!RegExp(r'^[a-z0-9-]+$')
                                .hasMatch(value.trim())) {
                              return 'استخدم أحرفاً إنجليزية صغيرة وأرقاماً وشرطة فقط';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: descriptionController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'وصف التصنيف',
                            prefixIcon: Icon(Icons.description_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: orderController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'ترتيب العرض',
                            prefixIcon: Icon(Icons.sort),
                          ),
                          validator: (value) {
                            if (int.tryParse(value ?? '') == null) {
                              return 'أدخل رقماً صحيحاً';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('تصنيف نشط'),
                          value: active,
                          activeColor: LamhahApp.blue,
                          onChanged: (value) {
                            refreshDialog(() {
                              active = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('إلغاء'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: LamhahApp.navy,
                    ),
                    onPressed: () {
                      if (!formKey.currentState!.validate()) return;

                      Navigator.pop(
                        dialogContext,
                        {
                          'name': nameController.text.trim(),
                          'slug': slugController.text.trim(),
                          'description':
                              descriptionController.text.trim(),
                          'sort_order':
                              int.parse(orderController.text.trim()),
                          'is_active': active,
                        },
                      );
                    },
                    child: const Text('حفظ'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    slugController.dispose();
    descriptionController.dispose();
    orderController.dispose();

    return result;
  }

  Future<void> addCategory() async {
    final data = await showCategoryForm();

    if (data == null || !mounted) return;

    await saveCategory(data);
  }

  Future<void> editCategory(
    Map<String, dynamic> category,
  ) async {
    final data = await showCategoryForm(category: category);

    if (data == null || !mounted) return;

    await saveCategory(
      data,
      id: category['id'].toString(),
    );
  }

  Future<void> saveCategory(
    Map<String, dynamic> data, {
    String? id,
  }) async {
    setState(() => saving = true);

    try {
      if (id == null) {
        await supabase.from('categories').insert(data);
      } else {
        await supabase
            .from('categories')
            .update(data)
            .eq('id', id);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            id == null
                ? 'تمت إضافة التصنيف بنجاح'
                : 'تم تحديث التصنيف بنجاح',
          ),
        ),
      );

      await loadCategories();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'تعذر حفظ التصنيف. تحقق من البيانات أو الرابط المختصر.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> toggleCategory(
    Map<String, dynamic> category,
  ) async {
    try {
      final newStatus = !(category['is_active'] as bool);

      await supabase
          .from('categories')
          .update({'is_active': newStatus})
          .eq('id', category['id'].toString());

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus ? 'تم تفعيل التصنيف' : 'تم إيقاف التصنيف',
          ),
        ),
      );

      await loadCategories();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تغيير حالة التصنيف'),
        ),
      );
    }
  }

  Future<void> deleteCategory(
    Map<String, dynamic> category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('حذف التصنيف'),
          content: Text(
            'هل أنت متأكد من حذف تصنيف "${category['name']}"؟',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('حذف'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await supabase
          .from('categories')
          .delete()
          .eq('id', category['id'].toString());

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حذف التصنيف'),
        ),
      );

      await loadCategories();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'تعذر الحذف. ربما توجد دورات مرتبطة بهذا التصنيف.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'إدارة التصنيفات',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              onPressed: loading ? null : loadCategories,
              icon: const Icon(Icons.refresh),
              tooltip: 'تحديث',
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: saving ? null : addCategory,
          backgroundColor: LamhahApp.navy,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('إضافة تصنيف'),
        ),
        body: loading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 45,
                        ),
                        const SizedBox(height: 12),
                        Text(error!),
                        const SizedBox(height: 15),
                        FilledButton(
                          onPressed: loadCategories,
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: loadCategories,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        18,
                        16,
                        100,
                      ),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                LamhahApp.blue,
                                LamhahApp.navy,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'التصنيفات التعليمية',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'إجمالي التصنيفات: ${categories.length}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'النشطة: ${categories.where((c) => c['is_active'] == true).length}',
                                style: const TextStyle(
                                  color: LamhahApp.gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (categories.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(30),
                            child: Center(
                              child: Text(
                                'لا توجد تصنيفات حتى الآن',
                              ),
                            ),
                          ),
                        ...categories.map((category) {
                          final active =
                              category['is_active'] == true;

                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                children: [
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const CircleAvatar(
                                      backgroundColor:
                                          Color(0xFFEAF1FA),
                                      child: Icon(
                                        Icons.category,
                                        color: LamhahApp.navy,
                                      ),
                                    ),
                                    title: Text(
                                      category['name'].toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 5),
                                        Text(
                                          category['description']
                                                  ?.toString() ??
                                              '',
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          'الرابط: ${category['slug']}',
                                          style: const TextStyle(
                                            color: Colors.black45,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'ترتيب العرض: ${category['sort_order']}',
                                          style: const TextStyle(
                                            color: Colors.black45,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Divider(),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Icon(
                                              active
                                                  ? Icons.check_circle
                                                  : Icons.pause_circle,
                                              color: active
                                                  ? Colors.green
                                                  : Colors.orange,
                                              size: 19,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              active ? 'نشط' : 'متوقف',
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'تعديل',
                                        onPressed: saving
                                            ? null
                                            : () => editCategory(category),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: LamhahApp.blue,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: active ? 'إيقاف' : 'تفعيل',
                                        onPressed: saving
                                            ? null
                                            : () => toggleCategory(category),
                                        icon: Icon(
                                          active
                                              ? Icons.toggle_on
                                              : Icons.toggle_off,
                                          color: active
                                              ? Colors.green
                                              : Colors.grey,
                                          size: 29,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'حذف',
                                        onPressed: saving
                                            ? null
                                            : () => deleteCategory(category),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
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
      ),
    );
  }
}

// ======================================================
// CONFIGURATION ERROR PAGE
// ======================================================

class ErrorPage extends StatelessWidget {
  const ErrorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(25),
            child: Text(
              'تعذر تهيئة الاتصال بقاعدة البيانات.\n'
              'يرجى مراجعة إعدادات Supabase في Netlify.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18),
            ),
          ),
        ),
      ),
    );
  }
}
