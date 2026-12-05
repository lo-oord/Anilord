import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/sources/anime_repository.dart';
import 'package:anilord/core/sources/models/anime_summary.dart';
import 'package:anilord/core/sources/models/latest_episode.dart';
import 'package:anilord/core/sources/models/paged_result.dart';
import 'package:anilord/core/sources/providers.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/widgets/anime_list_card.dart';
import 'package:anilord/core/widgets/cards_skeleton.dart';
import 'package:anilord/core/widgets/feedback_states.dart';
import 'package:anilord/core/widgets/floating_nav_bar.dart';
import 'package:anilord/core/widgets/section_header.dart';
import 'package:anilord/features/latest/presentation/widgets/continue_watching_row.dart';
import 'package:anilord/features/latest/presentation/widgets/hero_carousel.dart';
import 'package:anilord/features/player/domain/player_launch.dart';

/// The Latest tab: a featured hero over the newest episodes, with
/// pull-to-refresh and endless scrolling across every catalogue.
class LatestScreen extends ConsumerStatefulWidget {
  const LatestScreen({super.key});

  @override
  ConsumerState<LatestScreen> createState() => _LatestScreenState();
}

class _LatestScreenState extends ConsumerState<LatestScreen> {
  static const int _heroLimit = 8;

  late final PagingController<int, LatestEpisode> _controller;
  final Set<String> _entered = <String>{};
  bool _more = true;

  // The live batch stream of the newest episodes; refreshed on pull instead
  // of waiting for every catalogue to answer before the first card shows.
  StreamSubscription<PagedResult<LatestEpisode>>? _batch;

  @override
  void initState() {
    super.initState();
    _controller = PagingController<int, LatestEpisode>(
      getNextPageKey: _nextPageKey,
      fetchPage: _fetchPage,
    );
    _controller.fetchNextPage();
  }

  @override
  void dispose() {
    _batch?.cancel();
    _controller.dispose();
    super.dispose();
  }

  int? _nextPageKey(PagingState<int, LatestEpisode> state) {
    if (!_more) return null;
    return state.keys.isEmpty ? 0 : state.keys.last + 1;
  }

  Future<List<LatestEpisode>> _fetchPage(int pageKey) async {
    final AnimeRepository repository = ref.read(animeRepositoryProvider);
    if (pageKey == 0) {
      final Completer<List<LatestEpisode>> first =
          Completer<List<LatestEpisode>>();
      await _batch?.cancel();
      _batch = repository.latestBatches().listen(
        (PagedResult<LatestEpisode> batch) {
          _more = batch.hasNextPage;
          if (first.isCompleted) {
            _appendBatch(batch.items);
          } else {
            first.complete(batch.items);
          }
        },
        onError: (Object error, StackTrace stack) {
          if (!first.isCompleted) first.completeError(error, stack);
        },
        onDone: () {
          if (!first.isCompleted) first.complete(const <LatestEpisode>[]);
        },
      );
      return first.future;
    }

    final Set<String> known = <String>{
      for (final List<LatestEpisode> page in _controller.value.pages)
        for (final LatestEpisode item in page) item.episodeRef.opaque,
    };
    final PagedResult<LatestEpisode> next =
        await repository.nextLatestEpisodes();
    _more = next.hasNextPage;
    return <LatestEpisode>[
      for (final LatestEpisode item in next.items)
        if (!known.contains(item.episodeRef.opaque)) item,
    ];
  }

  Future<void> _refresh() async {
    ref.invalidate(featuredBatchesProvider);
    _more = true;
    _controller.refresh();
    await Future<void>.delayed(Duration.zero);
  }

  /// Appends a later batch without reordering the cards already shown.
  void _appendBatch(List<LatestEpisode> items) {
    if (!mounted) return;
    final PagingState<int, LatestEpisode> state = _controller.value;
    if (state.pages.isEmpty) return;
    final Set<String> seen = <String>{
      for (final List<LatestEpisode> page in state.pages)
        for (final LatestEpisode item in page) item.episodeRef.opaque,
    };
    final List<LatestEpisode> extra = <LatestEpisode>[
      for (final LatestEpisode item in items)
        if (seen.add(item.episodeRef.opaque)) item,
    ];
    if (extra.isEmpty) return;
    final List<List<LatestEpisode>> pages =
        state.pages.map(List<LatestEpisode>.of).toList();
    pages[pages.length - 1] = <LatestEpisode>[...pages.last, ...extra];
    _controller.value = PagingState<int, LatestEpisode>(
      pages: pages,
      keys: state.keys.toList(),
      hasNextPage: _more,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<PagedResult<AnimeSummary>> featured =
        ref.watch(featuredBatchesProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: scheme.primary,
        backgroundColor: scheme.surface,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverSafeArea(
              top: true,
              bottom: false,
              sliver: SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: AppSpacing.xs,
                  ),
                  child: _hero(featured, l10n),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: ContinueWatchingRow()),
            const SliverToBoxAdapter(child: ContinueWatchingRow()),
            SliverToBoxAdapter(
              child: SectionHeader(title: l10n.latestEpisodesSection),
            ),
            SliverPadding(
              padding: EdgeInsetsDirectional.only(
                bottom:
                    FloatingNavBar.reservedHeight(context) + AppSpacing.md,
              ),
              sliver: PagedSliverList<int, LatestEpisode>(
                state: _controller.value,
                fetchNextPage: _controller.fetchNextPage,
                builderDelegate: PagedChildBuilderDelegate<LatestEpisode>(
                  itemBuilder:
                      (BuildContext context, LatestEpisode item, int index) =>
                          _card(context, item),
                  firstPageProgressIndicatorBuilder: (
                    BuildContext context,
                  ) =>
                      const CardsSkeleton(),
                  firstPageErrorIndicatorBuilder:
                      (BuildContext context, Object error) => AppErrorState(
                    icon: PhosphorIconsRegular.wifiSlash,
                    message: l10n.errorLoad,
                    retryLabel: l10n.retry,
                    onRetry: _controller.refresh,
                  ),
                  noItemsFoundIndicatorBuilder: (BuildContext context) =>
                      AppEmptyState(
                    icon: PhosphorIconsRegular.television,
                    message: l10n.emptyLatest,
                  ),
                  newPageProgressIndicatorBuilder: (BuildContext context) =>
                      const PagingFooter(),
                  newPageErrorIndicatorBuilder:
                      (BuildContext context, Object error) => PagingErrorRow(
                    message: l10n.errorUnexpected,
                    retryLabel: l10n.retry,
                    onRetry: _controller.fetchNextPage,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero(
    AsyncValue<PagedResult<AnimeSummary>> featured,
    AppLocalizations l10n,
  ) {
    return featured.when(
      skipLoadingOnRefresh: true,
      loading: () => const _HeroSkeleton(),
      error: (Object error, StackTrace stackTrace) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: AppErrorState(
          icon: PhosphorIconsRegular.wifiSlash,
          message: l10n.errorLoad,
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(featuredBatchesProvider),
        ),
      ),
      data: (PagedResult<AnimeSummary> value) {
        final List<AnimeSummary> items =
            value.items.take(_heroLimit).toList(growable: false);
        if (items.isEmpty) return const SizedBox.shrink();
        return HeroCarousel(items: items);
      },
    );
  }

  Widget _card(BuildContext context, LatestEpisode item) {
    final Widget card = AnimeListCard.episode(
      episode: item,
      onTap: () => context.push(
        '/watch/${item.episodeRef.opaque}',
        extra: PlayerLaunch(
          anime: item.anime,
          episodeRef: item.episodeRef,
        ),
      ),
    );
    final bool isNew = _entered.add(item.episodeRef.opaque);
    if (!isNew) return card;
    return card
        .animate()
        .fadeIn(duration: AppDurations.normal)
        .slideY(begin: 0.04, curve: AppCurves.standard);
  }
}

/// The hero's own loading shape, mirroring its rounded frame and lines.
class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton();

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final double width =
        MediaQuery.sizeOf(context).width - AppSpacing.md * 2;
    final double height = (width * 0.62).clamp(180.0, 320.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Skeletonizer(
        ignorePointers: true,
        child: SizedBox(
          height: height,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            alignment: AlignmentDirectional.bottomStart,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: AppRadii.extraLargeShape,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _bone(scheme, width: 62, height: 18),
                    const SizedBox(width: AppSpacing.xs),
                    _bone(scheme, width: 48, height: 18),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                _bone(scheme, width: 220, height: 22),
                const SizedBox(height: AppSpacing.xs),
                _bone(scheme, width: 120, height: 22),
                const SizedBox(height: AppSpacing.sm),
                _bone(scheme, width: 120, height: 40, radius: AppRadii.pill),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bone(
    ColorScheme scheme, {
    required double width,
    required double height,
    double radius = AppSpacing.xxs,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
