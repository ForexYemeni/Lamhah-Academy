import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/app_core.dart';
import '../subscriptions/feature_subscriptions_page.dart';
import '../subscriptions/lamhah_pdf_exporter.dart';
import 'pharmacy_clinical_tools.dart';

/// Hybrid Clinical Drug Guide for Lamhah Academy:
/// 1. Instant Arabic clinical database in Supabase (`public.medications`).
/// 2. Live search in OpenFDA API (+10,000 official FDA drug labels) for any
///    brand or generic drug worldwide.
class DrugGuidePage extends StatefulWidget {
  final bool adminMode;

  const DrugGuidePage({super.key, this.adminMode = false});

  @override
  State<DrugGuidePage> createState() => _DrugGuidePageState();
}

class _DrugGuidePageState extends State<DrugGuidePage> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _loadingLocal = true;
  bool _loadingFda = false;
  bool _isAdmin = false;
  FeatureAccessState _access = const FeatureAccessState();
  String _selectedCategory = 'الكل';
  String? _fdaError;

  List<Map<String, dynamic>> _localDrugs = [];
  List<Map<String, dynamic>> _fdaResults = [];

  @override
  void initState() {
    super.initState();
    _checkAdmin();
    _loadLocalDrugs();
  }

  Future<void> _checkAdmin() async {
    if (!widget.adminMode) return;
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) return;
      final prof = await supabase
          .from('profiles')
          .select('role')
          .eq('id', uid)
          .maybeSingle();
      final role = (prof?['role'] ?? '').toString();
      if (!mounted) return;
      setState(() => _isAdmin = role == 'admin' || role == 'super_admin');
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLocalDrugs() async {
    setState(() => _loadingLocal = true);
    final access = await FeatureAccessService.load();
    try {
      final res = await supabase
          .from('medications')
          .select()
          .order('generic_name', ascending: true)
          .range(0, 1499);
      final list = (res as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _access = access;
        _localDrugs = list;
        _loadingLocal = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _access = access;
        _loadingLocal = false;
      });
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
        _fdaError = 'اكتب اسم الدواء بالإنجليزية (علمي أو تجاري) للبحث الموسّع في موسوعة أكاديمية لمحة الدوائية.';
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
        'openfda.brand_name:$clean* OR openfda.generic_name:$clean* OR openfda.substance_name:$clean*',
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
              'لم يتم العثور على نتائج إضافية للاسم "$q" في موسوعة أكاديمية لمحة الدوائية.';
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
          'category': route.isNotEmpty ? 'موسوعة أكاديمية لمحة ($route)' : 'موسوعة أكاديمية لمحة الدوائية',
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
          _fdaError = 'لا توجد نتائج مطابقة في موسوعة أكاديمية لمحة الدوائية.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingFda = false;
        _fdaError = 'تعذر الاتصال بموسوعة أكاديمية لمحة الموسّعة حالياً. يرجى المحاولة لاحقاً.';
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
        final isFda = drug['source'] == 'LamhahExtended';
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
                  if (_access.pdfExportEnabled) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          if (!_access.canUsePdfExport) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const SubscriptionPlansPage(),
                              ),
                            );
                            return;
                          }
                          exportLamhahPrintablePdf(
                            context: context,
                            title: '${drug['arabic_name'] ?? ''} (${drug['generic_name'] ?? ''})',
                            subtitle: 'الأسماء التجارية: ${drug['brand_names'] ?? '-'} • ${drug['category'] ?? ''}',
                            sections: [
                              MapEntry('دواعي الاستعمال', (drug['indications'] ?? '').toString()),
                              MapEntry('الجرعة وطريقة الإعطاء', (drug['dosage'] ?? '').toString()),
                              MapEntry('موانع الاستعمال', (drug['contraindications'] ?? '').toString()),
                              MapEntry('الآثار الجانبية والأضرار', (drug['side_effects'] ?? '').toString()),
                              MapEntry('التداخلات الدوائية', (drug['interactions'] ?? '').toString()),
                              MapEntry('الحمل والرضاعة', (drug['pregnancy_lactation'] ?? '').toString()),
                              MapEntry('الاعتبارات التمريضية والتحذيرات', (drug['nursing_considerations'] ?? '').toString()),
                            ],
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: LamhahColors.navy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: Icon(
                          _access.canUsePdfExport ? Icons.picture_as_pdf : Icons.lock_outline,
                          color: LamhahColors.gold,
                        ),
                        label: Text(
                          _access.canUsePdfExport
                              ? 'طباعة / حفظ بطاقة الدواء PDF'
                              : 'طباعة PDF (للمشتركين — اضغط للباقات)',
                        ),
                      ),
                    ),
                  ],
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
    final isFda = d['source'] == 'LamhahExtended';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isHighAlert ? const Color(0xFFFCA5A5) : LamhahColors.gold.withOpacity(0.32),
          width: isHighAlert ? 1.5 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: LamhahColors.navy.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openDrugDetails(d),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isHighAlert
                          ? const [Color(0xFFDC2626), Color(0xFF991B1B)]
                          : (isFda
                              ? const [Color(0xFF4338CA), Color(0xFF312E81)]
                              : const [LamhahColors.navy, Color(0xFF1E3A5F)]),
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: LamhahColors.gold.withOpacity(0.5)),
                  ),
                  child: Icon(
                    isHighAlert ? Icons.warning_amber_rounded : Icons.medication_liquid_rounded,
                    color: isHighAlert ? Colors.white : LamhahColors.gold,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              (d['arabic_name'] ?? d['generic_name'] ?? '').toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: LamhahColors.navy,
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          if (isHighAlert)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: const Color(0xFFDC2626)),
                              ),
                              child: const Text(
                                'عالي الخطورة',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF991B1B)),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        (d['generic_name'] ?? '').toString(),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.blueGrey.shade700,
                        ),
                      ),
                      if ((d['brand_names'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'التجاري: ${d['brand_names']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: Colors.blueGrey.shade500),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: LamhahColors.gold.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          (d['category'] ?? '').toString(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: LamhahColors.goldDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isAdmin && !isFda)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'تعديل',
                        icon: const Icon(Icons.edit_outlined, size: 20, color: LamhahColors.navy),
                        onPressed: () => _showDrugEditor(existing: d),
                      ),
                      IconButton(
                        tooltip: 'حذف',
                        icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                        onPressed: () => _deleteDrug(d),
                      ),
                    ],
                  )
                else
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: LamhahColors.navy.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.chevron_left_rounded, color: LamhahColors.navy, size: 20),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showDrugEditor({Map<String, dynamic>? existing}) async {
    final genericCtrl = TextEditingController(text: (existing?['generic_name'] ?? '').toString());
    final arabicCtrl = TextEditingController(text: (existing?['arabic_name'] ?? '').toString());
    final brandCtrl = TextEditingController(text: (existing?['brand_names'] ?? '').toString());
    final catCtrl = TextEditingController(text: (existing?['category'] ?? 'أدوية عامة').toString());
    final indCtrl = TextEditingController(text: (existing?['indications'] ?? '').toString());
    final doseCtrl = TextEditingController(text: (existing?['dosage'] ?? '').toString());
    final contraCtrl = TextEditingController(text: (existing?['contraindications'] ?? '').toString());
    final sideCtrl = TextEditingController(text: (existing?['side_effects'] ?? '').toString());
    final interCtrl = TextEditingController(text: (existing?['interactions'] ?? '').toString());
    final pregCtrl = TextEditingController(text: (existing?['pregnancy_lactation'] ?? '').toString());
    final nursCtrl = TextEditingController(text: (existing?['nursing_considerations'] ?? '').toString());
    bool isHighAlert = existing?['is_high_alert'] == true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'إضافة دواء جديد' : 'تعديل بيانات الدواء'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: arabicCtrl, decoration: const InputDecoration(labelText: 'الاسم العربي *')),
                  TextField(controller: genericCtrl, decoration: const InputDecoration(labelText: 'الاسم العلمي (Generic) *')),
                  TextField(controller: brandCtrl, decoration: const InputDecoration(labelText: 'الأسماء التجارية')),
                  TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'التصنيف الدوائي *')),
                  TextField(controller: indCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'دواعي الاستعمال *')),
                  TextField(controller: doseCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'الجرعة *')),
                  TextField(controller: contraCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'موانع الاستعمال *')),
                  TextField(controller: sideCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'الآثار الجانبية *')),
                  TextField(controller: interCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'التداخلات الدوائية')),
                  TextField(controller: pregCtrl, decoration: const InputDecoration(labelText: 'الحمل والرضاعة')),
                  TextField(controller: nursCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'الاعتبارات التمريضية')),
                  SwitchListTile(
                    title: const Text('دواء عالي الخطورة (High-Alert)'),
                    value: isHighAlert,
                    onChanged: (v) => setDlg(() => isHighAlert = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                if (genericCtrl.text.trim().isEmpty || arabicCtrl.text.trim().isEmpty) return;
                final payload = {
                  'generic_name': genericCtrl.text.trim(),
                  'arabic_name': arabicCtrl.text.trim(),
                  'brand_names': brandCtrl.text.trim(),
                  'category': catCtrl.text.trim().isEmpty ? 'أدوية عامة' : catCtrl.text.trim(),
                  'indications': indCtrl.text.trim(),
                  'dosage': doseCtrl.text.trim(),
                  'contraindications': contraCtrl.text.trim(),
                  'side_effects': sideCtrl.text.trim(),
                  'interactions': interCtrl.text.trim(),
                  'pregnancy_lactation': pregCtrl.text.trim(),
                  'nursing_considerations': nursCtrl.text.trim(),
                  'is_high_alert': isHighAlert,
                };
                try {
                  if (existing == null) {
                    await supabase.from('medications').insert(payload);
                  } else {
                    await supabase.from('medications').update(payload).eq('id', existing['id']);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (_) {}
              },
              style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) _loadLocalDrugs();
  }

  Future<void> _deleteDrug(Map<String, dynamic> drug) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الدواء'),
        content: Text('هل تريد حذف "${drug['arabic_name']}" نهائياً من الدليل؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await supabase.from('medications').delete().eq('id', drug['id']);
        _loadLocalDrugs();
      } catch (_) {}
    }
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
        actions: [
          if (_isAdmin)
            IconButton(
              tooltip: 'إضافة دواء جديد',
              icon: const Icon(Icons.add_circle_outline, color: LamhahColors.gold),
              onPressed: () => _showDrugEditor(),
            ),
        ],
      ),
      body: !_loadingLocal && !_access.drugGuideEnabled && !widget.adminMode
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'دليل الأدوية السريري متوقف مؤقتاً من قِبل إدارة أكاديمية لمحة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: LamhahColors.navy),
                ),
              ),
            )
          : !_loadingLocal && !_access.canUseDrugGuideFull && !widget.adminMode
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.workspace_premium, size: 68, color: LamhahColors.goldDeep),
                          const SizedBox(height: 14),
                          const Text(
                            'دليل الأدوية السريري متاح للمشتركين في العضوية المميزة',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: LamhahColors.navy),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'اشترك في إحدى باقات أكاديمية لمحة للحصول على وصول كامل لموسوعة الأدوية (+10,000 دواء) وميزة طباعة وحفظ PDF.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14, color: Colors.blueGrey),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const SubscriptionPlansPage()),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: LamhahColors.navy,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                            ),
                            icon: const Icon(Icons.star, color: LamhahColors.gold),
                            label: const Text('استعرض باقات الاشتراك'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [LamhahColors.navy, Color(0xFF152D4F), Color(0xFF1E3A5F)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Luxury Stats Strip
                Row(
                  children: [
                    const Icon(Icons.auto_awesome_rounded, color: LamhahColors.gold, size: 18),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'الموسوعة الدوائية والصيدلة السريرية الفائقة',
                        style: TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 13.5),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: LamhahColors.gold.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: LamhahColors.gold.withOpacity(0.6)),
                      ),
                      child: Text(
                        '${_localDrugs.length} دواء معتمد',
                        style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 2x2 Luxury Clinical Pharmacy Tools Grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 3.1,
                  children: [
                    for (final tool in const [
                      (0, 'فاحص التداخلات', 'دواء مقابل دواء', Icons.compare_arrows_rounded, Color(0xFF991B1B)),
                      (1, 'حلّ الوريدي IV', 'المذيبات والتسريب', Icons.vaccines_rounded, Color(0xFF0F766E)),
                      (2, 'الترياقات والخطورة', 'طوارئ وعالية الخطورة', Icons.shield_rounded, Color(0xFF92400E)),
                      (3, 'مقارنة دواءين', 'مقارنة سريرية شاملة', Icons.balance_rounded, Color(0xFF1D4ED8)),
                    ])
                      InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PharmacyClinicalToolsPage(
                              drugs: _localDrugs,
                              initialTab: tool.$1,
                            ),
                          ),
                        ),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: LamhahColors.gold.withOpacity(0.45)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: tool.$5,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(tool.$4, color: Colors.white, size: 17),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tool.$2,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
                                    ),
                                    Text(
                                      tool.$3,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white70, fontSize: 10),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Luxury Search Input
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _searchOpenFda(),
                  decoration: InputDecoration(
                    hintText: 'ابحث بالاسم العلمي أو التجاري (مثل: Panadol أو Ceftriaxone)...',
                    prefixIcon: const Icon(Icons.search_rounded, color: LamhahColors.navy),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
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
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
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
                          backgroundColor: LamhahColors.gold,
                          foregroundColor: LamhahColors.navy,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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
                          'البحث الموسّع في موسوعة أكاديمية لمحة (+10,000 دواء)',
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
                            'نتائج موسوعة أكاديمية لمحة الدوائية الموسّعة:',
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
                              'لا توجد نتائج في القائمة العربية — اضغط زر البحث الموسّع في موسوعة أكاديمية لمحة أعلاه للوصول لأكثر من 10,000 دواء.',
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
