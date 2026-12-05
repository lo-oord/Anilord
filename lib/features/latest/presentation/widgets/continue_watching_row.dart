import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/widgets/app_network_image.dart';
import 'package:anilord/core/widgets/section_header.dart';
import 'package:anilord/features/library/data/continue_watching.dart';

/// The horizontal «تابع المشاهدة» shelf between the hero and the newest
/// episodes. It renders nothing while there is nothing to resume.
class ContinueWatchingRow extends ConsumerWidget {
  const ContinueWatchingRow({super.key});

  static const double _cardWidth = 200;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<ContinueWatchingEntry> entries =
        ref.watch(continueWatchingProvider).asData?.value ??
            const <ContinueWatchingEntry>[];
    if (entries.isEmpty) return const SizedBox.shrink();
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(title: l10n.continueWatchingSection),
        SizedBox(
          height: 172,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              AppSpacing.xxs,
              AppSpacing.md,
              0,
            ),
            itemCount: entries.length,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: AppSpacing.sm),
            itemBuilder: (BuildContext context, int index) =>
                _Card(entry: entries[index], width: _cardWidth),
          ),
        ),
      ],
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card({required this.entry, required this.width});

  final ContinueWatchingEntry entry;
  final double width;

  void _open(BuildContext context) {
    context.push(
      '/watch/${entry.launch.episodeRef.opaque}',
      extra: entry.launch,
    );
  }

  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final _Action? action = await showModalBottomSheet<_Action>(
    useRootNavigator: true,
      context: context,
      useSafeArea: true,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  l10n.continueWatchingSection,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(PhosphorIconsRegular.eyeSlash, size: 20),
              title: Text(l10n.continueRemove),
              onTap: () => Navigator.of(context).pop(_Action.remove),
            ),
            ListTile(
              leading: const Icon(PhosphorIconsRegular.checkCircle, size: 20),
              title: Text(l10n.markWatchedAction),
              onTap: () => Navigator.of(context).pop(_Action.watched),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ),
      ),
    );
    if (action == null) return;
    final ContinueWatchingController controller =
        ref.read(continueWatchingProvider.notifier);
    switch (action) {
      case _Action.remove:
        await controller.hide(entry.animeRef);
      case _Action.watched:
        await controller.markWatched(entry.progress);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return GestureDetector(
      onLongPress: () => _menu(context, ref),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Material(
              color: scheme.surfaceContainerHighest,
              borderRadius: AppRadii.mediumShape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _open(context),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      AppNetworkImage(
                        url: entry.coverUrl,
                        radius: 0,
                        alignment: Alignment.topCenter,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Color(0x00000000),
                              Color(0x66000000),
                            ],
                          ),
                        ),
                      ),
                      Center(
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.42),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            PhosphorIconsFill.play,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: LinearProgressIndicator(
                          value: entry.fraction,
                          minHeight: 2.5,
                          color: scheme.primary,
                          backgroundColor: Colors.white.withValues(alpha: 0.24),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              entry.animeTitle.isEmpty
                  ? l10n.continueWatchingSection
                  : entry.animeTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              entry.isNext
                  ? l10n.continueNextEpisode(entry.episodeNumber)
                  : l10n.continueEpisodeRemaining(
                      entry.episodeNumber,
                      entry.remainingMinutes,
                    ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Action { remove, watched }
