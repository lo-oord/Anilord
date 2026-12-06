import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anilord/core/sources/models/anime_ref.dart';
import 'package:anilord/features/library/domain/library_entry.dart';
import 'package:anilord/features/library/domain/library_repository.dart';
import 'package:anilord/features/library/domain/watch_progress.dart';
import 'package:anilord/features/sync/domain/sync_rules.dart';
import 'package:anilord/features/watch_stats/domain/watch_stats_models.dart';
import 'package:anilord/features/watch_stats/domain/watch_stats_repository.dart';

/// The live state shown under the sync switch.
enum SyncStatus { off, syncing, synced, offline }

/// One document write, kept together with the operation kind so a failed write
/// can wait in the outbox and be retried later.
class _DocWrite {
  const _DocWrite(this.id, this.data);

  final String id;
  final Map<String, Object?> data;

  Map<String, Object?> toJson() => <String, Object?>{'id': id, 'data': data};

  static _DocWrite? fromJson(Object? value) {
    if (value is! Map) return null;
    final Object? id = value['id'];
    final Object? data = value['data'];
    if (id is! String || data is! Map) return null;
    return _DocWrite(
      id,
      data.map<String, Object?>(
        (Object? key, Object? value) =>
            MapEntry<String, Object?>(key.toString(), value),
      ),
    );
  }
}

/// Keeps the local library, progress, statistics and settings in step with
/// Firestore for a verified, complete account.
///
/// Writes are coalesced and batched, paced by a local daily budget, and kept
/// in a persistent outbox when the network is unavailable. Removals travel as
/// tombstones; conflicts resolve per document (furthest progress, OR-ed
/// watched, per-setting merge, per-day stats) and remote applications never
/// echo back.
class SyncService {
  SyncService({
    required this._firestore,
    required this._library,
    required this._progress,
    required this._preferences,
    this._stats,
    this._onSettingsApplied,
  }) {
    _budget = SyncWriteBudget(
      read: (String key) => _preferences.getInt(key) ?? 0,
      write: (String key, int value) {
        unawaited(_preferences.setInt(key, value));
      },
    );
  }

  final FirebaseFirestore _firestore;
  final LibraryRepository _library;
  final WatchProgressRepository _progress;
  final SharedPreferences _preferences;
  final WatchStatsRepository? _stats;
  final void Function()? _onSettingsApplied;
  late final SyncWriteBudget _budget;

  static const String _outboxKey = 'sync_outbox';
  static const int _outboxLimit = 800;

  /// The live status of this service, read by the profile screen.
  final ValueNotifier<SyncStatus> status =
      ValueNotifier<SyncStatus>(SyncStatus.off);

  String? _uid;
  bool _enabled = false;
  bool _applyingRemote = false;
  DateTime? _suppressLocalUntil;

  StreamSubscription<List<LibraryEntry>>? _localLibrarySub;
  StreamSubscription<List<WatchProgress>>? _localProgressSub;
  StreamSubscription<List<DailyWatchStats>>? _localStatsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _remoteLibrarySub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _remoteProgressSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _remoteStatsSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _remoteSettingsSub;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  Timer? _libraryTimer;
  Timer? _progressTimer;
  Timer? _statsTimer;
  Timer? _settingsTimer;
  Timer? _outboxTimer;
  DateTime? _lastProgressPush;
  DateTime? _lastStatsPush;
  int _outboxAttempts = 0;

  /// The ids last written, so a missing id becomes a tombstone.
  final Map<String, AnimeRef> _knownLibrary = <String, AnimeRef>{};

  /// The settings as they were after the last pull/push, for the per-key
  /// merge.
  final Map<String, Object?> _settingsBaseline = <String, Object?>{};

  bool get _ready => _enabled && _uid != null;

  /// Whether writes are still waiting in the outbox. The sign-out warning asks
  /// this before the account's local data is removed.
  bool get hasPendingWrites {
    final String? raw = _preferences.getString(_outboxKey);
    if (raw == null || raw.isEmpty) return false;
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded is List && decoded.isNotEmpty;
    } on FormatException {
      return false;
    }
  }

  bool get _localWritesAllowed {
    final DateTime? until = _suppressLocalUntil;
    if (_applyingRemote) return false;
    return until == null || DateTime.now().isAfter(until);
  }

  /// Starts syncing for [uid]. A no-op when [enabled] is false.
  Future<void> attach(String uid, {required bool enabled}) async {
    await detach();
    _uid = uid;
    _enabled = enabled;
    if (!enabled) {
      status.value = SyncStatus.off;
      return;
    }
    status.value = SyncStatus.syncing;

    final String base = 'users/$uid';

    _remoteLibrarySub = _firestore
        .collection('$base/library')
        .snapshots()
        .listen(_onRemoteLibrary, onError: (_) {});
    _remoteProgressSub = _firestore
        .collection('$base/progress')
        .snapshots()
        .listen(_onRemoteProgress, onError: (_) {});
    _remoteStatsSub = _firestore
        .collection('$base/stats')
        .snapshots()
        .listen(_onRemoteStats, onError: (_) {});
    _remoteSettingsSub = _firestore
        .collection('$base/settings')
        .doc('app')
        .snapshots()
        .listen(_onRemoteSettings, onError: (_) {});

    _localLibrarySub = _library.watchAll().listen((List<LibraryEntry> entries) {
      if (!_ready || !_localWritesAllowed) return;
      _libraryTimer?.cancel();
      _libraryTimer = Timer(kLibraryDebounce, () {
        unawaited(_pushLibraryNow());
      });
    });
    _localProgressSub = _progress.watchAll().listen(
      (List<WatchProgress> items) {
        if (!_ready || !_localWritesAllowed) return;
        if (_budgetExceeded) return;
        final DateTime now = DateTime.now();
        final DateTime? last = _lastProgressPush;
        final Duration wait = last == null
            ? Duration.zero
            : kProgressMinInterval - now.difference(last);
        _progressTimer?.cancel();
        _progressTimer = Timer(
          wait.isNegative ? Duration.zero : wait + const Duration(seconds: 1),
          () => unawaited(_pushProgressNow()),
        );
      },
    );
    if (_stats != null) {
      _localStatsSub = _stats.watchDaily().listen(
        (List<DailyWatchStats> items) {
          if (!_ready || !_localWritesAllowed) return;
          if (_budgetExceeded) return;
          final DateTime now = DateTime.now();
          final DateTime? last = _lastStatsPush;
          final Duration wait = last == null
              ? Duration.zero
              : kStatsMinInterval - now.difference(last);
          _statsTimer?.cancel();
          _statsTimer = Timer(
            wait.isNegative ? Duration.zero : wait + const Duration(seconds: 1),
            () => unawaited(_pushStatsNow()),
          );
        },
      );
    }

    _connectivitySub = Connectivity().onConnectivityChanged.listen((_) {
      unawaited(flushOutbox());
    });

    // Settings: pull first, then poll the local store (there is no change
    // stream) and push only the keys that changed since the last exchange.
    await _pullSettings();
    _settingsTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(_pushSettingsIfChanged()),
    );

    // First attach: merge the whole local store into the account once, so
    // guest data becomes the account's data. Remote newer documents win.
    await _pushLibraryNow();
    await _pushProgressNow();
    unawaited(_pushStatsNow());
    await flushOutbox();
    unawaited(_cleanupTombstones());
    if (_ready) status.value = SyncStatus.synced;
  }

  Future<void> detach() async {
    await _localLibrarySub?.cancel();
    await _localProgressSub?.cancel();
    await _localStatsSub?.cancel();
    await _remoteLibrarySub?.cancel();
    await _remoteProgressSub?.cancel();
    await _remoteStatsSub?.cancel();
    await _remoteSettingsSub?.cancel();
    await _connectivitySub?.cancel();
    for (final Timer? timer in <Timer?>[
      _libraryTimer,
      _progressTimer,
      _statsTimer,
      _settingsTimer,
      _outboxTimer,
    ]) {
      timer?.cancel();
    }
    _libraryTimer = null;
    _progressTimer = null;
    _statsTimer = null;
    _settingsTimer = null;
    _outboxTimer = null;
    _localLibrarySub = null;
    _localProgressSub = null;
    _localStatsSub = null;
    _remoteLibrarySub = null;
    _remoteProgressSub = null;
    _remoteStatsSub = null;
    _remoteSettingsSub = null;
    _connectivitySub = null;
    _knownLibrary.clear();
    _settingsBaseline.clear();
    _lastProgressPush = null;
    _lastStatsPush = null;
    _applyingRemote = false;
    _suppressLocalUntil = null;
    _uid = null;
    _enabled = false;
    status.value = SyncStatus.off;
  }

  bool get _budgetExceeded => !_budget.canWrite();

  // ------------------------------------------------------------- library

  Future<void> _pushLibraryNow() async {
    final String? uid = _uid;
    if (uid == null || !_enabled) return;
    final List<LibraryEntry> entries = await _library.watchAll().first;
    final Set<String> current =
        entries.map((LibraryEntry entry) => entry.animeRef.opaque).toSet();
    final List<String> gone = removedIds(_knownLibrary.keys.toSet(), current);
    final DateTime now = DateTime.now();

    final List<_DocWrite> writes = <_DocWrite>[
      for (final LibraryEntry entry in entries)
        _DocWrite(entry.animeRef.opaque, <String, Object?>{
          ...entry.toJson(),
          'schemaVersion': kSyncSchemaVersion,
        }),
      for (final String id in gone)
        _DocWrite(id, <String, Object?>{
          ...tombstone(now),
          'animeRef': _knownLibrary[id]!.toJson(),
        }),
    ];
    _knownLibrary
      ..clear()
      ..addEntries(
        entries.map(
          (LibraryEntry entry) =>
              MapEntry<String, AnimeRef>(entry.animeRef.opaque, entry.animeRef),
        ),
      );
    if (writes.isEmpty) return;
    await _writeAll(uid, 'library', writes);
  }

  Future<void> _onRemoteLibrary(QuerySnapshot<Map<String, dynamic>> snap) async {
    if (!_ready) return;
    _applyingRemote = true;
    try {
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
        final Map<String, Object?> data = _plain(doc.data());
        final bool deleted = isTombstone(data);
        final AnimeRef? ref = data['animeRef'] is Map
            ? AnimeRef.fromJson((data['animeRef']! as Map).cast<String, Object?>())
            : _knownLibrary[doc.id];
        if (ref == null) continue;
        final LibraryEntry? local = _library.entry(ref);
        final DateTime? remoteAt = _date(data['updatedAt']);
        if (deleted) {
          if (local != null &&
              (remoteAt == null || !remoteAt.isBefore(local.updatedAt))) {
            await _library.remove(ref);
            _knownLibrary.remove(doc.id);
          }
          continue;
        }
        final LibraryEntry remote = LibraryEntry.fromJson(data);
        if (local == null || remote.updatedAt.isAfter(local.updatedAt)) {
          await _library.importRemote(remote);
          _knownLibrary[remote.animeRef.opaque] = remote.animeRef;
        }
      }
    } catch (_) {
      // A malformed document never breaks the merge.
    } finally {
      _suppressLocal();
      _applyingRemote = false;
    }
  }

  // ------------------------------------------------------------ progress

  Future<void> _pushProgressNow() async {
    final String? uid = _uid;
    if (uid == null || !_enabled) return;
    final List<WatchProgress> items = await _progress.watchAll().first;
    final List<_DocWrite> writes = <_DocWrite>[
      for (final WatchProgress item in items)
        _DocWrite(item.episodeRef.opaque, <String, Object?>{
          ...item.toJson(),
          'schemaVersion': kSyncSchemaVersion,
        }),
    ];
    _lastProgressPush = DateTime.now();
    if (writes.isEmpty) return;
    await _writeAll(uid, 'progress', writes);
  }

  Future<void> _onRemoteProgress(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) async {
    if (!_ready) return;
    _applyingRemote = true;
    try {
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
        final Map<String, Object?> data = _plain(doc.data());
        if (isTombstone(data)) continue;
        final WatchProgress remote = WatchProgress.fromJson(data);
        final WatchProgress? local = _progress.progress(remote.episodeRef);
        if (local == null) {
          await _progress.importRemote(remote);
        } else if (progressNeedsImport(local, remote)) {
          await _progress.importRemote(mergeProgress(local, remote));
        }
      }
    } catch (_) {
      // Best-effort.
    } finally {
      _suppressLocal();
      _applyingRemote = false;
    }
  }

  // --------------------------------------------------------------- stats

  Future<void> _pushStatsNow() async {
    final String? uid = _uid;
    final WatchStatsRepository? stats = _stats;
    if (uid == null || !_enabled || stats == null) return;
    final List<DailyWatchStats> items = await stats.watchDaily().first;
    final List<_DocWrite> writes = <_DocWrite>[
      for (final DailyWatchStats day in items)
        _DocWrite(day.date.toIso8601String().substring(0, 10), <String, Object?>{
          ...day.toJson(),
          'schemaVersion': kSyncSchemaVersion,
        }),
    ];
    _lastStatsPush = DateTime.now();
    if (writes.isEmpty) return;
    await _writeAll(uid, 'stats', writes);
  }

  Future<void> _onRemoteStats(QuerySnapshot<Map<String, dynamic>> snap) async {
    final WatchStatsRepository? stats = _stats;
    if (!_ready || stats == null) return;
    _applyingRemote = true;
    try {
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
        try {
          await stats.importRemote(DailyWatchStats.fromJson(_plain(doc.data())));
        } catch (_) {
          // Skip a malformed day.
        }
      }
    } finally {
      _suppressLocal();
      _applyingRemote = false;
    }
  }

  // ------------------------------------------------------------ settings

  Map<String, Object?> _localSettings() {
    final Map<String, Object?> values = <String, Object?>{};
    for (final String key in _preferences.getKeys()) {
      if (!isSyncedSettingKey(key)) continue;
      final Object? value = _preferences.get(key);
      if (value != null) values[key] = value;
    }
    return values;
  }

  Future<void> _pullSettings() async {
    final String? uid = _uid;
    if (uid == null) return;
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap = await _firestore
          .collection('users/$uid/settings')
          .doc('app')
          .get();
      await _applySettings(snap.data());
      _settingsBaseline
        ..clear()
        ..addAll(_localSettings());
    } catch (_) {
      // Offline: the local settings stay as they are.
    }
  }

  Future<void> _onRemoteSettings(
    DocumentSnapshot<Map<String, dynamic>> snap,
  ) async {
    if (!_ready) return;
    await _applySettings(snap.data());
  }

  Future<void> _applySettings(Map<String, dynamic>? data) async {
    if (data == null) return;
    final Object? values = data['values'];
    if (values is! Map) return;
    final Map<String, Object?> remote = <String, Object?>{};
    for (final MapEntry<dynamic, dynamic> entry in values.entries) {
      final String key = entry.key.toString();
      if (!isSyncedSettingKey(key)) continue;
      remote[key] = _plainValue(entry.value);
    }
    if (remote.isEmpty) return;
    final Map<String, Object?> merged = mergeSettings(
      local: _localSettings(),
      baseline: _settingsBaseline,
      remote: remote,
    );
    for (final MapEntry<String, Object?> entry in merged.entries) {
      await _writePreference(entry.key, entry.value);
      _settingsBaseline[entry.key] = entry.value;
    }
    _onSettingsApplied?.call();
  }

  Future<void> _pushSettingsIfChanged() async {
    final String? uid = _uid;
    if (uid == null || !_enabled) return;
    final Map<String, Object?> changed = changedSettings(
      local: _localSettings(),
      baseline: _settingsBaseline,
    );
    if (changed.isEmpty) return;
    try {
      status.value = SyncStatus.syncing;
      await _firestore.collection('users/$uid/settings').doc('app').set(
        <String, Object?>{
          'values': changed,
          'schemaVersion': kSyncSchemaVersion,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      _budget.record();
      _settingsBaseline.addAll(changed);
      status.value = SyncStatus.synced;
    } catch (_) {
      status.value = SyncStatus.offline;
    }
  }

  Future<void> _writePreference(String key, Object? value) async {
    try {
      if (value is bool) {
        await _preferences.setBool(key, value);
      } else if (value is int) {
        await _preferences.setInt(key, value);
      } else if (value is double) {
        await _preferences.setDouble(key, value);
      } else if (value is String) {
        await _preferences.setString(key, value);
      } else if (value is List) {
        await _preferences.setStringList(
          key,
          value.map((Object? item) => item.toString()).toList(),
        );
      }
    } catch (_) {}
  }

  // --------------------------------------------------------------- writes

  Future<void> _writeAll(
    String uid,
    String collection,
    List<_DocWrite> writes, {
    bool fromOutbox = false,
  }) async {
    if (writes.isEmpty) return;
    if (!_budget.canWrite(cost: writes.length)) {
      // Over the day's budget: keep the writes for the pause/exit flush
      // instead of spending the quota on a burst.
      for (final _DocWrite write in writes) {
        _enqueue(collection, write);
      }
      return;
    }
    bool failed = false;
    for (final List<_DocWrite> chunk in chunked(writes)) {
      try {
        status.value = SyncStatus.syncing;
        final WriteBatch batch = _firestore.batch();
        for (final _DocWrite write in chunk) {
          batch.set(
            _firestore.collection('users/$uid/$collection').doc(write.id),
            write.data,
            SetOptions(merge: true),
          );
        }
        await batch.commit();
        _budget.record(cost: chunk.length);
      } catch (_) {
        failed = true;
        status.value = SyncStatus.offline;
        if (!fromOutbox) {
          for (final _DocWrite write in chunk) {
            _enqueue(collection, write);
          }
        }
      }
    }
    if (!failed) status.value = SyncStatus.synced;
  }

  void _enqueue(String collection, _DocWrite write) {
    final List<Map<String, Object?>> queue = _readOutbox();
    queue.add(<String, Object?>{
      'collection': collection,
      ...write.toJson(),
    });
    while (queue.length > _outboxLimit) {
      queue.removeAt(0);
    }
    unawaited(_preferences.setString(_outboxKey, jsonEncode(queue)));
  }

  List<Map<String, Object?>> _readOutbox() {
    final String? raw = _preferences.getString(_outboxKey);
    if (raw == null) return <Map<String, Object?>>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) {
        return <Map<String, Object?>>[
          for (final Object? item in decoded)
            if (item is Map)
              item.map<String, Object?>(
                (Object? key, Object? value) =>
                    MapEntry<String, Object?>(key.toString(), value),
              ),
        ];
      }
    } catch (_) {}
    return <Map<String, Object?>>[];
  }

  /// Retries the outbox with exponential backoff; called on start and on
  /// reconnect, and again on its own timer while it still has work.
  Future<void> flushOutbox() async {
    final String? uid = _uid;
    if (uid == null || !_enabled) return;
    final List<Map<String, Object?>> queue = _readOutbox();
    if (queue.isEmpty) {
      _outboxAttempts = 0;
      return;
    }
    final Map<String, List<_DocWrite>> byCollection =
        <String, List<_DocWrite>>{};
    for (final Map<String, Object?> item in queue) {
      final Object? collection = item['collection'];
      final _DocWrite? write = _DocWrite.fromJson(item);
      if (collection is! String || write == null) continue;
      byCollection.putIfAbsent(collection, () => <_DocWrite>[]).add(write);
    }
    final Set<String> done = <String>{};
    bool failed = false;
    for (final MapEntry<String, List<_DocWrite>> entry in byCollection.entries) {
      for (final List<_DocWrite> chunk in chunked(entry.value)) {
        try {
          final WriteBatch batch = _firestore.batch();
          for (final _DocWrite write in chunk) {
            batch.set(
              _firestore.collection('users/$uid/${entry.key}').doc(write.id),
              write.data,
              SetOptions(merge: true),
            );
          }
          await batch.commit();
          _budget.record(cost: chunk.length);
          for (final _DocWrite write in chunk) {
            done.add('${entry.key}/${write.id}');
          }
        } catch (_) {
          failed = true;
          status.value = SyncStatus.offline;
        }
      }
    }
    final List<Map<String, Object?>> remaining = <Map<String, Object?>>[
      for (final Map<String, Object?> item in queue)
        if (!done.contains('${item['collection']}/${item['id']}')) item,
    ];
    await _preferences.setString(_outboxKey, jsonEncode(remaining));
    if (remaining.isEmpty) {
      _outboxAttempts = 0;
      status.value = SyncStatus.synced;
    } else if (failed) {
      _scheduleOutboxRetry();
    }
  }

  void _scheduleOutboxRetry() {
    if (!_ready) return;
    _outboxTimer?.cancel();
    _outboxAttempts = math.min(_outboxAttempts + 1, 8);
    final Duration delay = Duration(
      seconds: math.min(math.pow(2, _outboxAttempts).toInt(), 300),
    );
    _outboxTimer = Timer(delay, () => unawaited(flushOutbox()));
  }

  /// Tombstones older than 30 days are removed; every device has seen them.
  Future<void> _cleanupTombstones() async {
    final String? uid = _uid;
    if (uid == null || !_enabled) return;
    final DateTime cutoff = DateTime.now().subtract(kTombstoneTtl);
    // One equality filter only, so no composite index is required; the age
    // is checked here.
    for (final String collection in <String>['library', 'progress']) {
      try {
        final QuerySnapshot<Map<String, dynamic>> old = await _firestore
            .collection('users/$uid/$collection')
            .where('deleted', isEqualTo: true)
            .get();
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in old.docs) {
          final DateTime? at = _date(doc.data()['updatedAt']);
          if (at == null || !at.isBefore(cutoff)) continue;
          await doc.reference.delete();
        }
      } catch (_) {
        // Cleaning up is not important enough to retry.
      }
    }
  }

  // -------------------------------------------------------------- flushes

  /// Immediate progress push (pause, episode change, exit, background),
  /// bypassing the 60-second pacing.
  Future<void> flushProgress() async {
    if (!_ready) return;
    _progressTimer?.cancel();
    try {
      await _pushProgressNow();
    } catch (_) {}
    await flushOutbox();
  }

  /// Immediate statistics push (background), bypassing the five-minute pace.
  Future<void> flushStats() async {
    if (!_ready) return;
    _statsTimer?.cancel();
    try {
      await _pushStatsNow();
    } catch (_) {}
  }

  // -------------------------------------------------------------- helpers

  void _suppressLocal() {
    _suppressLocalUntil = DateTime.now().add(const Duration(seconds: 2));
  }

  static DateTime? _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    if (value is Map) {
      final int? seconds = (value['seconds'] as num?)?.toInt();
      if (seconds != null) {
        return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
      }
    }
    return null;
  }

  static Map<String, Object?> _plain(Map<String, dynamic> data) =>
      data.map<String, Object?>(
        (String key, dynamic value) =>
            MapEntry<String, Object?>(key, _plainValue(value)),
      );

  static Object? _plainValue(Object? value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is Map) {
      return value.map<String, Object?>(
        (Object? key, Object? item) =>
            MapEntry<String, Object?>(key.toString(), _plainValue(item)),
      );
    }
    if (value is List) {
      return value.map<Object?>(_plainValue).toList(growable: false);
    }
    return value;
  }
}
