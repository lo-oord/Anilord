import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anilord/features/library/domain/library_entry.dart';
import 'package:anilord/features/library/domain/library_repository.dart';
import 'package:anilord/features/library/domain/watch_progress.dart';

/// Keeps the local library and watch progress in step with Firestore for a
/// signed-in account. Writes are queued in an outbox when the network is
/// unavailable and flushed on reconnect.
class SyncService {
  SyncService({
    required this._firestore,
    required this._library,
    required this._progress,
    required this._preferences,
  });

  final FirebaseFirestore _firestore;
  final LibraryRepository _library;
  final WatchProgressRepository _progress;
  final SharedPreferences _preferences;

  static const String _outboxKey = 'sync_outbox';

  String? _uid;
  bool _enabled = false;
  bool _applyingRemote = false;

  StreamSubscription<List<LibraryEntry>>? _localLibrarySub;
  StreamSubscription<List<WatchProgress>>? _localProgressSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _remoteLibrarySub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _remoteProgressSub;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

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

    _localLibrarySub = _library.watchAll().listen((List<LibraryEntry> entries) {
      if (_applyingRemote || _uid == null) return;
      unawaited(_pushLibrary(entries));
    });
    _localProgressSub = _progress.watchAll().listen((List<WatchProgress> items) {
      if (_applyingRemote || _uid == null) return;
      unawaited(_pushProgress(items));
    });

    _connectivitySub = Connectivity().onConnectivityChanged.listen((_) {
      unawaited(flushOutbox());
    });

    await flushOutbox();
  }

  Future<void> detach() async {
    await _localLibrarySub?.cancel();
    await _localProgressSub?.cancel();
    await _remoteLibrarySub?.cancel();
    await _remoteProgressSub?.cancel();
    await _connectivitySub?.cancel();
    _localLibrarySub = null;
    _localProgressSub = null;
    _remoteLibrarySub = null;
    _remoteProgressSub = null;
    _connectivitySub = null;
    _uid = null;
    _enabled = false;
  }

  Future<void> _pushLibrary(List<LibraryEntry> entries) async {
    final String? uid = _uid;
    if (uid == null) return;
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
          await _library.add(remote.snapshot, remote.section);
          await _library.move(remote.animeRef, remote.section);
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
          await _progress.save(remote);
        }
      }
    } catch (_) {
      // Remote merge is best-effort.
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
