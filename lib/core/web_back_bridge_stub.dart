import 'package:flutter/widgets.dart';

/// No-op stub: outside Flutter Web the native shell is never present, so the
/// observer exists only to keep `navigatorObservers` wiring identical on all
/// platforms, and the handler registry is inert.
class _NoOpRouteObserver extends NavigatorObserver {}

final NavigatorObserver routeDepthObserver = _NoOpRouteObserver();

/// Same API as the web bridge; on mobile MaterialApp can own it harmlessly.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Returns true if this handler consumed the back press.
typedef BackHandler = bool Function();

void registerBackHandler(BackHandler handler) {}

void unregisterBackHandler(BackHandler handler) {}
