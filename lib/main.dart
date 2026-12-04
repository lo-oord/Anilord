import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anilord/app.dart';
import 'package:anilord/core/constants/storage_keys.dart';
import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/utils/preferences.dart';
import 'package:anilord/features/notifications/data/notification_service.dart';
import 'package:anilord/features/notifications/data/notification_worker.dart';
import 'package:anilord/features/notifications/domain/notification_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  MediaKit.ensureInitialized();

  final SharedPreferences preferences = await SharedPreferences.getInstance();
  await _startNotifications(preferences);

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      child: const AnilordApp(),
    ),
  );
}

/// Prepares the two channels in the app language, keeps the periodic check in
/// step with the switches, and delivers anything the quiet hours held back.
Future<void> _startNotifications(SharedPreferences preferences) async {
  final String? language = preferences.getString(StorageKeys.locale);
  final AppLocalizations l10n = lookupAppLocalizations(
    language == 'en' ? const Locale('en') : const Locale('ar'),
  );

  try {
    await NotificationService.instance.initialize(
      episodesChannelName: l10n.notificationNewEpisodesChannel,
      libraryChannelName: l10n.notificationLibraryChannel,
    );
    await NotificationScheduler.initialize();
    await NotificationScheduler.sync(
      NotificationPreferences.load(preferences),
    );
    await NotificationRunner.flushIfDue(preferences);
    await NotificationService.instance.consumeLaunch();
  } on Object {
    // Notifications are an extra; the app itself always starts.
  }
}
