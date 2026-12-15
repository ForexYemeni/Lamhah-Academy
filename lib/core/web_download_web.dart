import 'dart:html' as html;
import 'dart:typed_data';

/// Web implementation: triggers a browser download of [bytes] as [fileName].
Future<bool> webDownloadBytes(Uint8List bytes, String fileName) async {
  final blob = html.Blob([bytes], 'application/pdf');
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.AnchorElement(href: url)
    ..setAttribute('download', fileName)
    ..click();
  html.Url.revokeObjectUrl(url);
  return true;
}
