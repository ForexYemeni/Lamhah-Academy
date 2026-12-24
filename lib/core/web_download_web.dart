import 'dart:convert';
import 'dart:html' as html;
import 'dart:js_util' as js_util;
import 'dart:typed_data';

/// Web implementation: triggers a browser download of [bytes] as [fileName].
/// Inside Lamhah Android Lite WebView, calls the native LamhahBlobDownloader
/// bridge directly so the PDF is saved straight into Downloads/أكاديمية لمحة/.
Future<bool> webDownloadBytes(Uint8List bytes, String fileName) async {
  final lower = fileName.toLowerCase();
  final mimeType = lower.endsWith('.png')
      ? 'image/png'
      : (lower.endsWith('.jpg') || lower.endsWith('.jpeg'))
          ? 'image/jpeg'
          : lower.endsWith('.webp')
              ? 'image/webp'
              : 'application/pdf';

  try {
    if (js_util.hasProperty(html.window, 'LamhahBlobDownloader')) {
      final bridge = js_util.getProperty(html.window, 'LamhahBlobDownloader');
      final b64 = base64Encode(bytes);
      js_util.callMethod(bridge, 'saveBase64File', [b64, fileName, mimeType]);
      return true;
    }
  } catch (_) {}

  final blob = html.Blob([bytes], mimeType);
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.AnchorElement(href: url)
    ..setAttribute('download', fileName)
    ..click();
  Future.delayed(const Duration(seconds: 10), () {
    html.Url.revokeObjectUrl(url);
  });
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
