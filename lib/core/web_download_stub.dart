import 'dart:typed_data';

/// IO stub — the web implementation overrides this via conditional export.
Future<bool> webDownloadBytes(Uint8List bytes, String fileName) async {
  // Not supported outside the browser (mobile APK uses in-app viewing only).
  return false;
}
