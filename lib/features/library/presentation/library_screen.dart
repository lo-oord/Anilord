import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/settings/app_settings.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/widgets/anime_grid_card.dart';
import 'package:anilord/core/widgets/anime_list_card.dart';
import 'package:anilord/core/widgets/cards_skeleton.dart';
import 'package:anilord/core/widgets/feedback_states.dart';
import 'package:anilord/core/widgets/floating_nav_bar.dart';
import 'package:anilord/features/library/data/library_providers.dart';
import 'package:anilord/features/library/domain/library_entry.dart';
import 'package:anilord/features/library/domain/library_section.dart';
import 'package:anilord/features/library/domain/watch_progress.dart';
import 'package:anilord/features/library/presentation/library_labels.dart';
import 'package:anilord/features/downloads/presentation/widgets/downloads_entry_button.dart';
import 'package:anilord/features/library/presentation/widgets/library_sheet.dart';

/// The library tab: four shelves of saved titles, live from the local
/// storage, each swipeable and keeping its own scroll position.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: LibrarySection.values.length,
    vsync: this,
  );

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final AsyncValue<List<LibraryEntry>> entriesAsync =
        ref.watch(libraryEntriesProvider);
    final List<LibraryEntry> entries =
        entriesAsync.asData?.value ?? const <LibraryEntry>[];
    final List<WatchProgress> progress =
        ref.watch(watchProgressProvider).asData?.value ??
            const <WatchProgress>[];
    final AnimeCardLayout layout = ref.watch(appSettingsProvider).cardLayout;
    final Map<LibrarySection, int> counts = <LibrarySection, int>{
      for (final LibrarySection section in LibrarySection.values)
        section: entries
            .where((LibraryEntry entry) => entry.section == section)
            .length,
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            bottom: FloatingNavBar.reservedHeight(context),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.libraryTab,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const DownloadsEntryButton(),
                  ],
                ),
              ),
              TabBar(
                controller: _tabs,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                overlayColor: WidgetStatePropertyAll<Color>(
                  scheme.primary.withValues(alpha: 0.06),
                ),
                indicator: BoxDecoration(
                  borderRadius: AppRadii.pillShape,
                  color: scheme.primary.withValues(
                    alpha: isDark ? 0.22 : 0.12,
                  ),
                ),
                labelColor: scheme.primary,
                unselectedLabelColor: scheme.onSurfaceVariant,
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.xs,
                ),
                tabs: [
                  for (final LibrarySection section in LibrarySection.values)
                    _tab(section, counts[section] ?? 0, theme, l10n),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    for (final LibrarySection section in LibrarySection.values)
                      _SectionList(
                        section: section,
                        layout: layout,
                        entries: entries,
                        progress: progress,
                        loading:
                            entriesAsync.isLoading && entries.isEmpty,
                        failed: entriesAsync.hasError && entries.isEmpty,
                        onRetry: () => ref.invalidate(libraryEntriesProvider),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(
    LibrarySection section,
    int count,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    return Tab(
      height: 40,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            section.label(l10n),
            style: theme.textTheme.labelLarge,
          ),
          if (count > 0) ...[
            const SizedBox(width: AppSpacing.xs),
            Container(
              constraints: const BoxConstraints(minWidth: 18),
              height: 18,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xxs,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.14,
                ),
                borderRadius: AppRadii.pillShape,
              ),
              child: Text(
                '$count',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 10,
                  height: 1,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionList extends StatelessWidget {
  const _SectionList({
    required this.section,
    required this.layout,
    required this.entries,
    required this.progress,
    required this.loading,
    required this.failed,
    required this.onRetry,
  });

  final LibrarySection section;
  final AnimeCardLayout layout;
  final List<LibraryEntry> entries;
  final List<WatchProgress> progress;
  final bool loading;
  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    if (loading) return const CardsSkeleton();

    if (failed) {
      return AppErrorState(
        icon: PhosphorIconsRegular.wifiSlash,
        message: l10n.errorLoad,
        retryLabel: l10n.retry,
        onRetry: onRetry,
      );
    }

    final List<LibraryEntry> items = <LibraryEntry>[
      for (final LibraryEntry entry in entries)
        if (entry.section == section) entry,
    ]..sort(
        (LibraryEntry a, LibraryEntry b) =>
            b.updatedAt.compareTo(a.updatedAt),
      );

    if (items.isEmpty) {
      return ListView(
        padding: const EdgeInsetsDirectional.only(top: AppSpacing.xxl),
        children: [
          AppEmptyState(
            icon: section.icon,
            message: l10n.emptySection(section.label(l10n)),
          ),
        ],
      );
    }

    if (layout == AnimeCardLayout.grid) {
      return GridView.builder(
        key: PageStorageKey<String>('library-grid-${section.name}'),
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        gridDelegate: animeGridDelegate,
        itemCount: items.length,
        itemBuilder: (BuildContext context, int index) {
          final LibraryEntry entry = items[index];
          return AnimeGridCard(
            anime: entry.snapshot,
            onTap: () => context.push(
              '/anime/${entry.animeRef.opaque}',
              extra: entry.snapshot,
            ),
            onLongPress: () => showLibrarySheet(context, entry.snapshot),
          );
        },
      );
    }

    return ListView.builder(
      key: PageStorageKey<String>('library-${section.name}'),
      padding: EdgeInsets.zero,
      itemCount: items.length,
      itemBuilder: (BuildContext context, int index) {
        final LibraryEntry entry = items[index];
        final WatchProgress? last = section == LibrarySection.watching
            ? _lastProgress(entry)
            : null;

        return Column(
          children: [
            GestureDetector(
              onLongPress: () =>
                  showLibrarySheet(context, entry.snapshot),
              child: AnimeListCard.anime(
                anime: entry.snapshot,
                onTap: () => context.push(
                  '/anime/${entry.animeRef.opaque}',
                  extra: entry.snapshot,
                ),
              ),
            ),
            if (last != null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.md + 92 + 14,
                  AppSpacing.xxs,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.lastWatchedEpisode(last.episodeNumber),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: AppRadii.pillShape,
                      child: LinearProgressIndicator(
                        value: last.fraction,
                        minHeight: 3,
                        backgroundColor: scheme.surfaceContainerHighest,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            if (index != items.length - 1) const AppCardDivider(),
          ],
        );
      },
    );
  }

  WatchProgress? _lastProgress(LibraryEntry entry) {
    final List<WatchProgress> items = <WatchProgress>[
      for (final WatchProgress item in progress)
        if (item.animeRef == entry.animeRef) item,
    ]..sort(
        (WatchProgress a, WatchProgress b) =>
            b.updatedAt.compareTo(a.updatedAt),
      );
    return items.isEmpty ? null : items.first;
  }
}
