import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/sources/failures/anime_failure.dart';
import 'package:anilord/core/sources/models/anime_ref.dart';
import 'package:anilord/core/sources/models/anime_summary.dart';
import 'package:anilord/core/sources/providers.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/widgets/app_network_image.dart';
import 'package:anilord/core/sources/models/episode.dart';
import 'package:anilord/features/library/data/library_providers.dart';
import 'package:anilord/features/library/domain/watch_progress.dart';
import 'package:anilord/features/player/domain/player_launch.dart';

/// The hero at the top of the Latest tab: up to eight featured titles that
/// advance on their own every ten seconds, can be swiped, and pause while
/// touched or while the app is not visible.
class HeroCarousel extends ConsumerStatefulWidget {
  const HeroCarousel({required this.items, super.key});

  final List<AnimeSummary> items;

  @override
  ConsumerState<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends ConsumerState<HeroCarousel>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _zoom;
  late final AnimationController _fade;

  Timer? _timer;
  int _index = 0;
  int? _previous;
  bool _tickerEnabled = true;

  bool get _autoplay => widget.items.length > 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _zoom = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    _fade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
      value: 1,
    );
    if (_autoplay) {
      _zoom.forward();
      _schedule();
    } else {
      _zoom.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool enabled = TickerMode.valuesOf(context).enabled;
    if (enabled == _tickerEnabled) return;
    _tickerEnabled = enabled;
    if (enabled) {
      _resume();
    } else {
      _pause();
    }
  }

  @override
  void didUpdateWidget(covariant HeroCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isEmpty) {
      _pause();
      return;
    }
    if (_index >= widget.items.length) {
      _index = 0;
      _previous = null;
    }
    if (!_autoplay) {
      _pause();
      return;
    }
    if (_timer == null) _resume();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _resume();
    } else {
      _pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _zoom.dispose();
    _fade.dispose();
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    if (!_autoplay || !_tickerEnabled) return;
    _timer = Timer(const Duration(seconds: 10), () => _advance(1));
  }

  void _pause() {
    _timer?.cancel();
    _timer = null;
    _zoom.stop();
  }

  void _resume() {
    if (!mounted || !_autoplay || !_tickerEnabled) return;
    _zoom.forward();
    _schedule();
  }

  void _advance(int delta) {
    if (!mounted || widget.items.isEmpty) return;
    _select((_index + delta) % widget.items.length);
  }

  void _select(int index) {
    if (!mounted || index == _index || widget.items.isEmpty) return;
    setState(() {
      _previous = _index;
      _index = index;
    });
    _fade.forward(from: 0);
    _zoom.forward(from: 0);
    _precacheNext();
    _schedule();
  }

  void _precacheNext() {
    if (widget.items.length < 2) return;
    final AnimeSummary next =
        widget.items[(_index + 1) % widget.items.length];
    final String url = next.coverUrl.isNotEmpty
        ? next.coverUrl
        : (next.bannerUrl ?? '');
    if (url.isEmpty) return;
    unawaited(precacheImage(CachedNetworkImageProvider(url), context));
  }

  void _onSwipe(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 120) return;
    final bool forward = Directionality.of(context) == TextDirection.rtl
        ? velocity > 0
        : velocity < 0;
    _select((_index + (forward ? 1 : -1)) % widget.items.length);
  }

  /// Starts the saved episode straight away, or the first episode when the
  /// title has never been opened.
  Future<void> _watch(AnimeSummary item) async {
    final WatchProgress? progress = ref
        .read(watchProgressRepositoryProvider)
        .continueEpisode(item.ref);
    EpisodeRef? target = progress?.episodeRef;

    if (target == null) {
      try {
        final List<Episode> episodes =
            await ref.read(animeRepositoryProvider).episodes(item.ref);
        if (episodes.isEmpty) {
          if (mounted) _openDetails(item);
          return;
        }
        final List<Episode> sorted = <Episode>[...episodes]
          ..sort((Episode a, Episode b) => a.number.compareTo(b.number));
        target = sorted.first.ref;
      } on AnimeFailure {
        if (mounted) _openDetails(item);
        return;
      }
    }

    if (!mounted) return;
    context.push(
      '/watch/${target.opaque}',
      extra: PlayerLaunch(anime: item, episodeRef: target),
    );
  }

  void _openDetails(AnimeSummary item) => context.push(
    '/anime/${item.ref.opaque}',
    extra: item,
  );

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final double width = MediaQuery.sizeOf(context).width;
    // Tall and wide on every phone: never a letterboxed banner strip.
    final double height = (MediaQuery.sizeOf(context).height * 0.55).clamp(
      380.0,
      560.0,
    );
    final AnimeSummary item = widget.items[_index];
    final int? previous = _previous;
    final double ratio = MediaQuery.devicePixelRatioOf(context);

    return SizedBox(
        height: height,
        width: double.infinity,
        child: Listener(
            onPointerDown: (_) => _pause(),
            onPointerUp: (_) => _resume(),
            onPointerCancel: (_) => _resume(),
            child: GestureDetector(
              onHorizontalDragEnd: _onSwipe,
              onTap: () => _watch(item),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (previous != null)
                    AnimatedBuilder(
                      animation: _fade,
                      builder: (BuildContext context, Widget? child) =>
                          Opacity(
                            opacity: 1 - _fade.value,
                            child: Transform.scale(
                              scale: 1.06,
                              child: child,
                            ),
                          ),
                      child: _image(
                        widget.items[previous],
                        width: width,
                        height: height,
                        ratio: ratio,
                      ),
                    ),
                  AnimatedBuilder(
                    animation: Listenable.merge(<Listenable>[_fade, _zoom]),
                    builder: (BuildContext context, Widget? child) => Opacity(
                      opacity: _fade.value,
                      child: Transform.scale(
                        scale: 1 + 0.06 * _zoom.value,
                        child: child,
                      ),
                    ),
                    child: _image(
                      item,
                      width: width,
                      height: height,
                      ratio: ratio,
                    ),
                  ),
                  // Darkens the very top so the status icons stay legible.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[Color(0x8C000000), Colors.transparent],
                        stops: <double>[0, 0.28],
                      ),
                    ),
                  ),
                  // Melts the artwork into the page colour of the current mode.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Colors.transparent,
                          scheme.surface.withValues(alpha: 0.72),
                          scheme.surface,
                        ],
                        stops: const <double>[0.4, 0.82, 1],
                      ),
                    ),
                  ),
                  const AnnotatedRegion<SystemUiOverlayStyle>(
                    value: SystemUiOverlayStyle.light,
                    child: SizedBox.shrink(),
                  ),
                  PositionedDirectional(
                    start: AppSpacing.lg,
                    end: AppSpacing.lg,
                    bottom: 52,
                    child: _content(context, item, l10n, theme, scheme),
                  ),
                  PositionedDirectional(
                    start: AppSpacing.lg,
                    bottom: AppSpacing.lg,
                    child: AnimatedSmoothIndicator(
                      activeIndex: _index,
                      count: widget.items.length,
                      onDotClicked: (int index) => _select(index),
                      effect: ExpandingDotsEffect(
                        activeDotColor: scheme.primary,
                        dotColor: Colors.white.withValues(alpha: 0.55),
                        dotHeight: 6,
                        dotWidth: 6,
                        expansionFactor: 2.6,
                        spacing: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _content(
    BuildContext context,
    AnimeSummary item,
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: AppCurves.standard,
          switchOutCurve: AppCurves.standard,
          transitionBuilder: (Widget child, Animation<double> animation) =>
              FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.08),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
          child: Column(
            key: ValueKey<int>(_index),
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item.genres.isNotEmpty)
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    for (final String genre in item.genres.take(2))
                      _genreChip(genre, theme),
                  ],
                ),
              if (item.genres.isNotEmpty)
                const SizedBox(height: AppSpacing.xs),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (item.rating != null) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      PhosphorIconsFill.star,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Text(
                      item.rating!.toStringAsFixed(1),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadii.pillShape,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: FilledButton.icon(
            onPressed: () => _watch(item),
            icon: const Icon(PhosphorIconsFill.play, size: 16),
            label: Text(l10n.heroWatchNow),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadii.pillShape,
              ),
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              textStyle: theme.textTheme.labelLarge,
            ),
          ),
        ),
      ],
    );
  }

  Widget _genreChip(String label, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: AppRadii.pillShape,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelSmall?.copyWith(color: Colors.white),
      ),
    );
  }

  Widget _image(
    AnimeSummary item, {
    required double width,
    required double height,
    required double ratio,
  }) {
    final String url = item.coverUrl.isNotEmpty
        ? item.coverUrl
        : (item.bannerUrl ?? '');
    return AppNetworkImage(
      alignment: Alignment.topCenter,
      url: url,
      width: width,
      height: height,
      radius: 0,
      fadeIn: false,
      cacheWidth: (width * ratio).round(),
      cacheHeight: (height * ratio).round(),
    );
  }
}
