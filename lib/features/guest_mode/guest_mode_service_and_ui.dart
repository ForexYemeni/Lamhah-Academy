import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Manages Guest Browsing Mode, 100% unique visitor tracking,
/// 12-hour luxury account creation nudge, and Admin live ON/OFF control.
class GuestModeService {
  GuestModeService._();
  static final GuestModeService instance = GuestModeService._();

  static const _kVisitorIdKey = 'lamhah_unique_visitor_id_v1';
  static const _kLastNudgeKey = 'lamhah_guest_last_nudge_ms_v1';

  bool _enabled = true;
  int _nudgeIntervalHours = 12;
  DateTime? _lastConfigFetch;

  bool get isGuest => Supabase.instance.client.auth.currentUser == null;
  bool get isEnabled => _enabled;
  int get nudgeIntervalHours => _nudgeIntervalHours;

  Future<bool> fetchConfig({bool force = false}) async {
    if (!force &&
        _lastConfigFetch != null &&
        DateTime.now().difference(_lastConfigFetch!) <
            const Duration(seconds: 60)) {
      return _enabled;
    }
    try {
      final row = await Supabase.instance.client
          .from('platform_settings')
          .select('guest_browse_enabled, guest_nudge_interval_hours')
          .eq('id', 1)
          .maybeSingle();
      if (row != null) {
        _enabled = row['guest_browse_enabled'] != false;
        final h = int.tryParse('${row['guest_nudge_interval_hours'] ?? 12}');
        if (h != null && h >= 1 && h <= 168) {
          _nudgeIntervalHours = h;
        }
      }
      _lastConfigFetch = DateTime.now();
    } catch (_) {}
    return _enabled;
  }

  Future<String> getOrCreateVisitorId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_kVisitorIdKey);
    if (id == null || id.length < 8) {
      final rnd = Random.secure();
      final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
      id = 'v_${DateTime.now().millisecondsSinceEpoch}_${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
      await prefs.setString(_kVisitorIdKey, id);
    }
    return id;
  }

  /// Records a 100% unique visitor in Supabase (deduplicated by visitor_id).
  Future<void> trackUniqueVisit() async {
    try {
      final id = await getOrCreateVisitorId();
      await Supabase.instance.client.rpc('record_guest_visit', params: {
        'p_visitor_id': id,
        'p_platform': kIsWeb ? 'web' : 'android_lite',
      });
    } catch (_) {}
  }

  /// Marks this visitor as converted to a registered account once they log in.
  Future<void> markConvertedIfNeeded() async {
    if (Supabase.instance.client.auth.currentUser == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_kVisitorIdKey);
      if (id == null || id.isEmpty) return;
      await Supabase.instance.client.rpc('mark_guest_converted', params: {
        'p_visitor_id': id,
      });
    } catch (_) {}
  }

  /// Shows the luxury account creation advice dialog at most once every
  /// [nudgeIntervalHours] (default 12 hours) for guests, with a Skip button.
  Future<void> maybeShowLuxuryNudge(
    BuildContext context, {
    required VoidCallback onOpenAuth,
  }) async {
    if (!isGuest) return;
    await fetchConfig();
    if (!_enabled || !context.mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final lastMs = prefs.getInt(_kLastNudgeKey) ?? 0;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final intervalMs = _nudgeIntervalHours * 3600 * 1000;
    if (lastMs > 0 && (nowMs - lastMs) < intervalMs) {
      return;
    }
    await prefs.setInt(_kLastNudgeKey, nowMs);
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0A1931), Color(0xFF132F5C), Color(0xFF1A437A)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFFD4AF37),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFD4AF37).withValues(alpha: 0.16),
                    border: Border.all(
                      color: const Color(0xFFD4AF37).withValues(alpha: 0.7),
                    ),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: Color(0xFFFDE68A),
                    size: 36,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'اصنع تجربتك الملكية في أكاديمية لمحة',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'إنشاء حسابك المجاني يستغرق ثوانٍ معدودة ويمنحك مزايا حصرية:',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                _benefitRow(Icons.verified_rounded,
                    'إصدار شهاداتك الملكية المعتمدة باسمك الكامل'),
                const SizedBox(height: 8),
                _benefitRow(Icons.bookmark_added_rounded,
                    'حفظ تقدّمك في جميع الدورات والمحاكيات تلقائياً'),
                const SizedBox(height: 8),
                _benefitRow(Icons.question_answer_rounded,
                    'إرسال أسئلتك للمدربين واستلام إشعارات الإجابة فوراً'),
                const SizedBox(height: 20),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      onOpenAuth();
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Ink(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFF6D365),
                            Color(0xFFD4AF37),
                            Color(0xFFB8860B),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Text(
                          'إنشاء حساب مجاني الآن',
                          style: TextStyle(
                            color: Color(0xFF0A1931),
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'تخطي والمتابعة كزائر',
                    style: TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _benefitRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFFFDE68A), size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.8,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

/// Admin page to toggle Guest Mode ON/OFF live and inspect 100% real unique visitors.
class AdminGuestControlAndStatsPage extends StatefulWidget {
  const AdminGuestControlAndStatsPage({super.key});

  @override
  State<AdminGuestControlAndStatsPage> createState() =>
      _AdminGuestControlAndStatsPageState();
}

class _AdminGuestControlAndStatsPageState
    extends State<AdminGuestControlAndStatsPage> {
  bool _loading = true;
  bool _saving = false;
  bool _guestEnabled = true;
  int _nudgeHours = 12;
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      await GuestModeService.instance.fetchConfig(force: true);
      final statsRes =
          await Supabase.instance.client.rpc('get_guest_visitor_stats');
      if (mounted) {
        setState(() {
          _guestEnabled = GuestModeService.instance.isEnabled;
          _nudgeHours = GuestModeService.instance.nudgeIntervalHours;
          if (statsRes is Map) {
            _stats = Map<String, dynamic>.from(statsRes);
          }
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSettings({bool? enabled, int? hours}) async {
    final nextEnabled = enabled ?? _guestEnabled;
    final nextHours = hours ?? _nudgeHours;
    setState(() {
      _saving = true;
      _guestEnabled = nextEnabled;
      _nudgeHours = nextHours;
    });
    try {
      await Supabase.instance.client.from('platform_settings').update({
        'guest_browse_enabled': nextEnabled,
        'guest_nudge_interval_hours': nextHours,
      }).eq('id', 1);
      await GuestModeService.instance.fetchConfig(force: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF047857),
            content: Text(
              nextEnabled
                  ? 'تم تشغيل نظام التصفح كزائر بنجاح (التنبيه كل $nextHours ساعة)'
                  : 'تم إيقاف نظام التصفح كزائر — تسجيل الدخول إلزامي الآن للجميع',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حفظ الإعدادات: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = int.tryParse('${_stats['total_unique_visitors'] ?? 0}') ?? 0;
    final active24h = int.tryParse('${_stats['active_last_24h'] ?? 0}') ?? 0;
    final active7d = int.tryParse('${_stats['active_last_7d'] ?? 0}') ?? 0;
    final converted = int.tryParse('${_stats['converted_users'] ?? 0}') ?? 0;
    final totalVisits = int.tryParse('${_stats['total_visits'] ?? 0}') ?? 0;
    final convRate =
        total > 0 ? ((converted / total) * 100).toStringAsFixed(1) : '0.0';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        appBar: AppBar(
          title: const Text(
            'نظام الزوار والإحصائيات الحقيقية',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          backgroundColor: const Color(0xFF0F2544),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load,
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0F2544), Color(0xFF1D4E89)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFD4AF37).withValues(alpha: 0.6),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'التصفح الحر كزائر (بدون تسجيل دخول)',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'عند التشغيل: يتصفح الزوار الأكاديمية بحرية، ويُطلب إنشاء حساب فقط عند الدفع أو الإجراءات الخاصة.',
                                      style: TextStyle(
                                        color: Color(0xFFCBD5E1),
                                        fontSize: 12.5,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _guestEnabled,
                                activeThumbColor: const Color(0xFFD4AF37),
                                onChanged: _saving
                                    ? null
                                    : (v) => _saveSettings(enabled: v),
                              ),
                            ],
                          ),
                          const Divider(color: Colors.white24, height: 24),
                          const Text(
                            'مدة تكرار نصيحة إنشاء الحساب الفاخرة للزائر:',
                            style: TextStyle(
                              color: Color(0xFFFDE68A),
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [6, 12, 24, 48].map((h) {
                              final selected = _nudgeHours == h;
                              return ChoiceChip(
                                label: Text('كل $h ساعة'),
                                selected: selected,
                                selectedColor: const Color(0xFFD4AF37),
                                labelStyle: TextStyle(
                                  color: selected
                                      ? const Color(0xFF0F2544)
                                      : Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.12),
                                onSelected: _saving
                                    ? null
                                    : (_) => _saveSettings(hours: h),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'إحصائيات الزوار الحقيقيين 100% (بدون تكرار Refresh)',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.45,
                      children: [
                        _statCard(
                          'إجمالي الزوار الفريدين',
                          '$total',
                          Icons.people_alt_rounded,
                          const Color(0xFF1D4ED8),
                        ),
                        _statCard(
                          'نشطون آخر 24 ساعة',
                          '$active24h',
                          Icons.bolt_rounded,
                          const Color(0xFF059669),
                        ),
                        _statCard(
                          'نشطون آخر 7 أيام',
                          '$active7d',
                          Icons.calendar_today_rounded,
                          const Color(0xFF0891B2),
                        ),
                        _statCard(
                          'تحوّلوا إلى حسابات ($convRate%)',
                          '$converted',
                          Icons.how_to_reg_rounded,
                          const Color(0xFFD97706),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.analytics_rounded,
                              color: Color(0xFF0F2544)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'إجمالي جلسات الزيارة المسجّلة: $totalVisits جلسة حقيقية',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 24),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}
