import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:anilord/features/notifications/data/notification_store.dart';
import 'package:anilord/features/notifications/domain/app_notification.dart';

/// The single store the badge and the screen read from.
final notificationStoreProvider = Provider<NotificationStore>(
  (ref) => NotificationStore.instance!,
);

/// Every notification, newest first, live.
final notificationsProvider = StreamProvider<List<AppNotification>>(
  (ref) => ref.watch(notificationStoreProvider).watch(),
);

/// How many have not been read yet.
final unreadNotificationsProvider = Provider<int>((ref) {
  final List<AppNotification> items =
      ref.watch(notificationsProvider).asData?.value ??
      const <AppNotification>[];
  return items.where((AppNotification item) => !item.read).length;
});
