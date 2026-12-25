import 'dart:html' as html;
import 'dart:js_util' as js_util;
import 'dart:typed_data';

/// Web implementation: triggers a browser download of [bytes] as [fileName].
Future<bool> webDownloadBytes(Uint8List bytes, String fileName) async {
  final mime = fileName.toLowerCase().endsWith('.png')
      ? 'image/png'
      : 'application/pdf';
  final blob = html.Blob([bytes], mime);
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.AnchorElement(href: url)
    ..setAttribute('download', fileName)
    ..click();
  html.Url.revokeObjectUrl(url);
  return true;
}

/// Web implementation: uses the browser share sheet when available
/// (mobile browsers); returns false so the caller can fall back to clipboard.
Future<bool> webShareText({
  required String title,
  required String text,
  required String url,
}) async {
  try {
    final nav = html.window.navigator;
    if (!js_util.hasProperty(nav, 'share')) return false;
    final data = js_util.jsify(<String, dynamic>{
      'title': title,
      'text': text,
      if (url.isNotEmpty) 'url': url,
    });
    final promise = js_util.callMethod(nav, 'share', [data]);
    await js_util.promiseToFuture(promise);
    return true;
  } catch (_) {
    // NotAllowedError / AbortError / unsupported — caller falls back.
    return false;
  }
}
