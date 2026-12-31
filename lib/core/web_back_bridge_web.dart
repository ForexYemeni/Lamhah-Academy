import 'dart:html' as html;
import 'dart:js_interop';

import 'package:flutter/widgets.dart';

/// Deterministic back-button bridge for the Android Lite WebView shell
/// (v7.3.3 redesign).
///
/// v7.3.1 used dart:html dynamic callMethod (always threw in dart2js →
/// depth never reached the shell). v7.3.2 added the js_interop depth call
/// but gated the shell on a counter whose semantics were off by one (the
/// initial route never fires NavigatorObserver.didPush), so the second back
/// inside the app still hit the exit dialog.
///
/// v7.3.3 removes all counting from the decision path. The shell asks Dart
/// on EVERY hardware back press and Dart answers with true/false:
///
///   Kotlin: webView.evaluateJavascript(
///     "String(window.__lamhahPopRoute())") -> "true" | "false"
///
///   - "true"  → Dart popped a route in-app (maybePop — honors PopScope
///               exam guards) or navigated home from a deep-restored start.
///               The shell does nothing else.
///   - "false" → Flutter is at its home root → the shell may show the exit
///               dialog (or use server history).
///
/// Worst case degradation: if the bridge is absent/not yet exported, the JS
/// probe returns "nobridge" and the shell falls back to exactly the old
/// behavior — never worse than today.
///
/// Channels are the proven ones: Dart→JS via dart:js_interop externals (same
/// idiom as web_reload_helper_web.dart), JS→Kotlin via @JavascriptInterface
/// (proven by onAppReady), Kotlin→JS result via evaluateJavascript callback
/// (proven by syncPushTokenWithSupabase).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

@JS('window.__lamhahPopRoute')
external set _exportPopRoute(JSFunction fn);

@JS('window.LamhahLite.setRouteDepth')
external void _nativeSetRouteDepth(JSNumber depth);

bool _exported = false;

void _ensureExported() {
  if (_exported) return;
  _exported = true;
  try {
    _exportPopRoute(_popTopRoute.toJS);
  } catch (_) {
    // Non-web runtimes never reach this file; a plain browser just gets an
    // inert global function.
  }
}

/// Runs on every hardware back press while the web app is alive.
bool _popTopRoute() {
  final nav = rootNavigatorKey.currentState;
  if (nav == null) return false;
  if (nav.canPop()) {
    // maybePop (NOT pop): PopScope/WillPopScope exam guards keep working.
    nav.maybePop();
    return true;
  }
  // Single-route stack. Home start → let the shell exit. Deep-restored
  // start (last_url / deep link landed on a content page) → go home first.
  try {
    final path = html.window.location.pathname ?? '/';
    if (path != '/' && path.isNotEmpty) {
      nav.pushNamedAndRemoveUntil('/', (Route<dynamic> r) => false);
      return true;
    }
  } catch (_) {}
  return false;
}

class _WebRouteDepthObserver extends NavigatorObserver {
  int _depth = 0;

  _WebRouteDepthObserver() {
    // Export immediately when MaterialApp builds — before any navigation —
    // so the shell handshake works even from the very first back press.
    _ensureExported();
  }

  void _report() {
    try {
      _nativeSetRouteDepth(_depth.toJS);
    } catch (_) {
      // Plain browser: no native shell attached — telemetry only.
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
