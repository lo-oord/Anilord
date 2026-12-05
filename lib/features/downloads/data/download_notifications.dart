import 'package:anilord/features/notifications/data/notification_service.dart';

/// A thin bridge between the downloader and the notifications plugin, so the
/// engine never touches the Android channel ids or payload format directly.
class DownloadNotifications {
  const DownloadNotifications();

  static const int progressIdBase = 4100;
  static const int summaryId = 4199;

  int _idOf(String downloadId) =>
      progressIdBase + (downloadId.hashCode & 0x7F);

  Future<void> progress({
    required String downloadId,
    required String title,
    required String body,
    required int percent,
    String coverUrl = '',
  }) {
    return NotificationService.instance.showDownloadProgress(
      id: _idOf(downloadId),
      title: title,
      body: body,
      progress: percent,
      coverUrl: coverUrl,
    );
  }

  Future<void> completed({
    required String title,
    required String body,
    String coverUrl = '',
    String route = '/downloads',
  }) {
    return NotificationService.instance.showDownloadComplete(
      id: summaryId,
      title: title,
      body: body,
      coverUrl: coverUrl,
      route: route,
    );
  }

  Future<void> clear(String downloadId) {
    return NotificationService.instance.cancelDownload(_idOf(downloadId));
  }
}
