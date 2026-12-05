import 'package:anilord/core/sources/models/anime_ref.dart';

import 'package:anilord/features/watch_stats/domain/watch_stats_models.dart';

abstract interface class WatchStatsRepository {
  Stream<List<DailyWatchStats>> watchDaily();

  /// Merge a remote daily record into the local store.
  Future<void> importRemote(DailyWatchStats remote);

  Stream<WatchStatsTotals> watchTotals();

  Future<void> recordSeconds({
    required DateTime at,
    required int seconds,
    required AnimeRef animeRef,
    required String title,
    required String coverUrl,
    required List<String> genres,
  });

  Future<bool> markEpisodeWatched(String episodeKey, {DateTime? day});

  Future<void> backfillFromProgress(List<Map<String, Object?>> progressEntries);

  /// Current streak adjusted for "today still alive until midnight".
  int currentStreakNow();
}
