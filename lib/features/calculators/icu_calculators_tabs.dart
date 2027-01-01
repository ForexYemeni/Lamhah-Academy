import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_core.dart';

/// Shared luxury result card with 1-tap copy for ICU/ER calculators.
Widget buildIcuResultCard(BuildContext context, String? text) {
  if (text == null || text.isEmpty) return const SizedBox.shrink();
  return Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 16),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFDF6E3),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: LamhahColors.gold, width: 1.4),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.verified_rounded, color: Color(0xFF065F46), size: 18),
            const SizedBox(width: 6),
            const Expanded(
              child: Text('النتيجة السريرية المعتمدة',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Color(0xFF065F46))),
            ),
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: text));
                showMessage(context, '✓ تم نسخ النتيجة السريرية');
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: LamhahColors.navy, borderRadius: BorderRadius.circular(8)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.copy_rounded, size: 13, color: LamhahColors.gold),
                    SizedBox(width: 4),
                    Text('نسخ', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 14, color: Color(0xFFE5D5A8)),
        Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w800, color: LamhahColors.navy, height: 1.65, fontSize: 13.5),
        ),
      ],
    ),
  );
}

Widget _numField(TextEditingController c, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );

Widget _headerBanner(String badge, String title, String subtitle) => Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [LamhahColors.navy, Color(0xFF17365E)]),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LamhahColors.gold.withOpacity(0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(color: LamhahColors.gold.withOpacity(0.2), borderRadius: BorderRadius.circular(99)),
            child: Text(badge, style: const TextStyle(color: LamhahColors.gold, fontSize: 10.5, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
        ],
      ),
    );

// 9. Code Blue CPR Timer
class CprTimerTab extends StatefulWidget {
  const CprTimerTab({super.key});
  @override
  State<CprTimerTab> createState() => _CprTimerTabState();
}

class _CprTimerTabState extends State<CprTimerTab> {
  Timer? _timer;
  int _seconds = 0;
  int _shocks = 0;
  int _epiDoses = 0;
  final List<String> _log = [];

  bool get _running => _timer != null;

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      _timer = null;
      _log.insert(0, '⏸ إيقاف مؤقت عند ${_fmt(_seconds)}');
    } else {
      _log.insert(0, '▶ بدء الإنعاش القلبي الرئوي عند ${_fmt(_seconds)}');
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _seconds++;
          if (_seconds > 0 && _seconds % 120 == 0) {
            SystemSound.play(SystemSoundType.alert);
            _log.insert(0, '🔔 نهاية دورة دقيقتين (${_fmt(_seconds)}) — افحص النبض والإيقاع!');
          }
        });
      });
    }
    setState(() {});
  }

  void _reset() {
    _timer?.cancel();
    _timer = null;
    setState(() {
      _seconds = 0;
      _shocks = 0;
      _epiDoses = 0;
      _log.clear();
    });
  }

  String _fmt(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cycleSec = _seconds % 120;
    final cycleNum = (_seconds ~/ 120) + 1;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _headerBanner('طوارئ الإنعاش • Code Blue ACLS', 'مؤقّت الإنعاش القلبي الرئوي الحي (CPR Timer)',
            'ينبّهك تلقائياً كل دقيقتين لفحص الإيقاع وتبديل المُسعف، مع توثيق الصدمات وجرعات الأدرينالين.'),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _running ? const Color(0xFF7F1D1D) : LamhahColors.navy,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: LamhahColors.gold, width: 2),
          ),
          child: Column(
            children: [
              Text('الدورة #$cycleNum  •  المتبقي للدورة: ${_fmt(120 - cycleSec)}',
                  style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w800, fontSize: 13)),
              const SizedBox(height: 8),
              Text(_fmt(_seconds), style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _toggle,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _running ? Colors.amber.shade800 : const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      icon: Icon(_running ? Icons.pause_rounded : Icons.play_arrow_rounded),
                      label: Text(_running ? 'إيقاف مؤقت' : 'بدء Code Blue', style: const TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    onPressed: _reset,
                    style: IconButton.styleFrom(backgroundColor: Colors.white12, foregroundColor: Colors.white),
                    icon: const Icon(Icons.refresh_rounded),
                    tooltip: 'تصفير',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() {
                  _epiDoses++;
                  _log.insert(0, '💉 أدرينالين 1mg IV (#$_epiDoses) عند ${_fmt(_seconds)}');
                }),
                icon: const Icon(Icons.vaccines_rounded, color: LamhahColors.navy),
                label: Text('أدرينالين ($_epiDoses)', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() {
                  _shocks++;
                  _log.insert(0, '⚡ صدمة كهربائية (#$_shocks) عند ${_fmt(_seconds)}');
                }),
                icon: const Icon(Icons.bolt_rounded, color: Colors.red),
                label: Text('صدمة ($_shocks)', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
        if (_log.isNotEmpty)
          buildIcuResultCard(context, 'سجل أحداث الإنعاش (Code Blue Log):\n${_log.join('\n')}'),
      ],
    );
  }
}

// 10. ICU Vasopressor Infusion Pump (mcg/kg/min <-> mL/hr)
class IcuInfusionTab extends StatefulWidget {
  const IcuInfusionTab({super.key});
  @override
  State<IcuInfusionTab> createState() => _IcuInfusionTabState();
}

class _IcuInfusionTabState extends State<IcuInfusionTab> {
  final _wt = TextEditingController(text: '70');
  final _dose = TextEditingController(text: '0.1');
  final _drugMg = TextEditingController(text: '4');
  final _volMl = TextEditingController(text: '50');
  String? _res;

  void _calc() {
    final w = double.tryParse(_wt.text.trim());
    final d = double.tryParse(_dose.text.trim());
    final mg = double.tryParse(_drugMg.text.trim());
    final vol = double.tryParse(_volMl.text.trim());
    if (w == null || d == null || mg == null || vol == null || w <= 0 || d <= 0 || mg <= 0 || vol <= 0) {
      setState(() => _res = 'يرجى إدخال قيم صحيحة وموجبة.');
      return;
    }
    final concMcgPerMl = (mg * 1000.0) / vol;
    final mlPerHr = (d * w * 60.0) / concMcgPerMl;
    setState(() {
      _res = '• تركيز المحلول: ${concMcgPerMl.toStringAsFixed(1)} mcg/mL\n'
          '• معدل مضخة التسريب (Infusion Rate): ${mlPerHr.toStringAsFixed(2)} mL/ساعة\n'
          '• الجرعة الإجمالية في الساعة: ${(d * w * 60.0 / 1000.0).toStringAsFixed(2)} mg/ساعة';
    });
  }

  @override
  void dispose() {
    _wt.dispose();
    _dose.dispose();
    _drugMg.dispose();
    _volMl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _headerBanner('العناية المركزة • ICU Pump', 'حاسبة مضخة رافعات الضغط (mcg/kg/min ← mL/hr)',
              'للنورأدرينالين والأدرينالين والدوبامين والدوبوتامين بدقة سريرية فورية.'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ActionChip(
                label: const Text('نورأدرينالين 4mg/50mL'),
                onPressed: () {
                  _drugMg.text = '4';
                  _volMl.text = '50';
                  _dose.text = '0.1';
                  _calc();
                },
              ),
              ActionChip(
                label: const Text('دوبامين 200mg/50mL'),
                onPressed: () {
                  _drugMg.text = '200';
                  _volMl.text = '50';
                  _dose.text = '5';
                  _calc();
                },
              ),
              ActionChip(
                label: const Text('دوبوتامين 250mg/50mL'),
                onPressed: () {
                  _drugMg.text = '250';
                  _volMl.text = '50';
                  _dose.text = '5';
                  _calc();
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          _numField(_wt, 'وزن المريض (kg) *'),
          _numField(_dose, 'الجرعة المطلوبة (mcg / kg / min) *'),
          Row(children: [
            Expanded(child: _numField(_drugMg, 'كمية الدواء (mg) *')),
            const SizedBox(width: 10),
            Expanded(child: _numField(_volMl, 'حجم المحلول (mL) *')),
          ]),
          ElevatedButton.icon(
            onPressed: _calc,
            style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.medical_services_rounded, color: LamhahColors.gold),
            label: const Text('احسب معدل المضخة (mL/hr)', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          buildIcuResultCard(context, _res),
        ],
      );
}

// 11. Pediatric Maintenance Fluids (Holliday-Segar 4-2-1 Rule)
class PedFluidsTab extends StatefulWidget {
  const PedFluidsTab({super.key});
  @override
  State<PedFluidsTab> createState() => _PedFluidsTabState();
}

class _PedFluidsTabState extends State<PedFluidsTab> {
  final _wt = TextEditingController();
  String? _res;

  void _calc() {
    final w = double.tryParse(_wt.text.trim());
    if (w == null || w <= 0) {
      setState(() => _res = 'يرجى إدخال وزن الطفل بالكيلوجرام.');
      return;
    }
    double hr;
    if (w <= 10) {
      hr = w * 4.0;
    } else if (w <= 20) {
      hr = 40.0 + (w - 10.0) * 2.0;
    } else {
      hr = 60.0 + (w - 20.0) * 1.0;
    }
    setState(() {
      _res = '• معدل السوائل الصيانة (4-2-1 Rule): ${hr.toStringAsFixed(1)} mL/ساعة\n'
          '• إجمالي السوائل خلال 24 ساعة: ${(hr * 24.0).toStringAsFixed(0)} mL/يوم\n'
          '• كل 8 ساعات: ${(hr * 8.0).toStringAsFixed(0)} mL';
    });
  }

  @override
  void dispose() {
    _wt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _headerBanner('الأطفال والطوارئ • Holliday-Segar', 'حاسبة سوائل الأطفال الصيانة (قاعدة 4-2-1)',
              'حساب فوري لمعدل السوائل الوريدية اليومية والساعية للأطفال حسب الوزن.'),
          _numField(_wt, 'وزن الطفل (كيلوجرام — kg) *'),
          ElevatedButton.icon(
            onPressed: _calc,
            style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.water_drop_rounded, color: LamhahColors.gold),
            label: const Text('احسب السوائل الصيانة', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          buildIcuResultCard(context, _res),
        ],
      );
}

// 12. CBC Interpreter
class CbcInterpreterTab extends StatefulWidget {
  const CbcInterpreterTab({super.key});
  @override
  State<CbcInterpreterTab> createState() => _CbcInterpreterTabState();
}

class _CbcInterpreterTabState extends State<CbcInterpreterTab> {
  final _hb = TextEditingController();
  final _mcv = TextEditingController();
  final _wbc = TextEditingController();
  final _plt = TextEditingController();
  String? _res;

  void _calc() {
    final hb = double.tryParse(_hb.text.trim());
    final mcv = double.tryParse(_mcv.text.trim());
    final wbc = double.tryParse(_wbc.text.trim());
    final plt = double.tryParse(_plt.text.trim());
    final out = <String>[];
    if (hb != null) {
      if (hb < 12) {
        final type = mcv == null
            ? ''
            : mcv < 80
                ? ' — صغير الكريات (Microcytic: نقص حديد / ثلاسيميا)'
                : mcv > 100
                    ? ' — كبير الكريات (Macrocytic: نقص B12 / فوليك)'
                    : ' — سوي الكريات (Normocytic: أمراض مزمنة / نزيف حاد)';
        out.add('• الهيموغلوبين ($hb g/dL): فقر دم (Anemia)$type');
      } else if (hb > 17.5) {
        out.add('• الهيموغلوبين ($hb g/dL): ارتفاع (Polycythemia / جفاف).');
      } else {
        out.add('• الهيموغلوبين ($hb g/dL): ضمن المجال الطبيعي ✓');
      }
    }
    if (wbc != null) {
      out.add(wbc > 11
          ? '• الكريات البيضاء ($wbc ×10³/µL): مرتفعة (Leukocytosis — عدوى/التهاب).'
          : wbc < 4
              ? '• الكريات البيضاء ($wbc ×10³/µL): منخفضة (Leukopenia — عدوى فيروسية/نقص مناعة).'
              : '• الكريات البيضاء ($wbc ×10³/µL): طبيعية ✓');
    }
    if (plt != null) {
      out.add(plt < 150
          ? '• الصفائح ($plt ×10³/µL): منخفضة (Thrombocytopenia${plt < 50 ? ' — خطر نزيف!' : ''}).'
          : plt > 450
              ? '• الصفائح ($plt ×10³/µL): مرتفعة (Thrombocytosis).'
              : '• الصفائح ($plt ×10³/µL): طبيعية ✓');
    }
    setState(() => _res = out.isEmpty ? 'يرجى إدخال قيمة واحدة على الأقل.' : out.join('\n'));
  }

  @override
  void dispose() {
    _hb.dispose();
    _mcv.dispose();
    _wbc.dispose();
    _plt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _headerBanner('المختبر السريري • CBC Analyzer', 'مفسّر صورة الدم الكاملة الذكي (CBC)',
              'تصنيف فوري لفقر الدم (Micro/Normo/Macrocytic) وتقييم الكريات البيضاء والصفائح.'),
          Row(children: [
            Expanded(child: _numField(_hb, 'Hb (g/dL)')),
            const SizedBox(width: 10),
            Expanded(child: _numField(_mcv, 'MCV (fL)')),
          ]),
          Row(children: [
            Expanded(child: _numField(_wbc, 'WBC (×10³/µL)')),
            const SizedBox(width: 10),
            Expanded(child: _numField(_plt, 'Platelets (×10³/µL)')),
          ]),
          ElevatedButton.icon(
            onPressed: _calc,
            style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.bloodtype_rounded, color: LamhahColors.gold),
            label: const Text('فسّر صورة الدم CBC', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          buildIcuResultCard(context, _res),
        ],
      );
}

// 13. LFT & RFT Ratios
class LftRftTab extends StatefulWidget {
  const LftRftTab({super.key});
  @override
  State<LftRftTab> createState() => _LftRftTabState();
}

class _LftRftTabState extends State<LftRftTab> {
  final _ast = TextEditingController();
  final _alt = TextEditingController();
  final _bun = TextEditingController();
  final _cr = TextEditingController();
  String? _res;

  void _calc() {
    final ast = double.tryParse(_ast.text.trim());
    final alt = double.tryParse(_alt.text.trim());
    final bun = double.tryParse(_bun.text.trim());
    final cr = double.tryParse(_cr.text.trim());
    final out = <String>[];
    if (ast != null && alt != null && alt > 0) {
      final ratio = ast / alt;
      out.add('• نسبة AST/ALT (De Ritis): ${ratio.toStringAsFixed(2)}  ←  ${ratio >= 2 ? 'يرجّح أذية كحولية أو تشمّع كبدي' : ratio < 1 ? 'يرجّح التهاب كبدي فيروسي أو كبد دهني' : 'ضمن النطاق المتوسط'}');
    }
    if (bun != null && cr != null && cr > 0) {
      final ratio = bun / cr;
      out.add('• نسبة BUN/Creatinine: ${ratio.toStringAsFixed(1)}  ←  ${ratio > 20 ? 'يرجّح أذية قبل كلوية (Prerenal: جفاف / نقص تروية / نزف هضمي)' : ratio < 10 ? 'يرجّح أذية كلوية داخلية (Intrinsic ATN) أو نقص تغذية' : 'نطاق طبيعي (10 – 20)'}');
    }
    setState(() => _res = out.isEmpty ? 'يرجى إدخال (AST + ALT) أو (BUN + Creatinine).' : out.join('\n'));
  }

  @override
  void dispose() {
    _ast.dispose();
    _alt.dispose();
    _bun.dispose();
    _cr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _headerBanner('وظائف الأعضاء • LFT & RFT', 'محلّل نسب الكبد والكلى (AST/ALT & BUN/Cr)',
              'تمييز سريع بين القصور الكلوي قبل الكلوي والداخلي، وتفسير ارتفاع إنزيمات الكبد.'),
          Row(children: [
            Expanded(child: _numField(_ast, 'AST (U/L)')),
            const SizedBox(width: 10),
            Expanded(child: _numField(_alt, 'ALT (U/L)')),
          ]),
          Row(children: [
            Expanded(child: _numField(_bun, 'BUN (mg/dL)')),
            const SizedBox(width: 10),
            Expanded(child: _numField(_cr, 'Creatinine (mg/dL)')),
          ]),
          ElevatedButton.icon(
            onPressed: _calc,
            style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.analytics_rounded, color: LamhahColors.gold),
            label: const Text('احسب النسب السريرية', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          buildIcuResultCard(context, _res),
        ],
      );
}

// 14. Anion Gap
class AnionGapTab extends StatefulWidget {
  const AnionGapTab({super.key});
  @override
  State<AnionGapTab> createState() => _AnionGapTabState();
}

class _AnionGapTabState extends State<AnionGapTab> {
  final _na = TextEditingController();
  final _cl = TextEditingController();
  final _hco3 = TextEditingController();
  final _alb = TextEditingController(text: '4.0');
  String? _res;

  void _calc() {
    final na = double.tryParse(_na.text.trim());
    final cl = double.tryParse(_cl.text.trim());
    final hco3 = double.tryParse(_hco3.text.trim());
    final alb = double.tryParse(_alb.text.trim()) ?? 4.0;
    if (na == null || cl == null || hco3 == null) {
      setState(() => _res = 'يرجى إدخال Na و Cl و HCO3.');
      return;
    }
    final ag = na - (cl + hco3);
    final corrAg = ag + 2.5 * (4.0 - alb);
    setState(() {
      _res = '• فجوة الأنيون (Anion Gap): ${ag.toStringAsFixed(1)} mEq/L  (الطبيعي: 8 – 12)\n'
          '• فجوة الأنيون المصحّحة للألبومين: ${corrAg.toStringAsFixed(1)} mEq/L\n'
          '• التفسير: ${corrAg > 12 ? 'فجوة أنيون مرتفعة (HAGMA) — راجع أسباب MUDPILES (DKA، لاكتات، فشل كلوي، تسمم).' : 'فجوة أنيون طبيعية (NAGMA) — غالباً إسهال أو حماض أنبوبي كلوي (RTA).'}';
    });
  }

  @override
  void dispose() {
    _na.dispose();
    _cl.dispose();
    _hco3.dispose();
    _alb.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _headerBanner('الحماض الاستقلابي • Anion Gap', 'حاسبة فجوة الأنيون المصحّحة للألبومين',
              'لتحديد أسباب الحماض الاستقلابي بدقة (HAGMA مقابل NAGMA).'),
          Row(children: [
            Expanded(child: _numField(_na, 'Na (mEq/L) *')),
            const SizedBox(width: 10),
            Expanded(child: _numField(_cl, 'Cl (mEq/L) *')),
          ]),
          Row(children: [
            Expanded(child: _numField(_hco3, 'HCO3 (mEq/L) *')),
            const SizedBox(width: 10),
            Expanded(child: _numField(_alb, 'Albumin (g/dL)')),
          ]),
          ElevatedButton.icon(
            onPressed: _calc,
            style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.navy, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.calculate_rounded, color: LamhahColors.gold),
            label: const Text('احسب Anion Gap', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          buildIcuResultCard(context, _res),
        ],
      );
}

// 15. Wells Score for PE
class WellsPeTab extends StatefulWidget {
  const WellsPeTab({super.key});
  @override
  State<WellsPeTab> createState() => _WellsPeTabState();
}

class _WellsPeTabState extends State<WellsPeTab> {
  final Map<String, double> _items = const {
    'علامات وأعراض سريرية لـ DVT (+3)': 3.0,
    'الجلطة الرئوية هي التشخيص الأكثر احتمالاً (+3)': 3.0,
    'معدل النبض > 100 نبضة/دقيقة (+1.5)': 1.5,
    'عدم حركة ≥ 3 أيام أو جراحة خلال 4 أسابيع (+1.5)': 1.5,
    'تاريخ سابق لـ DVT أو PE (+1.5)': 1.5,
    'نفث دموي (Hemoptysis) (+1)': 1.0,
    'ورم خبيث نشط أو معالج خلال 6 أشهر (+1)': 1.0,
  };
  final Set<String> _checked = {};

  @override
  Widget build(BuildContext context) {
    final score = _checked.fold<double>(0, (s, k) => s + (_items[k] ?? 0));
    final risk = score > 6
        ? 'خطر مرتفع (High Risk) — يُوصى بـ CTPA فوراً وبدء مضاد التخثر.'
        : score >= 2
            ? 'خطر متوسط (Moderate Risk) — اطلب D-Dimer أو CTPA.'
            : 'خطر منخفض (Low Risk) — طبّق معايير PERC أو D-Dimer.';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _headerBanner('الطوارئ الصدرية • Wells PE', 'مقياس ويلز للجلطة الرئوية (Wells Score for PE)',
            'تقييم سريري سريع لاحتمالية الانصمام الرئوي وتحديد الخطوة التشخيصية التالية.'),
        ..._items.keys.map((k) => CheckboxListTile(
              value: _checked.contains(k),
              title: Text(k, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              onChanged: (v) => setState(() => v == true ? _checked.add(k) : _checked.remove(k)),
            )),
        buildIcuResultCard(context, '• مجموع نقاط Wells PE: ${score.toStringAsFixed(1)}\n• التقييم السريري: $risk'),
      ],
    );
  }
}

// 16. CHA2DS2-VASc Score
class Cha2ds2VascTab extends StatefulWidget {
  const Cha2ds2VascTab({super.key});
  @override
  State<Cha2ds2VascTab> createState() => _Cha2ds2VascTabState();
}

class _Cha2ds2VascTabState extends State<Cha2ds2VascTab> {
  final Map<String, int> _items = const {
    'فشل القلب الاحتقاني (CHF) (+1)': 1,
    'ارتفاع ضغط الدم (Hypertension) (+1)': 1,
    'العمر ≥ 75 سنة (+2)': 2,
    'داء السكري (Diabetes) (+1)': 1,
    'سكتة دماغية أو TIA سابقة (+2)': 2,
    'مرض وعائي (MI / PAD) (+1)': 1,
    'العمر 65 – 74 سنة (+1)': 1,
    'أنثى (Sex Category) (+1)': 1,
  };
  final Set<String> _checked = {};

  @override
  Widget build(BuildContext context) {
    final score = _checked.fold<int>(0, (s, k) => s + (_items[k] ?? 0));
    final advice = score >= 2
        ? 'يُوصى ببدء مضادات التخثر الفموية (DOACs أو Warfarin) ما لم يوجد مانع نزفي.'
        : score == 1
            ? 'يُنظر في إعطاء مضاد تخثر فموي حسب تقييم الطبيب ومخاطر النزيف.'
            : 'خطر منخفض — لا يُوصى بمضادات التخثر عادةً.';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _headerBanner('القلبية • Atrial Fibrillation', 'مقياس CHA2DS2-VASc للرجفان الأذيني',
            'تقدير خطر السكتة الدماغية وتحديد الحاجة لمميعات الدم في مرضى الرجفان الأذيني.'),
        ..._items.keys.map((k) => CheckboxListTile(
              value: _checked.contains(k),
              title: Text(k, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              onChanged: (v) => setState(() => v == true ? _checked.add(k) : _checked.remove(k)),
            )),
        buildIcuResultCard(context, '• مجموع النقاط: $score / 9\n• التوصية السريرية: $advice'),
      ],
    );
  }
}

// 17. qSOFA Score (Sepsis)
class QsofaTab extends StatefulWidget {
  const QsofaTab({super.key});
  @override
  State<QsofaTab> createState() => _QsofaTabState();
}

class _QsofaTabState extends State<QsofaTab> {
  bool _rr = false;
  bool _ams = false;
  bool _sbp = false;

  @override
  Widget build(BuildContext context) {
    final score = (_rr ? 1 : 0) + (_ams ? 1 : 0) + (_sbp ? 1 : 0);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _headerBanner('الطوارئ والإنتان • Sepsis-3', 'مقياس qSOFA السريع للكشف عن الإنتان (Sepsis)',
            'فحص سريع بجانب السرير لتحديد المرضى المعرضين لخطر مرتفع للوفاة بسبب الإنتان.'),
        CheckboxListTile(
          value: _rr,
          title: const Text('معدل التنفس ≥ 22 نفس/دقيقة (+1)', style: TextStyle(fontWeight: FontWeight.w700)),
          onChanged: (v) => setState(() => _rr = v ?? false),
        ),
        CheckboxListTile(
          value: _ams,
          title: const Text('تغيّر مستوى الوعي (GCS < 15) (+1)', style: TextStyle(fontWeight: FontWeight.w700)),
          onChanged: (v) => setState(() => _ams = v ?? false),
        ),
        CheckboxListTile(
          value: _sbp,
          title: const Text('ضغط الدم الانقباضي ≤ 100 mmHg (+1)', style: TextStyle(fontWeight: FontWeight.w700)),
          onChanged: (v) => setState(() => _sbp = v ?? false),
        ),
        buildIcuResultCard(
          context,
          '• درجة qSOFA: $score / 3\n• التقييم: ${score >= 2 ? '🚨 إيجابي (High Risk) — اشتباه إنتان حرج! ابدأ بروتوكول Sepsis Bundle (سوائل + مزارع دم + مضاد حيوي وريدي خلال ساعة).' : 'منخفض (< 2) — استمر بالمراقبة السريرية وإعادة التقييم.'}',
        ),
      ],
    );
  }
}

// 18. CURB-65 Score (Pneumonia)
class Curb65Tab extends StatefulWidget {
  const Curb65Tab({super.key});
  @override
  State<Curb65Tab> createState() => _Curb65TabState();
}

class _Curb65TabState extends State<Curb65Tab> {
  bool _c = false, _u = false, _r = false, _b = false, _a = false;

  @override
  Widget build(BuildContext context) {
    final score = (_c ? 1 : 0) + (_u ? 1 : 0) + (_r ? 1 : 0) + (_b ? 1 : 0) + (_a ? 1 : 0);
    final plan = score <= 1
        ? 'خطر منخفض — يمكن العلاج منزلياً (Outpatient) بمضادات فموية.'
        : score == 2
            ? 'خطر متوسط — يُوصى بالتنويم في القسم الداخلي (Hospital Ward).'
            : '🚨 خطر مرتفع (≥ 3) — يُوصى بالتنويم في العناية المركزة (ICU) ومضادات وريدية!';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _headerBanner('الأمراض الصدرية • Pneumonia', 'مقياس CURB-65 للالتهاب الرئوي المكتسب من المجتمع',
            'تحديد خطورة الالتهاب الرئوي وقرار العلاج المنزلي مقابل التنويم أو العناية المركزة.'),
        CheckboxListTile(value: _c, title: const Text('C — تشوّش ذهني جديد (Confusion) (+1)'), onChanged: (v) => setState(() => _c = v ?? false)),
        CheckboxListTile(value: _u, title: const Text('U — اليوريا BUN > 19 mg/dL أو > 7 mmol/L (+1)'), onChanged: (v) => setState(() => _u = v ?? false)),
        CheckboxListTile(value: _r, title: const Text('R — معدل التنفس ≥ 30 نفس/دقيقة (+1)'), onChanged: (v) => setState(() => _r = v ?? false)),
        CheckboxListTile(value: _b, title: const Text('B — ضغط الدم < 90/60 mmHg (+1)'), onChanged: (v) => setState(() => _b = v ?? false)),
        CheckboxListTile(value: _a, title: const Text('65 — العمر ≥ 65 سنة (+1)'), onChanged: (v) => setState(() => _a = v ?? false)),
        buildIcuResultCard(context, '• درجة CURB-65: $score / 5\n• قرار التدبير السريري: $plan'),
      ],
    );
  }
}
