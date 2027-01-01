import 'package:flutter/material.dart';

import '../../core/translation_and_settings_service.dart';

/// The filename is intentionally versioned so a previously cached artwork
/// with embedded certificate text cannot be reused after a web/app update.
const certificateRoyalTemplateAsset =
    'assets/images/certificate_royal_template_v3.png';

/// One live certificate field. Keeping text out of the artwork lets the
/// Arabic and English values render exactly once, including in PDF/PNG exports.
class CertificateTemplateText extends StatelessWidget {
  const CertificateTemplateText({
    super.key,
    required this.text,
    required this.style,
    this.textDirection = TextDirection.ltr,
    this.textAlign = TextAlign.center,
  });

  final String text;
  final TextStyle style;
  final TextDirection textDirection;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: textDirection,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: textAlign == TextAlign.left
            ? Alignment.centerLeft
            : textAlign == TextAlign.right
                ? Alignment.centerRight
                : Alignment.center,
        child: Text(
          text,
          textAlign: textAlign,
          maxLines: 1,
          softWrap: false,
          style: style,
        ),
      ),
    );
  }
}

/// Editable introductory phrases rendered once in each language.
class CertificateTemplatePhrases extends StatelessWidget {
  const CertificateTemplatePhrases({super.key, required this.config});

  final Map<String, String> config;

  String _text(String key) =>
      config[key] ?? AcademyTranslationService.defaultCertificateConfig[key] ?? '';

  @override
  Widget build(BuildContext context) {
    const obsidian = Color(0xFF1A1614);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: 34,
          top: 181,
          width: 328,
          height: 20,
          child: CertificateTemplateText(
            text: _text('intro_en'),
            style: const TextStyle(
              color: obsidian,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Positioned(
          right: 34,
          top: 181,
          width: 328,
          height: 20,
          child: CertificateTemplateText(
            text: _text('intro_ar'),
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              color: obsidian,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Positioned(
          left: 34,
          top: 254,
          width: 328,
          height: 22,
          child: CertificateTemplateText(
            text: _text('completion_en'),
            style: const TextStyle(
              color: obsidian,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Positioned(
          right: 34,
          top: 254,
          width: 328,
          height: 22,
          child: CertificateTemplateText(
            text: _text('completion_ar'),
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              color: obsidian,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

/// The QR caption is live text on the artwork's burgundy pill. Arabic and
/// English are explicit and remain readable in the on-screen and exported copy.
class CertificateQrCaption extends StatelessWidget {
  const CertificateQrCaption({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CertificateTemplateText(
          text: 'للتحقق من الشهادة',
          textDirection: TextDirection.rtl,
          style: TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            height: 1,
          ),
        ),
        SizedBox(height: 2),
        CertificateTemplateText(
          text: 'SCAN TO VERIFY',
          style: TextStyle(
            color: Color(0xFFF3D67B),
            fontSize: 8.5,
            fontWeight: FontWeight.w800,
            height: 1,
          ),
        ),
      ],
    );
  }
}

/// The fixed artwork only contains the pill outline and icon. Its label and
/// value are rendered together so they never overlap the embedded artwork.
class CertificateMetaPill extends StatelessWidget {
  const CertificateMetaPill({
    super.key,
    required this.label,
    required this.value,
    this.textDirection = TextDirection.ltr,
  });

  final String label;
  final String value;
  final TextDirection textDirection;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: textDirection,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          CertificateTemplateText(
            text: label,
            textDirection: textDirection,
            style: const TextStyle(
              color: Color(0xFF1A1614),
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(height: 2),
          CertificateTemplateText(
            text: value,
            textDirection: textDirection,
            style: const TextStyle(
              color: Color(0xFF1A1614),
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
