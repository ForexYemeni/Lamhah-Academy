// Platform gate for web-only media surfaces (YouTube iframe & PDF iframe).
//
// The web implementation lives in web_media_platform_web.dart and is selected
// via conditional import at the call site. On non-web platforms this stub is
// compiled and the functions are never actually used — every call site is
// guarded by kIsWeb.

class WebMediaHandle {
  final String viewType;
  const WebMediaHandle(this.viewType);
}

/// Registers a YouTube IFrame-API player as a Flutter platform view.
/// [onState] is called roughly once per second with the player position,
/// duration and YouTube player state (-1 unstarted, 0 ended, 1 playing,
/// 2 paused, 3 buffering).
WebMediaHandle? registerYoutubePlayer({
  required String videoId,
  required void Function(int positionSec, int durationSec, int playerState)
      onState,
  int resumeAt = 0,
}) =>
    null;

/// Registers an in-frame PDF viewer (browser native PDF renderer) as a
/// Flutter platform view. The URL should be a short-lived signed URL.
WebMediaHandle? registerPdfViewer({required String url}) => null;

void ytPlay(WebMediaHandle? handle) {}
void ytPause(WebMediaHandle? handle) {}
void ytSeekTo(WebMediaHandle? handle, int seconds) {}
void disposeYoutubePlayer(WebMediaHandle? handle) {}
void disposePdfViewer(WebMediaHandle? handle) {}
