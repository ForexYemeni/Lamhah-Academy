import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

/// User-scoped in-memory Stale-While-Revalidate (SWR) cache for Lamhah Academy.
///
/// Safety guarantees:
/// - Every cache entry is strictly namespaced by `userId` (`uid ?? 'guest'`).
/// - Automatically clears ALL entries on auth sign-out or user switch so one
///   user can never see another user's cached data.
/// - Supports instant SWR reads (0ms UI render) while fresh data loads in the
///   background.
class LamhahPerfCache {
  LamhahPerfCache._();

  static final LamhahPerfCache instance = LamhahPerfCache._();

  final Map<String, _CacheEntry> _store = {};
  String? _boundUid;
  StreamSubscription<AuthState>? _authSub;

  /// Ensures the cache is bound to the current auth session and auto-clears on
  /// sign-out or user change. Safe to call repeatedly.
  void ensureAuthBound(SupabaseClient client) {
    final currentUid = client.auth.currentUser?.id;
    if (_boundUid != null && _boundUid != currentUid) {
      _store.clear();
    }
    _boundUid = currentUid;

    _authSub ??= client.auth.onAuthStateChange.listen((state) {
      final nextUid = state.session?.user.id;
      if (state.event == AuthChangeEvent.signedOut || nextUid != _boundUid) {
        _store.clear();
        _boundUid = nextUid;
      }
    });
  }

  String _scopedKey(String key, String? uid) => '${uid ?? 'guest'}::$key';

  /// Returns cached data if present and within [maxAge] (default 10 minutes for
  /// SWR instant render). Returns `null` if missing or expired.
  T? get<T>(
    String key, {
    String? uid,
    Duration maxAge = const Duration(minutes: 10),
  }) {
    final entry = _store[_scopedKey(key, uid)];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.storedAt) > maxAge) {
      _store.remove(_scopedKey(key, uid));
      return null;
    }
    final v = entry.value;
    if (v is T) return v;
    return null;
  }

  void set(String key, dynamic value, {String? uid}) {
    _store[_scopedKey(key, uid)] = _CacheEntry(value, DateTime.now());
  }

  void invalidate(String key, {String? uid}) {
    _store.remove(_scopedKey(key, uid));
  }

  void invalidatePrefix(String prefix, {String? uid}) {
    final scoped = _scopedKey(prefix, uid);
    _store.removeWhere((k, _) => k.startsWith(scoped));
  }

  void clearAll() {
    _store.clear();
  }
}

class _CacheEntry {
  final dynamic value;
  final DateTime storedAt;
  const _CacheEntry(this.value, this.storedAt);
}
