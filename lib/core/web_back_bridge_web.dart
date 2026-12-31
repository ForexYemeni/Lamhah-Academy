import 'dart:html' as html;

import 'package:flutter/widgets.dart';

/// Reports navigator depth to the native Android Lite shell on every route
/// change so the hardware back button pops Flutter routes internally.
///
/// Contract with MainActivity.kt:
///  - depth 1 = root (home) → native back shows the luxury exit dialog.
///  - depth > 1 → native back calls `window.history.back()`, which Flutter's
///    web engine translates into a normal Navigator pop (works for unnamed
///    MaterialPageRoute pages too, and consults PopScope guards).
/// In a plain browser `window.LamhahLite` is undefined → everything no-ops.
class _WebRouteDepthObserver extends NavigatorObserver {
  int _depth = 0;

  void _report() {
    try {
      final bridge = html.window['LamhahLite'];
      if (bridge != null) {
        bridge.callMethod('setRouteDepth', [_depth]);
      }
    } catch (_) {
      // The bridge is a best-effort channel; never break navigation.
    }
  }

  @override
  void didPush(Route route, Route? previousRoute) {
    _depth++;
    _report();
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    if (_depth > 0) _depth--;
    _report();
  }

  @override
  void didRemove(Route route, Route? previousRoute) {
    if (_depth > 0) _depth--;
    _report();
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    _report();
  }
}

final NavigatorObserver routeDepthObserver = _WebRouteDepthObserver();
