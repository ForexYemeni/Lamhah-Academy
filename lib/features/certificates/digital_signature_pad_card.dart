import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_core.dart';

/// Luxury In-App Digital Signature Pad Card for Admin & Instructor Profiles.
/// Lets the user draw their official certificate signature smoothly with finger
/// or mouse, renders it as a crisp transparent PNG, uploads to Supabase Storage,
/// and saves `profiles.signature_url` so it appears automatically on all
/// issued certificates.
class DigitalSignaturePadCard extends StatefulWidget {
  final String? initialSignatureUrl;
  final String roleLabel; // e.g. 'مدير الأكاديمية' or 'المدرب'
  final ValueChanged<String?>? onSaved;

  const DigitalSignaturePadCard({
    super.key,
    this.initialSignatureUrl,
    this.roleLabel = 'التوقيع الرسمي للشهادات',
    this.onSaved,
  });

  @override
  State<DigitalSignaturePadCard> createState() =>
      _DigitalSignaturePadCardState();
}

class _DigitalSignaturePadCardState extends State<DigitalSignaturePadCard> {
  final GlobalKey _padKey = GlobalKey();
  final List<List<Offset>> _strokes = [];
  List<Offset> _currentStroke = [];
  String? _savedUrl;
  bool _saving = false;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _savedUrl = widget.initialSignatureUrl;
    _editing = (_savedUrl == null || _savedUrl!.trim().isEmpty);
    _loadLiveSignature();
    if (_savedUrl != null && _savedUrl!.trim().isNotEmpty) {
      // Legacy rows may hold public URLs; private bucket needs signed links.
      signReceiptsRef(_savedUrl).then((signed) {
        if (signed != null && signed.isNotEmpty && mounted) {
          setState(() => _savedUrl = signed);
        }
      });
    }
  }

  Future<void> _loadLiveSignature() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final row = await supabase
          .from('profiles')
          .select('signature_url')
          .eq('id', uid)
          .maybeSingle();
      final url = (row?['signature_url'] ?? '').toString().trim();
      if (!mounted) return;
      if (url.isNotEmpty) {
        final signed = await signReceiptsRef(url);
        if (!mounted) return;
        setState(() {
          _savedUrl = signed ?? url;
          _editing = false;
        });
      }
    } catch (_) {}
  }

  void _clear() {
    setState(() {
      _strokes.clear();
      _currentStroke = [];
    });
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() => _strokes.removeLast());
  }

  Future<void> _saveSignature() async {
    if (_strokes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى رسم توقيعك داخل اللوحة أولاً')),
      );
      return;
    }
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;

    setState(() => _saving = true);
    try {
      final ro = _padKey.currentContext?.findRenderObject();
      if (ro is! RenderRepaintBoundary) {
        throw Exception('تعذر التقاط صورة التوقيع');
      }
      final image = await ro.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('تعذر تحويل التوقيع إلى PNG');
      final Uint8List pngBytes = byteData.buffer.asUint8List();

      final path =
          '$uid/signature_${DateTime.now().millisecondsSinceEpoch}.png';
      await supabase.storage.from('receipts').uploadBinary(
            path,
            pngBytes,
            fileOptions: const FileOptions(
              contentType: 'image/png',
              upsert: true,
            ),
          );

      // Store the raw storage path; display/certificate rendering signs it
      // on demand (the receipts bucket is private).
      await supabase
          .from('profiles')
          .update({'signature_url': path}).eq('id', uid);

      final signedUrl = await signReceiptsRef(path);

      if (!mounted) return;
      setState(() {
        _savedUrl = signedUrl ?? path;
        _editing = false;
      });
      widget.onSaved?.call(_savedUrl);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ تم حفظ توقيعك الرسمي وسيظهر تلقائياً على جميع الشهادات'),
          backgroundColor: Color(0xFF0F766E),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حفظ التوقيع: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const burgundy = Color(0xFF6E0D19);
    const goldMid = Color(0xFFC59B38);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: goldMid.withValues(alpha: 0.45), width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: burgundy.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.draw_rounded, color: burgundy, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'التوقيع الرسمي المعتمد للشهادات',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: Color(0xFF0B1F3A),
                        ),
                      ),
                      Text(
                        'الصفة: ${widget.roleLabel} • يظهر تلقائياً على شهادات PDF والصور',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                if (!_editing && (_savedUrl ?? '').isNotEmpty)
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _editing = true;
                      _strokes.clear();
                    }),
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    label: const Text('تغيير التوقيع'),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (!_editing && (_savedUrl ?? '').isNotEmpty)
              Container(
                height: 110,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFDF7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: goldMid.withValues(alpha: 0.6)),
                ),
                child: Center(
                  child: Image.network(
                    _savedUrl!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Text('تعذر تحميل صورة التوقيع'),
                  ),
                ),
              )
            else ...[
              Container(
                height: 160,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: burgundy.withValues(alpha: 0.35), width: 1.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Stack(
                    children: [
                      if (_strokes.isEmpty && _currentStroke.isEmpty)
                        const Center(
                          child: Text(
                            'وقّع هنا بإصبعك أو بالماوس ✍️',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      GestureDetector(
                        onPanStart: (d) {
                          setState(() {
                            _currentStroke = [d.localPosition];
                            _strokes.add(_currentStroke);
                          });
                        },
                        onPanUpdate: (d) {
                          setState(() {
                            _currentStroke.add(d.localPosition);
                          });
                        },
                        onPanEnd: (_) {
                          _currentStroke = [];
                        },
                        child: RepaintBoundary(
                          key: _padKey,
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _SignatureInkPainter(_strokes),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _undo,
                    icon: const Icon(Icons.undo_rounded, size: 17),
                    label: const Text('تراجع'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _clear,
                    icon: const Icon(Icons.delete_outline_rounded, size: 17, color: Colors.red),
                    label: const Text('مسح', style: TextStyle(color: Colors.red)),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: _saving ? null : _saveSignature,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: burgundy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.check_circle_rounded, size: 18),
                    label: Text(_saving ? 'جاري الحفظ...' : 'حفظ التوقيع'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SignatureInkPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  _SignatureInkPainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF0F2D6B) // Official executive blue ink
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (int i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignatureInkPainter oldDelegate) => true;
}
