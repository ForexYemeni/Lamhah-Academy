import 'package:flutter/material.dart';

/// Fallback on non-web platforms.
Future<void> exportLamhahPrintablePdf({
  required BuildContext context,
  required String title,
  required String subtitle,
  required List<MapEntry<String, String>> sections,
}) async {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('ميزة الطباعة وحفظ PDF متاحة مباشرة عبر متصفح الويب وتطبيق Lite.'),
    ),
  );
}
