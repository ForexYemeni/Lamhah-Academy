/// Non-web has no browser origin; recovery falls back to the official URL.
Uri? webCurrentUri() => null;

/// Non-web stub — nothing to normalize outside the browser.
void bootstrapWebEntry() {
  // no-op on mobile/desktop
}

/// Non-web: no explicit initial route (the engine default applies).
String? webInitialRoute() => null;

/// Non-web: recovery links open in the official browser, not a native route.
void clearPasswordRecoveryWebUrl() {}
