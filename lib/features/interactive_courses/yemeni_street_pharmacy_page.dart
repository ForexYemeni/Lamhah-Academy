import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'built_in_course_content_registry.dart';
import 'interactive_exam_widget.dart';
import 'yemeni_street_pharmacy_data.dart';

/// Royal Emerald-Navy × 24K Gold Interactive Simulator:
/// «محاكي صيدلية الشارع اليمنية — Yemeni Street Pharmacy Simulator»
class YemeniStreetPharmacyPage extends StatefulWidget {
  final Map<String, dynamic> course;
  const YemeniStreetPharmacyPage({super.key, required this.course});

  @override
  State<YemeniStreetPharmacyPage> createState() =>
      _YemeniStreetPharmacyPageState();
}

class _YemeniStreetPharmacyPageState extends State<YemeniStreetPharmacyPage>
    with SingleTickerProviderStateMixin {
  static const Color _emeraldDark = Color(0xFF06201D);
  static const Color _navyDeep = Color(0xFF0A1D3D);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _goldLight = Color(0xFFF5D76E);
  static const Color _bg = Color(0xFFF4F6FA);

  late final TabController _tabs;
  bool _soundEnabled = true;

  // Live Shift HUD State
  int _caseIdx = 0;
  int _step = 0; // 0 = Triage Question, 1 = Dispense Drug, 2 = Debrief
  int? _pickedTriage;
  int? _pickedDispense;
  double _reputation = 4.6;
  int _safetyScore = 100;
  int _revenueYer = 0;
  int _patientsServed = 0;

  // Drug Shelf Search
  String _drugQuery = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _playFeedback({required bool positive}) {
    if (!_soundEnabled) return;
    SystemSound.play(SystemSoundType.click);
    if (positive) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  void _selectTriage(int idx, YemeniPharmacyCase c) {
    if (_step != 0) return;
    final ok = idx == c.correctTriageIdx;
    _playFeedback(positive: ok);
    setState(() {
      _pickedTriage = idx;
      if (ok) {
        _reputation = (_reputation + 0.1).clamp(1.0, 5.0);
      } else {
        _reputation = (_reputation - 0.2).clamp(1.0, 5.0);
        _safetyScore = (_safetyScore - 10).clamp(0, 100);
      }
      _step = 1;
    });
  }

  void _selectDispense(int idx, YemeniPharmacyCase c) {
    if (_step != 1) return;
    final ok = idx == c.correctDispenseIdx;
    _playFeedback(positive: ok);
    setState(() {
      _pickedDispense = idx;
      _patientsServed += 1;
      if (ok) {
        _revenueYer += c.revenueYer;
        _reputation = (_reputation + 0.15).clamp(1.0, 5.0);
      } else {
        _reputation = (_reputation - 0.4).clamp(1.0, 5.0);
        _safetyScore = (_safetyScore - 20).clamp(0, 100);
      }
      _step = 2;
    });
  }

  void _nextPatient() {
    _playFeedback(positive: true);
    setState(() {
      _caseIdx = (_caseIdx + 1) % yemeniPharmacyCases.length;
      _step = 0;
      _pickedTriage = null;
      _pickedDispense = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.course['title'] ?? 'محاكي صيدلية الشارع اليمنية')
        .toString();
    final mergedModules = BuiltInCourseContentRegistry.resolveList(
      widget.course['modules_json'],
      yemeniPharmacyModules,
    );
    final mergedExam = BuiltInCourseContentRegistry.resolveList(
      widget.course['exam_json'],
      yemeniPharmacyExam,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: _emeraldDark,
          foregroundColor: Colors.white,
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          actions: [
            IconButton(
              tooltip: _soundEnabled ? 'كتم التنبيهات الصوتية' : 'تفعيل الصوت',
              icon: Icon(
                _soundEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                color: _goldLight,
              ),
              onPressed: () => setState(() => _soundEnabled = !_soundEnabled),
            ),
          ],
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            indicatorColor: _goldLight,
            indicatorWeight: 3,
            labelColor: _goldLight,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: const [
              Tab(text: '🏪 الشيفت الحي'),
              Tab(text: '📚 المنهج الموسوعي'),
              Tab(text: '💊 رف الأدوية اليمني'),
              Tab(text: '🎓 الاختبار والشهادة'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            _buildLiveShiftTab(),
            _buildCurriculumTab(mergedModules),
            _buildDrugShelfTab(),
            InteractiveCourseExamTab(
              course: widget.course,
              examQuestions: mergedExam,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveShiftTab() {
    final c = yemeniPharmacyCases[_caseIdx];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Royal Live Shift HUD
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_emeraldDark, _navyDeep],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.75), width: 1.4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _hudMetric('⭐ السمعة', _reputation.toStringAsFixed(1)),
              _hudMetric('🛡️ السلامة', '$_safetyScore%'),
              _hudMetric('💰 الدخل', '$_revenueYer ر.ي'),
              _hudMetric('👥 المرضى', '$_patientsServed'),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Patient Arrival Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold.withOpacity(0.45)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: _emeraldDark,
                    child: const Icon(Icons.person_rounded, color: _goldLight),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.patientName,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: _navyDeep,
                          ),
                        ),
                        Text(
                          c.patientAgeGender,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _emeraldDark.withOpacity(0.09),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      c.specialty,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: _emeraldDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _gold.withOpacity(0.5)),
                ),
                child: Text(
                  '«${c.dialectQuote}»',
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    fontWeight: FontWeight.w700,
                    color: _navyDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Step 1: Smart Triage Question
        _buildStepHeader('الخطوة 1: الاستجواب الصيدلاني الذكي', _step >= 0),
        const SizedBox(height: 8),
        Text(
          c.triagePrompt,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14.5,
            color: _navyDeep,
          ),
        ),
        const SizedBox(height: 10),
        ...List.generate(c.triageOptions.length, (i) {
          final isPicked = _pickedTriage == i;
          final isCorrect = i == c.correctTriageIdx;
          Color borderColor = Colors.grey.shade300;
          Color bgColor = Colors.white;
          if (_step >= 1) {
            if (isCorrect) {
              borderColor = Colors.green;
              bgColor = Colors.green.withOpacity(0.08);
            } else if (isPicked) {
              borderColor = Colors.red;
              bgColor = Colors.red.withOpacity(0.08);
            }
          }
          return GestureDetector(
            onTap: () => _selectTriage(i, c),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: 1.4),
              ),
              child: Text(
                c.triageOptions[i],
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.5,
                ),
              ),
            ),
          );
        }),

        if (_step >= 1) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Text(
              '🔎 نتيجة الاستجواب: ${c.triageReveal}',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: _navyDeep,
                height: 1.5,
              ),
            ),
          ),

          // Step 2: Dispense from Yemeni Shelf
          _buildStepHeader('الخطوة 2: الصرف الآمن من رف الصيدلية', true),
          const SizedBox(height: 8),
          Text(
            c.dispensePrompt,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: _navyDeep,
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(c.dispenseOptions.length, (i) {
            final isPicked = _pickedDispense == i;
            final isCorrect = i == c.correctDispenseIdx;
            Color borderColor = Colors.grey.shade300;
            Color bgColor = Colors.white;
            if (_step >= 2) {
              if (isCorrect) {
                borderColor = Colors.green;
                bgColor = Colors.green.withOpacity(0.08);
              } else if (isPicked) {
                borderColor = Colors.red;
                bgColor = Colors.red.withOpacity(0.08);
              }
            }
            return GestureDetector(
              onTap: () => _selectDispense(i, c),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor, width: 1.4),
                ),
                child: Text(
                  c.dispenseOptions[i],
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
              ),
            );
          }),
        ],

        if (_step >= 2) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '💡 الخلاصة الصيدلانية والنصيحة للمريض:',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: _emeraldDark,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  c.counselingPearl,
                  style: const TextStyle(height: 1.6, fontSize: 13.5),
                ),
                const Divider(height: 20),
                Text(
                  '⚠️ ${c.redFlagWarning}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Colors.red.shade800,
                    height: 1.5,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _emeraldDark,
                foregroundColor: _goldLight,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: _gold),
                ),
              ),
              onPressed: _nextPatient,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text(
                'استقبال المريض التالي في الصيدلية',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCurriculumTab(List<Map<String, dynamic>> modules) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: modules.length,
      itemBuilder: (context, i) {
        final m = modules[i];
        final lessons =
            List<Map<String, dynamic>>.from((m['lessons'] as List?) ?? []);
        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: _gold.withOpacity(0.35)),
          ),
          child: ExpansionTile(
            initiallyExpanded: i == 0,
            title: Text(
              (m['title'] ?? '').toString(),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: _navyDeep,
                fontSize: 14.5,
              ),
            ),
            subtitle: Text(
              (m['summary'] ?? '').toString(),
              style: const TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            children: lessons.map((l) {
              return Container(
                width: double.infinity,
                margin:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (l['title'] ?? '').toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _emeraldDark,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      (l['content'] ?? '').toString(),
                      style: const TextStyle(
                        height: 1.7,
                        fontSize: 13.5,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildDrugShelfTab() {
    final q = _drugQuery.trim().toLowerCase();
    final filtered = yemeniDrugShelf.where((d) {
      if (q.isEmpty) return true;
      return d.scientificName.toLowerCase().contains(q) ||
          d.yemeniTradeNames.toLowerCase().contains(q) ||
          d.category.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _drugQuery = v),
            decoration: InputDecoration(
              hintText: 'ابحث بالاسم العلمي أو التجاري في السوق اليمني...',
              prefixIcon: const Icon(Icons.search_rounded, color: _emeraldDark),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: _gold.withOpacity(0.5)),
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length,
            itemBuilder: (context, i) {
              final d = filtered[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _gold.withOpacity(0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.scientificName,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: _navyDeep,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '🏷️ الأسماء التجارية: ${d.yemeniTradeNames}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _emeraldDark,
                      ),
                    ),
                    const Divider(height: 16),
                    Text('💊 الجرعة: ${d.dosing}',
                        style: const TextStyle(height: 1.5, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text('🤰 الحمل: ${d.pregnancySafety}',
                        style: const TextStyle(height: 1.5, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text(
                      '⚠️ تحذير: ${d.redFlags}',
                      style: TextStyle(
                        height: 1.5,
                        fontSize: 13,
                        color: Colors.red.shade800,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '💰 البديل الأوفر: ${d.localAlternative}',
                      style: const TextStyle(
                        height: 1.5,
                        fontSize: 13,
                        color: Colors.teal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _hudMetric(String label, String val) {
    return Column(
      children: [
        Text(
          val,
          style: const TextStyle(
            color: _goldLight,
            fontWeight: FontWeight.w900,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildStepHeader(String text, bool active) {
    return Row(
      children: [
        Icon(
          Icons.verified_rounded,
          color: active ? _emeraldDark : Colors.grey,
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 14,
            color: active ? _emeraldDark : Colors.grey,
          ),
        ),
      ],
    );
  }
}
