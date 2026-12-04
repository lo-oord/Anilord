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
}
