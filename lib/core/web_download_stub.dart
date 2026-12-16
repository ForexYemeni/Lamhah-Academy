import 'dart:typed_data';

/// IO stub — the web implementation overrides this via conditional export.
Future<bool> webDownloadBytes(Uint8List bytes, String fileName) async {
  // Not supported outside the browser (mobile APK uses in-app viewing only).
  return false;
}

/// IO stub for native share sheet (would need share_plus on mobile; the
/// certificate page falls back to clipboard sharing when this returns false).
Future<bool> webShareText({required String title, required String text, required String url}) async {
  return false;
}
