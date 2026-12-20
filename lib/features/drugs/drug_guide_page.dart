import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/app_core.dart';

/// Hybrid Clinical Drug Guide for Lamhah Academy:
/// 1. Instant Arabic clinical database in Supabase (`public.medications`).
/// 2. Live search in OpenFDA API (+10,000 official FDA drug labels) for any
///    brand or generic drug worldwide.
class DrugGuidePage extends StatefulWidget {
  const DrugGuidePage({super.key});

  @override
  State<DrugGuidePage> createState() => _DrugGuidePageState();
}

class _DrugGuidePageState extends State<DrugGuidePage> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _loadingLocal = true;
  bool _loadingFda = false;
  String _selectedCategory = 'الكل';
  String? _fdaError;

  List<Map<String, dynamic>> _localDrugs = [];
  List<Map<String, dynamic>> _fdaResults = [];

  @override
  void initState() {
    super.initState();
    _loadLocalDrugs();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLocalDrugs() async {
    setState(() => _loadingLocal = true);
    try {
      final res = await supabase
          .from('medications')
          .select()
          .order('generic_name', ascending: true);
      final list = (res as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _localDrugs = list;
        _loadingLocal = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingLocal = false);
    }
  }

  List<String> get _categories {
    final cats = <String>{'الكل'};
    for (final d in _localDrugs) {
      final c = (d['category'] ?? '').toString().trim();
      if (c.isNotEmpty) cats.add(c);
    }
    return cats.toList();
  }

  List<Map<String, dynamic>> get _filteredLocal {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _localDrugs.where((d) {
      if (_selectedCategory != 'الكل' &&
          (d['category'] ?? '').toString() != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      final hay = [
        d['generic_name'],
        d['arabic_name'],
        d['brand_names'],
        d['category'],
        d['indications'],
      ].map((e) => (e ?? '').toString().toLowerCase()).join(' ');
      return hay.contains(q);
    }).toList();
  }

  String _firstField(Map<String, dynamic> map, String key, [int maxLen = 700]) {
    final v = map[key];
    if (v is List && v.isNotEmpty) {
      final s = v.first.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
      if (s.length > maxLen) return '${s.substring(0, maxLen)}...';
      return s;
    }
    return '';
  }

  Future<void> _searchOpenFda() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) {
      setState(() {
        _fdaResults = [];
        _fdaError = 'اكتب اسم الدواء بالإنجليزية (علمي أو تجاري) للبحث في قاعدة FDA العالمية.';
      });
      return;
    }

    setState(() {
      _loadingFda = true;
      _fdaError = null;
      _fdaResults = [];
    });

    try {
      final clean = q.replaceAll('"', '').trim();
      final encoded = Uri.encodeQueryComponent(
        'openfda.brand_name:"$clean" OR openfda.generic_name:"$clean" OR openfda.substance_name:"$clean"',
      );
      final uri = Uri.parse(
        'https://api.fda.gov/drug/label.json?search=$encoded&limit=10',
      );
      final resp = await http.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) {
        if (!mounted) return;
        setState(() {
          _loadingFda = false;
          _fdaError =
              'لم يتم العثور على نتائج في قاعدة FDA للاسم "$q". تأكد من كتابة الاسم العلمي أو التجاري بالإنجليزية.';
        });
        return;
      }

      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final rawResults = (body['results'] as List?) ?? [];
      final parsed = <Map<String, dynamic>>[];

      for (final item in rawResults) {
        if (item is! Map<String, dynamic>) continue;
        final openfda = (item['openfda'] as Map<String, dynamic>?) ?? {};
        final brand = _firstField(openfda, 'brand_name', 120);
        final generic = _firstField(openfda, 'generic_name', 140);
        final route = _firstField(openfda, 'route', 80);
        parsed.add({
          'generic_name': generic.isNotEmpty ? generic : (brand.isNotEmpty ? brand : q),
          'arabic_name': brand.isNotEmpty ? brand : generic,
          'brand_names': brand,
          'category': route.isNotEmpty ? 'FDA Official ($route)' : 'FDA Official Label',
          'indications': _firstField(item, 'indications_and_usage'),
          'dosage': _firstField(item, 'dosage_and_administration'),
          'contraindications': _firstField(item, 'contraindications'),
          'side_effects': _firstField(item, 'adverse_reactions'),
          'interactions': _firstField(item, 'drug_interactions'),
          'pregnancy_lactation': _firstField(item, 'pregnancy'),
          'nursing_considerations': _firstField(item, 'warnings'),
          'is_high_alert': false,
          'source': 'OpenFDA',
        });
      }

      if (!mounted) return;
      setState(() {
        _fdaResults = parsed;
        _loadingFda = false;
        if (parsed.isEmpty) {
          _fdaError = 'لا توجد نتائج مطابقة في قاعدة FDA.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingFda = false;
        _fdaError = 'تعذر الاتصال بقاعدة FDA حالياً. يرجى المحاولة لاحقاً.';
      });
    }
  }

  void _openDrugDetails(Map<String, dynamic> drug) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        final isHighAlert = drug['is_high_alert'] == true;
        final isFda = drug['source'] == 'OpenFDA';
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          builder: (_, scrollCtrl) {
            return Directionality(
              textDirection: isFda ? TextDirection.ltr : TextDirection.rtl,
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (drug['arabic_name'] ?? '').toString(),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: LamhahColors.navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              (drug['generic_name'] ?? '').toString(),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.blueGrey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isHighAlert)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: Colors.red.shade300),
                          ),
                          child: Text(
                            'دواء عالي الخطورة',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.red.shade800,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if ((drug['brand_names'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'الأسماء التجارية الشائعة: ${drug['brand_names']}',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.blueGrey.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _detailBox('دواعي الاستعمال (Indications)', drug['indications'], Icons.check_circle_outline, Colors.teal),
                  _detailBox('الجرعة وطريقة الإعطاء (Dosage)', drug['dosage'], Icons.medication_outlined, LamhahColors.navy),
                  _detailBox('موانع الاستعمال (Contraindications)', drug['contraindications'], Icons.block, Colors.red.shade700),
                  _detailBox('الآثار الجانبية والأضرار (Side Effects)', drug['side_effects'], Icons.warning_amber_rounded, Colors.orange.shade800),
                  _detailBox('التداخلات الدوائية (Interactions)', drug['interactions'], Icons.compare_arrows, Colors.deepPurple),
                  _detailBox('الحمل والرضاعة (Pregnancy & Lactation)', drug['pregnancy_lactation'], Icons.pregnant_woman, Colors.pink.shade700),
                  _detailBox('الاعتبارات التمريضية والتحذيرات', drug['nursing_considerations'], Icons.health_and_safety_outlined, Colors.indigo),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: LamhahColors.gold),
                    ),
                    child: const Text(
                      'تنبيه سلامة طبي: هذه المعلومات مرجع تعليمي فقط لطلاب العلوم الصحية ولا تُغني عن أمر الطبيب المعالج أو الصيدلي السريري أو البروتوكول المعتمد في مؤسستك.',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: LamhahColors.navy,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _detailBox(String title, dynamic value, IconData icon, Color color) {
    final text = (value ?? '').toString().trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LamhahColors.scaffoldBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blueGrey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              height: 1.65,
              color: Color(0xFF1F2D42),
            ),
          ),
        ],
      ),
    );
  }

  Widget _drugCard(Map<String, dynamic> d) {
    final isHighAlert = d['is_high_alert'] == true;
    final isFda = d['source'] == 'OpenFDA';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        onTap: () => _openDrugDetails(d),
        leading: CircleAvatar(
          backgroundColor: isHighAlert
              ? Colors.red.shade50
              : (isFda ? Colors.indigo.shade50 : LamhahColors.softBlue),
          child: Icon(
            isHighAlert ? Icons.priority_high : Icons.medication,
            color: isHighAlert
                ? Colors.red.shade700
                : (isFda ? Colors.indigo : LamhahColors.navy),
          ),
        ),
        title: Text(
          (d['arabic_name'] ?? d['generic_name'] ?? '').toString(),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: LamhahColors.navy,
            fontSize: 15.5,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              (d['generic_name'] ?? '').toString(),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.blueGrey.shade700,
              ),
            ),
            if ((d['brand_names'] ?? '').toString().isNotEmpty)
              Text(
                'التجاري: ${d['brand_names']}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
              ),
            const SizedBox(height: 4),
            Text(
              (d['category'] ?? '').toString(),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: LamhahColors.goldDeep,
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_left, color: LamhahColors.navy),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredLocal;
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('دليل الأدوية السريري'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _searchOpenFda(),
                  decoration: InputDecoration(
                    hintText: 'ابحث بالاسم العلمي أو التجاري (مثل: Panadol أو Ceftriaxone)...',
                    prefixIcon: const Icon(Icons.search, color: LamhahColors.navy),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _fdaResults = [];
                                _fdaError = null;
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: LamhahColors.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.blueGrey.shade200),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _loadingFda ? null : _searchOpenFda,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: LamhahColors.navy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: _loadingFda
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.public, size: 18),
                        label: const Text(
                          'بحث في قاعدة FDA العالمية (+10,000 دواء)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final cat = _categories[i];
                      final selected = cat == _selectedCategory;
                      return ChoiceChip(
                        label: Text(cat),
                        selected: selected,
                        selectedColor: LamhahColors.navy,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : LamhahColors.navy,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                        onSelected: (_) => setState(() => _selectedCategory = cat),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loadingLocal
                ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_fdaError != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Text(
                            _fdaError!,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ),
                      if (_fdaResults.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text(
                            'نتائج قاعدة FDA العالمية (OpenFDA):',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.indigo,
                            ),
                          ),
                        ),
                        ..._fdaResults.map(_drugCard),
                        const Divider(height: 28),
                      ],
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'الدليل العربي السريري لأكاديمية لمحة (${filtered.length} دواء):',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: LamhahColors.navy,
                          ),
                        ),
                      ),
                      if (filtered.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                              'لا توجد نتائج في القائمة العربية — اضغط زر البحث في قاعدة FDA العالمية أعلاه للوصول لأكثر من 10,000 دواء.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.blueGrey),
                            ),
                          ),
                        )
                      else
                        ...filtered.map(_drugCard),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
