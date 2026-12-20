import 'package:flutter/material.dart';

import '../../core/app_core.dart';
import '../auth/auth_pages.dart';
import 'courses_pages.dart';

/// Deep-link entry page for `/course/<slug>` (and `/course/<id>`).
/// Allows Google search results and shared links to open a specific course
/// directly inside Lamhah Academy.
class CourseDeepLinkPage extends StatefulWidget {
  final String slugOrId;

  const CourseDeepLinkPage({super.key, required this.slugOrId});

  @override
  State<CourseDeepLinkPage> createState() => _CourseDeepLinkPageState();
}

class _CourseDeepLinkPageState extends State<CourseDeepLinkPage> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _course;
  String _instructorName = 'أكاديمية لمحة';

  @override
  void initState() {
    super.initState();
    _loadCourse();
  }

  Future<void> _loadCourse() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final key = Uri.decodeComponent(widget.slugOrId.trim());
      if (key.isEmpty) {
        setState(() {
          _error = 'رابط الدورة غير صالح.';
          _loading = false;
        });
        return;
      }

      dynamic raw = await supabase
          .from('courses')
          .select()
          .eq('slug', key)
          .eq('status', 'published')
          .maybeSingle();

      raw ??= await supabase
          .from('courses')
          .select()
          .eq('id', key)
          .eq('status', 'published')
          .maybeSingle();

      if (raw == null) {
        if (!mounted) return;
        setState(() {
          _error = 'لم يتم العثور على الدورة المطلوبة أو أنها غير منشورة حالياً.';
          _loading = false;
        });
        return;
      }

      final row = Map<String, dynamic>.from(raw as Map);
      String instructorName = 'أكاديمية لمحة';
      final instructorId = row['instructor_id']?.toString();
      if (instructorId != null && instructorId.isNotEmpty) {
        try {
          final prof = await supabase
              .from('profiles')
              .select('full_name')
              .eq('id', instructorId)
              .maybeSingle();
          final name = prof?['full_name']?.toString().trim();
          if (name != null && name.isNotEmpty) {
            instructorName = name;
          }
        } catch (_) {
          // Keep default academy name if profile lookup is restricted.
        }
      }

      if (!mounted) return;
      setState(() {
        _course = row;
        _instructorName = instructorName;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل بيانات الدورة. يرجى المحاولة مرة أخرى.';
        _loading = false;
      });
    }
  }

  void _goHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthGate()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: LamhahColors.scaffoldBg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: LamhahColors.navy),
              const SizedBox(height: 16),
              const Text(
                'جاري فتح الدورة...',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: LamhahColors.navy,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_course != null) {
      return CourseDetailPage(
        course: _course!,
        instructorName: _instructorName,
      );
    }

    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('أكاديمية لمحة'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.school_outlined,
                  size: 64,
                  color: LamhahColors.navy,
                ),
                const SizedBox(height: 16),
                Text(
                  _error ?? 'تعذر فتح الدورة.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: LamhahColors.navy,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _goHome,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LamhahColors.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                  ),
                  icon: const Icon(Icons.home_outlined),
                  label: const Text('العودة إلى أكاديمية لمحة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
