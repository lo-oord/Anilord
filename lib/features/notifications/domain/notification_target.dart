import 'package:flutter/foundation.dart';

/// Where a tapped notification should land. The app consumes it once, after
/// the router is ready.
@immutable
class NotificationTarget {
  const NotificationTarget(this.path);

  final String path;
}

/// Filled by the notification plugin, read by the app.
final ValueNotifier<NotificationTarget?> notificationIntent =
    ValueNotifier<NotificationTarget?>(null);
