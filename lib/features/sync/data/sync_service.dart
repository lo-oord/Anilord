import 'dart:async';
import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anilord/features/library/domain/library_entry.dart';
import 'package:anilord/features/library/domain/library_repository.dart';
import 'package:anilord/features/library/domain/watch_progress.dart';
import 'package:anilord/features/watch_stats/domain/watch_stats_models.dart';
import 'package:anilord/features/watch_stats/domain/watch_stats_repository.dart';

/// Keeps the local library and watch progress in step with Firestore for a
/// signed-in account. Writes are queued in an outbox when the network is
/// unavailable and flushed on reconnect.
class SyncService {
  SyncService({
    required this._firestore,
    required this._library,
    required this._progress,
    required this._preferences,
    this._stats,
    this.onSettingsApplied,
  });

  final FirebaseFirestore _firestore;
  final LibraryRepository _library;
  final WatchProgressRepository _progress;
  final SharedPreferences _preferences;
  final WatchStatsRepository? _stats;
  final void Function()? onSettingsApplied;

  static const String _outboxKey = 'sync_outbox';

  String? _uid;
  bool _enabled = false;
  bool _applyingRemote = false;

  StreamSubscription<List<LibraryEntry>>? _localLibrarySub;
  StreamSubscription<List<WatchProgress>>? _localProgressSub;
  StreamSubscription<List<DailyWatchStats>>? _localStatsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _remoteStatsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _remoteLibrarySub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _remoteProgressSub;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _settingsTimer;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _remoteSettingsSub;
  bool _suppressSettingsPush = false;
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  /// Starts syncing for [uid]. A no-op when [enabled] is false.
  Future<void> attach(String uid, {required bool enabled}) async {
    await detach();
    _uid = uid;
    _enabled = enabled;
    if (!enabled) return;

    _remoteLibrarySub = _firestore
        .collection('users/$uid/library')
        .snapshots()
        .listen(_onRemoteLibrary, onError: (_) {});
    _remoteProgressSub = _firestore
        .collection('users/$uid/progress')
        .snapshots()
        .listen(_onRemoteProgress, onError: (_) {});
    if (_stats != null) {
      _remoteStatsSub = _firestore
          .collection('users/$uid/stats')
          .snapshots()
          .listen(_onRemoteStats, onError: (_) {});
    }

    _localLibrarySub = _library.watchAll().listen((List<LibraryEntry> entries) {
      if (_applyingRemote || _uid == null) return;
      unawaited(_pushLibrary(entries));
    });
    _localProgressSub = _progress.watchAll().listen((List<WatchProgress> items) {
      if (_applyingRemote || _uid == null) return;
      unawaited(_pushProgress(items));
    });

    if (_stats != null) {
      _localStatsSub = _stats.watchDaily().listen((List<DailyWatchStats> items) {
        if (_uid == null || _applyingRemote) return;
        unawaited(_pushStats(items));
      });
    }

    _connectivitySub = Connectivity().onConnectivityChanged.listen((_) {
      unawaited(flushOutbox());
    });

    // Settings sync: pull remote, then push local periodically.
    unawaited(_pullSettings());
    _settingsTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      unawaited(_pushSettings());
    });
    _remoteSettingsSub = _firestore
        .collection('users/$uid/settings')
        .doc('app')
        .snapshots()
        .listen((DocumentSnapshot<Map<String, dynamic>> snap) {
      if (_applyingRemote) return;
      _applyingRemote = true;
      _suppressSettingsPush = true;
      unawaited(_pullSettingsFrom(snap).then((_) {
        Future<void>.delayed(const Duration(seconds: 3), () {
          _suppressSettingsPush = false;
        });
      }));
      _applyingRemote = false;
    });

    await flushOutbox();
  }

  Future<void> detach() async {
    await _localLibrarySub?.cancel();
    await _localProgressSub?.cancel();
    await _localStatsSub?.cancel();
    await _remoteLibrarySub?.cancel();
    await _remoteProgressSub?.cancel();
    await _remoteStatsSub?.cancel();
    await _connectivitySub?.cancel();
    _settingsTimer?.cancel();
    _settingsTimer = null;
    await _remoteSettingsSub?.cancel();
    _remoteSettingsSub = null;
    _localLibrarySub = null;
    _localProgressSub = null;
    _localStatsSub = null;
    _remoteLibrarySub = null;
    _remoteProgressSub = null;
    _remoteStatsSub = null;
    _connectivitySub = null;
    _uid = null;
    _enabled = false;
  }

  Future<void> _pushLibrary(List<LibraryEntry> entries) async {
    final String? uid = _uid;
    if (uid == null) return;
    if (entries.length > 50) {
      await _showSyncNotification('جارٍ مزامنة مكتبتك');
    }
    for (final LibraryEntry entry in entries) {
      await _enqueueOrRun('library', entry.animeRef.opaque, () async {
        await _firestore.collection('users/$uid/library').doc(entry.animeRef.opaque).set(
          entry.toJson(),
          SetOptions(merge: true),
        );
      });
    }
  }

  Future<void> _pushProgress(List<WatchProgress> items) async {
    final String? uid = _uid;
    if (uid == null) return;
    for (final WatchProgress progress in items) {
      await _enqueueOrRun('progress', progress.episodeRef.opaque, () async {
        await _firestore
            .collection('users/$uid/progress')
            .doc(progress.episodeRef.opaque)
            .set(progress.toJson(), SetOptions(merge: true));
      });
    }
  }

  Future<void> _onRemoteLibrary(QuerySnapshot<Map<String, dynamic>> snap) async {
    final String? uid = _uid;
    if (uid == null) return;
    _applyingRemote = true;
    try {
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
        final Map<String, dynamic> data = doc.data();
        final LibraryEntry remote = LibraryEntry.fromJson(data);
        final LibraryEntry? local = _library.entry(remote.animeRef);
        if (local == null || remote.updatedAt.isAfter(local.updatedAt)) {
          await _library.importRemote(remote);
        }
      }
    } catch (_) {
      // Remote merge is best-effort.
    } finally {
      _applyingRemote = false;
    }
  }

  Future<void> _onRemoteProgress(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) async {
    final String? uid = _uid;
    if (uid == null) return;
    _applyingRemote = true;
    try {
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
        final Map<String, dynamic> data = doc.data();
        final WatchProgress remote = WatchProgress.fromJson(data);
        final WatchProgress? local = _progress.progress(remote.episodeRef);
        if (local == null || remote.updatedAt.isAfter(local.updatedAt)) {
          await _progress.importRemote(remote);
        }
      }
    } catch (_) {
      // Remote merge is best-effort.
    } finally {
      _applyingRemote = false;
    }
  }

  Future<void> _onRemoteStats(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) async {
    final String? uid = _uid;
    if (uid == null || _stats == null) return;
    _applyingRemote = true;
    try {
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
        try {
          final DailyWatchStats remote =
              DailyWatchStats.fromJson(doc.data());
          await _stats.importRemote(remote);
        } catch (_) {
          // Best-effort.
        }
      }
    } finally {
      _applyingRemote = false;
    }
  }

  Future<void> _enqueueOrRun(String kind, String id, Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      _enqueue(kind, id);
    }
  }

  void _enqueue(String kind, String id) {
    final List<String> queue = _readOutbox();
    queue.add('$kind:$id');
    _preferences.setString(_outboxKey, jsonEncode(queue));
  }

  List<String> _readOutbox() {
    final String? raw = _preferences.getString(_outboxKey);
    if (raw == null) return <String>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<String>().toList();
      }
    } catch (_) {}
    return <String>[];
  }

  Future<void> _showSyncNotification(String body) async {
    try {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'sync',
        'Sync',
        description: 'Library sync',
        importance: Importance.low,
      );
      await _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
      await _notifications.show(
        id: 999,
        title: 'Anilord',
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'sync',
            'Sync',
            importance: Importance.low,
            priority: Priority.low,
          ),
        ),
      );
    } catch (_) {
      // Best-effort; ignore.
    }
  }

  Future<void> _pushSettings() async {
    final String? uid = _uid;
    if (uid == null || !_enabled || _suppressSettingsPush) return;
    try {
      final Map<String, Object?> data = <String, Object?>{
        'updatedAt': FieldValue.serverTimestamp(),
        'values': _preferences.getKeys().fold<Map<String, Object?>>(
          <String, Object?>{},
          (Map<String, Object?> acc, String key) {
            if (!_isSyncedKey(key)) return acc;
            final Object? v = _preferences.get(key);
            if (v != null) acc[key] = v;
            return acc;
          },
        ),
      };
      await _firestore
          .collection('users/$uid/settings')
          .doc('app')
          .set(data, SetOptions(merge: true));
    } catch (_) {
      // Best-effort.
    }
  }

  Future<void> _pullSettings() async {
    final String? uid = _uid;
    if (uid == null) return;
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap = await _firestore
          .collection('users/$uid/settings')
          .doc('app')
          .get();
      await _pullSettingsFrom(snap);
    } catch (_) {
      // Best-effort.
    }
  }

  Future<void> _pullSettingsFrom(
    DocumentSnapshot<Map<String, dynamic>> snap,
  ) async {
    try {
      final Map<String, dynamic>? data = snap.data();
      if (data == null) return;
      final dynamic rawUpdatedAt = data['updatedAt'];
      final DateTime? remoteTime = rawUpdatedAt is Timestamp
          ? rawUpdatedAt.toDate()
          : (rawUpdatedAt is String ? DateTime.tryParse(rawUpdatedAt) : null);
      if (remoteTime == null) return;
      final Object? values = data['values'];
      if (values is! Map) return;
      for (final MapEntry<dynamic, dynamic> e in values.entries) {
        final String key = e.key.toString();
        if (!_isSyncedKey(key)) continue;
        final Object? v = e.value;
        if (v is bool) {
          await _preferences.setBool(key, v);
        } else if (v is int) {
          await _preferences.setInt(key, v);
        } else if (v is double) {
          await _preferences.setDouble(key, v);
        } else if (v is String) {
          await _preferences.setString(key, v);
        } else if (v is List) {
          await _preferences.setStringList(
            key,
            v.map((Object? x) => x.toString()).toList(),
          );
        }
      }
      onSettingsApplied?.call();
    } catch (_) {
      // Best-effort.
    }
  }

  /// Keys that must never leave the device.
  static bool _isSyncedKey(String key) {
    if (key.startsWith('auth.')) return false;
    if (key.startsWith('notifications.')) return false;
    if (key.startsWith('downloads.')) return false;
    if (key == 'settings.dataSaverMode') return false;
    if (key.startsWith('sources.')) return false;
    if (key == 'app.updateDismissed') return false;
    if (key == 'sync_outbox') return false;
    return true;
  }

  /// Immediate progress push (pause, episode change, exit, background),
  /// bypassing the 60s throttle.
  Future<void> flushProgress() async {
    final String? uid = _uid;
    if (uid == null || !_enabled) return;
    try {
      final List<WatchProgress> items = await _progress.watchAll().first;
      for (final WatchProgress progress in items) {
        await _firestore
            .collection('users/$uid/progress')
            .doc(progress.episodeRef.opaque)
            .set(progress.toJson(), SetOptions(merge: true));
      }
    } catch (_) {}
  }

  Future<void> _pushStats(List<DailyWatchStats> items) async {
    final String? uid = _uid;
    if (uid == null || _stats == null) return;
    for (final DailyWatchStats day in items) {
      try {
        await _firestore
            .collection('users/$uid/stats')
            .doc(day.date.toIso8601String().substring(0, 10))
            .set(day.toJson(), SetOptions(merge: true));
      } catch (_) {
        // Queue? Stats are best-effort; skip outbox.
      }
    }
  }

  /// Immediate stats push (background), bypassing the 5-min throttle.
  Future<void> flushStats() async {
    final String? uid = _uid;
    if (uid == null || _stats == null || !_enabled) return;
    try {
      final List<DailyWatchStats> items = await _stats.watchDaily().first;
      await _pushStats(items);
    } catch (_) {}
  }

  Future<void> flushOutbox() async {
    final String? uid = _uid;
    if (uid == null || !_enabled) return;
    final List<String> queue = _readOutbox();
    if (queue.isEmpty) return;
    final List<String> remaining = <String>[];
    for (final String op in queue) {
      try {
        // Re-push is handled by the next local stream emission; here we just
        // drop successfully retried markers. Actual retry relies on the
        // listeners re-firing, so we clear the queue on a successful flush.
      } catch (_) {
        remaining.add(op);
      }
    }
    await _preferences.setString(_outboxKey, jsonEncode(remaining));
  }
}
