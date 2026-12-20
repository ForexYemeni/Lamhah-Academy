// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:flutter/material.dart';

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

/// Opens a clean, branded Lamhah Academy printable/PDF card in a new tab
/// with an automatic Print / Save as PDF button.
Future<void> exportLamhahPrintablePdf({
  required BuildContext context,
  required String title,
  required String subtitle,
  required List<MapEntry<String, String>> sections,
}) async {
  final buf = StringBuffer();
  for (final sec in sections) {
    if (sec.value.trim().isEmpty) continue;
    buf.writeln(
      '<section><h2>${_esc(sec.key)}</h2><p>${_esc(sec.value).replaceAll('\n', '<br>')}</p></section>',
    );
  }
  final now = DateTime.now().toIso8601String().substring(0, 10);
  final doc = '''<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="UTF-8">
  <title>${_esc(title)} | أكاديمية لمحة</title>
  <style>
    body{margin:0;font-family:'Segoe UI',Tahoma,Arial,sans-serif;background:#f5f7fb;color:#0b1f3a;line-height:1.8}
    .wrap{max-width:820px;margin:28px auto;padding:0 16px}
    .card{background:#fff;border-radius:16px;padding:28px;box-shadow:0 10px 28px rgba(11,31,58,.08);border-top:6px solid #d4af37}
    .head{display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:12px;border-bottom:1px solid #e6ecf5;padding-bottom:14px;margin-bottom:18px}
    .brand{display:flex;align-items:center;gap:12px}
    .brand img{width:46px;height:46px;border-radius:10px}
    h1{margin:0 0 4px;font-size:22px}
    .sub{margin:0;color:#4b5d78;font-size:14px}
    section{background:#f8fafd;border-radius:12px;padding:14px 18px;margin-bottom:12px;border-right:4px solid #0b1f3a}
    h2{margin:0 0 6px;font-size:16px;color:#0b1f3a}
    p{margin:0;font-size:14.5px;color:#1f2d42}
    .foot{margin-top:18px;font-size:12px;color:#64748b;text-align:center}
    .btn{background:#0b1f3a;color:#fff;border:none;padding:10px 20px;border-radius:10px;cursor:pointer;font-weight:700;font-size:14px}
    @media print{.btn{display:none}body{background:#fff}.card{box-shadow:none;padding:0}}
  </style>
</head>
<body>
  <main class="wrap">
    <article class="card">
      <div class="head">
        <div class="brand">
          <img src="https://lamhaacademy.web.app/lamhah_logo.jpg" alt="أكاديمية لمحة">
          <div><h1>${_esc(title)}</h1><p class="sub">${_esc(subtitle)}</p></div>
        </div>
        <button class="btn" onclick="window.print()">طباعة / حفظ PDF</button>
      </div>
      ${buf.toString()}
      <div class="foot">أكاديمية لمحة للتعليم الطبي — مرجع تعليمي قابل للطباعة ($now)</div>
    </article>
  </main>
</body>
</html>''';

  final blob = html.Blob([doc], 'text/html;charset=utf-8');
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.window.open(url, '_blank');
}
