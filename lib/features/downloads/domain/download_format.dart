import 'package:anilord/core/l10n/generated/app_localizations.dart';

/// How a size reads in the interface: whole gigabytes, one decimal for the
/// smaller units, and the localized unit beside it.
String formatFileSize(AppLocalizations l10n, int bytes) {
  if (bytes <= 0) return '';
  const int kb = 1024;
  const int mb = kb * 1024;
  const int gb = mb * 1024;
  if (bytes >= gb) {
    final double value = bytes / gb;
    return l10n.sizeGb(
      value >= 10 ? value.toStringAsFixed(0) : value.toStringAsFixed(1),
    );
  }
  if (bytes >= mb) {
    final double value = bytes / mb;
    return l10n.sizeMb(
      value >= 100 ? value.toStringAsFixed(0) : value.toStringAsFixed(1),
    );
  }
  final double value = bytes / kb;
  return l10n.sizeKb(value >= 100 ? value.toStringAsFixed(0) : value.toStringAsFixed(1));
}

/// «23:40» for a length the sheet can compare at a glance.
String formatClock(Duration? duration) {
  if (duration == null || duration <= Duration.zero) return '';
  final int total = duration.inSeconds;
  final int hours = total ~/ 3600;
  final int minutes = (total % 3600) ~/ 60;
  final String mm = minutes.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm' : '$minutes:${(total % 60).toString().padLeft(2, '0')}';
}
