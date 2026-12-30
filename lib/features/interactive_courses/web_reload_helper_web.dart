import 'dart:js_interop';

@JS('window.location.reload')
external void _jsReload();

@JS('window.sessionStorage.getItem')
external String? _jsSessionGet(String key);

@JS('window.sessionStorage.setItem')
external void _jsSessionSet(String key, String value);

const String _kReloadGuardKey = 'lamhah_deferred_chunk_reloaded_ts';

/// Reloads the browser tab at most once within 30 seconds when a deferred
/// JS chunk (`main.dart.js_*.part.js`) fails to load after a new deployment.
bool tryAutoReloadOnceForDeferredChunk() {
  try {
    final now = DateTime.now().millisecondsSinceEpoch;
    final prev = _jsSessionGet(_kReloadGuardKey);
    if (prev != null) {
      final prevMs = int.tryParse(prev) ?? 0;
      if (now - prevMs < 30000) {
        return false;
      }
    }
    _jsSessionSet(_kReloadGuardKey, now.toString());
    _jsReload();
    return true;
  } catch (_) {
    return false;
  }
}

void forceReloadPage() {
  try {
    _jsReload();
  } catch (_) {}
}
