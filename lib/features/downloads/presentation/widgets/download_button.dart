import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/sources/models/anime_summary.dart';
import 'package:anilord/core/sources/models/episode.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/widgets/app_toast.dart';
import 'package:anilord/features/downloads/data/download_providers.dart';
import 'package:anilord/features/downloads/data/download_service.dart';
import 'package:anilord/features/downloads/domain/download_item.dart';
import 'package:anilord/features/downloads/presentation/widgets/download_sheets.dart';

/// The trailing button of an episode tile. It morphs between the download
/// states and mirrors progress in a small ring.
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
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (result == DownloadStart.exists) {
      AppToast.show(context, l10n.downloadStarted);
    } else if (result == DownloadStart.insufficientSpace) {
      AppToast.show(context, l10n.downloadStorageFull);
    } else if (result == DownloadStart.failed) {
      AppToast.show(context, l10n.downloadStartFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<DownloadItem> items =
        ref.watch(downloadItemsProvider).asData?.value ??
            const <DownloadItem>[];
    final DownloadItem? item = _item(items);
    final AppLocalizations l10n = AppLocalizations.of(context);

    final Widget child = switch (item?.status) {
      null => _icon(
        context,
        icon: PhosphorIconsRegular.downloadSimple,
        tooltip: l10n.downloadAction,
        onPressed: () => _start(context, ref),
      ),
      DownloadStatus.queued || DownloadStatus.preparing => _busy(context, l10n),
      DownloadStatus.waitingForWifi => _icon(
        context,
        icon: PhosphorIconsRegular.wifiHigh,
        tooltip: l10n.downloadWaitingWifi,
        onPressed: () => showDownloadItemSheet(context, ref, item!),
      ),
      DownloadStatus.downloading => _ring(
        context,
        item: item!,
        paused: false,
        onTap: () => showActiveDownloadSheet(context, ref, item),
      ),
      DownloadStatus.paused => _ring(
        context,
        item: item!,
        paused: true,
        onTap: () async {
          final DownloadService service = await ref.read(
            downloadServiceProvider.future,
          );
          await service.resume(item.id);
        },
      ),
      DownloadStatus.failed || DownloadStatus.cancelled => _icon(
        context,
        icon: PhosphorIconsRegular.arrowClockwise,
        tooltip: l10n.downloadRetry,
        color: Theme.of(context).colorScheme.error,
        onPressed: () => _start(context, ref),
      ),
      DownloadStatus.completed => _icon(
        context,
        icon: PhosphorIconsFill.checkCircle,
        tooltip: l10n.downloadOfflineReady,
        color: Theme.of(context).colorScheme.primary,
        onPressed: () => showCompletedDownloadSheet(context, ref, item!),
      ),
    };

    return SizedBox(
      width: size,
      height: size,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: AppCurves.standard,
        switchOutCurve: AppCurves.standard,
        child: KeyedSubtree(
          key: ValueKey<String>('${item?.status}-${item?.progress}'),
          child: child,
        ),
      ),
    );
  }

  Widget _busy(BuildContext context, AppLocalizations l10n) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: l10n.downloadPreparing,
      child: Center(
        child: SizedBox(
          width: size - 14,
          height: size - 14,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: scheme.onSurfaceVariant,
            backgroundColor: scheme.onSurfaceVariant.withValues(alpha: 0.16),
          ),
        ),
      ),
    );
  }

  Widget _icon(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    VoidCallback? onPressed,
    Color? color,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      iconSize: 18,
      icon: Icon(icon, color: color ?? Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }

  Widget _ring(
    BuildContext context, {
    required DownloadItem item,
    required bool paused,
    required VoidCallback onTap,
  }) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final int percent = (item.progress * 100).clamp(0, 100).round();
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            SizedBox(
              width: size - 4,
              height: size - 4,
              child: CircularPercentIndicator(
                radius: (size - 4) / 2,
                lineWidth: 2.4,
                percent: item.progress.clamp(0, 1),
                animation: true,
                animationDuration: 300,
                circularStrokeCap: CircularStrokeCap.round,
                progressColor: paused ? scheme.onSurfaceVariant : scheme.primary,
                backgroundColor: scheme.onSurfaceVariant.withValues(alpha: 0.16),
              ),
            ),
            if (paused)
              Icon(
                PhosphorIconsFill.pause,
                size: 10,
                color: scheme.onSurfaceVariant,
              )
            else
              Text(
                '$percent',
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 8,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
