import 'package:flutter/material.dart';

import '../../core/luxury_shimmer_and_prefetch.dart';
import 'interactive_courses_admin_page.dart' deferred as ic_admin;

/// Lazy-loading entry points for `interactive_courses_admin_page.dart`.
///
/// That file imports `built_in_course_content_registry.dart`, which pulls
/// ~4MB of built-in course data (encyclopedia cases, drug-interactions,
/// infectious-diseases, …). Deferring the whole file keeps that data OUT of
/// the eagerly-downloaded `main.dart.js`: the chunk is only downloaded when
/// one of these pages is actually opened — and [warmUpAdminBundle] lets the
/// prefetcher download it in the background right after login so real
/// navigation stays instant.
class DeferredAdminPageLoader extends StatefulWidget {
  final Future<Widget> Function() factory;
  final double fallbackHeight;
  final bool showSpinnerFallback;
  const DeferredAdminPageLoader({
    super.key,
    required this.factory,
    this.fallbackHeight = 320,
    this.showSpinnerFallback = true,
  });

  @override
  State<DeferredAdminPageLoader> createState() => _DeferredAdminPageLoaderState();
}

class _DeferredAdminPageLoaderState extends State<DeferredAdminPageLoader> {
  Widget? _child;
  Object? _error;

  @override
  void initState() {
    super.initState();
    widget.factory().then((w) {
      if (mounted) setState(() => _child = w);
    }).catchError((Object e) {
      if (mounted) setState(() => _error = e);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_child != null) return _child!;
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'تعذر تجهيز هذا القسم — تحقق من الاتصال ثم أعد المحاولة.\n$_error',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.redAccent, fontSize: 13),
        ),
      );
    }
    if (widget.showSpinnerFallback) {
      return SizedBox(
        height: widget.fallbackHeight,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(color: Color(0xFFD4AF37), strokeWidth: 3),
              ),
              SizedBox(height: 12),
              Text('جاري التجهيز…', style: TextStyle(color: Colors.white70, fontSize: 13.5)),
            ],
          ),
        ),
      );
    }
    return LuxuryShimmerBox(height: widget.fallbackHeight);
  }
}

/// Pre-downloads the deferred admin/course chunk in the background so later
/// navigation to any of the entry points below renders instantly.
Future<void> warmUpAdminBundle() async {
  try {
    await ic_admin.loadLibrary();
  } catch (_) {
    // Silent best-effort warm-up — retried automatically on first real open.
  }
}

Future<void> _ensureLoaded() => ic_admin.loadLibrary();

/// Interactive-courses section widget (embedded inside regular course pages).
Future<Widget> buildSectionWidget() async {
  await _ensureLoaded();
  return ic_admin.InteractiveCoursesSectionWidget();
}

/// Full admin manager page (admin only).
Future<Widget> buildManagerPage() async {
  await _ensureLoaded();
  return ic_admin.AdminInteractiveCoursesManagerPage();
}

/// Viewer for custom (admin-created) interactive courses.
Future<Widget> buildDynamicCoursePage(Map<String, dynamic> ic) async {
  await _ensureLoaded();
  return ic_admin.DynamicInteractiveCoursePage(course: ic);
}

/// Student checkout for paid interactive courses.
Future<Widget> buildCheckoutPage(Map<String, dynamic> course, String initialStatus) async {
  await _ensureLoaded();
  return ic_admin.InteractiveCourseCheckoutPage(course: course, initialStatus: initialStatus);
}
