import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:disk_space_plus/disk_space_plus.dart';
import 'package:dio/dio.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/sources/anime_repository.dart';
import 'package:anilord/core/sources/models/anime_ref.dart';
import 'package:anilord/core/sources/models/anime_summary.dart';
import 'package:anilord/core/sources/models/enums.dart';
import 'package:anilord/core/sources/models/episode.dart';
import 'package:anilord/core/sources/models/video_stream.dart';
import 'package:anilord/features/downloads/data/download_notifications.dart';
import 'package:anilord/features/downloads/data/download_store.dart';
import 'package:anilord/features/downloads/data/hls_playlist.dart';
import 'package:anilord/features/notifications/data/notification_store.dart';
import 'package:anilord/features/notifications/domain/app_notification.dart';
import 'package:anilord/features/downloads/domain/download_item.dart';
import 'package:anilord/features/downloads/domain/download_preferences.dart';

/// What happened when a download was requested.
enum DownloadStart { started, exists, insufficientSpace, failed }

/// The downloader the interface talks to.
abstract class DownloadService {
  List<DownloadItem> get items;

  Stream<List<DownloadItem>> watch();

  /// Reloads persisted work and resumes whatever was interrupted.
  Future<void> restore();

  Future<DownloadStart> start({
    required AnimeSummary anime,
    required Episode episode,
  });

  Future<void> startMany({
    required AnimeSummary anime,
    required List<Episode> episodes,
  });

  Future<void> pause(String id);

  Future<void> resume(String id);

  Future<void> cancel(String id);

  Future<void> delete(String id);

  Future<void> deleteGroup(AnimeRef anime);

  Future<void> deleteEverything();

  Future<void> pauseAll();

  Future<void> resumeAll();

  /// Deletes the download of a watched episode when the user asked for it.
  Future<void> onEpisodeWatched(EpisodeRef episode);

  DownloadItem? completedFor(EpisodeRef episode);

  Future<int> usedBytes();

  void applyPreferences(DownloadPreferences preferences);

  /// Called once by the providers to mirror connectivity into the engine.
  Future<void> begin();

  void dispose();
}

class _Cancelled implements Exception {}

class _Unsupported implements Exception {}

/// Downloads MP4 files and HLS episodes through the same engine: it picks a
/// stream per server, honours the quality preferences, enforces the speed cap,
/// resumes partial files and writes an offline-ready playlist for HLS.
class HttpDownloadService implements DownloadService {
  HttpDownloadService({
    required DownloadStore store,
    required AnimeRepository repository,
    required DownloadPreferences Function() readPreferences,
    required AppLocalizations Function() localize,
    DownloadNotifications notifications = const DownloadNotifications(),
  }) : _store = store, // ignore: prefer_initializing_formals
       _repository = repository, // ignore: prefer_initializing_formals
       _readPreferences = readPreferences, // ignore: prefer_initializing_formals
       _localize = localize, // ignore: prefer_initializing_formals
       _notifications = notifications; // ignore: prefer_initializing_formals

  final DownloadStore _store;
  final AnimeRepository _repository;
  final DownloadPreferences Function() _readPreferences;
  final AppLocalizations Function() _localize;
  final DownloadNotifications _notifications;

  static const int _storageReserveBytes = 120 * 1024 * 1024;
  static const int _segmentWorkers = 4;
  static const int _maxAttempts = 3;
  static const Duration _progressInterval = Duration(milliseconds: 400);
  static const Duration _persistInterval = Duration(seconds: 3);

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 5),
      followRedirects: true,
      maxRedirects: 5,
    ),
  );

  final Map<String, CancelToken> _tokens = <String, CancelToken>{};
  final Set<String> _networkPaused = <String>{};
  StreamSubscription<List<ConnectivityResult>>? _connectivity;
  DateTime _lastPersist = DateTime.fromMillisecondsSinceEpoch(0);
  final Map<String, DateTime> _lastProgress = <String, DateTime>{};
  bool _wifi = true;
  bool _disposed = false;
  bool _pumping = false;

  @override
  List<DownloadItem> get items => _store.items;

  @override
  Stream<List<DownloadItem>> watch() => _store.watch();

  DownloadPreferences get _prefs => _readPreferences();

  @override
  Future<void> begin() async {
    await restore();
    try {
      _wifi = _isWifiConnection(await Connectivity().checkConnectivity());
    } on Object {
      _wifi = true;
    }
    _connectivity = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      final bool wifi = _isWifiConnection(results);
      if (wifi == _wifi) return;
      _wifi = wifi;
      _onNetworkChanged();
    });
  }

  static bool _isWifiConnection(List<ConnectivityResult> results) =>
      results.contains(ConnectivityResult.wifi) ||
      results.contains(ConnectivityResult.ethernet);

  @override
  Future<void> restore() async {
    final List<DownloadItem> resumed = <DownloadItem>[];
    final bool autoResume = _prefs.autoResume;
    for (final DownloadItem item in _store.items) {
      final bool interrupted =
          item.status == DownloadStatus.downloading ||
          item.status == DownloadStatus.preparing;
      if (interrupted) {
        resumed.add(
          item.copyWith(
            status: autoResume
                ? DownloadStatus.queued
                : DownloadStatus.paused,
            speed: 0,
          ),
        );
      } else {
        resumed.add(item);
      }
    }
    if (resumed.any((DownloadItem item) => item.status == DownloadStatus.queued)) {
      _store.commit(resumed);
    }
    scheduleMicrotask(_pump);
  }

  void _onNetworkChanged() {
    if (_disposed) return;
    if (!_wifi) {
      if (!_prefs.wifiOnly) {
        _pump();
        return;
      }
      for (final DownloadItem item in items) {
        if (item.status == DownloadStatus.downloading ||
            item.status == DownloadStatus.preparing ||
            item.status == DownloadStatus.queued) {
          _networkPaused.add(item.id);
          _cancelToken(item.id);
          _mutate(
            item.id,
            (DownloadItem value) => value.copyWith(
              status: DownloadStatus.waitingForWifi,
              speed: 0,
            ),
          );
        }
      }
      _notifyFailed(_localize().downloadPausedOffWifi);
      return;
    }
    // Back on Wi-Fi: resume only what the network itself paused.
    final Set<String> ids = <String>{..._networkPaused};
    _networkPaused.clear();
    for (final String id in ids) {
      final DownloadItem? item = _find(id);
      if (item == null) continue;
      if (item.status == DownloadStatus.waitingForWifi ||
          item.status == DownloadStatus.paused) {
        unawaited(resume(id));
      }
    }
    for (final DownloadItem item in items) {
      if (item.status == DownloadStatus.waitingForWifi) {
        unawaited(resume(item.id));
      }
    }
    _pump();
  }

  // -------------------------------------------------------------- requests

  @override
  Future<DownloadStart> start({
    required AnimeSummary anime,
    required Episode episode,
  }) async {
    final String id = downloadIdFor(episode.ref);
    final DownloadItem? existing = _find(id);
    if (existing != null &&
        existing.status != DownloadStatus.failed &&
        existing.status != DownloadStatus.paused) {
      return DownloadStart.exists;
    }
    if (existing == null && !await _hasStorage()) {
      return DownloadStart.insufficientSpace;
    }

    final DownloadItem item =
        existing ??
        newDownloadItem(
          anime: anime,
          episode: episode,
          quality: _prefs.quality.resolution,
        );
    await _store.put(
      item.copyWith(
        status: DownloadStatus.queued,
        speed: 0,
        failure: null,
        clearFailure: true,
      ),
    );
    unawaited(_pump());
    return DownloadStart.started;
  }

  @override
  Future<void> startMany({
    required AnimeSummary anime,
    required List<Episode> episodes,
  }) async {
    for (final Episode episode in episodes) {
      await start(anime: anime, episode: episode);
    }
  }

  Future<bool> _hasStorage() async {
    try {
      final double? free = await DiskSpacePlus().getFreeDiskSpace;
      if (free == null) return true;
      return free * 1024 * 1024 > _storageReserveBytes;
    } on Object {
      return true;
    }
  }

  @override
  Future<void> pause(String id) async {
    final DownloadItem? item = _find(id);
    if (item == null) return;
    _cancelToken(id);
    await _store.put(item.copyWith(status: DownloadStatus.paused, speed: 0));
    await _notifications.clear(id);
  }

  @override
  Future<void> resume(String id) async {
    final DownloadItem? item = _find(id);
    if (item == null || item.status == DownloadStatus.downloading) return;
    await _store.put(
      item.copyWith(
        status: DownloadStatus.queued,
        speed: 0,
        failure: null,
        clearFailure: true,
      ),
    );
    unawaited(_pump());
  }

  @override
  Future<void> cancel(String id) async {
    _cancelToken(id);
    _networkPaused.remove(id);
    await _store.deleteFiles(id);
    await _store.remove(id);
    await _notifications.clear(id);
  }

  @override
  Future<void> delete(String id) async {
    _cancelToken(id);
    _networkPaused.remove(id);
    await _store.deleteFiles(id);
    await _store.remove(id);
    await _notifications.clear(id);
  }

  @override
  Future<void> deleteGroup(AnimeRef anime) async {
    final List<DownloadItem> matches = <DownloadItem>[
      for (final DownloadItem item in items)
        if (item.episodeRef.anime == anime) item,
    ];
    for (final DownloadItem item in matches) {
      await delete(item.id);
    }
  }

  @override
  Future<void> deleteEverything() async {
    for (final DownloadItem item in <DownloadItem>[...items]) {
      await delete(item.id);
    }
  }

  @override
  Future<void> pauseAll() async {
    for (final DownloadItem item in <DownloadItem>[...items]) {
      if (item.status.isActive) await pause(item.id);
    }
  }

  @override
  Future<void> resumeAll() async {
    for (final DownloadItem item in <DownloadItem>[...items]) {
      if (item.status == DownloadStatus.paused) await resume(item.id);
    }
  }

  @override
  Future<void> onEpisodeWatched(EpisodeRef episode) async {
    if (!_prefs.deleteAfterWatch) return;
    final DownloadItem? item = completedFor(episode);
    if (item == null) return;
    await delete(item.id);
  }

  @override
  DownloadItem? completedFor(EpisodeRef episode) {
    for (final DownloadItem item in items) {
      if (item.status == DownloadStatus.completed &&
          item.episodeRef == episode &&
          item.localPath != null) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<int> usedBytes() => _store.measureBytes();

  @override
  void applyPreferences(DownloadPreferences preferences) {
    if (!_disposed) _pump();
  }

  // ---------------------------------------------------------------- engine

  void _cancelToken(String id) {
    _tokens[id]?.cancel();
    _tokens.remove(id);
  }

  DownloadItem? _find(String id) {
    for (final DownloadItem item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  void _mutate(String id, DownloadItem Function(DownloadItem) change) {
    final List<DownloadItem> next = <DownloadItem>[
      for (final DownloadItem item in items)
        if (item.id == id) change(item) else item,
    ];
    _store.commit(next);
    _persistIfDue(id);
  }

  void _persistIfDue(String id, {bool force = false}) {
    final DateTime now = DateTime.now();
    if (!force && now.difference(_lastPersist) < _persistInterval) return;
    _lastPersist = now;
    final DownloadItem? item = _find(id);
    if (item != null) unawaited(_store.put(item));
  }

  Future<void> _pump() async {
    if (_disposed || _pumping) return;
    _pumping = true;
    try {
      while (!_disposed) {
        final DownloadPreferences prefs = _prefs;
        if (prefs.wifiOnly && !_wifi) {
          for (final DownloadItem item in items) {
            if (item.status == DownloadStatus.queued) {
              _mutate(
                item.id,
                (DownloadItem value) =>
                    value.copyWith(status: DownloadStatus.waitingForWifi),
              );
            }
          }
          return;
        }
        final int active = items
            .where((DownloadItem item) => item.status == DownloadStatus.downloading)
            .length;
        if (active >= prefs.concurrentDownloads.clamp(1, 3)) return;
        DownloadItem? next;
        for (final DownloadItem item in items) {
          if (item.status == DownloadStatus.queued) {
            next = item;
            break;
          }
        }
        if (next == null) return;
        await _store.put(next.copyWith(status: DownloadStatus.downloading));
        unawaited(_run(next.id));
      }
    } finally {
      _pumping = false;
    }
  }

  Future<void> _run(String id) async {
    final DownloadItem? item = _find(id);
    if (item == null) {
      _pump();
      return;
    }
    final CancelToken token = CancelToken();
    _tokens[id] = token;

    try {
      _mutate(
        id,
        (DownloadItem value) => value.copyWith(
          status: DownloadStatus.preparing,
          speed: 0,
        ),
      );
      var attempt = 0;
      while (true) {
        try {
          await _resolve(item, token);
          break;
        } on _Cancelled {
          rethrow;
        } on _Unsupported {
          rethrow;
        } on Object {
          attempt++;
          if (token.isCancelled) throw _Cancelled();
          if (attempt >= _maxAttempts) rethrow;
          await Future<void>.delayed(Duration(seconds: 2 * attempt));
          if (token.isCancelled) throw _Cancelled();
        }
      }
    } on _Cancelled {
      // The pause or cancel path already stored the new state.
    } on _Unsupported {
      await _store.put(
        item.copyWith(
          status: DownloadStatus.failed,
          speed: 0,
          failure: _localize().downloadUnavailable,
        ),
      );
      _notifyFailed(_localize().downloadFailed, item: item);
    } on Object {
      if (_find(id)?.status == DownloadStatus.downloading) {
        await _store.put(
          item.copyWith(
            status: DownloadStatus.failed,
            speed: 0,
            failure: _localize().downloadFailed,
          ),
        );
        _notifyFailed(_localize().downloadFailed, item: item);
        unawaited(
          _record(
            AppNotification(
              id: 'dl:${item.id}:failed:${DateTime.now().millisecondsSinceEpoch ~/ 60000}',
              kind: AppNotificationKind.downloadFailed,
              title: item.anime.title,
              body: _localize().notificationsDownloadFailed(
                item.episodeNumber,
              ),
              coverUrl: item.anime.coverUrl,
              route: '/downloads',
              createdAt: DateTime.now(),
            ),
          ),
        );
      }
    } finally {
      _tokens.remove(id);
      if (!_disposed) _pump();
    }
  }

  /// Walks the servers in order and downloads the first stream that works.
  Future<void> _resolve(DownloadItem item, CancelToken token) async {
    final List<VideoServer> servers = await _repository.servers(
      item.episodeRef,
    );
    if (servers.isEmpty) throw _Unsupported();

    final DownloadPreferences prefs = _prefs;
    final List<int> wanted = <int>[
      prefs.quality.height,
      prefs.fallbackQuality.height,
    ];

    for (final VideoServer server in servers) {
      final List<VideoStream> streams = <VideoStream>[...server.streams]
        ..sort(
          (VideoStream a, VideoStream b) =>
              _distance(a, wanted).compareTo(_distance(b, wanted)),
        );
      for (final VideoStream stream in streams) {
        if (token.isCancelled) throw _Cancelled();
        if (stream.url.isEmpty) continue;
        final bool hls =
            stream.format == VideoFormat.hls ||
            stream.url.toLowerCase().contains('.m3u8');
        if (!hls && stream.format != VideoFormat.mp4) continue;
        try {
          if (hls) {
            await _downloadHls(stream, item, token);
          } else {
            await _downloadMp4(stream, item, token);
          }
          return;
        } on _Cancelled {
          rethrow;
        } on Object {
          if (token.isCancelled) throw _Cancelled();
          // This stream cannot be fetched; try the next one.
        }
      }
    }
    throw _Unsupported();
  }

  static int _distance(VideoStream stream, List<int> wanted) {
    final int rank = stream.qualityRank;
    if (rank == 0) return 100000;
    if (rank == wanted.first) return 0;
    if (rank == wanted.last) return 10;
    int best = 10000;
    for (final int target in wanted) {
      final int gap = (rank - target).abs();
      if (gap < best) best = gap;
    }
    return 100 + best;
  }

  // ------------------------------------------------------------------ mp4

  Future<void> _downloadMp4(
    VideoStream stream,
    DownloadItem item,
    CancelToken token,
  ) async {
    final Directory folder = _store.folderFor(item.id);
    await folder.create(recursive: true);
    final File part = File('${folder.path}/video.part');
    final File target = File('${folder.path}/video.mp4');

    int existing = 0;
    if (await part.exists()) existing = await part.length();

    final Map<String, String> headers = <String, String>{
      ...stream.headers,
      if (existing > 0) HttpHeaders.rangeHeader: 'bytes=$existing-',
    };

    final Response<ResponseBody> response = await _dio.get<ResponseBody>(
      stream.url,
      options: Options(
        responseType: ResponseType.stream,
        headers: headers,
        validateStatus: (int? status) => status != null && status < 500,
      ),
      cancelToken: token,
    );

    final int status = response.statusCode ?? 0;
    if (status >= 400) throw _Unsupported();

    bool append = existing > 0 && status == 206;
    if (!append) existing = 0;

    final int length =
        int.tryParse(response.headers.value(HttpHeaders.contentLengthHeader) ?? '') ??
            0;
    final int total = existing + length;

    final _RateLimiter limiter = _RateLimiter(_bytesPerSecond(_prefs));
    final Stopwatch clock = Stopwatch()..start();
    int downloaded = existing;
    int windowBytes = 0;
    Duration windowStart = Duration.zero;

    final IOSink sink = part.openWrite(
      mode: append ? FileMode.append : FileMode.write,
    );
    try {
      await for (final List<int> chunk in response.data!.stream) {
        if (token.isCancelled) throw _Cancelled();
        sink.add(chunk);
        downloaded += chunk.length;
        windowBytes += chunk.length;
        await limiter.account(chunk.length);

        final Duration elapsed = clock.elapsed;
        final Duration delta = elapsed - windowStart;
        if (delta >= _progressInterval) {
          final int speed = (windowBytes / (delta.inMilliseconds / 1000))
              .round();
          windowBytes = 0;
          windowStart = elapsed;
          _progress(
            item: item,
            fraction: total > 0 ? downloaded / total : 0,
            downloaded: downloaded,
            total: total,
            speed: speed,
            quality: stream.quality,
          );
        }
      }
      await sink.flush();
    } finally {
      await sink.close();
    }

    if (token.isCancelled) throw _Cancelled();
    try {
      if (await target.exists()) await target.delete();
      await part.rename(target.path);
    } on FileSystemException {
      await target.writeAsBytes(await part.readAsBytes(), flush: true);
      await part.delete();
    }

    await _complete(item, target.path, downloaded, total, stream.quality);
  }

  // ------------------------------------------------------------------ hls

  Future<void> _downloadHls(
    VideoStream stream,
    DownloadItem item,
    CancelToken token,
  ) async {
    final Uri source = Uri.parse(stream.url);
    String text = await _text(source, stream.headers, token);
    Uri base = source;
    String quality = stream.quality;

    if (text.contains('#EXT-X-STREAM-INF')) {
      final List<HlsVariant> variants = parseHlsVariants(text, source);
      final HlsVariant? variant = pickHlsVariant(
        variants,
        _prefs.quality.height,
      );
      if (variant == null) throw _Unsupported();
      base = variant.uri;
      text = await _text(base, stream.headers, token);
      if (variant.height > 0) quality = '${variant.height}p';
    }

    final HlsMedia media = parseHlsMedia(text, base);
    if (!media.isSupported) throw _Unsupported();

    final Directory folder = _store.folderFor(item.id);
    await folder.create(recursive: true);
    // A resumed HLS download starts from a clean folder.
    await for (final FileSystemEntity entity in folder.list()) {
      try {
        await entity.delete(recursive: true);
      } on Object {
        // Ignore a file held by the previous attempt.
      }
    }

    final List<String> keyFiles = <String>[];
    for (int index = 0; index < media.keys.length; index++) {
      if (token.isCancelled) throw _Cancelled();
      final String name = 'key_$index.bin';
      await _file(media.keys[index].uri, File('${folder.path}/$name'),
          stream.headers, token);
      keyFiles.add(name);
    }

    String? initFile;
    if (media.initSegment != null) {
      initFile = 'init.mp4';
      await _file(
        media.initSegment!,
        File('${folder.path}/$initFile'),
        stream.headers,
        token,
      );
    }

    final int count = media.segments.length;
    final List<String> names = List<String>.filled(count, '');
    int completed = 0;
    int bytes = 0;
    final Stopwatch clock = Stopwatch()..start();
    Duration lastReport = Duration.zero;
    final _RateLimiter limiter = _RateLimiter(_bytesPerSecond(_prefs));

    Future<void> worker() async {
      while (true) {
        // Claim the next free slot; a single isolate advances this counter.
        final int slot = _nextSegment++;
        if (slot >= count) return;
        if (token.isCancelled) throw _Cancelled();
        final String name = 'seg_${slot.toString().padLeft(5, '0')}.ts';
        final int size = await _file(
          media.segments[slot],
          File('${folder.path}/$name'),
          stream.headers,
          token,
          limiter: limiter,
        );
        names[slot] = name;
        bytes += size;
        completed++;
        final Duration now = clock.elapsed;
        if (now - lastReport >= _progressInterval) {
          lastReport = now;
          _progress(
            item: item,
            fraction: count == 0 ? 0 : completed / count,
            downloaded: bytes,
            total: 0,
            speed: (bytes / math.max(1, now.inMilliseconds / 1000)).round(),
            quality: quality,
          );
        }
      }
    }

    _nextSegment = 0;
    final List<Future<void>> workers = <Future<void>>[
      for (int index = 0; index < math.min(_segmentWorkers, count); index++)
        worker(),
    ];
    await Future.wait(workers);

    if (token.isCancelled) throw _Cancelled();
    if (names.any((String name) => name.isEmpty)) throw _Unsupported();

    final String playlist = buildLocalPlaylist(
      media: media,
      segmentFiles: names,
      keyFiles: keyFiles,
      initFile: initFile,
    );
    final File index = File('${folder.path}/index.m3u8');
    await index.writeAsString(playlist, flush: true);

    final int total = await _folderBytes(folder);
    await _complete(item, index.path, total, total, quality);
  }

  int _nextSegment = 0;

  Future<String> _text(
    Uri uri,
    Map<String, String> headers,
    CancelToken token,
  ) async {
    final Response<String> response = await _dio.get<String>(
      uri.toString(),
      options: Options(
        responseType: ResponseType.plain,
        headers: headers,
        validateStatus: (int? status) => status != null && status < 400,
      ),
      cancelToken: token,
    );
    final String? body = response.data;
    if (body == null || !body.contains('#EXTM3U')) throw _Unsupported();
    return body;
  }

  Future<int> _file(
    Uri uri,
    File target,
    Map<String, String> headers,
    CancelToken token, {
    _RateLimiter? limiter,
  }) async {
    Object? lastError;
    for (int attempt = 0; attempt < _maxAttempts; attempt++) {
      try {
        final Response<ResponseBody> response = await _dio.get<ResponseBody>(
          uri.toString(),
          options: Options(
            responseType: ResponseType.stream,
            headers: headers,
            validateStatus: (int? status) => status != null && status < 400,
          ),
          cancelToken: token,
        );
        final IOSink sink = target.openWrite();
        int written = 0;
        try {
          await for (final List<int> chunk in response.data!.stream) {
            if (token.isCancelled) throw _Cancelled();
            sink.add(chunk);
            written += chunk.length;
            if (limiter != null) await limiter.account(chunk.length);
          }
          await sink.flush();
        } finally {
          await sink.close();
        }
        return written;
      } on _Cancelled {
        rethrow;
      } on Object catch (error) {
        lastError = error;
        if (token.isCancelled) throw _Cancelled();
        await Future<void>.delayed(Duration(milliseconds: 300 * (attempt + 1)));
      }
    }
    throw lastError ?? _Unsupported();
  }

  Future<int> _folderBytes(Directory folder) async {
    int total = 0;
    await for (final FileSystemEntity entity in folder.list(recursive: true)) {
      if (entity is File) {
        try {
          total += await entity.length();
        } on Object {
          // A file removed mid-walk contributes nothing.
        }
      }
    }
    return total;
  }

  int _bytesPerSecond(DownloadPreferences prefs) {
    if (prefs.maxSpeedMbps <= 0) return 0;
    return (prefs.maxSpeedMbps * 1024 * 1024 / 8).round();
  }

  void _progress({
    required DownloadItem item,
    required double fraction,
    required int downloaded,
    required int total,
    required int speed,
    required String quality,
  }) {
    final DateTime now = DateTime.now();
    final DateTime? last = _lastProgress[item.id];
    if (last != null && now.difference(last) < _progressInterval) return;
    _lastProgress[item.id] = now;

    final DownloadItem? current = _find(item.id);
    if (current == null ||
        (current.status != DownloadStatus.downloading &&
            current.status != DownloadStatus.preparing)) {
      return;
    }

    _mutate(
      item.id,
      (DownloadItem value) => value.copyWith(
        status: DownloadStatus.downloading,
        progress: fraction.clamp(0, 1),
        downloadedBytes: downloaded,
        totalBytes: total,
        speed: speed,
        quality: quality,
      ),
    );

    if (!_prefs.notifications) return;
    final AppLocalizations l10n = _localize();
    final int percent = (fraction * 100).clamp(0, 100).round();
    final int remainingBytes = (total - downloaded).clamp(0, total);
    final String? eta = speed > 0 && remainingBytes > 0
        ? l10n.downloadEtaMinutes(
            (remainingBytes / speed / 60).ceil().clamp(1, 999),
          )
        : null;
    unawaited(
      _notifications.progress(
        downloadId: item.id,
        title: item.anime.title,
        body: <String>[
          l10n.episodeBadge(item.episodeNumber),
          '$percent%',
          ?eta,
        ].join(' • '),
        percent: percent,
        coverUrl: item.anime.coverUrl,
      ),
    );
  }

  Future<void> _complete(
    DownloadItem item,
    String path,
    int downloaded,
    int total,
    String quality,
  ) async {
    final DownloadItem? current = _find(item.id);
    if (current == null) return;
    await _store.put(
      current.copyWith(
        status: DownloadStatus.completed,
        progress: 1,
        speed: 0,
        downloadedBytes: downloaded,
        totalBytes: total,
        localPath: path,
        quality: quality,
        failure: null,
        clearFailure: true,
      ),
    );
    _lastProgress.remove(item.id);
    await _notifications.clear(item.id);
    final AppLocalizations l10n = _localize();
    if (_prefs.notifications) {
      unawaited(
        _notifications.completed(
          title: item.anime.title,
          body: l10n.downloadCompleteBody(item.episodeNumber),
          coverUrl: item.anime.coverUrl,
          route: '/downloads',
        ),
      );
    }
    unawaited(
      _record(
        AppNotification(
          id: 'dl:${item.id}:done',
          kind: AppNotificationKind.downloadDone,
          title: item.anime.title,
          body: l10n.downloadCompleteBody(item.episodeNumber),
          coverUrl: item.anime.coverUrl,
          route: '/downloads',
          createdAt: DateTime.now(),
        ),
      ),
    );
  }

  void _notifyFailed(String body, {DownloadItem? item}) {
    unawaited(
      _notifications.completed(
        title: item?.anime.title ?? _localize().downloadsTitle,
        body: body,
        coverUrl: item?.anime.coverUrl ?? '',
        route: '/downloads',
      ),
    );
  }

  Future<void> _record(AppNotification notification) async {
    final NotificationStore? store = NotificationStore.instance;
    if (store == null) return;
    await store.add(notification);
  }

  @override
  void dispose() {
    _disposed = true;
    _connectivity?.cancel();
    for (final CancelToken token in _tokens.values) {
      token.cancel();
    }
    _tokens.clear();
    _store.dispose();
  }
}

/// A simple token-bucket style limiter: it waits whenever the transfer runs
/// ahead of the configured bytes per second.
class _RateLimiter {
  _RateLimiter(this.bytesPerSecond);

  final int bytesPerSecond;
  final Stopwatch _clock = Stopwatch();
  int _bytes = 0;

  Future<void> account(int chunk) async {
    if (bytesPerSecond <= 0) return;
    if (!_clock.isRunning) _clock.start();
    _bytes += chunk;
    final int expected = (_bytes / bytesPerSecond * 1000000).round();
    final int ahead = expected - _clock.elapsedMicroseconds;
    if (ahead > 5000) {
      await Future<void>.delayed(Duration(microseconds: ahead));
    }
  }
}
