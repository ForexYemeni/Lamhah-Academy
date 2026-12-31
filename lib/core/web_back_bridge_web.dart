import 'dart:js_interop';

import 'package:flutter/widgets.dart';

/// Back-button bridge for the Android Lite WebView shell (v7.3.2 redesign).
///
/// v7.3.1 called the injected `window.LamhahLite` object via
/// `dart:html ... .callMethod(...)`, which compiles to a raw JS property
/// lookup that always threw (swallowed) — depth was never reported and back
/// kept the old behavior. This version uses `dart:js_interop` externals
/// (the same proven pattern as web_reload_helper_web.dart):
///
///  - Dart → Kotlin: `window.LamhahLite.setRouteDepth(n)` (a real compiled
///    JS call; the @JavascriptInterface direction proven by onAppReady).
///  - Kotlin → Dart: `window.__lamhahPopRoute()` — a Dart closure exported
///    to the global scope, which pops the top Flutter route with
///    Navigator.maybePop (respects PopScope/WillPopScope exam guards) or
///    navigates home for a deep-restored start.
///
/// In a plain browser `window.LamhahLite` is undefined → the depth call
/// throws and is swallowed; the exported pop function is inert there.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

@JS('window.LamhahLite.setRouteDepth')
external void _nativeSetRouteDepth(JSNumber depth);

@JS('window.__lamhahPopRoute')
external set _exportPopRoute(JSFunction fn);

bool _exported = false;

void _ensureExported() {
  if (_exported) return;
  _exported = true;
  try {
    _exportPopRoute(_popTopRoute.toJS);
  } catch (_) {
    // Non-web runtime can never reach here; a plain browser just gets an
    // inert global function.
  }
}

  void _popTopRoute() {
    final nav = rootNavigatorKey.currentState;
    if (nav == null) return;
    if (nav.canPop()) {
      // maybePop (NOT pop): honors PopScope/WillPopScope — the exam screen's
      // "leave exam?" guard keeps working with the hardware back button.
      nav.maybePop();
    } else {
      // Deep-restored start (last_url opened a deep page as the only route):
      // go home instead of leaving the app.
      nav.pushNamedAndRemoveUntil('/', (Route<dynamic> r) => false);
    }
  }

class _WebRouteDepthObserver extends NavigatorObserver {
  int _depth = 0;

  void _report() {
    _ensureExported();
    try {
      _nativeSetRouteDepth(_depth.toJS);
    } catch (_) {
      // Plain browser: no native shell attached — nothing to report to.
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
