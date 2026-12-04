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

  @override
  String get signInTitle => 'Sign in';

  @override
  String get registerTitle => 'Create an account';

  @override
  String get forgotTitle => 'Reset your password';

  @override
  String get labelEmail => 'Email';

  @override
  String get labelPassword => 'Password';

  @override
  String get labelDisplayName => 'Display name';

  @override
  String get labelUsername => 'Username';

  @override
  String get labelConfirmPassword => 'Confirm password';

  @override
  String get forgotPassword => 'Forgot your password?';

  @override
  String get signInAction => 'Sign in';

  @override
  String get registerAction => 'Create account';

  @override
  String get orDivider => 'or';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueAsGuest => 'Continue as a guest';

  @override
  String get noAccountPrompt => 'Don\'t have an account? ';

  @override
  String get noAccountAction => 'Create one';

  @override
  String get haveAccountPrompt => 'Already have an account? ';

  @override
  String get haveAccountAction => 'Sign in';

  @override
  String get sendResetAction => 'Send recovery link';

  @override
  String get resetSent => 'We sent a recovery link to your inbox.';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get guestName => 'Guest';

  @override
  String get passwordVisibility => 'Show or hide the password';

  @override
  String get authBack => 'Back';

  @override
  String get authEmailRequired => 'Enter your email.';

  @override
  String get authEmailInvalid => 'That email address doesn\'t look right.';

  @override
  String get authPasswordRequired => 'Enter your password.';

  @override
  String get authPasswordTooShort => 'Use at least 6 characters.';

  @override
  String get authDisplayNameRequired => 'Enter a display name.';

  @override
  String get authUsernameRequired => 'Enter a username.';

  @override
  String get authUsernameInvalid =>
      '3–20 characters: lowercase letters, numbers, dot or underscore.';

  @override
  String get authPasswordMismatch => 'The passwords don\'t match.';

  @override
  String get authErrorInvalidCredentials =>
      'The email or password is incorrect.';

  @override
  String get authErrorEmailInUse => 'That email is already registered.';

  @override
  String get authErrorUsernameTaken => 'That username is taken.';

  @override
  String get authErrorWeakPassword =>
      'Choose a stronger password: at least 6 characters.';

  @override
  String get authErrorNetwork =>
      'Could not connect. Check your connection and try again.';

  @override
  String get authErrorUserNotFound => 'No account exists for that email.';

  @override
  String get authErrorUnknown => 'Something went wrong. Try again.';

  @override
  String get latestEpisodesSection => 'Latest episodes';

  @override
  String get heroWatchNow => 'Watch now';

  @override
  String episodeBadge(int number) {
    return 'Episode $number';
  }

  @override
  String get statusOngoing => 'Ongoing';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get statusUpcoming => 'Upcoming';

  @override
  String get statusPaused => 'Paused';

  @override
  String get emptyLatest => 'No new episodes right now.';

  @override
  String get errorLoad => 'Couldn\'t load this content.';

  @override
  String get retry => 'Try again';

  @override
  String get searchHint => 'Search anime';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get openFilters => 'Filters';

  @override
  String filtersActive(int count) {
    return '$count active filters';
  }

  @override
  String get suggestionsTitle => 'Suggestions';

  @override
  String get emptySuggestions => 'No suggestions right now.';

  @override
  String get emptySearch => 'No matching results.';

  @override
  String get clearAll => 'Clear all';

  @override
  String get filterGenres => 'Genres';

  @override
  String get filterStatus => 'Status';

  @override
  String get filterType => 'Type';

  @override
  String get filterYear => 'Year';

  @override
  String get filterSort => 'Sort';

  @override
  String get filterAll => 'All';

  @override
  String get typeTv => 'TV';

  @override
  String get typeMovie => 'Movie';

  @override
  String get typeOva => 'OVA';

  @override
  String get typeOna => 'ONA';

  @override
  String get typeSpecial => 'Special';

  @override
  String get sortNewest => 'Newest';

  @override
  String get sortTopRated => 'Top rated';

  @override
  String get sortAlphabetical => 'Alphabetical';

  @override
  String get filtersReset => 'Reset';

  @override
  String get filtersApply => 'Apply';

  @override
  String get backLabel => 'Back';

  @override
  String get shareAction => 'Share';

  @override
  String shareText(String title) {
    return 'Watch $title on Anilord';
  }

  @override
  String get watchNow => 'Watch now';

  @override
  String continueWatching(int number) {
    return 'Continue episode $number';
  }

  @override
  String episodeCountLabel(int count) {
    return '$count episodes';
  }

  @override
  String episodesTitle(int count) {
    return 'Episodes ($count)';
  }

  @override
  String get episodeSort => 'Sort episodes';

  @override
  String get infoStudio => 'Studio';

  @override
  String get infoSeason => 'Season';

  @override
  String get infoEpisodeDuration => 'Episode duration';

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get showMore => 'Show more';

  @override
  String get showLess => 'Show less';

  @override
  String get markWatched => 'Mark as watched';

  @override
  String get markUnwatched => 'Mark as unwatched';

  @override
  String get relatedTitle => 'You might also like';

  @override
  String get sectionWatching => 'Watching';

  @override
  String get sectionLater => 'Later';

  @override
  String get sectionCompleted => 'Completed';

  @override
  String get sectionSoon => 'Watch soon';

  @override
  String emptySection(String section) {
    return 'No titles in $section';
  }

  @override
  String lastWatchedEpisode(int number) {
    return 'Last watched: episode $number';
  }

  @override
  String get librarySheetTitle => 'Add to library';

  @override
  String get removeFromLibrary => 'Remove from library';

  @override
  String libraryAddedTo(String section) {
    return 'Added to $section';
  }

  @override
  String get libraryRemoved => 'Removed from library';

  @override
  String get undo => 'Undo';

  @override
  String get playbackFailed => 'This episode couldn\'t play';

  @override
  String get play => 'Play';

  @override
  String get cancel => 'Cancel';

  @override
  String get nextEpisodeTitle => 'Next episode';

  @override
  String get previousEpisode => 'Previous episode';

  @override
  String get nextEpisode => 'Next episode';

  @override
  String get skipIntro => 'Skip intro';

  @override
  String resumeFrom(Object time) {
    return 'Resume from $time';
  }

  @override
  String get playFromStart => 'From the start';

  @override
  String get switchingServer => 'Switching to another server';

  @override
  String serverLabel(Object number) {
    return 'Server $number';
  }

  @override
  String get qualityTitle => 'Quality';

  @override
  String get qualityAuto => 'Auto';

  @override
  String get speedTitle => 'Speed';

  @override
  String get subtitlesTitle => 'Subtitles';

  @override
  String get subtitlesOff => 'Off';

  @override
  String get subtitleSize => 'Subtitle size';

  @override
  String get subtitleSizeSmall => 'Small';

  @override
  String get subtitleSizeMedium => 'Medium';

  @override
  String get subtitleSizeLarge => 'Large';

  @override
  String get subtitleColor => 'Subtitle color';

  @override
  String get subtitleBackground => 'Subtitle background';

  @override
  String get sleepTimerTitle => 'Sleep timer';

  @override
  String get sleepOff => 'Off';

  @override
  String sleepMinutes(Object minutes) {
    return 'After $minutes minutes';
  }

  @override
  String get sleepEndOfEpisode => 'End of episode';

  @override
  String get sleepActiveTooltip => 'Sleep timer is on';

  @override
  String get lockTooltip => 'Lock screen';

  @override
  String get unlockTooltip => 'Unlock screen';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get serversTooltip => 'Servers';

  @override
  String get pipTooltip => 'Picture in picture';

  @override
  String get aspectTooltip => 'Aspect ratio';

  @override
  String get fitContain => 'Fit';

  @override
  String get fitCover => 'Fill';

  @override
  String get fitStretch => 'Stretch';

  @override
  String seekBackSeconds(Object seconds) {
    return 'Back $seconds seconds';
  }

  @override
  String seekForwardSeconds(Object seconds) {
    return 'Forward $seconds seconds';
  }

  @override
  String get settingsSectionAppearance => 'Appearance & display';

  @override
  String get settingsSectionPlayer => 'Player';

  @override
  String get settingsSectionDownloads => 'Downloads & storage';

  @override
  String get settingsSectionNotifications => 'Notifications';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageArabic => 'Arabic';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeSystem => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsAmoled => 'Black mode';

  @override
  String get settingsAmoledHint => 'Recommended for AMOLED screens';

  @override
  String get settingsFontSize => 'Text size';

  @override
  String get fontSizeSmall => 'Small';

  @override
  String get fontSizeDefault => 'Default';

  @override
  String get fontSizeLarge => 'Large';

  @override
  String get settingsCardLayout => 'Card layout';

  @override
  String get cardLayoutList => 'List';

  @override
  String get cardLayoutGrid => 'Grid';

  @override
  String get settingsDefaultQuality => 'Default quality';

  @override
  String get qualityHighest => 'Highest available';

  @override
  String get settingsDefaultSpeed => 'Default speed';

  @override
  String get settingsSeekDuration => 'Double-tap seek';

  @override
  String secondsShort(int seconds) {
    return '${seconds}s';
  }

  @override
  String get settingsGestures => 'Gestures';

  @override
  String get settingsAutoPlayNext => 'Auto-play next episode';

  @override
  String get settingsSkipIntro => 'Skip intro button';

  @override
  String get settingsResume => 'Resume from last position';

  @override
  String get settingsAutoPip => 'Auto picture-in-picture';

  @override
  String get settingsSubtitles => 'Subtitles';

  @override
  String get subtitleBackgroundNone => 'None';

  @override
  String get subtitleBackgroundSoft => 'Semi-transparent';

  @override
  String get subtitleBackgroundSolid => 'Solid';

  @override
  String get subtitlePreview => 'This is how subtitles appear';

  @override
  String get subtitleBackgroundLabel => 'Background';

  @override
  String get settingsDownloadQuality => 'Default download quality';

  @override
  String get settingsFallbackQuality => 'Fallback quality';

  @override
  String get settingsWifiOnly => 'Wi-Fi only downloads';

  @override
  String get settingsMaxSpeed => 'Download speed limit';

  @override
  String get speedUnlimited => 'Unlimited';

  @override
  String speedLimit(String speed) {
    return '$speed MB/s';
  }

  @override
  String get settingsConcurrent => 'Simultaneous downloads';

  @override
  String get settingsDeleteAfterWatch => 'Delete episode after watching';

  @override
  String get settingsStorageUsed => 'Storage used';

  @override
  String get settingsClearCache => 'Clear cache';

  @override
  String get cacheClearTitle => 'Clear cache';

  @override
  String get cacheClearBody =>
      'Cached images and source data will be removed. Your library and progress stay untouched.';

  @override
  String cacheCleared(String size) {
    return 'Freed $size';
  }

  @override
  String get actionClear => 'Clear';

  @override
  String sizeKb(String value) {
    return '$value KB';
  }

  @override
  String sizeMb(String value) {
    return '$value MB';
  }

  @override
  String get settingsNewEpisodes => 'New episode alerts';

  @override
  String get settingsLibraryAlerts => 'My library alerts';

  @override
  String get settingsQuietHours => 'Quiet hours';

  @override
  String get settingsQuietFrom => 'From';

  @override
  String get settingsQuietTo => 'To';

  @override
  String get notificationsDenied =>
      'Notifications are blocked in your system settings.';

  @override
  String get openSettingsAction => 'Settings';

  @override
  String get notificationNewEpisodesChannel => 'New episodes';

  @override
  String get notificationLibraryChannel => 'My library';

  @override
  String notificationEpisodeAvailable(int number) {
    return 'Episode $number is now available';
  }

  @override
  String notificationEpisodesCount(int count) {
    return '$count new episodes';
  }

  @override
  String get settingsCheckUpdates => 'Check for updates';

  @override
  String get settingsChangelog => 'Changelog';

  @override
  String get settingsLicenses => 'Licenses';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String updateAvailableTitle(String version) {
    return 'New version $version';
  }

  @override
  String get updateDownload => 'Download';

  @override
  String get upToDate => 'You\'re on the latest version';

  @override
  String get updateCheckFailed => 'Couldn\'t check for updates right now.';

  @override
  String get changelogEmpty => 'No notes for this release.';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get editProfileAction => 'Save';

  @override
  String get profileSaved => 'Profile updated';

  @override
  String get avatarChange => 'Change photo';

  @override
  String get avatarPickFailed => 'Couldn\'t pick that image.';

  @override
  String get avatarSaveFailed => 'Couldn\'t save the image.';

  @override
  String get profilePhoto => 'Profile photo';

  @override
  String get signOutAction => 'Sign out';

  @override
  String get signOutTitle => 'Sign out';

  @override
  String get signOutBody => 'Do you want to sign out of your account?';
}
