// Back-button bridge facade for the Android Lite WebView shell:
// mobile/desktop builds compile a no-op observer while Flutter Web reports
// navigator depth to the native shell (`window.LamhahLite.setRouteDepth`)
// so the hardware back button pops Flutter routes in-app instead of
// triggering the native exit dialog. See web_back_bridge_web.dart.
export 'web_back_bridge_stub.dart'
    if (dart.library.html) 'web_back_bridge_web.dart';
