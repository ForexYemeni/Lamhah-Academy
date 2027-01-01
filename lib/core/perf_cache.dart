import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Unified, canonical cache keys shared across [LamhahSmartPrefetcher] and UI
/// pages so prefetched datasets always hit the exact same cache entries.
class LamhahCacheKeys {
  LamhahCacheKeys._();

  static const String dashboardBundle = 'dashboard_bundle';
  static const String coursesList = 'courses_list_v1';
  static const String careerTracks = 'career_tracks_v1';
  static const String libraryItems = 'library_items_v1';
  static const String paymentMethods = 'ic_payment_methods_v1';
  static const String interactiveCoursesList = 'interactive_courses_list_v1';

  static String coursesCatalog(bool myLibraryOnly) =>
      'courses_catalog_$myLibraryOnly';

  static String courseDetail(String courseId) =>
      'course_detail_v1_$courseId';

  static String lessonContent(String lessonId) =>
      'lesson_content_v1_$lessonId';
}

/// User-scoped hybrid (Memory + Persistent Disk/LocalStorage) Stale-While-Revalidate
/// (SWR) cache for Lamhah Academy.
///
/// Safety guarantees:
/// - Every cache entry is strictly namespaced by `userId` (`uid ?? 'guest'`).
/// - Automatically clears ALL memory & disk entries on auth sign-out or user
///   switch so one user can never see another user's cached data.
/// - Supports instant SWR reads (~0.01s UI render even across page refreshes or
///   app restarts) while fresh data loads silently in the background.
class LamhahPerfCache {
  LamhahPerfCache._();

  static final LamhahPerfCache instance = LamhahPerfCache._();

  static const String _diskPrefix = 'lamhah_swr_v1::';

  final Map<String, _CacheEntry> _store = {};
  SharedPreferences? _prefs;
  String? _boundUid;
  StreamSubscription<AuthState>? _authSub;

  /// Preloads SharedPreferences into memory at app startup so the very first
  /// dashboard/page render hits cache in < 5ms.
  Future<void> initPersistent() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
    } catch (_) {}
  }

  /// Ensures the cache is bound to the current auth session and auto-clears on
  /// sign-out or user change. Safe to call repeatedly.
  void ensureAuthBound(SupabaseClient client) {
    final currentUid = client.auth.currentUser?.id;
    if (_boundUid != null && _boundUid != currentUid) {
      clearAll();
    }
    _boundUid = currentUid;

    _authSub ??= client.auth.onAuthStateChange.listen((state) {
      final nextUid = state.session?.user.id;
      if (state.event == AuthChangeEvent.signedOut || nextUid != _boundUid) {
        clearAll();
        _boundUid = nextUid;
      }
    });
  }

  String _scopedKey(String key, String? uid) => '${uid ?? 'guest'}::$key';

  /// Returns cached data if present and within [maxAge] (default 30 minutes for
  /// SWR instant render). Checks memory first (0ms), then persistent disk cache.
  T? get<T>(
    String key, {
    String? uid,
    Duration maxAge = const Duration(minutes: 30),
  }) {
    final sk = _scopedKey(key, uid);
    final entry = _store[sk];
    if (entry != null) {
      if (DateTime.now().difference(entry.storedAt) <= maxAge) {
        final v = entry.value;
        if (v is T) return v;
      } else {
        _store.remove(sk);
      }
    }

    // Fallback to persistent LocalStorage / SharedPreferences for instant cold-start
    final prefs = _prefs;
    if (prefs != null) {
      final raw = prefs.getString('$_diskPrefix$sk');
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            final ts = decoded['t'] as int? ?? 0;
            final storedAt = DateTime.fromMillisecondsSinceEpoch(ts);
            if (DateTime.now().difference(storedAt) <= maxAge) {
              final data = decoded['v'];
              _store[sk] = _CacheEntry(data, storedAt);
              if (data is T) return data;
            } else {
              unawaited(prefs.remove('$_diskPrefix$sk'));
            }
          }
        } catch (_) {}
      }
    }
    return null;
  }

  /// Recursively normalizes Dart collections (especially [Set], which
  /// `jsonEncode` cannot serialize natively) into JSON-encodable primitives
  /// so disk persistence never fails silently.
  static dynamic normalizeForJson(dynamic value) {
    if (value == null || value is num || value is String || value is bool) {
      return value;
    }
    if (value is DateTime) {
      return value.toIso8601String();
    }
    if (value is Set) {
      return value.map(normalizeForJson).toList();
    }
    if (value is List) {
      return value.map(normalizeForJson).toList();
    }
    if (value is Map) {
      return value.map(
        (k, v) => MapEntry(k.toString(), normalizeForJson(v)),
      );
    }
    return value.toString();
  }

  void set(String key, dynamic value, {String? uid}) {
    final sk = _scopedKey(key, uid);
    final now = DateTime.now();
    _store[sk] = _CacheEntry(value, now);

    // Persist JSON-serializable payloads asynchronously (never blocks UI)
    final prefs = _prefs;
    if (prefs != null) {
      try {
        final encoded = jsonEncode({
          't': now.millisecondsSinceEpoch,
          'v': normalizeForJson(value),
        });
        if (encoded.length <= 250000) {
          unawaited(prefs.setString('$_diskPrefix$sk', encoded));
        }
      } catch (_) {}
    }
  }

  /// Clears only the in-memory store (leaving persistent disk cache intact).
  /// Used in automated tests to simulate a full browser refresh / cold restart.
  @visibleForTesting
  void clearMemoryOnlyForTest() {
    _store.clear();
  }

  void invalidate(String key, {String? uid}) {
    final sk = _scopedKey(key, uid);
    _store.remove(sk);
    final prefs = _prefs;
    if (prefs != null) {
      unawaited(prefs.remove('$_diskPrefix$sk'));
    }
  }

  void invalidatePrefix(String prefix, {String? uid}) {
    final scoped = _scopedKey(prefix, uid);
    _store.removeWhere((k, _) => k.startsWith(scoped));
    final prefs = _prefs;
    if (prefs != null) {
      for (final k in prefs.getKeys().toList()) {
        if (k.startsWith('$_diskPrefix$scoped')) {
          unawaited(prefs.remove(k));
        }
      }
    }
  }

  void clearAll() {
    _store.clear();
    final prefs = _prefs;
    if (prefs != null) {
      for (final k in prefs.getKeys().toList()) {
        if (k.startsWith(_diskPrefix)) {
          unawaited(prefs.remove(k));
        }
      }
    }
  }
}

class _CacheEntry {
  final dynamic value;
  final DateTime storedAt;
  const _CacheEntry(this.value, this.storedAt);
}
