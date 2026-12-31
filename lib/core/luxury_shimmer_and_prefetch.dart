import 'dart:async';
import 'package:flutter/material.dart';
import 'app_core.dart';
import 'perf_cache.dart';

/// Smart silent background prefetcher for Lamhah Academy.
///
/// Runs once per session (after a short 1.2s delay so it never competes with
/// the initial dashboard paint) and warms [LamhahPerfCache] with core student
/// datasets (courses, diplomas, library, payment methods, interactive courses)
/// so the very first tap on any section opens in 0ms.
class LamhahSmartPrefetcher {
  LamhahSmartPrefetcher._();

  static final LamhahSmartPrefetcher instance = LamhahSmartPrefetcher._();

  bool _started = false;

  void schedulePrefetch() {
    if (_started) return;
    _started = true;
    Future<void>.delayed(const Duration(milliseconds: 1200), _runPrefetch);
  }

  Future<void> _runPrefetch() async {
    final uid = supabase.auth.currentUser?.id;
    await Future.wait<void>([
      _prefetchTable(
        cacheKey: 'courses_list_v1',
        uid: uid,
        loader: () => supabase
            .from('courses')
            .select('id, title, short_description, level, price, currency, is_free, cover_path, category_id, status, created_at')
            .eq('status', 'published')
            .order('created_at', ascending: false)
            .limit(40),
      ),
      _prefetchTable(
        cacheKey: 'career_tracks_v1',
        uid: uid,
        loader: () => supabase
            .from('career_tracks')
            .select()
            .eq('is_published', true)
            .order('sort_order', ascending: true),
      ),
      _prefetchTable(
        cacheKey: 'library_items_v1',
        uid: uid,
        loader: () => supabase
            .from('library_items')
            .select()
            .order('created_at', ascending: false)
            .limit(40),
      ),
      _prefetchTable(
        cacheKey: 'ic_payment_methods_v1',
        uid: uid,
        loader: () => supabase
            .from('payment_methods')
            .select()
            .eq('is_active', true)
            .order('created_at', ascending: true),
      ),
      _prefetchTable(
        cacheKey: 'interactive_courses_list_v1',
        uid: uid,
        loader: () => supabase
            .from('interactive_courses')
            .select('id, slug, title, subtitle, category, is_paid, price_usd, pass_percentage, retake_fee_yer, is_published')
            .eq('is_published', true)
            .order('created_at', ascending: true),
      ),
    ]);
  }

  Future<void> _prefetchTable({
    required String cacheKey,
    required String? uid,
    required Future<dynamic> Function() loader,
  }) async {
    try {
      // Skip if already warm in cache
      final existing = LamhahPerfCache.instance.get<List>(cacheKey, uid: uid);
      if (existing != null && existing.isNotEmpty) return;
      final rows = await loader();
      if (rows is List && rows.isNotEmpty) {
        LamhahPerfCache.instance.set(cacheKey, rows, uid: uid);
      }
    } catch (_) {
      // Silent best-effort prefetch — never surfaces errors to UI
    }
  }
}

/// Luxury animated Shimmer Skeleton widget for first-visit loading states
/// (replaces blank white CircularProgressIndicator screens).
class LuxuryShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final BorderRadius borderRadius;

  const LuxuryShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
  });

  @override
  State<LuxuryShimmerBox> createState() => _LuxuryShimmerBoxState();
}

class _LuxuryShimmerBoxState extends State<LuxuryShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final slide = (_ctrl.value * 2.4) - 1.2;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(slide - 0.8, -0.2),
              end: Alignment(slide + 0.8, 0.2),
              colors: const [
                Color(0xFFE8ECF4),
                Color(0xFFF6F8FC),
                Color(0xFFE8ECF4),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Luxury page skeleton with hero banner + 3 structured shimmer cards.
class LuxuryPageSkeleton extends StatelessWidget {
  final int cardCount;
  const LuxuryPageSkeleton({super.key, this.cardCount = 4});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const LuxuryShimmerBox(
          height: 120,
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        const SizedBox(height: 16),
        ...List.generate(
          cardCount,
          (_) => Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE6EBF3)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LuxuryShimmerBox(
                      width: 48,
                      height: 48,
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LuxuryShimmerBox(height: 15, width: 180),
                          SizedBox(height: 8),
                          LuxuryShimmerBox(height: 11, width: 120),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14),
                LuxuryShimmerBox(height: 12),
                SizedBox(height: 8),
                LuxuryShimmerBox(height: 12, width: 220),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
