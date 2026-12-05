import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/sources/models/anime_ref.dart';
import 'package:anilord/core/sources/models/anime_summary.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/widgets/app_toast.dart';
import 'package:anilord/features/library/data/library_providers.dart';
import 'package:anilord/features/library/domain/library_entry.dart';
import 'package:anilord/features/library/domain/library_section.dart';
import 'package:anilord/features/library/presentation/library_labels.dart';

/// Opens the shared library sheet for [anime]: the four shelves with the
/// current one checked, and removal once the title is saved.
Future<void> showLibrarySheet(BuildContext context, AnimeSummary anime) {
  return showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadii.extraLarge),
      ),
    ),
    builder: (BuildContext context) => _LibrarySheet(anime: anime),
  );
}

class _LibrarySheet extends ConsumerWidget {
  const _LibrarySheet({required this.anime});

  final AnimeSummary anime;

  LibraryEntry? _entryOf(List<LibraryEntry> entries, AnimeRef animeRef) {
    for (final LibraryEntry entry in entries) {
      if (entry.animeRef == animeRef) return entry;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<LibraryEntry> entries =
        ref.watch(libraryEntriesProvider).asData?.value ??
            const <LibraryEntry>[];
    final LibraryEntry? current = _entryOf(entries, anime.ref);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: 32,
          height: 4,
          decoration: BoxDecoration(
            color: scheme.outlineVariant,
            borderRadius: AppRadii.pillShape,
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              l10n.librarySheetTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        for (final LibrarySection section in LibrarySection.values)
          ListTile(
            leading: Icon(
              section.icon,
              color: current?.section == section
                  ? scheme.primary
                  : scheme.onSurfaceVariant,
            ),
            title: Text(
              section.label(l10n),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: current?.section == section
                    ? scheme.primary
                    : scheme.onSurface,
                fontWeight: current?.section == section
                    ? FontWeight.w600
                    : FontWeight.w400,
              ),
            ),
            trailing: current?.section == section
                ? Icon(
                    PhosphorIconsFill.check,
                    color: scheme.primary,
                    size: 20,
                  )
                : null,
            onTap: () => _select(context, ref, section),
          ),
        if (current != null) ...[
          const Divider(height: AppSpacing.md),
          ListTile(
            leading: Icon(
              PhosphorIconsRegular.trash,
              color: scheme.error,
            ),
            title: Text(
              l10n.removeFromLibrary,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.error,
              ),
            ),
            onTap: () => _remove(context, ref, current),
          ),
        ],
        SizedBox(height: MediaQuery.viewPaddingOf(context).bottom),
      ],
    );
  }

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    LibrarySection section,
  ) async {
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final double bottom = AppToast.bottomMarginFor(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String saved = l10n.libraryAddedTo(section.label(l10n));
    final String failed = l10n.librarySaveFailed;
    await HapticFeedback.selectionClick();
    try {
      await ref.read(libraryRepositoryProvider).add(anime, section);
    } on Object {
      navigator.pop();
      AppToast.showWith(messenger, failed, bottom: bottom);
      return;
    }
    navigator.pop();
    AppToast.showWith(messenger, saved, bottom: bottom);
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    LibraryEntry entry,
  ) async {
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final double bottom = AppToast.bottomMarginFor(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String removed = l10n.libraryRemoved;
    final String undo = l10n.undo;
    await HapticFeedback.selectionClick();
    await ref.read(libraryRepositoryProvider).remove(entry.animeRef);
    navigator.pop();
    AppToast.showWith(
      messenger,
      removed,
      bottom: bottom,
      actionLabel: undo,
      onAction: () => ref
          .read(libraryRepositoryProvider)
          .add(entry.snapshot, entry.section),
    );
  }
}

