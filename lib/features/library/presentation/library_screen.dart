import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anilord/core/constants/storage_keys.dart';
import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/settings/app_settings.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/utils/preferences.dart';
import 'dart:async';

import 'package:anilord/core/widgets/anime_grid_card.dart';
import 'package:anilord/core/widgets/card_actions.dart';
import 'package:anilord/core/widgets/anime_list_card.dart';
import 'package:anilord/core/widgets/cards_skeleton.dart';
import 'package:anilord/core/widgets/feedback_states.dart';
import 'package:anilord/core/widgets/floating_nav_bar.dart';
import 'package:anilord/features/downloads/presentation/widgets/downloads_entry_button.dart';
import 'package:anilord/features/library/data/library_providers.dart';
import 'package:anilord/features/library/domain/library_entry.dart';
import 'package:anilord/features/library/domain/library_section.dart';
import 'package:anilord/features/library/domain/watch_progress.dart';
import 'package:anilord/features/library/presentation/library_labels.dart';
import 'package:anilord/features/library/presentation/widgets/library_sort_sheet.dart';

/// The library tab: four shelves of saved titles, live from the local
/// storage, each swipeable and keeping its own scroll position. Titles can be
/// searched locally and ordered by the user's own sort choice.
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
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  LibrarySort _sort = LibrarySort.lastUpdated;
  bool _ascending = false;
  bool _searching = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
    _sort = LibrarySort.fromName(
      prefs.getString(StorageKeys.librarySort),
    );
    _ascending = prefs.getBool(StorageKeys.librarySortAscending) ?? false;
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _persistSort() async {
    final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(StorageKeys.librarySort, _sort.name);
    await prefs.setBool(StorageKeys.librarySortAscending, _ascending);
  }

  Future<void> _openSort() async {
    _searchFocus.unfocus();
    final LibrarySortChoice? choice = await showLibrarySortSheet(
      context,
      sort: _sort,
      ascending: _ascending,
    );
    if (choice == null || !mounted) return;
    setState(() {
      _sort = choice.sort;
      _ascending = choice.ascending;
    });
    await _persistSort();
  }

  void _openSearch() {
    setState(() => _searching = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  void _closeSearch() {
    _search.clear();
    _searchFocus.unfocus();
    setState(() {
      _query = '';
      _searching = false;
    });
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
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.xs,
                ),
                child: AnimatedSwitcher(
                  duration: AppDurations.fast,
                  switchInCurve: AppCurves.standard,
                  switchOutCurve: AppCurves.standard,
                  child: _searching
                      ? _searchBar(theme, scheme, l10n)
                      : _titleRow(theme, scheme, l10n),
                ),
              ),
              if (!_searching) const SizedBox(height: AppSpacing.xxs),
              TabBar(
                controller: _tabs,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                overlayColor: WidgetStatePropertyAll<Color>(
                  scheme.onSurface.withValues(alpha: 0.04),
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
                tabs: <Widget>[
                  for (final LibrarySection section in LibrarySection.values)
                    _tab(section, counts[section] ?? 0, theme, l10n),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: <Widget>[
                    for (final LibrarySection section in LibrarySection.values)
                      _SectionList(
                        section: section,
                        layout: layout,
                        entries: entries,
                        progress: progress,
                        query: _query,
                        sort: _sort,
                        ascending: _ascending,
                        loading: entriesAsync.isLoading && entries.isEmpty,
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

  Widget _titleRow(
    ThemeData theme,
    ColorScheme scheme,
    AppLocalizations l10n,
  ) {
    return Row(
      key: const ValueKey<String>('library-title'),
      children: <Widget>[
        Expanded(
          child: Text(
            l10n.libraryTab,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton(
          onPressed: _openSearch,
          tooltip: l10n.librarySearchHint,
          icon: const Icon(PhosphorIconsRegular.magnifyingGlass, size: 24),
          color: scheme.onSurface,
        ),
        IconButton(
          onPressed: _openSort,
          tooltip: l10n.sortByTitle,
          icon: const Icon(PhosphorIconsRegular.arrowsDownUp, size: 24),
          color: scheme.onSurface,
        ),
        const DownloadsEntryButton(),
      ],
    );
  }

  Widget _searchBar(
    ThemeData theme,
    ColorScheme scheme,
    AppLocalizations l10n,
  ) {
    return Row(
      key: const ValueKey<String>('library-search'),
      children: <Widget>[
        Expanded(
          child: TextField(
            controller: _search,
            focusNode: _searchFocus,
            autofocus: false,
            textInputAction: TextInputAction.search,
            onChanged: (String value) => setState(() => _query = value),
            style: theme.textTheme.bodyLarge,
            cursorColor: scheme.primary,
            decoration: InputDecoration(
              hintText: l10n.librarySearchHint,
              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              prefixIcon: Icon(
                PhosphorIconsRegular.magnifyingGlass,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
              filled: true,
              fillColor: scheme.surfaceContainerHighest.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.5 : 0.6,
              ),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: AppRadii.pillShape,
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadii.pillShape,
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppRadii.pillShape,
                borderSide: BorderSide(color: scheme.primary, width: 1.4),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: _closeSearch,
          tooltip: l10n.clearSearch,
          icon: const Icon(PhosphorIconsRegular.x, size: 22),
          color: scheme.onSurfaceVariant,
        ),
      ],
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
        children: <Widget>[
          Text(section.label(l10n), style: theme.textTheme.labelLarge),
          if (count > 0) ...<Widget>[
            const SizedBox(width: AppSpacing.xs),
            Container(
              constraints: const BoxConstraints(minWidth: 18),
              height: 18,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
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

class _SectionList extends ConsumerWidget {
  const _SectionList({
    required this.section,
    required this.layout,
    required this.entries,
    required this.progress,
    required this.query,
    required this.sort,
    required this.ascending,
    required this.loading,
    required this.failed,
    required this.onRetry,
  });

  final LibrarySection section;
  final AnimeCardLayout layout;
  final List<LibraryEntry> entries;
  final List<WatchProgress> progress;
  final String query;
  final LibrarySort sort;
  final bool ascending;
  final bool loading;
  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

    final String needle = query.trim().toLowerCase();
    final List<LibraryEntry> items = <LibraryEntry>[
      for (final LibraryEntry entry in entries)
        if (entry.section == section)
          if (needle.isEmpty || entry.snapshot.title.toLowerCase().contains(needle))
            entry,
    ]..sort((LibraryEntry a, LibraryEntry b) => _compare(a, b));

    if (items.isEmpty) {
      if (needle.isNotEmpty) {
        return Padding(
          padding: const EdgeInsetsDirectional.only(top: AppSpacing.xxl),
          child: AppEmptyState(
            icon: PhosphorIconsRegular.magnifyingGlass,
            message: l10n.librarySearchEmpty,
          ),
        );
      }
      return Padding(
        padding: const EdgeInsetsDirectional.only(top: AppSpacing.xxl),
        child: AppEmptyState(
          icon: section.icon,
          message: l10n.emptySection(section.label(l10n)),
        ),
      );
    }

    if (layout == AnimeCardLayout.grid) {
      return GridView.builder(
        key: PageStorageKey<String>('library-grid-${section.name}'),
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.xl,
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
            onLongPress: () {
              unawaited(cardLongPressHaptic());
              unawaited(showLibraryCardActions(context, ref, entry));
            },
          );
        },
      );
    }

    return ListView.builder(
      key: PageStorageKey<String>('library-${section.name}'),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: items.length,
      itemBuilder: (BuildContext context, int index) {
        final LibraryEntry entry = items[index];
        final WatchProgress? last = section == LibrarySection.watching
            ? _lastProgress(entry)
            : null;

        return Column(
          children: <Widget>[
            AnimeListCard.anime(
              anime: entry.snapshot,
              onTap: () => context.push(
                '/anime/${entry.animeRef.opaque}',
                extra: entry.snapshot,
              ),
              onLongPress: () {
                unawaited(cardLongPressHaptic());
                unawaited(showLibraryCardActions(context, ref, entry));
              },
            ),
            if (last != null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.md + _coverWidth + 14,
                  AppSpacing.xxs,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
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

  static const double _coverWidth = 72;

  int _compare(LibraryEntry a, LibraryEntry b) {
    final int result = switch (sort) {
      LibrarySort.lastUpdated => a.updatedAt.compareTo(b.updatedAt),
      LibrarySort.dateAdded => a.addedAt.compareTo(b.addedAt),
      LibrarySort.alphabetical => a.snapshot.title.compareTo(b.snapshot.title),
      LibrarySort.topRated =>
        (a.snapshot.rating ?? 0).compareTo(b.snapshot.rating ?? 0),
    };
    return ascending ? result : -result;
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
