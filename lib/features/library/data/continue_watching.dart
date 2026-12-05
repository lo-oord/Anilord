import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anilord/core/constants/storage_keys.dart';
import 'package:anilord/core/settings/content_preferences.dart';
import 'package:anilord/core/sources/models/anime_ref.dart';
import 'package:anilord/core/sources/models/anime_summary.dart';
import 'package:anilord/core/utils/preferences.dart';
import 'package:anilord/features/library/data/library_providers.dart';
import 'package:anilord/features/library/domain/watch_progress.dart';
import 'package:anilord/features/player/domain/player_launch.dart';

/// One card of «تابع المشاهدة»: the episode to resume, or the next one when
/// the last episode was finished.
class ContinueWatchingEntry {
  const ContinueWatchingEntry({required this.progress, required this.isNext});

  final WatchProgress progress;
  final bool isNext;

  AnimeRef get animeRef => progress.animeRef;

  String get animeTitle => progress.animeTitle;

  String get coverUrl => progress.coverUrl;

  int get episodeNumber => isNext
      ? (progress.nextEpisodeNumber ?? progress.episodeNumber + 1)
      : progress.episodeNumber;

  double get fraction => isNext ? 0 : progress.fraction;

  int get remainingMinutes => progress.remainingMinutes;

  /// What the player needs to open the right episode; the summary is the
  /// stored snapshot, so the first frame needs no request.
  PlayerLaunch get launch => PlayerLaunch(
    anime: AnimeSummary(
      ref: progress.animeRef,
      title: progress.animeTitle,
      coverUrl: progress.coverUrl,
    ),
    episodeRef: progress.nextEpisodeRef ?? progress.episodeRef,
  );
}

/// The «تابع المشاهدة» shelf: one entry per anime, newest first, up to 15.
class ContinueWatchingController
    extends AsyncNotifier<List<ContinueWatchingEntry>> {
  Set<String> _hidden = <String>{};

  @override
  Future<List<ContinueWatchingEntry>> build() async {
    _hidden = _readHidden();
    final AsyncValue<List<WatchProgress>> progress = ref.watch(
      watchProgressProvider,
    );
    if (progress.hasError && progress.asData == null) {
      throw progress.error!;
    }
    final Set<String> visible = ref.watch(visibleSourceIdsProvider);
    return _compose(progress.asData?.value ?? const <WatchProgress>[], visible);
  }

  List<ContinueWatchingEntry> _compose(
    List<WatchProgress> progress,
    Set<String> visible,
  ) {
    final Map<String, WatchProgress> latest = <String, WatchProgress>{};
    for (final WatchProgress item in progress) {
      if (_hidden.contains(item.animeRef.opaque)) continue;
      if (!visible.contains(item.animeRef.sourceId)) continue;
      final WatchProgress? seen = latest[item.animeRef.opaque];
      if (seen == null || item.updatedAt.isAfter(seen.updatedAt)) {
        latest[item.animeRef.opaque] = item;
      }
    }

    final List<ContinueWatchingEntry> entries = <ContinueWatchingEntry>[];
    for (final WatchProgress item in latest.values) {
      // Marginally started episodes are noise, not a shelf entry.
      if (!item.isWatched && item.fraction < 0.03) continue;
      // Only a finished episode with a known successor turns into «التالي»;
      // being halfway through still resumes the episode itself.
      final bool next = item.isWatched && item.nextEpisodeRef != null;
      entries.add(ContinueWatchingEntry(progress: item, isNext: next));
    }

    entries.sort(
      (ContinueWatchingEntry a, ContinueWatchingEntry b) =>
          b.progress.updatedAt.compareTo(a.progress.updatedAt),
    );
    return List<ContinueWatchingEntry>.unmodifiable(
      entries.take(15).toList(growable: false),
    );
  }

  /// Hides one anime from the shelf without touching its progress.
  Future<void> hide(AnimeRef animeRef) async {
    _hidden = <String>{..._hidden, animeRef.opaque};
    state = AsyncData(_compose(_current(), ref.read(visibleSourceIdsProvider)));
    final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
    await prefs.setStringList(
      StorageKeys.continueWatchingHidden,
      _hidden.toList(growable: false),
    );
  }

  /// Marks the episode as fully watched, which removes it from the shelf.
  Future<void> markWatched(WatchProgress item) async {
    final int duration = item.durationMs;
    await ref
        .read(watchProgressRepositoryProvider)
        .save(
          item.copyWith(
            positionMs: duration > 0 ? duration : item.positionMs,
            isWatched: true,
            updatedAt: DateTime.now(),
          ),
        );
  }

  List<WatchProgress> _current() =>
      ref.read(watchProgressProvider).asData?.value ?? const <WatchProgress>[];

  Set<String> _readHidden() {
    final List<String>? raw = ref
        .read(sharedPreferencesProvider)
        .getStringList(StorageKeys.continueWatchingHidden);
    return <String>{...?raw};
  }
}

final continueWatchingProvider =
    AsyncNotifierProvider<
      ContinueWatchingController,
      List<ContinueWatchingEntry>
    >(ContinueWatchingController.new);
