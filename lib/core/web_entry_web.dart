import 'dart:html' as html;

import 'package:flutter_web_plugins/flutter_web_plugins.dart';

import '../features/auth/password_recovery.dart';

/// The actual browser address, independent of Flutter's base href or canonical
/// metadata. Recovery redirects must use this instead of an inferred origin.
Uri? webCurrentUri() => Uri.tryParse(html.window.location.href);

/// Flutter-Web bootstrap:
///
/// 1. PATH URL STRATEGY — Flutter Web defaults to the hash strategy (#/...),
///    which means the path + query of URLs like
///    `https://lamhaacademy.web.app/verify?code=LMH-...`
///    NEVER reach the Flutter router: the app boots at route "/" and the
///    certificate code is silently dropped (root cause of the public
///    verification portal not verifying). `usePathUrlStrategy()` makes the
///    full path + query visible to `onGenerateRoute`.
///
/// 2. LEGACY HASH NORMALIZATION — old bookmarks / version.json still point
///    at hash-form routes (`/#/download`). With the path strategy active the
///    fragment is ignored, so we rewrite `/#/route` URLs to `/route` (same
///    document, history.replaceState) BEFORE the first frame. Auth fragments
///    like `#access_token=...` do NOT start with "/" and are left untouched,
///    so Supabase email/recovery links keep working.
void bootstrapWebEntry() {
  usePathUrlStrategy();
  try {
    final current = webCurrentUri();
    if (current == null) return;
    final frag = current.fragment;
    if (frag.startsWith('/')) {
      final uri = Uri.tryParse(frag);
      if (uri != null && uri.path.isNotEmpty) {
        final query = isPasswordRecoveryRoute(uri.path) && current.query.isNotEmpty
            ? {...current.queryParametersAll, ...uri.queryParametersAll}
            : null;
        final target = Uri(
          scheme: current.scheme,
          host: current.host,
          port: current.port == 0 ? null : current.port,
          path: uri.path,
          query: query == null ? (uri.query.isEmpty ? null : uri.query) : null,
          queryParameters: query,
        );
        html.window.history.replaceState(null, '', target.toString());
      }
    }
  } catch (_) {
    // Never block app startup because of a URL quirk.
  }
}

/// Computes the explicit [MaterialApp.initialRoute] for this page load.
///
/// Why: the engine's `defaultRouteName` is captured from the browser
/// location through the URL strategy that was active when the browser
/// history was first created — which (depending on bootstrap timing) can
/// still be the hash strategy, silently dropping path-form deep links like
/// `/verify?code=...`. Reading the browser address directly is deterministic:
/// legacy `/#/route` fragments win over the path, and the result is only
/// returned when it actually points somewhere (never plain "/").
String? webInitialRoute() {
  try {
    final uri = webCurrentUri();
    if (uri == null) return null;
    String route;
    final frag = uri.fragment;
    if (frag.startsWith('/')) {
      route = frag; // legacy '#/route?x' bookmark — use it as-is
    } else {
      route = uri.path + (uri.query.isEmpty ? '' : '?${uri.query}');
    }
    // A root recovery callback must use the home route, not a Navigator route
    // named '/?code=...'. The captured link is passed to AuthGate separately.
    if ((uri.path.isEmpty || uri.path == '/') && PasswordRecoveryLink.fromUri(uri).isRecovery) {
      return '/';
    }
    if (route.isEmpty || route == '/') return null;
    return route;
  } catch (_) {
    return null;
  }
}

/// Clear the reset route/credentials when leaving recovery without touching
/// normal public routes or unrelated query parameters.
void clearPasswordRecoveryWebUrl() {
  try {
    final uri = webCurrentUri();
    if (uri == null) return;
    final authMarker = uri.queryParameters.containsKey('sb') ||
        (!uri.fragment.startsWith('/') && Uri.splitQueryString(uri.fragment).containsKey('sb'));
    if (!PasswordRecoveryLink.fromUri(uri).isRecovery && !authMarker) return;
    final cleaned = cleanPasswordRecoveryUri(uri);
    if (cleaned != uri) html.window.history.replaceState(null, '', cleaned.toString());
  } catch (_) {
    // A browser history quirk must not block leaving the recovery page.
  }
}
