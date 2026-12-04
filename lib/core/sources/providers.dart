import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:anilord/core/sources/anime_repository.dart';
import 'package:anilord/core/sources/anime_source.dart';
import 'package:anilord/core/sources/extractors/video_extractors.dart';
import 'package:anilord/core/sources/failures/anime_failure.dart';
import 'package:anilord/core/sources/models/anime_details.dart';
import 'package:anilord/core/sources/models/anime_filters.dart';
import 'package:anilord/core/sources/models/anime_ref.dart';
import 'package:anilord/core/sources/models/anime_summary.dart';
import 'package:anilord/core/sources/models/episode.dart';
import 'package:anilord/core/sources/models/latest_episode.dart';
import 'package:anilord/core/sources/models/paged_result.dart';
import 'package:anilord/core/sources/models/video_stream.dart';
import 'package:anilord/core/sources/sources/cartoon_source.dart';
import 'package:anilord/core/sources/sources/catalogue_source.dart';
import 'package:anilord/core/sources/support/search_index.dart';
import 'package:anilord/core/sources/support/source_http.dart';

/// Builds the aggregated repository. It takes no Riverpod state, so the
/// notification worker can build the same engine inside its own isolate.
AnimeRepository buildAnimeRepository() {
  final extraction = VideoExtraction(SourceHttp.mediaClient());
  final firestore = FirestoreClient(SourceHttp.jsonClient());
  final index = SearchIndexClient(SourceHttp.jsonClient(), firestore);

  return AnimeRepository(
    sources: List<AnimeSource>.unmodifiable(<AnimeSource>[
      CatalogueSource(index, firestore, extraction),
      CartoonSource(
        SourceHttp.textClient(),
        catalogue: CartoonCatalogue.spaceToonGo,
      ),
      CartoonSource(
        SourceHttp.textClient(),
        catalogue: CartoonCatalogue.classic,
      ),
    ]),
  );
}

/// The single repository every screen reads from.
final animeRepositoryProvider = Provider<AnimeRepository>(
  (ref) => buildAnimeRepository(),
);

/// The aggregated latest-episodes feed.
final latestFeedProvider =
    AsyncNotifierProvider<LatestFeedController, PagedResult<LatestEpisode>>(
  LatestFeedController.new,
);

class LatestFeedController
    extends AsyncNotifier<PagedResult<LatestEpisode>> {
  bool _busy = false;

  @override
  Future<PagedResult<LatestEpisode>> build() =>
      ref.read(animeRepositoryProvider).latestEpisodes();

  Future<void> loadMore() async {
    final current = state.asData?.value;
    if (_busy || current == null || !current.hasNextPage) return;
    _busy = true;
    try {
      final repository = ref.read(animeRepositoryProvider);
      state = AsyncData(await repository.nextLatestEpisodes());
    } on AnimeFailure catch (failure, stackTrace) {
      state = AsyncError(failure, stackTrace);
    } finally {
      _busy = false;
    }
  }
}

/// The featured titles, one update per catalogue as soon as it answers.
final featuredBatchesProvider = StreamProvider<PagedResult<AnimeSummary>>(
  (ref) => ref.watch(animeRepositoryProvider).featuredBatches(),
);

/// The aggregated featured feed used by the hero and suggestions.
final featuredFeedProvider =
    AsyncNotifierProvider<FeaturedFeedController, PagedResult<AnimeSummary>>(
  FeaturedFeedController.new,
);

class FeaturedFeedController
    extends AsyncNotifier<PagedResult<AnimeSummary>> {
  bool _busy = false;

  @override
  Future<PagedResult<AnimeSummary>> build() =>
      ref.read(animeRepositoryProvider).featured();

  Future<void> loadMore() async {
    final current = state.asData?.value;
    if (_busy || current == null || !current.hasNextPage) return;
    _busy = true;
    try {
      final repository = ref.read(animeRepositoryProvider);
      state = AsyncData(await repository.nextFeatured());
    } on AnimeFailure catch (failure, stackTrace) {
      state = AsyncError(failure, stackTrace);
    } finally {
      _busy = false;
    }
  }
}

/// The aggregated search feed, reset on every new query or filter.
final searchFeedProvider =
    AsyncNotifierProvider<SearchFeedController, PagedResult<AnimeSummary>>(
  SearchFeedController.new,
);

class SearchFeedController extends AsyncNotifier<PagedResult<AnimeSummary>> {
  bool _busy = false;

  @override
  Future<PagedResult<AnimeSummary>> build() async =>
      const PagedResult(
        items: <AnimeSummary>[],
        hasNextPage: false,
      );

  Future<void> search(String query, AnimeFilters filters) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(animeRepositoryProvider).search(query, filters),
    );
  }

  Future<void> loadMore() async {
    final current = state.asData?.value;
    if (_busy || current == null || !current.hasNextPage) return;
    _busy = true;
    try {
      final repository = ref.read(animeRepositoryProvider);
      state = AsyncData(await repository.nextSearch());
    } on AnimeFailure catch (failure, stackTrace) {
      state = AsyncError(failure, stackTrace);
    } finally {
      _busy = false;
    }
  }
}

/// The details of one title, routed to its own catalogue.
final animeDetailsProvider =
    FutureProvider.family<AnimeDetails, AnimeRef>((ref, animeRef) {
  return ref.watch(animeRepositoryProvider).details(animeRef);
});

/// The episodes of one title.
final animeEpisodesProvider =
    FutureProvider.family<List<Episode>, AnimeRef>((ref, animeRef) {
  return ref.watch(animeRepositoryProvider).episodes(animeRef);
});

/// The mirrors of one episode.
final episodeServersProvider =
    FutureProvider.family<List<VideoServer>, EpisodeRef>((ref, episodeRef) {
  return ref.watch(animeRepositoryProvider).servers(episodeRef);
});
