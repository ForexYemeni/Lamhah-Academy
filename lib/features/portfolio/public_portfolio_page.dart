import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:http/http.dart' as http;

import '../../core/app_core.dart';
import '../../core/web_download.dart';

class PublicMedicalPortfolioPage extends StatefulWidget {
  final String slug;
  const PublicMedicalPortfolioPage({super.key, required this.slug});

  @override
  State<PublicMedicalPortfolioPage> createState() => _PublicMedicalPortfolioPageState();
}

class _PublicMedicalPortfolioPageState extends State<PublicMedicalPortfolioPage> {
  final GlobalKey _publicCvKey = GlobalKey();
  bool _loading = true;
  bool _downloading = false;
  Map<String, dynamic>? _profile;
  Uint8List? _avatarBytes;
  Color _primary = const Color(0xFF0B1D3A);
  Color _accent = const Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Color _parseHex(String? raw, Color fallback) {
    try {
      final cleaned = (raw ?? '').replaceAll('#', '').trim();
      if (cleaned.length == 6) {
        return Color(int.parse('FF$cleaned', radix: 16));
      }
    } catch (_) {}
    return fallback;
  }

  Future<void> _load() async {
    try {
      final row = await supabase
          .from('professional_profiles')
          .select('*')
          .eq('slug', widget.slug)
          .maybeSingle();

      if (row != null) {
        final tplId = row['selected_template_id']?.toString();
        if (tplId != null && tplId.isNotEmpty) {
          try {
            final tpl = await supabase
                .from('cv_templates')
                .select('primary_color, accent_color')
                .eq('id', tplId)
                .maybeSingle();
            if (tpl != null) {
              _primary = _parseHex(tpl['primary_color']?.toString(), _primary);
              _accent = _parseHex(tpl['accent_color']?.toString(), _accent);
            }
          } catch (_) {}
        }
        final avatarUrl = (row['avatar_url'] ?? '').toString().trim();
        if (avatarUrl.isNotEmpty) {
          try {
            final res = await http.get(Uri.parse(avatarUrl));
            if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
              _avatarBytes = res.bodyBytes;
            }
          } catch (_) {}
        }
      }

      if (mounted) {
        setState(() {
          _profile = row;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _profile = null;
          _loading = false;
        });
      }
    }
  }

  Future<void> _downloadPublicCvImage() async {
    if (_downloading || _profile == null) return;
    setState(() => _downloading = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final boundary = _publicCvKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final uiImage = await boundary.toImage(pixelRatio: 3.0);
        final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final pngBytes = byteData.buffer.asUint8List();
          final rawName = (_profile?['full_name'] ?? 'lamhah-cv').toString().trim();
          final safeName = (rawName.isEmpty ? 'lamhah-cv' : rawName)
              .replaceAll(RegExp(r'[^\w\u0600-\u06FF]+'), '-');
          await webDownloadBytes(pngBytes, '$safeName-CV.png');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('✅ تم تنزيل صورة السيرة الذاتية بنجاح!')),
            );
          }
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تنزيل الصورة، يرجى المحاولة مرة أخرى.')),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _downloadAvatarImage() async {
    if (_avatarBytes == null) {
      await _downloadPublicCvImage();
      return;
    }
    try {
      final rawName = (_profile?['full_name'] ?? 'profile').toString().trim();
      final safeName = (rawName.isEmpty ? 'profile' : rawName)
          .replaceAll(RegExp(r'[^\w\u0600-\u06FF]+'), '-');
      await webDownloadBytes(_avatarBytes!, '$safeName-photo.png');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ تم تنزيل الصورة الشخصية بنجاح!')),
        );
      }
    } catch (_) {}
  }

  List<Map<String, dynamic>> _asMapList(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  List<String> _asStringList(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
    }
    return [];
  }

  double _parseLangRatio(String raw) {
    final m = RegExp(r'(\d{1,3})\s*%').firstMatch(raw);
    if (m != null) {
      final v = int.tryParse(m.group(1) ?? '');
      if (v != null) return (v / 100.0).clamp(0.1, 1.0);
    }
    return 0.85;
  }

  Widget _secHeader(String title) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: _primary)),
            const SizedBox(height: 3),
            Container(height: 2.5, width: 64, color: _accent),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F4F6),
        appBar: AppBar(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          title: const Text('السيرة الذاتية الطبية المعتمدة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          centerTitle: true,
          actions: [
            if (_profile != null)
              IconButton(
                onPressed: _downloading ? null : _downloadPublicCvImage,
                tooltip: 'تنزيل السيرة كصورة',
                icon: _downloading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.download_rounded),
              ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _profile == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person_off_rounded, size: 60, color: Colors.black38),
                          const SizedBox(height: 12),
                          const Text(
                            'عذراً، لم يتم العثور على هذه السيرة الذاتية أو أنها غير منشورة للعامة.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: LamhahColors.navy),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false),
                            style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
                            child: const Text('العودة للرئيسية'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _buildPublicCvBody(_profile!),
      ),
    );
  }

  Widget _buildPublicCvBody(Map<String, dynamic> p) {
    final name = (p['full_name'] ?? 'الاسم الكامل').toString().trim();
    final headline = (p['headline'] ?? p['specialty'] ?? '').toString().trim();
    final summary = (p['summary'] ?? '').toString().trim();
    final phone = (p['phone'] ?? '').toString().trim();
    final email = (p['email'] ?? '').toString().trim();
    final city = (p['city_country'] ?? '').toString().trim();
    final avatarUrl = (p['avatar_url'] ?? '').toString().trim();
    final experience = _asMapList(p['experience_json'] ?? p['experience']);
    final education = _asMapList(p['education_json'] ?? p['education']);
    final skills = _asStringList(p['skills_json'] ?? p['skills']);
    final languages = _asStringList(p['languages_json'] ?? p['languages']);

    final contacts = [
      if (phone.isNotEmpty) '📞 $phone',
      if (email.isNotEmpty) '✉️ $email',
      if (city.isNotEmpty) '📍 $city',
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              GestureDetector(
                onLongPress: _downloadPublicCvImage,
                child: RepaintBoundary(
                  key: _publicCvKey,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _primary, width: 2.2),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 8))],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Luxury Header
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [_primary, Color.lerp(_primary, _accent, 0.22) ?? _primary],
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            ),
                            border: Border(bottom: BorderSide(color: _accent, width: 4)),
                          ),
                          child: Column(
                            children: [
                              if (_avatarBytes != null || avatarUrl.isNotEmpty) ...[
                                GestureDetector(
                                  onLongPress: _downloadAvatarImage,
                                  child: Container(
                                    width: 84,
                                    height: 84,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white,
                                      border: Border.all(color: _accent, width: 3),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: _avatarBytes != null
                                        ? Image.memory(_avatarBytes!, fit: BoxFit.cover)
                                        : Image.network(avatarUrl, fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Icon(Icons.person_rounded, size: 44, color: _primary)),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              Text(name,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                              if (headline.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(headline,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: _accent, fontSize: 14, fontWeight: FontWeight.w800)),
                              ],
                              if (contacts.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 14,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.center,
                                  children: contacts
                                      .map((c) => Text(c, style: const TextStyle(color: Colors.white70, fontSize: 12)))
                                      .toList(),
                                ),
                              ],
                            ],
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (summary.isNotEmpty) ...[
                                _secHeader('نبذة مختصرة'),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: _primary.withOpacity(0.035),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border(
                                      right: BorderSide(color: _accent, width: 4),
                                      top: BorderSide(color: _primary.withOpacity(0.1)),
                                      left: BorderSide(color: _primary.withOpacity(0.1)),
                                      bottom: BorderSide(color: _primary.withOpacity(0.1)),
                                    ),
                                  ),
                                  child: Text(summary, style: const TextStyle(fontSize: 13, height: 1.7, color: Color(0xFF1F2937))),
                                ),
                              ],
                              if (experience.isNotEmpty) ...[
                                _secHeader('الخبرات السريرية والعملية'),
                                ...experience.map((e) => Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            margin: const EdgeInsets.only(top: 6, left: 10),
                                            decoration: BoxDecoration(color: _accent, shape: BoxShape.circle),
                                          ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text('${e['title'] ?? ''}',
                                                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: _primary)),
                                                    ),
                                                    if ('${e['period'] ?? ''}'.trim().isNotEmpty)
                                                      Text('${e['period']}', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                                                  ],
                                                ),
                                                if ('${e['org'] ?? ''}'.trim().isNotEmpty)
                                                  Text('${e['org']}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.black87)),
                                                if ('${e['details'] ?? ''}'.trim().isNotEmpty)
                                                  Text('${e['details']}', style: const TextStyle(fontSize: 12, color: Colors.black54, height: 1.5)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    )),
                              ],
                              if (education.isNotEmpty) ...[
                                _secHeader('التعليم والمؤهلات العلمية'),
                                ...education.map((e) => Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Text('• ${e['degree'] ?? ''} — ${e['institution'] ?? ''} (${e['year'] ?? ''})',
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                    )),
                              ],
                              if (skills.isNotEmpty) ...[
                                _secHeader('المهارات السريرية'),
                                ...skills.map((s) => Padding(
                                      padding: const EdgeInsets.only(bottom: 5),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 6.5,
                                            height: 6.5,
                                            margin: const EdgeInsets.only(top: 6, left: 8),
                                            decoration: BoxDecoration(color: _accent, shape: BoxShape.circle),
                                          ),
                                          Expanded(child: Text(s, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                                        ],
                                      ),
                                    )),
                              ],
                              if (languages.isNotEmpty) ...[
                                _secHeader('اللغات'),
                                ...languages.map((l) => Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(l, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                                          const SizedBox(height: 4),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(99),
                                            child: LinearProgressIndicator(
                                              value: _parseLangRatio(l),
                                              minHeight: 6,
                                              backgroundColor: _primary.withOpacity(0.1),
                                              valueColor: AlwaysStoppedAnimation<Color>(_accent),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'اضغط ضغطة مطوّلة على السيرة الذاتية أو اضغط زر التنزيل بالأعلى لحفظها كصورة PNG',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: Colors.black54, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
