import 'dart:math' as math;
import 'package:flutter/material.dart';

class EcgLabRhythmPreset {
  final String id;
  final String nameAr;
  final String codeEn;
  final int defaultBpm;
  final int minBpm;
  final int maxBpm;
  final int spo2;
  final int etco2;
  final String prText;
  final String qrsText;
  final String qtcText;
  final String severity; // 'normal' | 'warning' | 'critical'
  final String summaryAr;
  final String aclsActionAr;
  final String referenceImageAsset;

  const EcgLabRhythmPreset({
    required this.id,
    required this.nameAr,
    required this.codeEn,
    required this.defaultBpm,
    required this.minBpm,
    required this.maxBpm,
    required this.spo2,
    required this.etco2,
    required this.prText,
    required this.qrsText,
    required this.qtcText,
    required this.severity,
    required this.summaryAr,
    required this.aclsActionAr,
    required this.referenceImageAsset,
  });
}

const List<EcgLabRhythmPreset> lamhahLiveLabPresets = [
  EcgLabRhythmPreset(
    id: 'nsr',
    nameAr: 'النظم الجيبي الطبيعي',
    codeEn: 'NSR',
    defaultBpm: 75,
    minBpm: 60,
    maxBpm: 100,
    spo2: 99,
    etco2: 38,
    prText: '160 ms',
    qrsText: '88 ms',
    qtcText: '410 ms',
    severity: 'normal',
    summaryAr: 'موجة P موجبة ومنتظمة قبل كل مركب QRS ضيق، مع مسافات R–R متساوية وقطعة ST على الخط القاعدي.',
    aclsActionAr: 'نظم طبيعي مستقر — استمر في المراقبة الروتينية.',
    referenceImageAsset: 'assets/images/ecg_v2/11_normal_ecg_intervals.webp',
  ),
  EcgLabRhythmPreset(
    id: 'sinus_brady',
    nameAr: 'بطء القلب الجيبي',
    codeEn: 'Sinus Brady',
    defaultBpm: 44,
    minBpm: 30,
    maxBpm: 59,
    spo2: 97,
    etco2: 37,
    prText: '170 ms',
    qrsText: '90 ms',
    qtcText: '420 ms',
    severity: 'warning',
    summaryAr: 'نظم جيبي منتظم بمعدل أقل من 60 نبضة/دقيقة مع موجة P طبيعية قبل كل QRS.',
    aclsActionAr: 'إذا كان المريض مستقراً: مراقبة فقط. إذا كان غير مستقر: Atropine 1 mg IV (حتى 3 mg) ثم TCP.',
    referenceImageAsset: 'assets/images/ecg_v2/10_conduction_system.webp',
  ),
  EcgLabRhythmPreset(
    id: 'afib',
    nameAr: 'الرجفان الأذيني',
    codeEn: 'AFib RVR',
    defaultBpm: 138,
    minBpm: 100,
    maxBpm: 190,
    spo2: 95,
    etco2: 35,
    prText: 'غير قابل للقياس',
    qrsText: '86 ms',
    qtcText: '425 ms',
    severity: 'warning',
    summaryAr: 'غياب تام لموجات P مع خط قاعدي مرتعش (f waves) وعدم انتظام تام في المسافات R–R.',
    aclsActionAr: 'مستقر: ضبط المعدل بـ Metoprolol أو Diltiazem + تقييم CHA2DS2-VASc. غير مستقر: تقويم كهربائي متزامن.',
    referenceImageAsset: 'assets/images/ecg_v2/13_rhythm_strips.webp',
  ),
  EcgLabRhythmPreset(
    id: 'aflutter',
    nameAr: 'الرفرفة الأذينية 2:1',
    codeEn: 'AFlutter',
    defaultBpm: 150,
    minBpm: 135,
    maxBpm: 165,
    spo2: 96,
    etco2: 36,
    prText: 'أسنان منشار',
    qrsText: '88 ms',
    qtcText: '420 ms',
    severity: 'warning',
    summaryAr: 'موجات رفرفة أذينية منتظمة تشبه أسنان المنشار (Sawtooth) بمعدل أذيني ~300 ومعدل بطيني ~150/دقيقة.',
    aclsActionAr: 'ضبط المعدل وتقييم منع التخثر بنفس قواعد الرجفان الأذيني، أو تقويم متزامن عند عدم الاستقرار.',
    referenceImageAsset: 'assets/images/ecg_v2/05_basic_rhythm_atlas.webp',
  ),
  EcgLabRhythmPreset(
    id: 'svt',
    nameAr: 'التسرع فوق البطيني',
    codeEn: 'SVT',
    defaultBpm: 192,
    minBpm: 150,
    maxBpm: 240,
    spo2: 96,
    etco2: 34,
    prText: 'مخفية',
    qrsText: '82 ms',
    qtcText: '410 ms',
    severity: 'warning',
    summaryAr: 'تسرع منتظم جداً بمركب QRS ضيق ومعدل 150–250 نبضة/دقيقة مع اختفاء موجات P.',
    aclsActionAr: 'مستقر: Modified Valsalva ← Adenosine 6 mg IV Push سريع ثم 12 mg. غير مستقر: تقويم متزامن.',
    referenceImageAsset: 'assets/images/ecg_v2/05_basic_rhythm_atlas.webp',
  ),
  EcgLabRhythmPreset(
    id: 'vtach',
    nameAr: 'التسرع البطيني',
    codeEn: 'Monomorphic VT',
    defaultBpm: 170,
    minBpm: 130,
    maxBpm: 220,
    spo2: 90,
    etco2: 28,
    prText: 'افتراق AV',
    qrsText: '164 ms',
    qtcText: '480 ms',
    severity: 'critical',
    summaryAr: 'تسرع منتظم بمركبات QRS عريضة وغريبة الشكل (>120 ms) — يُعامل كـ VT حتى يثبت العكس.',
    aclsActionAr: 'بلا نبض: إزالة رجفان غير متزامن + CPR. غير مستقر بنبض: تقويم متزامن 100 J. مستقر: Amiodarone 150 mg IV.',
    referenceImageAsset: 'assets/images/ecg_v2/13_rhythm_strips.webp',
  ),
  EcgLabRhythmPreset(
    id: 'vfib',
    nameAr: 'الرجفان البطيني',
    codeEn: 'VFib',
    defaultBpm: 0,
    minBpm: 0,
    maxBpm: 0,
    spo2: 0,
    etco2: 14,
    prText: 'لا يوجد',
    qrsText: 'فوضوي',
    qtcText: 'لا يوجد',
    severity: 'critical',
    summaryAr: 'نشاط كهربائي فوضوي تام بلا مركبات QRS ولا نتاج قلبي — حالة توقف قلب فورية قاتلة.',
    aclsActionAr: 'CPR فوري + صدمة غير متزامنة (120–200 J Biphasic) + Epinephrine 1 mg بعد الصدمة 2 + Amiodarone 300 mg بعد الصدمة 3.',
    referenceImageAsset: 'assets/images/ecg_v2/13_rhythm_strips.webp',
  ),
  EcgLabRhythmPreset(
    id: 'torsades',
    nameAr: 'تورساد دي بوانت',
    codeEn: 'Torsades',
    defaultBpm: 210,
    minBpm: 160,
    maxBpm: 250,
    spo2: 86,
    etco2: 22,
    prText: 'لا يوجد',
    qrsText: 'متغير مغزلي',
    qtcText: '560 ms',
    severity: 'critical',
    summaryAr: 'تسرع بطيني متعدد الأشكال تلتف فيه سعة واتجاه QRS حول الخط القاعدي على خلفية تطاول QTc.',
    aclsActionAr: 'Magnesium Sulfate 2 g IV فوراً (أو إزالة رجفان غير متزامن عند عدم الاستقرار) + تصحيح K+ > 4.0.',
    referenceImageAsset: 'assets/images/ecg_v2/05_basic_rhythm_atlas.webp',
  ),
  EcgLabRhythmPreset(
    id: 'stemi',
    nameAr: 'احتشاء حاد مع ارتفاع ST',
    codeEn: 'Acute STEMI',
    defaultBpm: 92,
    minBpm: 55,
    maxBpm: 130,
    spo2: 95,
    etco2: 36,
    prText: '160 ms',
    qrsText: '94 ms',
    qtcText: '435 ms',
    severity: 'critical',
    summaryAr: 'ارتفاع محدب بارز في قطعة ST (≥ 2 mm) يندمج مع موجة T العالية — علامة انسداد تاجي حاد كامل.',
    aclsActionAr: 'تفعيل مختبر القسطرة فوراً (PCI ≤ 90 دقيقة) + أسبرين 300 mg + P2Y12 + هيبارين.',
    referenceImageAsset: 'assets/images/ecg_v2/08_stemi_territories.webp',
  ),
  EcgLabRhythmPreset(
    id: 'hyperk',
    nameAr: 'فرط البوتاسيوم الشديد',
    codeEn: 'Hyperkalemia',
    defaultBpm: 52,
    minBpm: 35,
    maxBpm: 85,
    spo2: 96,
    etco2: 35,
    prText: '230 ms',
    qrsText: '144 ms',
    qtcText: '410 ms',
    severity: 'critical',
    summaryAr: 'موجات T عالية ومؤنفة وضيقة القاعدة (Peaked T) مع تسطح P واتساع QRS.',
    aclsActionAr: 'Calcium Gluconate 10% (10 mL IV) فوراً لحماية القلب + Insulin/D50W + Salbutamol + غسيل كلوي.',
    referenceImageAsset: 'assets/images/ecg_v2/11_normal_ecg_intervals.webp',
  ),
  EcgLabRhythmPreset(
    id: 'avb3',
    nameAr: 'إحصار AV التام (الدرجة 3)',
    codeEn: '3rd-Deg AVB',
    defaultBpm: 36,
    minBpm: 25,
    maxBpm: 45,
    spo2: 93,
    etco2: 32,
    prText: 'افتراق تام',
    qrsText: '136 ms',
    qtcText: '440 ms',
    severity: 'critical',
    summaryAr: 'انقطاع تام للتوصيل بين الأذينين والبطينين: موجات P منتظمة ومركبات QRS بطيئة مستقلة بلا علاقة.',
    aclsActionAr: 'تحضير وتركيب ناظم خطى عبر الجلد (TCP) فوراً واستدعاء القلبية لناظم خطى مؤقت/دائم.',
    referenceImageAsset: 'assets/images/ecg_v2/10_conduction_system.webp',
  ),
  EcgLabRhythmPreset(
    id: 'asystole',
    nameAr: 'توقف الانقباض (الخط المستقيم)',
    codeEn: 'Asystole',
    defaultBpm: 0,
    minBpm: 0,
    maxBpm: 0,
    spo2: 0,
    etco2: 10,
    prText: 'لا يوجد',
    qrsText: 'لا يوجد',
    qtcText: 'لا يوجد',
    severity: 'critical',
    summaryAr: 'غياب كامل للنشاط الكهربائي البطيني (تأكد من الأقطاب والـ Gain في اشتقاقين).',
    aclsActionAr: 'غير قابل للصدمة! CPR عالي الجودة فوراً + Epinephrine 1 mg IV كل 3–5 دقائق + علاج H\'s & T\'s.',
    referenceImageAsset: 'assets/images/ecg_v2/02_bedside_monitor.webp',
  ),
];

class LamhahLiveEcgLabWidget extends StatefulWidget {
  const LamhahLiveEcgLabWidget({super.key});

  @override
  State<LamhahLiveEcgLabWidget> createState() => _LamhahLiveEcgLabWidgetState();
}

class _LamhahLiveEcgLabWidgetState extends State<LamhahLiveEcgLabWidget>
    with SingleTickerProviderStateMixin {
  static const Color _navy = Color(0xFF0A1628);
  static const Color _gold = Color(0xFFD4AF37);

  late final AnimationController _controller;
  EcgLabRhythmPreset _selected = lamhahLiveLabPresets.first;
  double _bpm = 75;
  bool _isRunning = true;
  bool _fastPaper = false; // false = 25 mm/s, true = 50 mm/s

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectPreset(EcgLabRhythmPreset preset) {
    setState(() {
      _selected = preset;
      _bpm = preset.defaultBpm.toDouble();
    });
  }

  Color _severityColor(String s) {
    switch (s) {
      case 'critical':
        return const Color(0xFFEF4444);
      case 'warning':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF10B981);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sevColor = _severityColor(_selected.severity);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_navy, Color(0xFF13294B)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _gold.withValues(alpha: 0.6), width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _gold.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _gold),
                      ),
                      child: const Text(
                        'LAMHAH LIVE ECG LAB',
                        style: TextStyle(
                          color: _gold,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _isRunning = !_isRunning;
                          if (_isRunning) {
                            _controller.repeat();
                          } else {
                            _controller.stop();
                          }
                        });
                      },
                      icon: Icon(
                        _isRunning ? Icons.pause_circle_filled : Icons.play_circle_filled,
                        color: _gold,
                        size: 28,
                      ),
                      tooltip: _isRunning ? 'إيقاف مؤقت' : 'تشغيل',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'مختبر المحاكاة التفاعلي الحي لتخطيط القلب',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  'اختر من بين 12 نظماً سريرياً حياً، عدّل معدل النبض وسرعة الورق، وراقب المؤشرات الحيوية والتدبير الإسعافي الفوري.',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Live Bedside Monitor Screen
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF060E18),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: sevColor.withValues(alpha: 0.7), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: sevColor.withValues(alpha: 0.18),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                // Top monitor telemetry strip
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Row(
                    children: [
                      _MonitorMetric(
                        label: 'HR (bpm)',
                        value: _bpm == 0 ? '---' : _bpm.round().toString(),
                        color: const Color(0xFF22C55E),
                      ),
                      const SizedBox(width: 10),
                      _MonitorMetric(
                        label: 'SpO2 %',
                        value: _selected.spo2 == 0 ? '---' : '${_selected.spo2}%',
                        color: const Color(0xFF38BDF8),
                      ),
                      const SizedBox(width: 10),
                      _MonitorMetric(
                        label: 'EtCO2',
                        value: '${_selected.etco2} mmHg',
                        color: _gold,
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: sevColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: sevColor),
                        ),
                        child: Text(
                          _selected.codeEn,
                          style: TextStyle(
                            color: sevColor,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Live animated waveform canvas
                SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (_, __) {
                      return CustomPaint(
                        painter: _EcgWaveformPainter(
                          rhythmId: _selected.id,
                          bpm: _bpm,
                          phase: _controller.value,
                          fastPaper: _fastPaper,
                          traceColor: _selected.severity == 'critical'
                              ? const Color(0xFF4ADE80)
                              : const Color(0xFF22C55E),
                        ),
                      );
                    },
                  ),
                ),
                // Bottom calipers / intervals bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _IntervalChip(label: 'PR', value: _selected.prText),
                      _IntervalChip(label: 'QRS', value: _selected.qrsText),
                      _IntervalChip(label: 'QTc', value: _selected.qtcText),
                      _IntervalChip(label: 'السرعة', value: _fastPaper ? '50 mm/s' : '25 mm/s'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Controls: BPM Slider + Paper Speed Toggle
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _navy.withValues(alpha: 0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.tune_rounded, color: _navy, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'ضبط معدل النبض: ${_bpm.round()} نبضة/دقيقة',
                      style: const TextStyle(color: _navy, fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    const Spacer(),
                    ChoiceChip(
                      label: Text(_fastPaper ? '50 mm/s' : '25 mm/s'),
                      selected: _fastPaper,
                      selectedColor: _gold.withValues(alpha: 0.25),
                      onSelected: (v) => setState(() => _fastPaper = v),
                    ),
                  ],
                ),
                Slider(
                  value: _bpm.clamp(
                    _selected.minBpm.toDouble(),
                    math.max(_selected.minBpm.toDouble(), _selected.maxBpm.toDouble()),
                  ),
                  min: _selected.minBpm.toDouble(),
                  max: math.max(_selected.minBpm.toDouble() + 1, _selected.maxBpm.toDouble()),
                  activeColor: _navy,
                  thumbColor: _gold,
                  onChanged: (_selected.minBpm == _selected.maxBpm)
                      ? null
                      : (v) => setState(() => _bpm = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Rhythm selector grid
          const Text(
            'اختر النظم السريري للمحاكاة (12 نظماً):',
            style: TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 14.5),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: lamhahLiveLabPresets.map((p) {
              final active = p.id == _selected.id;
              return InkWell(
                onTap: () => _selectPreset(p),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? _navy : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: active ? _gold : _navy.withValues(alpha: 0.16),
                      width: active ? 1.5 : 1,
                    ),
                  ),
                  child: Text(
                    p.nameAr,
                    style: TextStyle(
                      color: active ? _gold : _navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Clinical interpretation + ACLS card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: sevColor.withValues(alpha: 0.4), width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.monitor_heart_rounded, color: sevColor, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_selected.nameAr} (${_selected.codeEn})',
                        style: const TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _selected.summaryAr,
                  style: const TextStyle(color: Color(0xFF334155), fontSize: 13.5, height: 1.6),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: sevColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: sevColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    'التدبير الإسعافي (ACLS): ${_selected.aclsActionAr}',
                    style: TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonitorMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MonitorMetric({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: color.withValues(alpha: 0.75), fontSize: 10, fontWeight: FontWeight.w700)),
        Text(value, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w900)),
      ],
    );
  }
}

class _IntervalChip extends StatelessWidget {
  final String label;
  final String value;
  const _IntervalChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _EcgWaveformPainter extends CustomPainter {
  final String rhythmId;
  final double bpm;
  final double phase;
  final bool fastPaper;
  final Color traceColor;

  _EcgWaveformPainter({
    required this.rhythmId,
    required this.bpm,
    required this.phase,
    required this.fastPaper,
    required this.traceColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Authentic ECG paper grid
    final minorPaint = Paint()
      ..color = const Color(0xFF1E3A5F).withValues(alpha: 0.35)
      ..strokeWidth = 0.6;
    final majorPaint = Paint()
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.22)
      ..strokeWidth = 1.0;

    const double step = 10;
    for (double x = 0; x <= size.width; x += step) {
      final isMajor = ((x / step).round() % 5 == 0);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), isMajor ? majorPaint : minorPaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      final isMajor = ((y / step).round() % 5 == 0);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), isMajor ? majorPaint : minorPaint);
    }

    // 2. Waveform trace
    final tracePaint = Paint()
      ..color = traceColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    final midY = size.height * 0.56;
    final amp = size.height * 0.34;
    final secondsVisible = fastPaper ? 2.5 : 5.0;
    final effectiveBpm = bpm <= 0 ? 75.0 : bpm;
    final beatsPerSec = effectiveBpm / 60.0;

    for (int px = 0; px <= size.width.toInt(); px += 2) {
      final t = (px / size.width) * secondsVisible + phase * secondsVisible;
      final yNorm = _sampleRhythm(rhythmId, t, beatsPerSec);
      final y = midY - yNorm * amp;
      if (px == 0) {
        path.moveTo(px.toDouble(), y);
      } else {
        path.lineTo(px.toDouble(), y);
      }
    }
    canvas.drawPath(path, tracePaint);
  }

  double _gauss(double x, double mu, double sigma) {
    final d = (x - mu) / sigma;
    return math.exp(-0.5 * d * d);
  }

  double _sampleRhythm(String id, double t, double bps) {
    if (id == 'asystole') {
      return 0.015 * math.sin(t * 2.5);
    }
    if (id == 'vfib') {
      return 0.38 * math.sin(t * 23) + 0.25 * math.sin(t * 37 + 1.1) + 0.18 * math.cos(t * 53);
    }
    if (id == 'torsades') {
      final env = 0.3 + 0.65 * (0.5 + 0.5 * math.sin(t * 2.2));
      return env * math.sin(t * 21.0);
    }
    if (id == 'vtach') {
      final cycle = (t * bps) % 1.0;
      return 0.85 * _gauss(cycle, 0.35, 0.09) - 0.55 * _gauss(cycle, 0.58, 0.11);
    }

    // Irregular R-R for AFib
    double cycle;
    if (id == 'afib') {
      final warped = t * bps + 0.18 * math.sin(t * 2.7) + 0.12 * math.cos(t * 4.3);
      cycle = warped % 1.0;
      final fibrillatory = 0.05 * math.sin(t * 45) + 0.04 * math.cos(t * 62);
      final qrs = -0.14 * _gauss(cycle, 0.36, 0.016) +
          1.0 * _gauss(cycle, 0.40, 0.020) -
          0.22 * _gauss(cycle, 0.44, 0.018);
      final tWave = 0.26 * _gauss(cycle, 0.66, 0.065);
      return fibrillatory + qrs + tWave;
    }

    cycle = (t * bps) % 1.0;
    if (id == 'aflutter') {
      final flutter = -0.16 * ((t * 5.0) % 1.0 - 0.5) * 2.0;
      final qrs = 1.0 * _gauss(cycle, 0.40, 0.020) - 0.2 * _gauss(cycle, 0.44, 0.018);
      return flutter + qrs;
    }
    if (id == 'svt') {
      final qrs = 0.95 * _gauss(cycle, 0.35, 0.022) - 0.2 * _gauss(cycle, 0.40, 0.020);
      final tWave = 0.22 * _gauss(cycle, 0.68, 0.075);
      return qrs + tWave;
    }
    if (id == 'stemi') {
      final p = 0.14 * _gauss(cycle, 0.18, 0.032);
      final qrs = -0.12 * _gauss(cycle, 0.35, 0.016) + 1.0 * _gauss(cycle, 0.40, 0.020);
      final stElev = 0.46 * _gauss(cycle, 0.53, 0.095);
      return p + qrs + stElev;
    }
    if (id == 'hyperk') {
      final p = 0.04 * _gauss(cycle, 0.14, 0.04);
      final qrs = 0.85 * _gauss(cycle, 0.40, 0.042) - 0.30 * _gauss(cycle, 0.48, 0.035);
      final peakedT = 0.78 * _gauss(cycle, 0.68, 0.032);
      return p + qrs + peakedT;
    }
    if (id == 'avb3') {
      final pCycle = (t * 1.35) % 1.0; // Independent atrial rate ~81 bpm
      final p = 0.16 * _gauss(pCycle, 0.2, 0.035);
      final qrs = 0.88 * _gauss(cycle, 0.40, 0.040) - 0.28 * _gauss(cycle, 0.48, 0.035);
      final tWave = 0.25 * _gauss(cycle, 0.68, 0.070);
      return p + qrs + tWave;
    }

    // Default NSR / Sinus Bradycardia
    final p = 0.15 * _gauss(cycle, 0.18, 0.030);
    final q = -0.12 * _gauss(cycle, 0.36, 0.014);
    final r = 1.0 * _gauss(cycle, 0.40, 0.018);
    final s = -0.22 * _gauss(cycle, 0.44, 0.016);
    final tWave = 0.30 * _gauss(cycle, 0.68, 0.060);
    return p + q + r + s + tWave;
  }

  @override
  bool shouldRepaint(covariant _EcgWaveformPainter oldDelegate) => true;
}
