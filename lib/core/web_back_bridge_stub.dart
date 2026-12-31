import 'package:flutter/widgets.dart';

/// No-op stub: outside Flutter Web the native shell is never present, so the
/// observer exists only to keep `navigatorObservers` wiring identical on all
/// platforms.
class _NoOpRouteObserver extends NavigatorObserver {}

final NavigatorObserver routeDepthObserver = _NoOpRouteObserver();

/// Same API as the web bridge; on mobile MaterialApp can own it harmlessly.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
