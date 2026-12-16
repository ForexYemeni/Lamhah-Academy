import 'dart:html' as html;

import 'package:flutter_web_plugins/flutter_web_plugins.dart';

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
    final frag = Uri.base.fragment;
    if (frag.startsWith('/')) {
      final uri = Uri.tryParse(frag);
      if (uri != null && uri.path.isNotEmpty) {
        final target = Uri(
          scheme: Uri.base.scheme,
          host: Uri.base.host,
          port: Uri.base.port == 0 ? null : Uri.base.port,
          path: uri.path,
          query: uri.query.isEmpty ? null : uri.query,
        );
        html.window.history.replaceState(null, '', target.toString());
      }
    }
  } catch (_) {
    // Never block app startup because of a URL quirk.
  }
}
