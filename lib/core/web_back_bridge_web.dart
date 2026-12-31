import 'dart:html' as html;
import 'dart:js_interop';

import 'package:flutter/widgets.dart';

/// Deterministic back-button bridge for the Android Lite WebView shell —
/// v7.3.4 implements the owner's exact 3-step spec:
///
///   1. Navigator.canPop() == true  → pop() (maybePop, so PopScope exam
///      guards keep working) and answer "true".
///   2. canPop() == false BUT the user is not on the home tab of an in-page
///      section (e.g. الدورات التفاعلية tab inside the hub, or an embedded
///      admin section) → programmatically restore that section's home tab
///      and answer "true".
///   3. canPop() == false AND the user really is at the home root → answer
///      "false" → the shell shows the luxury exit dialog.
///
/// Step 2 works through a LIFO registry: any in-page section registers a
/// BackHandler for the time it is visible (registerBackHandler in initState,
/// unregisterBackHandler in dispose). The bridge asks the innermost handler
/// first; the first handler that returns true consumes the back press.
///
/// Kotlin asks Dart on EVERY hardware back press via
///   webView.evaluateJavascript("String(window.__lamhahPopRoute())")
/// and reads "true" | "false" | "nobridge" (missing bridge degrades to the
/// exact old shell behavior — never worse).
///
/// Channels are the production-proven ones: Dart→JS via dart:js_interop
/// externals, JS→Kotlin via @JavascriptInterface, Kotlin→JS result via
/// evaluateJavascript callback.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Returns true if this handler consumed the back press (restored its own
/// home tab / closed its in-page sub-section), false if it already sits at
/// its base state and the caller should ask the next level.
typedef BackHandler = bool Function();

final List<BackHandler> _backHandlers = <BackHandler>[];

void registerBackHandler(BackHandler handler) {
  if (!_backHandlers.contains(handler)) _backHandlers.add(handler);
}

void unregisterBackHandler(BackHandler handler) {
  _backHandlers.remove(handler);
}

@JS('window.__lamhahPopRoute')
external set _exportPopRoute(JSFunction fn);

@JS('window.LamhahLite.setRouteDepth')
external void _nativeSetRouteDepth(JSNumber depth);

bool _exported = false;

void _ensureExported() {
  if (_exported) return;
  _exported = true;
  try {
    _exportPopRoute = _popTopRoute.toJS;
  } catch (_) {
    // Non-web runtimes never reach this file; a plain browser just gets an
    // inert global function.
  }
}

/// Runs on every hardware back press while the web app is alive.
/// Implements the owner's 3-step spec — see the class doc above.
bool _popTopRoute() {
  final nav = rootNavigatorKey.currentState;

  // Step 1: a real pushed route → pop it (maybePop honors PopScope guards).
  if (nav != null && nav.canPop()) {
    nav.maybePop();
    return true;
  }

  // Step 2: no pushed route, but an in-page section is not at its home tab
  // (hub tabs, embedded sections…) → restore that section's home tab.
  for (final handler in List.of(_backHandlers).reversed) {
    if (handler()) return true;
  }

  // Deep-restored start (a path-based deep link landed directly on content):
  // go to the app home instead of leaving.
  try {
    final path = html.window.location.pathname ?? '/';
    if (path != '/' && path.isNotEmpty) {
      nav?.pushNamedAndRemoveUntil('/', (Route<dynamic> r) => false);
      return true;
    }
  } catch (_) {}

  // Step 3: truly at the home root → the shell may show the exit dialog.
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
