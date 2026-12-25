import 'dart:html' as html;
import 'dart:js_util' as js_util;
import 'dart:typed_data';

/// Web implementation: triggers a browser download of [bytes] as [fileName].
/// Appends the anchor to document.body and delays revoking the object URL
/// so mobile browsers (Chrome Android, Safari iOS, WebViews) actually start
/// and complete the file download instead of cancelling it prematurely.
Future<bool> webDownloadBytes(Uint8List bytes, String fileName) async {
  try {
    final mime = fileName.toLowerCase().endsWith('.png')
        ? 'image/png'
        : 'application/pdf';
    final blob = html.Blob([bytes], mime);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..style.display = 'none';
    html.document.body?.append(anchor);
    anchor.click();
    Future<void>.delayed(const Duration(seconds: 2), () {
      anchor.remove();
    });
    Future<void>.delayed(const Duration(seconds: 60), () {
      html.Url.revokeObjectUrl(url);
    });
    return true;
  } catch (_) {
    return false;
  }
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
