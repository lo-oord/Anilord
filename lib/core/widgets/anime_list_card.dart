import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/sources/models/anime_summary.dart';
import 'package:anilord/core/sources/models/enums.dart';
import 'package:anilord/core/sources/models/latest_episode.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/utils/relative_time.dart';
import 'package:anilord/core/widgets/app_network_image.dart';

enum AnimeCardVariant { episode, anime }

/// One title in every list: an identical cover frame, the title, its genres, a
/// rating and either the episode badge or the status pill.
class AnimeListCard extends StatefulWidget {
  const AnimeListCard._({
    required this.variant,
    required this.title,
    required this.genres,
    required this.rating,
    required this.coverUrl,
    required this.badge,
    this.heroTag,
    this.releasedAt,
    this.pending = false,
    this.onTap,
    this.onLongPress,
    super.key,
  });

  AnimeListCard.episode({
    required LatestEpisode episode,
    bool pending = false,
    String? heroTag,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    Key? key,
  }) : this._(
         onLongPress: onLongPress,
         key: key,
         pending: pending,
         variant: AnimeCardVariant.episode,
         title: episode.animeTitle,
         genres: episode.genres,
         rating: episode.rating,
         coverUrl: episode.coverUrl,
         badge: AnimeCardBadge.episode(episode.episodeNumber),
         heroTag: heroTag,
         releasedAt: episode.releasedAt,
         onTap: onTap,
       );

  AnimeListCard.anime({
    required AnimeSummary anime,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    Key? key,
  }) : this._(
         onLongPress: onLongPress,
         key: key,
         variant: AnimeCardVariant.anime,
         title: anime.title,
         genres: anime.genres,
         rating: anime.rating,
         coverUrl: anime.coverUrl.isEmpty
             ? (anime.bannerUrl ?? '')
             : anime.coverUrl,
         badge: AnimeCardBadge.status(anime.status),
         heroTag: anime.ref.opaque,
         onTap: onTap,
       );

  final AnimeCardVariant variant;
  final String title;
  final List<String> genres;
  final double? rating;
  final String coverUrl;
  final AnimeCardBadge badge;
  final String? heroTag;

  /// The episode's release moment, shown as a relative label under its row.
  final DateTime? releasedAt;

  /// True while the extra fields are still being read: the rows they will
  /// occupy keep their height with a small placeholder instead of collapsing.
  final bool pending;
  final VoidCallback? onTap;

  /// The context actions of this card; the shared sheet, wired by the page.
  final VoidCallback? onLongPress;

  @override
  State<AnimeListCard> createState() => _AnimeListCardState();
}

class _AnimeListCardState extends State<AnimeListCard> {
  static const double _coverWidth = 92;
  static const double _coverHeight = 138;

  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final double ratio = MediaQuery.devicePixelRatioOf(context);

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1,
      duration: AppDurations.fast,
      curve: AppCurves.standard,
      child: InkWell(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onHighlightChanged: (bool highlighted) =>
            setState(() => _pressed = highlighted),
        borderRadius: AppRadii.largeShape,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _cover(context, ratio),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (widget.genres.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        widget.genres.join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ] else if (widget.pending) ...[
                      const SizedBox(height: 6),
                      _placeholder(
                        scheme,
                        width: 118,
                        height: theme.textTheme.bodySmall?.fontSize ?? 12,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        if (widget.rating != null) ...[
                          const Icon(
                            PhosphorIconsFill.star,
                            size: 14,
                            color: _amber,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            widget.rating!.toStringAsFixed(1),
                            style: theme.textTheme.labelMedium,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ] else if (widget.pending) ...[
                          _placeholder(
                            scheme,
                            width: 30,
                            height: 12,
                            radius: 3,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        Flexible(child: _badge(context)),
                      ],
                    ),
                    if (widget.releasedAt != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      _ReleaseTime(releasedAt: widget.releasedAt!),
                    ] else if (widget.pending) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      _placeholder(scheme, width: 64, height: 10, radius: 3),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A quiet block the size of the value it stands in for.
  Widget _placeholder(
    ColorScheme scheme, {
    required double width,
    required double height,
    double radius = 4,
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

  Widget _cover(BuildContext context, double ratio) {
    final Widget image = AppNetworkImage(
      url: widget.coverUrl,
      width: _coverWidth,
      height: _coverHeight,
      radius: AppRadii.medium,
      cacheWidth: (_coverWidth * ratio).round(),
      cacheHeight: (_coverHeight * ratio).round(),
    );
    final String? tag = widget.heroTag;
    if (tag == null) return image;
    return Hero(tag: 'anime-cover:$tag', child: image);
  }

  Widget _badge(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final AppLocalizations l10n = AppLocalizations.of(context);

    switch (widget.variant) {
      case AnimeCardVariant.episode:
        return _Pill(
          label: l10n.episodeBadge(widget.badge.episode ?? 0),
          foreground: scheme.primary,
          background: scheme.primary.withValues(alpha: isDark ? 0.16 : 0.1),
          textStyle: theme.textTheme.labelSmall?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w600,
          ),
        );
      case AnimeCardVariant.anime:
        return AnimeStatusPill(
          status: widget.badge.status ?? AnimeStatus.unknown,
        );
    }
  }
}

// Kept above the pill so the list and the grid always agree.
const Color _amber = Color(0xFFF5B301);

Color animeStatusColor(AnimeStatus status, ColorScheme scheme) =>
    switch (status) {
      AnimeStatus.ongoing => const Color(0xFF3FA45B),
      AnimeStatus.completed => scheme.onSurfaceVariant,
      AnimeStatus.upcoming => const Color(0xFF3E7BFA),
      AnimeStatus.paused => _amber,
      AnimeStatus.unknown => scheme.onSurfaceVariant,
    };

String animeStatusLabel(AppLocalizations l10n, AnimeStatus status) =>
    switch (status) {
      AnimeStatus.ongoing => l10n.statusOngoing,
      AnimeStatus.completed => l10n.statusCompleted,
      AnimeStatus.upcoming => l10n.statusUpcoming,
      AnimeStatus.paused => l10n.statusPaused,
      AnimeStatus.unknown => l10n.statusUpcoming,
    };

/// The status mark shared by the list card and the grid card.
class AnimeStatusPill extends StatelessWidget {
  const AnimeStatusPill({
    required this.status,
    this.compact = false,
    super.key,
  });

  final AnimeStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color color = animeStatusColor(status, scheme);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : AppSpacing.sm,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.14),
        borderRadius: AppRadii.pillShape,
      ),
      child: Text(
        animeStatusLabel(AppLocalizations.of(context), status),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: compact ? 9 : null,
        ),
      ),
    );
  }
}

class AnimeCardBadge {
  const AnimeCardBadge._(this.episode, this.status);

  const AnimeCardBadge.episode(int number) : this._(number, null);

  const AnimeCardBadge.status(AnimeStatus status) : this._(null, status);

  final int? episode;
  final AnimeStatus? status;
}

/// The muted clock row under an episode card, refreshed every minute.
class _ReleaseTime extends ConsumerWidget {
  const _ReleaseTime({required this.releasedAt});

  final DateTime releasedAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final DateTime now =
        ref.watch(minuteTickProvider).asData?.value ?? DateTime.now();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          PhosphorIconsRegular.clock,
          size: 13,
          color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
        ),
        const SizedBox(width: AppSpacing.xxs),
        Flexible(
          child: Text(
            relativeReleaseTime(context, l10n, releasedAt, now),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.foreground,
    required this.background,
    required this.textStyle,
  });

  final String label;
  final Color foreground;
  final Color background;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.pillShape,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textStyle,
      ),
    );
  }
}

/// The hairline between two cards, indented to start after the cover.
class AppCardDivider extends StatelessWidget {
  const AppCardDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.md + _AnimeListCardState._coverWidth + 14,
      ),
      child: Divider(
        height: 0.5,
        thickness: 0.5,
        color: scheme.onSurface.withValues(alpha: 0.08),
      ),
    );
  }
}
