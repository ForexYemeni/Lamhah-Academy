/// Non-web stub — nothing to normalize outside the browser.
void bootstrapWebEntry() {
  // no-op on mobile/desktop
}

/// Non-web: no explicit initial route (the engine default applies).
String? webInitialRoute() => null;
