import 'dart:math';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_core.dart';

class ClinicalCasesSimulatorPage extends StatefulWidget {
  const ClinicalCasesSimulatorPage({super.key});

  @override
  State<ClinicalCasesSimulatorPage> createState() =>
      _ClinicalCasesSimulatorPageState();
}

class _ClinicalCasesSimulatorPageState extends State<ClinicalCasesSimulatorPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveCtrl;
  bool _loading = true;
  bool _isAdmin = false;
  bool _isPaidMode = false;
  String _freeSpecialty = 'الطوارئ والعناية المركزة';
  double _priceUsd = 5.0;
  String _userSubStatus = ''; // '', 'pending', 'approved', 'rejected'

  List<Map<String, dynamic>> _allCases = [];
  String _selectedSpecialty = 'الكل';
  String _search = '';
  int _activeIndex = 0;
  final Map<int, int> _answers = {};

  final List<String> _specialties = const [
    'الكل',
    'الطوارئ والعناية المركزة',
    'القلب وECG',
    'المختبرات وABG',
    'الصيدلة السريرية',
    'المضادات الحيوية',
    'الباطنية',
    'الأطفال',
    'النساء والولادة',
    'الجراحة',
    'الأعصاب',
  ];

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _loadAll();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    try {
      final ctrl = await supabase
          .from('academy_feature_controls')
          .select('clinical_cases_paid, clinical_cases_free_specialty, clinical_cases_price_usd')
          .eq('id', 'global')
          .maybeSingle();
      if (ctrl != null) {
        _isPaidMode = ctrl['clinical_cases_paid'] == true;
        _freeSpecialty = (ctrl['clinical_cases_free_specialty'] ?? 'الطوارئ والعناية المركزة').toString();
        _priceUsd = double.tryParse('${ctrl['clinical_cases_price_usd'] ?? 5}') ?? 5.0;
      }

      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        final prof = await supabase.from('profiles').select('role').eq('id', uid).maybeSingle();
        final role = (prof?['role'] ?? '').toString();
        _isAdmin = role == 'admin' || role == 'super_admin';

        final sub = await supabase
            .from('clinical_cases_subscriptions')
            .select('status')
            .eq('user_id', uid)
            .maybeSingle();
        _userSubStatus = (sub?['status'] ?? '').toString();
      }

      final rows = await supabase
          .from('clinical_cases_bank')
          .select()
          .order('case_number', ascending: true)
          .range(0, 599);
      _allCases = List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  bool _isCaseLocked(Map<String, dynamic> c) {
    if (!_isPaidMode || _isAdmin || _userSubStatus == 'approved') return false;
    final sp = (c['specialty'] ?? '').toString();
    return sp != _freeSpecialty;
  }

  List<Map<String, dynamic>> get _filtered {
    return _allCases.where((c) {
      if (_selectedSpecialty != 'الكل' && c['specialty'] != _selectedSpecialty) {
        return false;
      }
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        final hay =
            '${c['title']} ${c['diagnosis']} ${c['medications']} ${c['specialty']} ${c['patient_info']}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  List<String> _formatMedsLines(String raw) {
    return raw
        .split(RegExp(r'[•\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    if (_activeIndex >= list.length && list.isNotEmpty) {
      _activeIndex = 0;
    }
    final correctCount = _answers.entries.where((e) {
      final match = _allCases.where((c) => c['case_number'] == e.key);
      return match.isNotEmpty && match.first['correct_index'] == e.value;
    }).length;

    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('محاكي 500 حالة سريرية'),
        backgroundColor: LamhahColors.navy,
        foregroundColor: Colors.white,
        actions: [
          if (_isAdmin)
            IconButton(
              tooltip: 'إدارة محاكي الحالات وطلبات الاشتراك',
              icon: const Icon(Icons.admin_panel_settings_rounded, color: LamhahColors.gold),
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminClinicalCasesControlPage()),
                );
                _loadAll();
              },
            ),
          IconButton(
            tooltip: 'حالة عشوائية سريعة',
            icon: const Icon(Icons.shuffle_rounded, color: LamhahColors.gold),
            onPressed: list.isEmpty
                ? null
                : () => setState(() => _activeIndex = Random().nextInt(list.length)),
          ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : Column(
              children: [
                // Stats, Search & High-Contrast Specialties Bar
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  color: LamhahColors.navy,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _statPill('🏥 الإجمالي: ${_allCases.length}', LamhahColors.gold),
                          const SizedBox(width: 8),
                          _statPill('✅ المحلولة: ${_answers.length}', const Color(0xFF34D399)),
                          const SizedBox(width: 8),
                          _statPill(
                            '🏆 الدقة: ${_answers.isEmpty ? 0 : ((correctCount / _answers.length) * 100).round()}%',
                            Colors.white,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        onChanged: (v) => setState(() {
                          _search = v;
                          _activeIndex = 0;
                        }),
                        style: const TextStyle(color: Colors.white, fontSize: 13.5),
                        decoration: InputDecoration(
                          hintText: 'ابحث بالتشخيص، الدواء، أو التخصص...',
                          hintStyle: const TextStyle(color: Colors.white60, fontSize: 13),
                          prefixIcon: const Icon(Icons.search_rounded, color: LamhahColors.gold),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.1),
                          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // High-Contrast Custom Specialty Pills (Never white-on-white!)
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _specialties.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final sp = _specialties[i];
                            final active = sp == _selectedSpecialty;
                            final lockedSp = _isPaidMode &&
                                !_isAdmin &&
                                _userSubStatus != 'approved' &&
                                sp != 'الكل' &&
                                sp != _freeSpecialty;
                            return GestureDetector(
                              onTap: () => setState(() {
                                _selectedSpecialty = sp;
                                _activeIndex = 0;
                              }),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: active ? LamhahColors.gold : const Color(0xFF173B5E),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: active ? LamhahColors.gold : LamhahColors.gold.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (lockedSp)
                                      Padding(
                                        padding: const EdgeInsets.only(left: 4),
                                        child: Icon(
                                          Icons.lock_rounded,
                                          size: 13,
                                          color: active ? LamhahColors.navy : LamhahColors.gold,
                                        ),
                                      ),
                                    Text(
                                      sp,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: active ? LamhahColors.navy : Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // Active Case Simulator or Paywall
                Expanded(
                  child: list.isEmpty
                      ? const Center(child: Text('لا توجد حالات مطابقة للبحث.'))
                      : _isCaseLocked(list[_activeIndex])
                          ? _buildPaywallView(list[_activeIndex])
                          : _buildCaseSimulatorCard(list[_activeIndex], list.length),
                ),
              ],
            ),
    );
  }

  Widget _statPill(String text, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 11),
        ),
      ),
    );
  }

  Widget _buildPaywallView(Map<String, dynamic> c) {
    final priceText = PlatformConfig.instance.formatPriceUsd(_priceUsd);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF07162B), Color(0xFF0F2A43)]),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: LamhahColors.gold, width: 1.6),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _userSubStatus == 'pending' ? Icons.hourglass_top_rounded : Icons.lock_rounded,
                size: 56,
                color: LamhahColors.gold,
              ),
              const SizedBox(height: 12),
              Text(
                _userSubStatus == 'pending'
                    ? 'طلبك قيد المراجعة ⏳'
                    : 'تخصص «${c['specialty']}» متاح للمشتركين',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17),
              ),
              const SizedBox(height: 8),
              Text(
                _userSubStatus == 'pending'
                    ? 'تم استلام إيصال الاشتراك في محاكي 500 حالة سريرية. سيتم فتح جميع التخصصات تلقائياً فور موافقة الإدارة.'
                    : 'تخصص «$_freeSpecialty» مفتوح مجاناً للتجربة.\nاشترك الآن لفتح جميع التخصصات الـ 10 (500 حالة سريرية + مونيتور ICU الحي) بسعر $priceText فقط!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, height: 1.6, fontSize: 13.5),
              ),
              const SizedBox(height: 18),
              if (_userSubStatus != 'pending')
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ClinicalCasesCheckoutPage(priceUsd: _priceUsd),
                        ),
                      );
                      _loadAll();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: LamhahColors.gold,
                      foregroundColor: LamhahColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.lock_open_rounded),
                    label: Text('اشترك الآن ($priceText)', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCaseSimulatorCard(Map<String, dynamic> c, int totalFiltered) {
    final cnum = (c['case_number'] as int?) ?? 1;
    final isCrit = c['is_critical'] == true;
    final vitals = Map<String, dynamic>.from((c['vitals_json'] as Map?) ?? {});
    final opts = List<String>.from((c['options_json'] as List?) ?? []);
    final correct = (c['correct_index'] as int?) ?? 0;
    final sel = _answers[cnum];
    final medLines = _formatMedsLines('${c['medications'] ?? ''}');

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF040D1A), Color(0xFF0A1D36), Color(0xFF0F2A43)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LamhahColors.gold, width: 1.6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badges
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isCrit
                          ? const Color(0xFFDC2626).withValues(alpha: 0.25)
                          : const Color(0xFF10B981).withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: isCrit ? const Color(0xFFF87171) : const Color(0xFF34D399)),
                    ),
                    child: Text(
                      '${isCrit ? '🚨 حرجة' : '⚡ سريرية'} • حالة #$cnum (${_activeIndex + 1}/$totalFiltered)',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: LamhahColors.gold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${c['specialty'] ?? ''}',
                      style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // LIVE ANIMATED ICU MONITOR (ECG + Pleth Waveforms)
              Container(
                height: 86,
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF02080E),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: isCrit ? const Color(0xFFEF4444) : const Color(0xFF10B981), width: 1.3),
                ),
                child: AnimatedBuilder(
                  animation: _waveCtrl,
                  builder: (_, __) => CustomPaint(
                    painter: _LiveIcuMonitorPainter(
                      phase: _waveCtrl.value,
                      isCritical: isCrit,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Title & Patient Info
              Text(
                '${c['title'] ?? ''}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, height: 1.4),
              ),
              const SizedBox(height: 8),
              Text(
                '${c['patient_info'] ?? ''}',
                style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 13.5, height: 1.65),
              ),
              const SizedBox(height: 12),

              // Telemetry Grid
              if (vitals.isNotEmpty) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: vitals.entries.map((e) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.45)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(e.key, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5, fontWeight: FontWeight.w700)),
                          Text('${e.value}', style: const TextStyle(color: Color(0xFF34D399), fontSize: 13, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
              ],

              // Clinical Question
              Text(
                '🎯 ${c['question'] ?? ''}',
                style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 10),

              // 4 Interactive Options
              for (int k = 0; k < opts.length; k++)
                GestureDetector(
                  onTap: sel != null ? null : () => setState(() => _answers[cnum] = k),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    decoration: BoxDecoration(
                      color: sel == null
                          ? Colors.white.withValues(alpha: 0.08)
                          : k == correct
                              ? const Color(0xFF065F46)
                              : k == sel
                                  ? const Color(0xFF991B1B)
                                  : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: sel == null
                            ? Colors.white24
                            : k == correct
                                ? const Color(0xFF34D399)
                                : k == sel
                                    ? const Color(0xFFF87171)
                                    : Colors.white12,
                      ),
                    ),
                    child: Text(
                      opts[k],
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.2, height: 1.45),
                    ),
                  ),
                ),

              // Diagnosis + Line-by-Line Medications + Explanation
              if (sel != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF064E3B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF34D399), width: 1.4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🩺 التشخيص المؤكد: ${c['diagnosis'] ?? ''}',
                        style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 14),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        '💊 الأدوية والجرعات العالمية:',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5),
                      ),
                      const SizedBox(height: 6),
                      for (final m in medLines)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ', style: TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900)),
                              Expanded(
                                child: Text(m, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        '✅ التفسير السريري:\n${c['explanation'] ?? ''}',
                        style: const TextStyle(color: Color(0xFFD1FAE5), fontSize: 12.8, height: 1.6),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Navigation Bar
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _activeIndex = (_activeIndex - 1 + totalFiltered) % totalFiltered),
                style: OutlinedButton.styleFrom(
                  foregroundColor: LamhahColors.navy,
                  side: const BorderSide(color: LamhahColors.navy),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.chevron_right_rounded),
                label: const Text('الحالة السابقة', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => setState(() => _activeIndex = (_activeIndex + 1) % totalFiltered),
                style: ElevatedButton.styleFrom(
                  backgroundColor: LamhahColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.chevron_left_rounded, color: LamhahColors.gold),
                label: const Text('الحالة التالية', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LiveIcuMonitorPainter extends CustomPainter {
  final double phase;
  final bool isCritical;
  _LiveIcuMonitorPainter({required this.phase, required this.isCritical});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF10B981).withValues(alpha: 0.12)
      ..strokeWidth = 0.7;
    for (double x = 0; x < size.width; x += 18) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 18) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Green ECG Trace
    final ecgPaint = Paint()
      ..color = isCritical ? const Color(0xFFF87171) : const Color(0xFF22C55E)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    final ecgPath = Path();
    final mid1 = size.height * 0.35;
    for (double x = 0; x <= size.width; x += 2) {
      final t = ((x / size.width) * 3.0 + phase * 3.0) % 1.0;
      double y = mid1;
      if (t > 0.10 && t < 0.18) y -= 4 * sin((t - 0.10) / 0.08 * pi);
      if (t > 0.24 && t < 0.27) y += 5;
      if (t >= 0.27 && t < 0.31) y -= isCritical ? 24 : 20;
      if (t >= 0.31 && t < 0.35) y += 8;
      if (t > 0.45 && t < 0.60) y -= 7 * sin((t - 0.45) / 0.15 * pi);
      if (x == 0) {
        ecgPath.moveTo(x, y);
      } else {
        ecgPath.lineTo(x, y);
      }
    }
    canvas.drawPath(ecgPath, ecgPaint);

    // Cyan SpO2 Pleth Trace
    final plethPaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final plethPath = Path();
    final mid2 = size.height * 0.78;
    for (double x = 0; x <= size.width; x += 2) {
      final t = ((x / size.width) * 3.0 + phase * 3.0) % 1.0;
      final y = mid2 - 10 * pow(sin(t * pi), 2).toDouble();
      if (x == 0) {
        plethPath.moveTo(x, y);
      } else {
        plethPath.lineTo(x, y);
      }
    }
    canvas.drawPath(plethPath, plethPaint);
  }

  @override
  bool shouldRepaint(covariant _LiveIcuMonitorPainter old) => old.phase != phase || old.isCritical != isCritical;
}

class ClinicalCasesCheckoutPage extends StatefulWidget {
  final double priceUsd;
  const ClinicalCasesCheckoutPage({super.key, required this.priceUsd});

  @override
  State<ClinicalCasesCheckoutPage> createState() => _ClinicalCasesCheckoutPageState();
}

class _ClinicalCasesCheckoutPageState extends State<ClinicalCasesCheckoutPage> {
  bool _loading = true;
  bool _submitting = false;
  bool _done = false;
  List<Map<String, dynamic>> _methods = [];
  Map<String, dynamic>? _selected;
  Uint8List? _bytes;
  String? _fileName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await supabase.from('payment_methods').select().eq('is_active', true);
      _methods = List<Map<String, dynamic>>.from(rows as List);
      if (_methods.isNotEmpty) _selected = _methods.first;
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _submit() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null || _bytes == null) return;
    setState(() => _submitting = true);
    try {
      final path = '$uid/cc_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await supabase.storage.from('receipts').uploadBinary(
            path,
            _bytes!,
            fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
          );
      final url = supabase.storage.from('receipts').getPublicUrl(path);
      await supabase.from('clinical_cases_subscriptions').upsert({
        'user_id': uid,
        'amount_usd': widget.priceUsd,
        'payment_method_name': (_selected?['name'] ?? 'تحويل بنكي').toString(),
        'receipt_url': url,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id');
      if (mounted) setState(() { _done = true; _submitting = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final priceStr = PlatformConfig.instance.formatPriceUsd(widget.priceUsd);
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(title: const Text('الاشتراك في محاكي 500 حالة'), backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : _done
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.hourglass_top_rounded, size: 60, color: Color(0xFFD97706)),
                        const SizedBox(height: 12),
                        const Text('طلبك قيد المراجعة ⏳', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: LamhahColors.navy)),
                        const SizedBox(height: 8),
                        const Text('سيتم فتح جميع التخصصات الـ 10 فور موافقة الإدارة.', textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('العودة')),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: LamhahColors.navy, borderRadius: BorderRadius.circular(16), border: Border.all(color: LamhahColors.gold)),
                      child: Text('الاشتراك الكامل في محاكي 500 حالة سريرية — $priceStr (\$${widget.priceUsd})', style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 15)),
                    ),
                    const SizedBox(height: 14),
                    for (final m in _methods)
                      Card(
                        child: ListTile(
                          title: Text('${m['name'] ?? ''} (${m['instructions'] ?? ''})', style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text('رقم الحساب: ${m['account_details'] ?? ''}', style: const TextStyle(color: Color(0xFF0F766E), fontWeight: FontWeight.w800)),
                          trailing: TextButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: '${m['account_details'] ?? ''}'));
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ رقم الحساب ✅')));
                            },
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('نسخ'),
                          ),
                          onTap: () => setState(() => _selected = m),
                        ),
                      ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final res = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
                        if (res != null && res.files.isNotEmpty && res.files.first.bytes != null) {
                          setState(() { _bytes = res.files.first.bytes; _fileName = res.files.first.name; });
                        }
                      },
                      icon: const Icon(Icons.upload_file_rounded),
                      label: Text(_fileName != null ? 'تم اختيار الإيصال: $_fileName ✅' : 'رفع صورة إيصال التحويل'),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: (_submitting || _bytes == null) ? null : _submit,
                      style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: const Text('إرسال الإيصال للمراجعة والتفعيل', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
    );
  }
}

class AdminClinicalCasesControlPage extends StatefulWidget {
  const AdminClinicalCasesControlPage({super.key});

  @override
  State<AdminClinicalCasesControlPage> createState() => _AdminClinicalCasesControlPageState();
}

class _AdminClinicalCasesControlPageState extends State<AdminClinicalCasesControlPage> {
  bool _loading = true;
  bool _paid = false;
  String _freeSp = 'الطوارئ والعناية المركزة';
  final _priceCtrl = TextEditingController(text: '5');
  List<Map<String, dynamic>> _reqs = [];

  final List<String> _sps = const [
    'الطوارئ والعناية المركزة',
    'القلب وECG',
    'المختبرات وABG',
    'الصيدلة السريرية',
    'المضادات الحيوية',
    'الباطنية',
    'الأطفال',
    'النساء والولادة',
    'الجراحة',
    'الأعصاب',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final ctrl = await supabase
          .from('academy_feature_controls')
          .select('clinical_cases_paid, clinical_cases_free_specialty, clinical_cases_price_usd')
          .eq('id', 'global')
          .maybeSingle();
      if (ctrl != null) {
        _paid = ctrl['clinical_cases_paid'] == true;
        _freeSp = (ctrl['clinical_cases_free_specialty'] ?? _sps.first).toString();
        _priceCtrl.text = '${ctrl['clinical_cases_price_usd'] ?? 5}';
      }
      final rows = await supabase.from('clinical_cases_subscriptions').select().order('created_at', ascending: false);
      _reqs = List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveSettings() async {
    final usd = double.tryParse(_priceCtrl.text.trim()) ?? 5;
    await supabase.from('academy_feature_controls').update({
      'clinical_cases_paid': _paid,
      'clinical_cases_free_specialty': _freeSp,
      'clinical_cases_price_usd': usd,
    }).eq('id', 'global');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ إعدادات محاكي الحالات ✅')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LamhahColors.scaffoldBg,
      appBar: AppBar(title: const Text('إدارة محاكي 500 حالة'), backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: LamhahColors.navy))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('جعل محاكي الحالات مدفوعاً (تخصص مجاني + الباقي مدفوع)', style: TextStyle(fontWeight: FontWeight.w800)),
                          value: _paid,
                          onChanged: (v) => setState(() => _paid = v),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _sps.contains(_freeSp) ? _freeSp : _sps.first,
                          decoration: const InputDecoration(labelText: 'التخصص المجاني للتجربة', border: OutlineInputBorder()),
                          items: _sps.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                          onChanged: (v) => setState(() => _freeSp = v ?? _sps.first),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'سعر الاشتراك (بالدولار USD — يتحول تلقائياً)', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _saveSettings,
                            style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white),
                            child: const Text('حفظ الإعدادات'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('طلبات الاشتراك (${_reqs.length})', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: LamhahColors.navy)),
                const SizedBox(height: 8),
                for (final r in _reqs)
                  Card(
                    child: ListTile(
                      title: Text('حالة الطلب: ${r['status']} • \$${r['amount_usd']}'),
                      subtitle: Text('طريقة الدفع: ${r['payment_method_name'] ?? '-'}'),
                      trailing: r['status'] == 'pending'
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.check_circle, color: Colors.green),
                                  onPressed: () async {
                                    await supabase.from('clinical_cases_subscriptions').update({'status': 'approved', 'reviewed_at': DateTime.now().toIso8601String()}).eq('id', r['id']);
                                    _load();
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.cancel, color: Colors.red),
                                  onPressed: () async {
                                    await supabase.from('clinical_cases_subscriptions').update({'status': 'rejected', 'reviewed_at': DateTime.now().toIso8601String()}).eq('id', r['id']);
                                    _load();
                                  },
                                ),
                              ],
                            )
                          : null,
                    ),
                  ),
              ],
            ),
    );
  }
}
