import 'package:flutter/material.dart';

/// Generic lazy-loading wrapper for deferred-import pages: downloads the
/// deferred chunk on first navigation and builds the real page when ready.
/// Keeps heavy feature pages out of the eagerly-downloaded main bundle.
class DeferredPageLoader extends StatefulWidget {
  final Future<Widget> Function() factory;
  const DeferredPageLoader({super.key, required this.factory});

  @override
  State<DeferredPageLoader> createState() => _DeferredPageLoaderState();
}

class _DeferredPageLoaderState extends State<DeferredPageLoader> {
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
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFF0B1120),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'تعذر تجهيز الصفحة — تحقق من الاتصال ثم أعد المحاولة.\n$_error',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
          ),
        ),
      );
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1120),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              SizedBox(
                width: 44,
                height: 44,
                child: CircularProgressIndicator(
                  color: Color(0xFFD4AF37),
                  strokeWidth: 3,
                ),
              ),
              SizedBox(height: 14),
              Text('جاري التجهيز…', style: TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Builds a [DeferredPageLoader] for a deferred library: downloads the chunk,
/// then constructs the page inside it.
DeferredPageLoader deferredPage(
  Future<void> Function() loadLibrary,
  Widget Function() build,
) {
  return DeferredPageLoader(
    factory: () async {
      await loadLibrary();
      return build();
    },
  );
}
