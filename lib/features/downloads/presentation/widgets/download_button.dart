import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/sources/models/anime_summary.dart';
import 'package:anilord/core/sources/models/episode.dart';
import 'package:anilord/features/downloads/data/download_providers.dart';
import 'package:anilord/features/downloads/data/download_service.dart';
import 'package:anilord/features/downloads/domain/download_item.dart';
import 'package:anilord/features/downloads/presentation/widgets/download_sheets.dart';

/// The trailing button of an episode tile: it starts a download, mirrors its
/// progress, pauses it, and opens the actions once the episode is local.
class DownloadButton extends ConsumerWidget {
  const DownloadButton({
    required this.anime,
    required this.episode,
    this.size = 34,
    super.key,
  });

  final AnimeSummary anime;
  final Episode episode;
  final double size;

  DownloadItem? _item(List<DownloadItem> items) {
    for (final DownloadItem item in items) {
      if (item.episodeRef == episode.ref) return item;
    }
    return null;
  }

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    final DownloadService service = await ref.read(
      downloadServiceProvider.future,
    );
    final DownloadStart result = await service.start(
      anime: anime,
      episode: episode,
    );
    if (!context.mounted) return;
    if (result == DownloadStart.exists) {
      showDownloadSnack(context, _text(context));
    }
  }

  AppLocalizations _text(BuildContext context) =>
      AppLocalizations.of(context);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final List<DownloadItem> items =
        ref.watch(downloadItemsProvider).asData?.value ??
            const <DownloadItem>[];
    final DownloadItem? item = _item(items);
    final DownloadStatus? status = item?.status;

    if (status == null) {
      return _iconButton(
        context,
        icon: PhosphorIconsRegular.downloadSimple,
        tooltip: _text(context).downloadAction,
        color: scheme.onSurfaceVariant,
        onPressed: () => _start(context, ref),
      );
    }

    switch (status) {
      case DownloadStatus.queued:
        return _iconButton(
          context,
          icon: PhosphorIconsRegular.clock,
          tooltip: _text(context).downloadQueued,
          color: scheme.onSurfaceVariant,
          onPressed: item == null
              ? null
              : () => showDownloadItemSheet(context, ref, item),
        );
      case DownloadStatus.downloading:
        return _ring(
          context,
          value: item!.progress,
          child: GestureDetector(
            onTap: () => showActiveDownloadSheet(context, ref, item),
            onLongPress: () => showDownloadProgressHint(context, item),
            child: Icon(
              PhosphorIconsFill.pause,
              size: 11,
              color: scheme.primary,
            ),
          ),
          color: scheme.primary,
        );
      case DownloadStatus.paused:
        return _ring(
          context,
          value: item!.progress,
          child: IconButton(
            onPressed: () async {
              final DownloadService service = await ref.read(
                downloadServiceProvider.future,
              );
              await service.resume(item.id);
            },
            tooltip: _text(context).downloadResume,
            padding: EdgeInsets.zero,
            constraints: BoxConstraints.tightFor(width: size, height: size),
            icon: Icon(
              PhosphorIconsFill.play,
              size: 11,
              color: scheme.primary,
            ),
          ),
          color: scheme.onSurfaceVariant,
        );
      case DownloadStatus.completed:
        return _iconButton(
          context,
          icon: PhosphorIconsFill.checkCircle,
          tooltip: _text(context).downloadOfflineReady,
          color: scheme.primary,
          onPressed: () => showCompletedDownloadSheet(context, ref, item!),
        );
      case DownloadStatus.failed:
        return _iconButton(
          context,
          icon: PhosphorIconsRegular.warning,
          tooltip: item?.failure ?? _text(context).downloadFailed,
          color: scheme.error,
          onPressed: () => _start(context, ref),
        );
    }
  }

  Widget _iconButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required Color color,
    VoidCallback? onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      iconSize: 18,
      icon: Icon(icon, color: color),
    );
  }

  Widget _ring(
    BuildContext context, {
    required double value,
    required Widget child,
    required Color color,
  }) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          SizedBox(
            width: size - 6,
            height: size - 6,
            child: CircularProgressIndicator(
              value: value.clamp(0, 1),
              strokeWidth: 2.2,
              color: color,
              backgroundColor: color.withValues(alpha: 0.16),
            ),
          ),
          SizedBox(width: size - 6, height: size - 6, child: Center(child: child)),
        ],
      ),
    );
  }
}

/// The short storage notice shown after a download request.
void showDownloadSnack(BuildContext context, AppLocalizations l10n) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.downloadStarted)));
}
