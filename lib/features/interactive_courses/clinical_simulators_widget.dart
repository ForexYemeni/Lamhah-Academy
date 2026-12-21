import 'package:flutter/material.dart';
import '../../core/app_core.dart';

class _SimScenario {
  final String tag;
  final String title;
  final Map<String, String> metrics;
  final bool isCritical;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String clinicalOutcome;

  const _SimScenario({
    required this.tag,
    required this.title,
    required this.metrics,
    required this.isCritical,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.clinicalOutcome,
  });
}

class InteractiveClinicalSimulatorWidget extends StatefulWidget {
  final String slug;
  const InteractiveClinicalSimulatorWidget({super.key, required this.slug});

  @override
  State<InteractiveClinicalSimulatorWidget> createState() =>
      _InteractiveClinicalSimulatorWidgetState();
}

class _InteractiveClinicalSimulatorWidgetState
    extends State<InteractiveClinicalSimulatorWidget> {
  int _idx = 0;
  final Map<int, int> _picked = {};

  List<_SimScenario> _scenariosForSlug(String slug) {
    if (slug == 'clinical-lab-mastery') return _labSimulations;
    if (slug == 'er-icu-algorithms') return _erIcuSimulations;
    if (slug == 'clinical-pharmacy-mastery') return _pharmacySimulations;
    return _antibioticsSimulations;
  }

  @override
  Widget build(BuildContext context) {
    final list = _scenariosForSlug(widget.slug);
    final s = list[_idx % list.length];
    final sel = _picked[_idx];
    final correctCount = _picked.entries
        .where((e) => e.value == list[e.key].correctIndex)
        .length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF040D1A), Color(0xFF0A1D36), Color(0xFF0F2A43)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LamhahColors.gold, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: LamhahColors.navy.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Simulator Telemetry Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: s.isCritical
                      ? const Color(0xFFDC2626).withValues(alpha: 0.22)
                      : const Color(0xFF10B981).withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: s.isCritical ? const Color(0xFFF87171) : const Color(0xFF34D399),
                  ),
                ),
                child: Text(
                  s.isCritical ? '🚨 محاكاة حرجة • ${_idx + 1}/${list.length}' : '⚡ محاكاة سريرية • ${_idx + 1}/${list.length}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11.5),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: LamhahColors.gold.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: LamhahColors.gold),
                ),
                child: Text(
                  '🏆 الدقة: $correctCount / ${_picked.length}',
                  style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w900, fontSize: 11.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Horizontal Scenario Selector (15 Live Simulations)
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final active = i == _idx;
                final done = _picked.containsKey(i);
                return ChoiceChip(
                  label: Text('${i + 1}. ${list[i].tag}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? LamhahColors.navy : Colors.white)),
                  selected: active,
                  selectedColor: LamhahColors.gold,
                  backgroundColor: done ? const Color(0xFF065F46) : const Color(0xFF1E3A5F),
                  onSelected: (_) => setState(() => _idx = i),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // Scenario Title
          Text(
            s.title,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15.5, height: 1.4),
          ),
          const SizedBox(height: 10),

          // Live Monitor / Telemetry Grid
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: s.metrics.entries.map((e) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: LamhahColors.gold.withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(e.key, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(e.value, style: const TextStyle(color: Color(0xFF34D399), fontSize: 13, fontWeight: FontWeight.w900)),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Decision Prompt
          Text(
            '🎯 القرار السريري المطلوب: ${s.prompt}',
            style: const TextStyle(color: LamhahColors.gold, fontWeight: FontWeight.w800, fontSize: 13.5, height: 1.5),
          ),
          const SizedBox(height: 10),

          // Interactive Decision Buttons
          for (int k = 0; k < s.options.length; k++) ...[
            GestureDetector(
              onTap: sel != null ? null : () => setState(() => _picked[_idx] = k),
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                  color: sel == null
                      ? Colors.white.withValues(alpha: 0.08)
                      : k == s.correctIndex
                          ? const Color(0xFF065F46)
                          : k == sel
                              ? const Color(0xFF991B1B)
                              : Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: sel == null
                        ? Colors.white24
                        : k == s.correctIndex
                            ? const Color(0xFF34D399)
                            : k == sel
                                ? const Color(0xFFF87171)
                                : Colors.white12,
                    width: 1.3,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      sel == null
                          ? Icons.radio_button_unchecked
                          : k == s.correctIndex
                              ? Icons.check_circle_rounded
                              : k == sel
                                  ? Icons.cancel_rounded
                                  : Icons.radio_button_unchecked,
                      color: sel == null
                          ? LamhahColors.gold
                          : k == s.correctIndex
                              ? const Color(0xFF34D399)
                              : k == sel
                                  ? const Color(0xFFF87171)
                                  : Colors.white38,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.options[k],
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Live Patient Outcome & Debriefing
          if (sel != null) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: sel == s.correctIndex ? const Color(0xFF064E3B) : const Color(0xFF7F1D1D),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: sel == s.correctIndex ? const Color(0xFF34D399) : const Color(0xFFF87171)),
              ),
              child: Text(
                '${sel == s.correctIndex ? '✅ استجابة ممتازة!' : '⚠️ تنبيه سريري!'}\n${s.clinicalOutcome}',
                style: const TextStyle(color: Colors.white, fontSize: 12.8, height: 1.6, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Prev / Next Controls
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _idx = (_idx - 1 + list.length) % list.length),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white30)),
                  icon: const Icon(Icons.chevron_right_rounded),
                  label: const Text('المحاكاة السابقة'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => setState(() => _idx = (_idx + 1) % list.length),
                  style: ElevatedButton.styleFrom(backgroundColor: LamhahColors.gold, foregroundColor: LamhahColors.navy),
                  icon: const Icon(Icons.chevron_left_rounded),
                  label: const Text('المحاكاة التالية', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// 15 Live Clinical Lab Simulations
const List<_SimScenario> _labSimulations = [
  _SimScenario(
    tag: 'DKA HAGMA',
    title: 'حماض كيتوني سكري حاد في الطوارئ',
    metrics: {'pH': '7.16', 'PaCO2': '23 mmHg', 'HCO3': '10 mEq/L', 'Na/Cl': '130 / 94', 'Glucose': '490 mg/dL'},
    isCritical: true,
    prompt: 'ما هو التشخيص المخبري وحساب الفجوة الأنيونية (AG)؟',
    options: ['NAGMA (AG=10)', 'HAGMA (AG=26) مع معاوضة تنفسية مثالية', 'حماض تنفسي أولي'],
    correctIndex: 1,
    clinicalOutcome: 'AG = 130 - (94+10) = 26 (HAGMA)، ومعادلة Winter = 23±2. العلاج: سوائل + أنسولين + مراقبة K+.',
  ),
  _SimScenario(
    tag: 'Hyperkalemia',
    title: 'فرط بوتاسيوم قاتل مع تغيرات ECG',
    metrics: {'K+': '7.3 mEq/L', 'Cr': '8.1 mg/dL', 'ECG': 'Peaked T + Wide QRS'},
    isCritical: true,
    prompt: 'ما هو الدواء الأول الذي تحقنه وريدياً خلال ثوانٍ؟',
    options: ['Calcium Gluconate 10% IV', 'Kayexalate فموياً', 'Furosemide فقط'],
    correctIndex: 0,
    clinicalOutcome: 'Calcium Gluconate IV يحمي عضلة القلب خلال 1–3 دقائق، يليه Insulin+D50% و Albuterol.',
  ),
  _SimScenario(
    tag: 'Prerenal AKI',
    title: 'قصور كلوي حاد بعد إسهال شديد',
    metrics: {'Cr': '2.6 mg/dL', 'BUN': '68 mg/dL', 'UNa': '12 mEq/L', 'FENa': '0.4%'},
    isCritical: false,
    prompt: 'ما تصنيف الـ AKI وما التدخل الأول؟',
    options: ['Prerenal AKI — سوائل وريدية فوراً', 'Intrinsic ATN — تقييد سوائل', 'Postrenal — قسطرة فقط'],
    correctIndex: 0,
    clinicalOutcome: 'BUN/Cr = 26:1 (>20) و FENa < 1% يؤكدان Prerenal AKI ويستجيب سريعاً للسوائل.',
  ),
  _SimScenario(
    tag: 'Intrinsic ATN',
    title: 'فشل كلوي بعد صبغة قسطرة قلبية',
    metrics: {'Cr': '3.4 mg/dL', 'BUN': '38 mg/dL', 'FENa': '3.1%', 'Urine': 'Muddy brown casts'},
    isCritical: true,
    prompt: 'ما هو التشخيص المؤكد؟',
    options: ['Prerenal AKI', 'Acute Tubular Necrosis (ATN)', 'التهاب مثانة بسيط'],
    correctIndex: 1,
    clinicalOutcome: 'BUN/Cr < 15 + FENa > 2% + Muddy brown casts = نخر أنبوبي حاد (ATN).',
  ),
  _SimScenario(
    tag: 'IDA vs Thal',
    title: 'أنيميا صغيرة الكريات عند شابة',
    metrics: {'Hb': '9.0 g/dL', 'MCV': '67 fL', 'RBC': '4.0M', 'RDW': '19.5%', 'Ferritin': '6 ng/mL'},
    isCritical: false,
    prompt: 'ما التشخيص الأكيد؟',
    options: ['Thalassemia Trait', 'أنيميا نقص الحديد (IDA)', 'نقص B12'],
    correctIndex: 1,
    clinicalOutcome: 'Ferritin < 30 + RDW مرتفع + Mentzer = 16.7 (>13) = أنيميا نقص الحديد.',
  ),
  _SimScenario(
    tag: 'Thalassemia',
    title: 'أنيميا صغيرة الكريات بـ RDW طبيعي',
    metrics: {'Hb': '10.6 g/dL', 'MCV': '64 fL', 'RBC': '5.8M', 'RDW': '12.6%', 'Ferritin': '95'},
    isCritical: false,
    prompt: 'ما التشخيص المرجّح؟',
    options: ['Thalassemia Trait (Mentzer=11)', 'أنيميا نقص الحديد', 'أنيميا انحلالية'],
    correctIndex: 0,
    clinicalOutcome: 'Mentzer = 64/5.8 = 11 (<13) مع RDW و Ferritin طبيعيين = سمة الثلاسيميا.',
  ),
  _SimScenario(
    tag: 'B12 Def',
    title: 'أنيميا كبيرة الكريات مع تنميل قدمين',
    metrics: {'Hb': '8.4 g/dL', 'MCV': '114 fL', 'MMA': 'مرتفع جداً', 'Homocysteine': 'مرتفع'},
    isCritical: false,
    prompt: 'ما السبب الدقيق؟',
    options: ['نقص حمض الفوليك', 'نقص فيتامين B12', 'نقص الحديد'],
    correctIndex: 1,
    clinicalOutcome: 'ارتفاع MMA مع الأعراض العصبية يقطع بأن السبب نقص B12 وليس الفوليك.',
  ),
  _SimScenario(
    tag: 'DIC Sepsis',
    title: 'نزف من مواضع القساطر في ICU',
    metrics: {'Plt': '34,000', 'INR': '2.7', 'aPTT': '66s', 'Fibrinogen': '70', 'D-Dimer': '9,500'},
    isCritical: true,
    prompt: 'ما التشخيص المخبري القاتل؟',
    options: ['ITP', 'DIC (تخثر منتشر داخل الأوعية)', 'هيموفيليا A'],
    correctIndex: 1,
    clinicalOutcome: 'الخماسية القاتلة تؤكد DIC؛ العلاج الجذري هو علاج الإنتان + دعم مشتقات الدم.',
  ),
  _SimScenario(
    tag: 'Cholestasis',
    title: 'يرقان غير مؤلم وبول داكن',
    metrics: {'Direct Bili': '9.6', 'ALP': '640 U/L', 'GGT': '490 U/L', 'ALT': '72 U/L'},
    isCritical: false,
    prompt: 'ما نمط وظائف الكبد؟',
    options: ['Hepatocellular', 'Cholestatic / Obstructive', 'Hemolytic'],
    correctIndex: 1,
    clinicalOutcome: 'ارتفاع ALP+GGT مع Direct Bilirubin يؤكد انسداداً صفراوياً ← اطلب سونار البطن.',
  ),
  _SimScenario(
    tag: 'Alcoholic LFT',
    title: 'ارتفاع إنزيمات كبدية عند مدمن كحول',
    metrics: {'AST': '210 U/L', 'ALT': '85 U/L', 'GGT': '320 U/L', 'MCV': '105 fL'},
    isCritical: false,
    prompt: 'ما دلالة نسبة AST:ALT > 2؟',
    options: ['مرض الكبد الكحولي', 'التهاب كبد A حاد', 'انسداد حصوي'],
    correctIndex: 0,
    clinicalOutcome: 'نسبة AST/ALT > 2:1 مع ارتفاع GGT و MCV كلاسيكية لمرض الكبد الكحولي.',
  ),
  _SimScenario(
    tag: 'Corrected Ca',
    title: 'كالسيوم منخفض ظاهرياً في مريض تشمع',
    metrics: {'Measured Ca': '7.4 mg/dL', 'Albumin': '2.0 g/dL'},
    isCritical: false,
    prompt: 'ما قيمة الكالسيوم المصحح الحقيقية؟',
    options: ['7.4 mg/dL (نقص حاد)', '9.0 mg/dL (طبيعي تماماً)', '11.2 mg/dL'],
    correctIndex: 1,
    clinicalOutcome: 'Corrected Ca = 7.4 + 0.8×(4-2) = 9.0 mg/dL — لا تعطِ كالسيوم وريدياً بلا داعٍ!',
  ),
  _SimScenario(
    tag: 'Hyponatremia',
    title: 'نقص صوديوم مزمن في مريض SIADH',
    metrics: {'Na+': '116 mEq/L', 'Serum Osm': '248', 'Urine Osm': '420'},
    isCritical: true,
    prompt: 'ما الحد الأقصى الآمن لرفع الصوديوم خلال 24 ساعة؟',
    options: ['18–20 mEq/L', '6–8 mEq/L كحد أقصى (لتجنب ODS)', '15 mEq/L'],
    correctIndex: 1,
    clinicalOutcome: 'الرفع السريع > 8–10 mEq/L/24h يسبب متلازمة إزالة الميالين التناضحي (ODS) القاتلة.',
  ),
  _SimScenario(
    tag: 'Resp Acidosis',
    title: 'مريض COPD بنعاس شديد وتنفس بطيء',
    metrics: {'pH': '7.26', 'PaCO2': '68 mmHg', 'HCO3': '30 mEq/L'},
    isCritical: true,
    prompt: 'ما الاضطراب وما التدخل الأول؟',
    options: ['حماض تنفسي حاد على مزمن — BiPAP فوري', 'قلاء استقلابي', 'HAGMA'],
    correctIndex: 0,
    clinicalOutcome: 'pH < 7.35 مع PaCO2=68 و HCO3=30 = حماض تنفسي حاد على مزمن ← BiPAP ينقذ من التنبيب.',
  ),
  _SimScenario(
    tag: 'PseudohyperK',
    title: 'بوتاسيوم 6.9 لكن ECG طبيعي تماماً',
    metrics: {'K+': '6.9 mEq/L', 'Sample': 'Hemolyzed', 'ECG': 'Normal Sinus'},
    isCritical: false,
    prompt: 'ما التصرف الصحيح؟',
    options: ['غسيل كلى فوري', 'إعادة سحب العينة لتأكيد Pseudohyperkalemia', 'أنسولين فوري'],
    correctIndex: 1,
    clinicalOutcome: 'انحلال العينة يرفع K+ كاذباً؛ مع ECG طبيعي أعد السحب بهدوء قبل أي علاج خطير.',
  ),
  _SimScenario(
    tag: 'NSTEMI',
    title: 'ألم صدري مع ارتفاع متصاعد في التروبونين',
    metrics: {'Troponin 0h': '18 ng/L', 'Troponin 2h': '240 ng/L', 'ECG': 'ST Depression'},
    isCritical: true,
    prompt: 'ما التشخيص القاطع؟',
    options: ['ألم عضلي', 'NSTEMI (احتشاء عضلة قلب حاد)', 'ارتجاع مريئي'],
    correctIndex: 1,
    clinicalOutcome: 'التغير الديناميكي (Rise & Fall) في Troponin مع ST depression يؤكد NSTEMI ← بروتوكول ACS فوراً.',
  ),
];

// 15 Live ER & ICU Simulations
const List<_SimScenario> _erIcuSimulations = [
  _SimScenario(
    tag: 'VF Arrest',
    title: 'توقف قلب فجائي مع رجفان بطيني',
    metrics: {'Rhythm': 'VF', 'Pulse': 'غائب', 'BP': '0/0'},
    isCritical: true,
    prompt: 'ما الإجراء الأول فوراً؟',
    options: ['صدمة كهربائية 200J + CPR فوري', 'إعطاء Atropine', 'انتظار تخطيط 12-Lead'],
    correctIndex: 0,
    clinicalOutcome: 'الصدم المبكر في VF هو العامل الأهم لإنقاذ الحياة، يليه CPR دقيقتين ثم Epinephrine.',
  ),
  _SimScenario(
    tag: 'Asystole',
    title: 'خط مستقيم على المونيتور بلا نبض',
    metrics: {'Rhythm': 'Asystole', 'Pulse': 'غائب'},
    isCritical: true,
    prompt: 'هل تصدم المريض؟',
    options: ['نعم صدمة 200J', 'لا صدمة! CPR + Epinephrine 1mg IV + 5 H\'s & 5 T\'s', 'إعطاء Adenosine'],
    correctIndex: 1,
    clinicalOutcome: 'Asystole غير قابل للصدم أبداً؛ ركّز على CPR و Epinephrine وعلاج السبب القابل للعكس.',
  ),
  _SimScenario(
    tag: 'Unstable VT',
    title: 'تسرع بطيني مع هبوط ضغط وتشوش وعي',
    metrics: {'HR': '188 bpm', 'BP': '72/44', 'Status': 'Unstable'},
    isCritical: true,
    prompt: 'ما التدخل الفوري؟',
    options: ['Synchronized Cardioversion 100J فوراً', 'Metoprolol فموياً', 'مراقبة فقط'],
    correctIndex: 0,
    clinicalOutcome: 'المريض غير مستقر مع نبض ← صدم متزامن فوري دون تأخير.',
  ),
  _SimScenario(
    tag: 'Stable SVT',
    title: 'تسرع فوق بطيني منتظم ومستقر',
    metrics: {'HR': '176 bpm', 'BP': '122/78', 'QRS': 'ضيق منتظم'},
    isCritical: false,
    prompt: 'ما خطوات العلاج؟',
    options: ['Modified Valsalva ← Adenosine 6mg IV سريع', 'صدمة 200J غير متزامنة', 'Atropine 1mg'],
    correctIndex: 0,
    clinicalOutcome: 'المريض مستقر ← مناورة فالسالفا المعدلة ثم Adenosine 6mg (ثم 12mg) دفع سريع.',
  ),
  _SimScenario(
    tag: 'Torsades',
    title: 'تسرع بطيني متعدد الأشكال مع تطاول QT',
    metrics: {'Rhythm': 'Torsades de Pointes', 'QTc': '560 ms'},
    isCritical: true,
    prompt: 'ما الدواء النوعي الأول؟',
    options: ['Amiodarone', 'Magnesium Sulfate 2 g IV', 'Adenosine'],
    correctIndex: 1,
    clinicalOutcome: 'Magnesium Sulfate 2 g IV هو العلاج النوعي لـ Torsades (وإذا كان غير مستقر: صدمة غير متزامنة!).',
  ),
  _SimScenario(
    tag: 'Complete HB',
    title: 'بطء قلب شديد 32 مع دوخة وهبوط ضغط',
    metrics: {'HR': '32 bpm', 'BP': '76/48', 'Rhythm': '3rd Degree AV Block'},
    isCritical: true,
    prompt: 'ما الإجراء الأسرع إنقاذاً؟',
    options: ['Transcutaneous Pacing (TCP) فوراً', 'Adenosine', 'Diltiazem'],
    correctIndex: 0,
    clinicalOutcome: 'الحصار القلبي الكامل لا يستجيب غالباً لـ Atropine ← ابدأ TCP فوراً وجهّز منظم وريدي.',
  ),
  _SimScenario(
    tag: 'Septic Shock',
    title: 'صدمة إنتانية بحمى ولاكتات 5.1',
    metrics: {'BP': '74/42', 'Lactate': '5.1', 'Temp': '39.4 °C'},
    isCritical: true,
    prompt: 'ما الرافعة الوعائية الأولى بعد السوائل؟',
    options: ['Norepinephrine (MAP ≥ 65)', 'Phenylephrine فقط', 'لا رافعات'],
    correctIndex: 0,
    clinicalOutcome: 'حزمة الساعة الأولى: مزارع + مضادات واسعة + 30 mL/kg سوائل + Norepinephrine.',
  ),
  _SimScenario(
    tag: 'Tension PTX',
    title: 'رض صدري مع JVD وغياب تنفس أيمن',
    metrics: {'BP': '68/40', 'SpO2': '81%', 'Trachea': 'منحرفة يساراً'},
    isCritical: true,
    prompt: 'ما الخطوة الأولى فوراً؟',
    options: ['أشعة صدر CXR أولاً', 'Needle Decompression فوراً ثم Chest Tube', 'سوائل فقط'],
    correctIndex: 1,
    clinicalOutcome: 'استرواح الصدر الضاغط تشخيص سريري قاتل — فرّغ الهواء بالإبرة فوراً ولا تنتظر الأشعة!',
  ),
  _SimScenario(
    tag: 'Anaphylaxis',
    title: 'صدمة تحسسية صاعقة مع Stridor',
    metrics: {'BP': '78/46', 'SpO2': '87%', 'Airway': 'Stridor + Urticaria'},
    isCritical: true,
    prompt: 'ما الدواء الأول المنقذ للحياة؟',
    options: ['Epinephrine 0.3–0.5 mg IM في الفخذ', 'Hydrocortisone فقط', 'مضاد هيستامين فموي'],
    correctIndex: 0,
    clinicalOutcome: 'Epinephrine IM هو الدواء الوحيد المنقذ للحياة كخط أول في Anaphylaxis.',
  ),
  _SimScenario(
    tag: 'RSI Airway',
    title: 'مريض حروق 60% بعد 4 أيام يحتاج تنبيب',
    metrics: {'GCS': '6', 'K+': '5.6 mEq/L', 'Burns': 'Day 4'},
    isCritical: true,
    prompt: 'أي مرخٍ عضلي تختار لـ RSI؟',
    options: ['Succinylcholine', 'Rocuronium 1.2 mg/kg', 'بدون مرخي'],
    correctIndex: 1,
    clinicalOutcome: 'Succinylcholine ممنوع في الحروق >48h وفرط البوتاسيوم ← Rocuronium هو الخيار الآمن.',
  ),
  _SimScenario(
    tag: 'ARDS Vent',
    title: 'ضغط مسطح مرتفع 37 في مريض ARDS',
    metrics: {'IBW': '70 kg', 'Vt': '650 mL', 'Pplat': '37 cmH2O', 'P/F': '115'},
    isCritical: true,
    prompt: 'ما التعديل المنقذ للحياة على الجهاز؟',
    options: ['خفض Vt إلى 420 mL (6 mL/kg) + Prone Positioning', 'رفع Vt إلى 800 mL', 'إلغاء PEEP'],
    correctIndex: 0,
    clinicalOutcome: 'ARDSNet: Vt = 6 mL/kg IBW (Pplat < 30) + الاستلقاء البطني 16 ساعة/يوم.',
  ),
  _SimScenario(
    tag: 'Acute Stroke',
    title: 'شلل نصفي مفاجئ منذ 90 دقيقة',
    metrics: {'Onset': '90 min', 'BP': '172/94', 'Glucose': '115'},
    isCritical: true,
    prompt: 'ما الفحص الأول خلال 20 دقيقة؟',
    options: ['Non-contrast CT Head لاستبعاد النزيف قبل tPA', 'MRI بعد 6 ساعات', 'إعطاء Aspirin قبل CT'],
    correctIndex: 0,
    clinicalOutcome: 'Non-contrast CT Head فوري لاستبعاد النزيف، ثم IV Thrombolysis خلال نافذة 4.5 ساعة.',
  ),
  _SimScenario(
    tag: 'Status Epi',
    title: 'نوبة صرع مستمرة منذ 8 دقائق',
    metrics: {'Duration': '8 min', 'Glucose': '104 mg/dL', 'SpO2': '91%'},
    isCritical: true,
    prompt: 'ما الخط الدوائي الأول؟',
    options: ['Lorazepam 4mg IV أو Midazolam 10mg IM', 'Paracetamol IV', 'مراقبة فقط'],
    correctIndex: 0,
    clinicalOutcome: 'البنزوديازيبينات هي الخط الأول الأسرع، يليها Levetiracetam/Fosphenytoin إن استمرت.',
  ),
  _SimScenario(
    tag: 'Opioid OD',
    title: 'تثبيط تنفسي شديد مع حدقتين دبوسيتين',
    metrics: {'RR': '5 /min', 'SpO2': '78%', 'Pupils': 'Pinpoint'},
    isCritical: true,
    prompt: 'ما الترياق الفوري؟',
    options: ['Naloxone IV/IN + دعم التنفس', 'Flumazenil', 'Atropine'],
    correctIndex: 0,
    clinicalOutcome: 'Naloxone يعكس تثبيط التنفس الأفيوني خلال دقائق.',
  ),
  _SimScenario(
    tag: 'Cardiogenic',
    title: 'صدمة قلبية بعد احتشاء أمامي واسع',
    metrics: {'BP': '78/52', 'Lungs': 'Crackles ثنائية', 'JVD': 'مرتفع جداً'},
    isCritical: true,
    prompt: 'ما التدبير الصحيح؟',
    options: ['إعطاء 4 لتر سوائل سريعاً', 'قسطرة عاجلة + Norepinephrine/Dobutamine وتجنب إغراق السوائل', 'Beta-blocker وريدي'],
    correctIndex: 1,
    clinicalOutcome: 'إغراق مريض الصدمة القلبية بالسوائل يفاقم الوذمة الرئوية؛ الأولوية لـ PCI + دعم تقلصي/وعائي.',
  ),
];

// 15 Live Clinical Pharmacy Simulations
const List<_SimScenario> _pharmacySimulations = [
  _SimScenario(
    tag: 'MTX Daily',
    title: 'وصفة Methotrexate 15mg يومياً للروماتويد',
    metrics: {'Drug': 'Methotrexate', 'Freq': 'يومياً (خطأ!)'},
    isCritical: true,
    prompt: 'ما تصرفك الصيدلاني الفوري؟',
    options: ['إيقاف الصرف وتصحيحه لأسبوعياً فقط', 'صرفه كما هو', 'تخفيضه لنصف قرص يومياً'],
    correctIndex: 0,
    clinicalOutcome: 'صرف Methotrexate يومياً في الروماتويد خطأ قاتل يسبب تثبيط نخاع العظم!',
  ),
  _SimScenario(
    tag: 'Warfarin+TMP',
    title: 'Warfarin 5mg + Bactrim لالتهاب مسالك',
    metrics: {'INR': '2.6', 'New Rx': 'TMP-SMX DS'},
    isCritical: true,
    prompt: 'ما الخطر وما البديل؟',
    options: ['نزف قاتل (↑↑INR) — غيّر المضاد لبديل آمن', 'لا تداخل', 'ارفع جرعة Warfarin'],
    correctIndex: 0,
    clinicalOutcome: 'TMP-SMX يثبط CYP2C9 ويرفع INR بشكل خطير ← استبدله بمضاد آمن وراقب INR.',
  ),
  _SimScenario(
    tag: 'ACEi Preg',
    title: 'Lisinopril لمريضة حامل بالأسبوع 16',
    metrics: {'Pregnant': 'Week 16', 'Rx': 'Lisinopril 10mg'},
    isCritical: true,
    prompt: 'ما القرار الصحيح؟',
    options: ['إيقافه فوراً واستبداله بـ Labetalol/Nifedipine', 'الاستمرار عليه', 'مضاعفة الجرعة'],
    correctIndex: 0,
    clinicalOutcome: 'ACEi/ARBs ماسخة للجنين وتسبب فشلاً كلوياً جنينياً.',
  ),
  _SimScenario(
    tag: 'Triple Whammy',
    title: 'Losartan + HCTZ + Diclofenac لمسن',
    metrics: {'eGFR': '42', 'Combo': 'ARB + Diuretic + NSAID'},
    isCritical: true,
    prompt: 'ما الخطر الكلوي؟',
    options: ['قصور كلوي حاد (Triple Whammy) — أوقف Diclofenac', 'آمن تماماً', 'يزيد eGFR'],
    correctIndex: 0,
    clinicalOutcome: 'أوقف NSAID الفموي واستبدله بـ Paracetamol أو جل موضعي.',
  ),
  _SimScenario(
    tag: 'Statin+Clari',
    title: 'Simvastatin 40mg + Clarithromycin',
    metrics: {'CYP3A4': 'تثبيط شديد', 'Risk': 'Rhabdomyolysis'},
    isCritical: true,
    prompt: 'ما التدخل الصحيح؟',
    options: ['إيقاف Simvastatin مؤقتاً أو استخدام Azithromycin', 'الاستمرار معاً', 'رفع Simvastatin لـ 80mg'],
    correctIndex: 0,
    clinicalOutcome: 'Clarithromycin يضاعف Simvastatin ويسبب انحلال العضلات.',
  ),
  _SimScenario(
    tag: 'Nitrate+PDE5',
    title: 'Nitroglycerin بعد ساعتين من Sildenafil',
    metrics: {'Interval': '2 hours', 'Risk': 'هبوط ضغط قاتل'},
    isCritical: true,
    prompt: 'هل يجوز إعطاء Nitroglycerin؟',
    options: ['ممنوع قطعياً خلال 24–48 ساعة!', 'نعم آمن', 'بنصف الجرعة فقط'],
    correctIndex: 0,
    clinicalOutcome: 'الجمع يسبب هبوط ضغط دموياً حاداً ومميتاً.',
  ),
  _SimScenario(
    tag: 'Metformin CKD',
    title: 'Metformin لمريض eGFR = 22',
    metrics: {'eGFR': '22 mL/min', 'Rx': 'Metformin 1g BID'},
    isCritical: true,
    prompt: 'ما الإجراء الإلزامي؟',
    options: ['إيقاف Metformin فوراً (خطر الحماض اللاكتيكي)', 'الاستمرار عليه', 'زيادة الجرعة'],
    correctIndex: 0,
    clinicalOutcome: 'Metformin ممنوع عند eGFR < 30 mL/min.',
  ),
  _SimScenario(
    tag: 'KCl IV Push',
    title: 'أمر دوائي: KCl 20 mEq IV Push',
    metrics: {'Route': 'IV Push (كارثة!)'},
    isCritical: true,
    prompt: 'ما تصرفك الفوري؟',
    options: ['رفض الحقن المباشر — تخفيف وتسريب بطيء فقط', 'حقنه خلال دقيقة', 'إعطاؤه عضلياً'],
    correctIndex: 0,
    clinicalOutcome: 'حقن KCl المباشر يسبب توقف قلب فورياً!',
  ),
  _SimScenario(
    tag: 'Serotonin',
    title: 'Sertraline + Linezolid لمريض التهاب رئوي',
    metrics: {'Combo': 'SSRI + Linezolid (MAOI)'},
    isCritical: true,
    prompt: 'ما المضاعفة الخطيرة؟',
    options: ['متلازمة السيروتونين (Serotonin Syndrome)', 'نقص سكر', 'انخفاض حرارة'],
    correctIndex: 0,
    clinicalOutcome: 'Linezolid يثبط MAO؛ استبدله بـ Vancomycin أو أوقف SSRI مع مراقبة.',
  ),
  _SimScenario(
    tag: 'Reye Child',
    title: 'Aspirin لطفل 7 سنوات مصاب بالإنفلونزا',
    metrics: {'Age': '7y', 'Infection': 'Viral Flu'},
    isCritical: true,
    prompt: 'ما الخطر القاتل؟',
    options: ['متلازمة راي (Reye Syndrome) — استبدله بـ Paracetamol', 'آمن جداً', 'يعالج الفيروس'],
    correctIndex: 0,
    clinicalOutcome: 'Aspirin ممنوع تحت 18 سنة في العدوى الفيروسية.',
  ),
  _SimScenario(
    tag: 'Cirrhosis PCM',
    title: 'Paracetamol 4 g/day لمريض تشمع كبد',
    metrics: {'Liver': 'Child-Pugh C', 'Dose': '4 g/day'},
    isCritical: false,
    prompt: 'ما الحد الأقصى الآمن له؟',
    options: ['2 g/day كحد أقصى', '6 g/day', '4 g/day آمن'],
    correctIndex: 0,
    clinicalOutcome: 'الحد الأقصى للباراسيتامول في تشمع الكبد هو 2 جرام/يوم فقط.',
  ),
  _SimScenario(
    tag: 'Levothyroxine',
    title: 'تناول Levothyroxine مع حبوب الحديد والكالسيوم',
    metrics: {'TSH': 'لا ينخفض رغم الجرعة'},
    isCritical: false,
    prompt: 'ما النصيحة الذهبية للمريض؟',
    options: ['فصلهما بـ 4 ساعات وتناول Levothyroxine على معدة فارغة', 'زيادة الحديد', 'أخذهما معاً بعد الأكل'],
    correctIndex: 0,
    clinicalOutcome: 'الحديد والكالسيوم يمنعان امتصاص Levothyroxine ← افصلهما 4 ساعات.',
  ),
  _SimScenario(
    tag: 'Alendronate',
    title: 'وصفة Alendronate 70mg لهشاشة العظام',
    metrics: {'Risk': 'قرحة المريء'},
    isCritical: false,
    prompt: 'كيف يُؤخذ بشكل آمن؟',
    options: ['مع كوب ماء كامل والبقاء واقفاً 30 دقيقة', 'قبل النوم مباشرة', 'مع كوب حليب'],
    correctIndex: 0,
    clinicalOutcome: 'الاستلقاء بعد Alendronate يسبب التهاباً وقرحة شديدة في المريء.',
  ),
  _SimScenario(
    tag: 'Ceftriaxone NB',
    title: 'Ceftriaxone لحديث ولادة عمره 10 أيام مع يرقان',
    metrics: {'Age': '10 days', 'Bilirubin': 'مرتفع'},
    isCritical: true,
    prompt: 'ما البديل الآمن؟',
    options: ['Cefotaxime (لأن Ceftriaxone يسبب Kernicterus)', 'الاستمرار على Ceftriaxone', 'Doxycycline'],
    correctIndex: 0,
    clinicalOutcome: 'Ceftriaxone ممنوع في حديثي الولادة < 28 يوماً ← استخدم Cefotaxime.',
  ),
  _SimScenario(
    tag: 'Insulin U',
    title: 'وصفة مكتوب فيها: Insulin 10U',
    metrics: {'Error': 'اختصار U'},
    isCritical: true,
    prompt: 'لماذا يُمنع اختصار U في قائمة ISMP؟',
    options: ['قد يُقرأ 100 ويسبب هبوط سكر قاتلاً', 'لأنه غير أنيق', 'لا مشكلة'],
    correctIndex: 0,
    clinicalOutcome: 'يجب كتابة كلمة Units كاملة دائماً لمنع خطأ الجرعة العشرية.',
  ),
];

// 15 Live Antibiotics Simulations
const List<_SimScenario> _antibioticsSimulations = [
  _SimScenario(
    tag: 'CAP Inpatient',
    title: 'التهاب رئوي مكتسب من المجتمع — منوّم',
    metrics: {'Setting': 'Non-ICU Ward', 'Need': 'Strep + Atypicals'},
    isCritical: false,
    prompt: 'ما البروتوكول التجريبي الذهبي؟',
    options: ['Ceftriaxone IV + Azithromycin', 'Vancomycin وحده', 'Metronidazole وحده'],
    correctIndex: 0,
    clinicalOutcome: 'Ceftriaxone + Azithromycin (أو Levofloxacin) يغطي المسببات النمطية وغير النمطية.',
  ),
  _SimScenario(
    tag: 'Meningitis >50',
    title: 'التهاب سحايا جرثومي لمريض عمره 64 عاماً',
    metrics: {'Age': '64y', 'Risk': 'Listeria + Strep'},
    isCritical: true,
    prompt: 'ما الإضافة الإلزامية لـ Vancomycin + Ceftriaxone؟',
    options: ['Ampicillin + Dexamethasone', 'Azithromycin', 'Nitrofurantoin'],
    correctIndex: 0,
    clinicalOutcome: 'Ampicillin إلزامي فوق 50 عاماً لتغطية Listeria monocytogenes.',
  ),
  _SimScenario(
    tag: 'MRSA Lung',
    title: 'التهاب رئوي بـ MRSA في العناية المركزة',
    metrics: {'Pathogen': 'MRSA', 'Site': 'Lung (VAP)'},
    isCritical: true,
    prompt: 'أي مضاد يُمنع استخدامه هنا؟',
    options: ['Daptomycin (يُعطّل بـ Surfactant)', 'Vancomycin', 'Linezolid'],
    correctIndex: 0,
    clinicalOutcome: 'Daptomycin ممنوع في الرئة ← استخدم Vancomycin أو Linezolid.',
  ),
  _SimScenario(
    tag: 'MSSA Blood',
    title: 'مزرعة دم إيجابية لـ MSSA (حساس للميثيسيلين)',
    metrics: {'Pathogen': 'MSSA Bacteremia'},
    isCritical: true,
    prompt: 'ما المضاد الأفضل لإنقاذ الحياة؟',
    options: ['التحويل فوراً إلى Cefazolin (أو Nafcillin)', 'الاستمرار على Vancomycin', 'Azithromycin'],
    correctIndex: 0,
    clinicalOutcome: 'Cefazolin أسرع قتلاً وأقل وفيات بكثير من Vancomycin في MSSA.',
  ),
  _SimScenario(
    tag: 'C. difficile',
    title: 'إسهال مائي شديد بعد Clindamycin',
    metrics: {'PCR': 'C. diff (+)', 'WBC': '19,000'},
    isCritical: true,
    prompt: 'ما الخط الأول المعتمد عالمياً؟',
    options: ['Oral Vancomycin 125mg QID (أو Fidaxomicin)', 'IV Vancomycin', 'Ceftriaxone'],
    correctIndex: 0,
    clinicalOutcome: 'يجب إعطاء Vancomycin فموياً ليصل لتجويف الأمعاء (الوريدي غير فعّال!).',
  ),
  _SimScenario(
    tag: 'Double Anaer',
    title: 'Tazocin + Metronidazole لالتهاب زائدة',
    metrics: {'Rx': 'Tazocin + Metronidazole'},
    isCritical: false,
    prompt: 'ما الخطأ في هذه الوصفة؟',
    options: ['ازدواج تغطية اللاهوائيات — أوقف Metronidazole', 'لا تغطية للـ Gram-', 'آمن ومثالي'],
    correctIndex: 0,
    clinicalOutcome: 'Tazocin يغطي اللاهوائيات بالكامل ولا حاجة لإضافة Metronidazole.',
  ),
  _SimScenario(
    tag: 'Pyelonephritis',
    title: 'التهاب حويضة وكلية حاد بحمى 39.2',
    metrics: {'Site': 'Kidney Parenchyma', 'Temp': '39.2 °C'},
    isCritical: true,
    prompt: 'أي مضاد لا يصلح هنا؟',
    options: ['Nitrofurantoin (لا يصل لأنسجة الكلية)', 'Ceftriaxone IV', 'Ciprofloxacin'],
    correctIndex: 0,
    clinicalOutcome: 'Nitrofurantoin للمثانة البسيطة فقط؛ عالج Pyelonephritis بـ Ceftriaxone أو Ciprofloxacin.',
  ),
  _SimScenario(
    tag: 'ESBL UTI',
    title: 'عدوى بولية شديدة ببكتيريا ESBL+',
    metrics: {'Resistance': 'ESBL Producing E. coli'},
    isCritical: true,
    prompt: 'ما الخط الذهبي الأول؟',
    options: ['Meropenem / Ertapenem (Carbapenems)', 'Ceftriaxone', 'Amoxicillin'],
    correctIndex: 0,
    clinicalOutcome: 'الكاربابينيمات هي الخيار الأول المثبت لعدوى ESBL الشديدة.',
  ),
  _SimScenario(
    tag: 'Pseudo Oral',
    title: 'التهاب ببكتيريا Pseudomonas وتحتاج علاجاً فموياً',
    metrics: {'Pathogen': 'Pseudomonas aeruginosa', 'Route': 'PO'},
    isCritical: false,
    prompt: 'ما المضاد الفموي الوحيد الفعّال؟',
    options: ['Ciprofloxacin / Levofloxacin', 'Augmentin', 'Cephalexin'],
    correctIndex: 0,
    clinicalOutcome: 'Ciprofloxacin و Levofloxacin هما الخياران الفمويان الوحيدان ضد Pseudomonas.',
  ),
  _SimScenario(
    tag: 'PCN Anaphy',
    title: 'عدوى Gram- شديدة مع حساسية بنسلين صاعقة',
    metrics: {'Allergy': 'Penicillin Anaphylaxis'},
    isCritical: true,
    prompt: 'أي بيتا-لاكتام آمن 100% هنا؟',
    options: ['Aztreonam', 'Tazocin', 'Ampicillin'],
    correctIndex: 0,
    clinicalOutcome: 'Aztreonam لا يتفاعل تصالبياً مع البنسلين ويغطي Gram- و Pseudomonas.',
  ),
  _SimScenario(
    tag: 'Ertapenem Gap',
    title: 'مريض ICU يشتبه بإصابته بـ Pseudomonas',
    metrics: {'Suspected': 'Pseudomonas'},
    isCritical: true,
    prompt: 'هل يكفي Ertapenem؟',
    options: ['لا! Ertapenem لا يغطي Pseudomonas — اختر Meropenem/Cefepime', 'نعم يغطيها بقوة', 'أضف Amoxicillin'],
    correctIndex: 0,
    clinicalOutcome: 'Ertapenem هو الكاربابينيم الوحيد الذي لا يغطي Pseudomonas.',
  ),
  _SimScenario(
    tag: 'MRSA Abscess',
    title: 'خراج جلدي قيحي مكتسب من المجتمع',
    metrics: {'Site': 'Purulent Skin Abscess'},
    isCritical: false,
    prompt: 'ما العلاج الفموي بعد التصريف (I&D)؟',
    options: ['Doxycycline أو TMP-SMX', 'Cephalexin وحده', 'Amoxicillin'],
    correctIndex: 0,
    clinicalOutcome: 'الخراج القيحي يُرجّح CA-MRSA ويُعالج بـ I&D + Doxycycline أو TMP-SMX.',
  ),
  _SimScenario(
    tag: 'Red Man Syn',
    title: 'احمرار وحكة شديدة أثناء تسريب Vancomycin',
    metrics: {'Infusion': 'سريع (20 دقيقة)'},
    isCritical: false,
    prompt: 'ما التدبير الصحيح؟',
    options: ['إبطاء التسريب ≥ 60 دقيقة + مضاد هيستامين', 'منع Vancomycin للأبد', 'زيادة سرعة التسريب'],
    correctIndex: 0,
    clinicalOutcome: 'Red Man Syndrome ليست حساسية حقيقية وتُحل بإبطاء التسريب.',
  ),
  _SimScenario(
    tag: 'Moxi UTI',
    title: 'اقتراح Moxifloxacin لالتهاب مسالك بولية',
    metrics: {'Drug': 'Moxifloxacin', 'Site': 'UTI'},
    isCritical: false,
    prompt: 'لماذا لا يُستخدم Moxifloxacin في المسالك؟',
    options: ['لأنه لا يُفرز في البول بتركيز كافٍ', 'لأنه يسبب فشل كبدي دائماً', 'لأنه وريدي فقط'],
    correctIndex: 0,
    clinicalOutcome: 'Moxifloxacin ممتاز للرئة لكنه لا يصل للبول — استخدم Ciprofloxacin/Levofloxacin.',
  ),
  _SimScenario(
    tag: 'HAP/VAP',
    title: 'التهاب رئوي مكتسب من المستشفى بعد 5 أيام',
    metrics: {'Setting': 'HAP/VAP', 'Need': 'MRSA + Pseudomonas'},
    isCritical: true,
    prompt: 'ما التغطية التجريبية الإلزامية؟',
    options: ['Vancomycin + (Cefepime أو Tazocin أو Meropenem)', 'Amoxicillin وحده', 'Azithromycin وحده'],
    correctIndex: 0,
    clinicalOutcome: 'يجب تغطية MRSA + Pseudomonas تجريبياً في HAP/VAP ثم تضييق الطيف بعد المزرعة.',
  ),
];
