import 'dart:convert';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'package:anilord/features/notifications/domain/notification_target.dart';

/// Shows the two kinds of episode notification and turns a tap into a route.
///
/// The channel names are passed in at start-up so they follow the app language.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  /// The monochrome silhouette generated from the logo.
  static const String smallIcon = 'ic_stat_anilord';
  static const String episodesChannelId = 'new_episodes';
  static const String libraryChannelId = 'library_updates';
  static const String downloadsChannelId = 'downloads';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  String _episodesChannelName = '';
  String _libraryChannelName = '';
  String _downloadsChannelName = '';
  bool _ready = false;

  bool get isReady => _ready;

  Future<void> initialize({
    required String episodesChannelName,
    required String libraryChannelName,
    String downloadsChannelName = '',
  }) async {
    _episodesChannelName = episodesChannelName;
    _libraryChannelName = libraryChannelName;
    _downloadsChannelName = downloadsChannelName;

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(smallIcon),
      ),
      onDidReceiveNotificationResponse: (NotificationResponse response) =>
          _handlePayload(response.payload),
    );

    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        episodesChannelId,
        episodesChannelName,
        importance: Importance.defaultImportance,
      ),
    );
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        libraryChannelId,
        libraryChannelName,
        importance: Importance.high,
      ),
    );
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        downloadsChannelId,
        _downloadsChannelName,
        importance: Importance.low,
        showBadge: false,
      ),
    );
    _ready = true;
  }

  /// The ongoing progress of one episode.
  Future<void> showDownloadProgress({
    required int id,
    required String title,
    required String body,
    required int progress,
    String coverUrl = '',
  }) async {
    if (!_ready) return;
    final String? cover = await _coverFile(coverUrl);
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        payload: jsonEncode(<String, String>{'r': '/downloads'}),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            largeIcon: cover == null ? null : FilePathAndroidBitmap(cover),
            downloadsChannelId,
            _downloadsChannelName,
            importance: Importance.low,
            priority: Priority.low,
            onlyAlertOnce: true,
            ongoing: true,
            autoCancel: false,
            showProgress: true,
            maxProgress: 100,
            progress: progress.clamp(0, 100),
            color: const Color(0xFFF50417),
          ),
        ),
      );
    } on Object {
      // Progress is a convenience; the page stays authoritative.
    }
  }

  /// A finished download, or a download that could not finish.
  Future<void> showDownloadComplete({
    required int id,
    required String title,
    required String body,
    String coverUrl = '',
    String route = '/downloads',
  }) async {
    if (!_ready) return;
    final String? cover = await _coverFile(coverUrl);
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        payload: jsonEncode(<String, String>{'r': route}),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            largeIcon: cover == null ? null : FilePathAndroidBitmap(cover),
            downloadsChannelId,
            _downloadsChannelName,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            autoCancel: true,
            color: const Color(0xFFF50417),
          ),
        ),
      );
    } on Object {
      // The completion still shows on the page.
    }
  }

  Future<void> cancelDownload(int id) async {
    try {
      await _plugin.cancel(id: id);
    } on Object {
      // The notification may already be gone.
    }
  }

  /// Asks for the Android 13+ permission. Older devices answer yes.
  Future<bool> requestPermission() async {
    try {
      final AndroidFlutterLocalNotificationsPlugin? android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return true;
      return await android.requestNotificationsPermission() ?? false;
    } on Object {
      return false;
    }
  }

  /// Reads the notification that launched the app, if any.
  Future<void> consumeLaunch() async {
    try {
      final NotificationAppLaunchDetails? details =
          await _plugin.getNotificationAppLaunchDetails();
      if (details != null && details.didNotificationLaunchApp) {
        _handlePayload(details.notificationResponse?.payload);
      }
    } on Object {
      // A missing launch detail simply means the app was opened by the user.
    }
  }

  /// An episode of a title in «أُشاهده» or «سأشاهده قريباً», with its cover.
  Future<void> showLibraryEpisode({
    required int id,
    required String title,
    required String body,
    required String coverUrl,
    required String route,
    bool highPriority = true,
  }) async {
    if (!_ready) return;
    final String? cover = await _coverFile(coverUrl);
    final AndroidBitmap<Object>? bitmap = cover == null
        ? null
        : FilePathAndroidBitmap(cover);
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        payload: jsonEncode(<String, String>{'r': route}),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            highPriority ? libraryChannelId : episodesChannelId,
            highPriority ? _libraryChannelName : _episodesChannelName,
            importance: highPriority
                ? Importance.high
                : Importance.defaultImportance,
            priority: highPriority ? Priority.high : Priority.defaultPriority,
            groupKey: highPriority ? libraryChannelId : episodesChannelId,
            styleInformation: bitmap == null
                ? null
                : BigPictureStyleInformation(
                    bitmap,
                    contentTitle: title,
                    summaryText: body,
                    showBigPictureWhenCollapsed: true,
                  ),
            largeIcon: bitmap,
            color: const Color(0xFFF50417),
          ),
        ),
      );
    } on Object {
      // A missing image never blocks the notification itself.
    }
  }

  /// The grouped summary of everything not in the library.
  Future<void> showDigest({
    required String title,
    required List<String> lines,
    required String route,
  }) async {
    if (!_ready) return;
    try {
      await _plugin.show(
        id: 9001,
        title: title,
        body: lines.isEmpty ? null : lines.join(' • '),
        payload: jsonEncode(<String, String>{'r': route}),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            episodesChannelId,
            _episodesChannelName,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            groupKey: episodesChannelId,
            styleInformation: InboxStyleInformation(
              lines,
              contentTitle: title,
            ),
            color: const Color(0xFFF50417),
          ),
        ),
      );
    } on Object {
      // Nothing to retry; the next check delivers the later episodes.
    }
  }

  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } on Object {
      // Nothing was shown.
    }
  }

  void _handlePayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    try {
      final Object? decoded = jsonDecode(payload);
      if (decoded is! Map) return;
      final String route = decoded['r']?.toString() ?? '';
      if (route.isEmpty) return;
      notificationIntent.value = NotificationTarget(route);
    } on Object {
      // A malformed payload is ignored.
    }
  }

  /// Downloads the cover once into the cache, for the expanded notification.
  Future<String?> _coverFile(String url) async {
    if (url.isEmpty) return null;
    HttpClient? client;
    try {
      final Directory directory = await getTemporaryDirectory();
      final File file = File(
        '${directory.path}/anilord_notify_${url.hashCode}.img',
      );
      if (await file.exists() && await file.length() > 0) return file.path;

      client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      final HttpClientRequest request = await client.getUrl(Uri.parse(url));
      final HttpClientResponse response = await request.close();
      if (response.statusCode != HttpStatus.ok) return null;
      final List<int> bytes = await response.fold<List<int>>(
        <int>[],
        (List<int> previous, List<int> chunk) => previous..addAll(chunk),
      );
      if (bytes.isEmpty) return null;
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } on Object {
      return null;
    } finally {
      client?.close(force: true);
    }
  }
}
