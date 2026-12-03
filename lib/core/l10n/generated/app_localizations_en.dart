// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Anilord';

  @override
  String get latestTab => 'Latest';

  @override
  String get exploreTab => 'Explore';

  @override
  String get libraryTab => 'My Library';

  @override
  String get settingsTab => 'Settings';

  @override
  String get errorNetwork =>
      'Could not reach the network. Check your connection and try again.';

  @override
  String get errorNotFound => 'This content is not available at the moment.';

  @override
  String get errorNoServers =>
      'No servers are available for this episode right now.';

  @override
  String get errorUnexpected => 'Something went wrong. Try again.';
}
