import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:anilord/core/settings/content_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:anilord/features/auth/data/firebase_auth_repository.dart';
import 'package:anilord/features/auth/domain/app_user.dart';
import 'package:anilord/features/auth/domain/auth_repository.dart';
import 'package:anilord/core/utils/preferences.dart';
import 'package:anilord/features/sync/data/sync_providers.dart';

/// The authentication backend used by every screen. Swapping this provider's
/// implementation for Firebase is the only change the screens ever need.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final repository = FirebaseAuthRepository();
  ref.onDispose(repository.dispose);
  return repository;
});

/// The saved session, kept in sync with the router so redirects are immediate.
final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);

class AuthController extends AsyncNotifier<AppUser?> {
  /// Set by [signOut] so a deliberate exit is not reported as an ended
  /// session (and never clears the data twice).
  bool _intentionalSignOut = false;

  @override
  Future<AppUser?> build() {
    final AuthRepository repository = ref.watch(authRepositoryProvider);
    final Completer<AppUser?> first = Completer<AppUser?>();
    late final StreamSubscription<AppUser?> subscription;
    subscription = repository.authStateChanges().listen(
      (AppUser? user) {
        if (!first.isCompleted) {
          first.complete(user);
          return;
        }
        _onSessionChanged(user);
      },
      onError: (Object error, StackTrace stack) {
        if (!first.isCompleted) first.complete(null);
      },
    );
    ref.onDispose(subscription.cancel);
    return first.future;
  }

  /// Keeps the router in step with changes made elsewhere: a deleted or
  /// disabled account signs out cleanly and its synced data is cleared.
  void _onSessionChanged(AppUser? user) {
    final AppUser? previous = state.asData?.value;
    if (user == null && previous != null && !_intentionalSignOut) {
      unawaited(_endSession());
    }
    state = AsyncData(user);
  }

  /// The session ended outside this device: clear the account's data and
  /// leave a one-time notice for the sign-in screen.
  Future<void> _endSession() async {
    await _clearSyncedData();
    try {
      await ref
          .read(sharedPreferencesProvider)
          .setBool('auth.sessionEnded', true);
    } catch (_) {}
  }

  Future<void> signInWithEmail(String email, String password) async {
    final user = await _repository.signInWithEmail(email, password);
    state = AsyncData(user);
    await _setCrashlyticsUser(user);
    await _syncFor(user);
  }

  Future<void> registerWithEmail({
    required String email,
    required String password,
    String displayName = '',
    String username = '',
  }) async {
    final user = await _repository.registerWithEmail(
      email: email,
      password: password,
      displayName: displayName,
      username: username,
    );
    state = AsyncData(user);
    await _setCrashlyticsUser(user);
    await _syncFor(user);
  }

  Future<void> signInWithGoogle() async {
    final user = await _repository.signInWithGoogle();
    state = AsyncData(user);
    await _setCrashlyticsUser(user);
    await _syncFor(user);
  }

  Future<void> continueAsGuest() async {
    final user = await _repository.continueAsGuest();
    state = AsyncData(user);
    await _setCrashlyticsUser(user);
  }

  Future<void> sendPasswordReset(String email) =>
      _repository.sendPasswordReset(email);

  /// Links Google to an email account whose address already exists.
  Future<AppUser> completeGoogleLink({
    required String email,
    required String password,
  }) async {
    final AppUser user = await _repository.completeGoogleLink(
      email: email,
      password: password,
    );
    state = AsyncData(user);
    await _setCrashlyticsUser(user);
    await _syncFor(user);
    return user;
  }

  /// Sets the language of verification and reset emails.
  void setLanguageCode(String languageCode) =>
      _repository.setLanguageCode(languageCode);

  Future<void> sendEmailVerification() => _repository.sendEmailVerification();

  /// Asks the backend, then pushes the fresh user into the state by hand:
  /// `reload()` never emits on `authStateChanges()`, so nothing else would.
  Future<EmailVerificationCheck> checkEmailVerified() async {
    final EmailVerificationCheck result = await _repository
        .checkEmailVerified();
    if (result == EmailVerificationCheck.verified) {
      final AppUser? user = state.asData?.value;
      if (user != null && !user.emailVerified) {
        state = AsyncData(user.copyWith(emailVerified: true));
      }
    }
    return result;
  }

  Future<void> verifyBeforeUpdateEmail(String newEmail) =>
      _repository.verifyBeforeUpdateEmail(newEmail);

  Future<bool> checkUsernameAvailable(String username) =>
      _repository.checkUsernameAvailable(username);

  Future<AppUser> updateProfile({
    required String displayName,
    required String username,
    String? avatarUrl,
    bool clearAvatar = false,
  }) async {
    final AppUser user = await _repository.updateProfile(
      displayName: displayName,
      username: username,
      avatarUrl: avatarUrl,
      clearAvatar: clearAvatar,
    );
    state = AsyncData(user);
    return user;
  }

  Future<AppUser> updateDetails({
    int? age,
    DateTime? birthDate,
    String? countryCode,
    String? preferredLanguage,
    bool? syncEnabled,
    bool? profileComplete,
  }) async {
    final AppUser user = await _repository.updateDetails(
      age: age,
      birthDate: birthDate,
      countryCode: countryCode,
      preferredLanguage: preferredLanguage,
      syncEnabled: syncEnabled,
      profileComplete: profileComplete,
    );
    state = AsyncData(user);
    return user;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _repository.changePassword(
    currentPassword: currentPassword,
    newPassword: newPassword,
  );

  Future<AppUser> linkProvider(String provider) async {
    final AppUser user = await _repository.linkProvider(provider);
    state = AsyncData(user);
    return user;
  }

  /// Adds a password sign-in to a Google account.
  Future<AppUser> linkEmailPassword({required String password}) async {
    final AppUser user = await _repository.linkEmailPassword(
      password: password,
    );
    state = AsyncData(user);
    return user;
  }

  Future<void> reauthenticate({String? password, bool google = false}) =>
      _repository.reauthenticate(password: password, google: google);

  Future<void> deleteAccount() async {
    await _repository.deleteAccount();
    state = const AsyncData(null);
  }

  Future<void> signOut() async {
    _intentionalSignOut = true;
    try {
      await ref.read(syncServiceProvider).flushProgress();
      await ref.read(syncServiceProvider).flushStats();
    } catch (_) {}
    try {
      await ref.read(syncServiceProvider).detach();
    } catch (_) {}
    await _clearSyncedData();
    await _repository.signOut();
    state = const AsyncData(null);
    await FirebaseCrashlytics.instance.setUserIdentifier('');
  }

  /// Removes everything the account synced to this device. Downloads, the
  /// appearance, the notification choices and the queued outbox stay.
  Future<void> _clearSyncedData() async {
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      for (final String key in prefs.getKeys().toList()) {
        if (key.startsWith('auth.')) continue;
        if (key.startsWith('notifications.')) continue;
        if (key.startsWith('downloads.')) continue;
        if (key == 'settings.dataSaverMode') continue;
        if (key.startsWith('sources.')) continue;
        if (key == 'app.updateDismissed') continue;
        if (key == 'sync_outbox') continue;
        await prefs.remove(key);
      }
    } catch (_) {}
  }

  /// Turns the current guest into a real account.
  ///
  /// The local mock registers a new account; when Firebase replaces it, this
  /// links the guest's data to the new credentials instead of discarding it.
  Future<void> upgradeGuest({
    required String displayName,
    required String username,
    required String email,
    required String password,
  }) async {
    final user = await _repository.registerWithEmail(
      displayName: displayName,
      username: username,
      email: email,
      password: password,
    );
    state = AsyncData(user);
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<void> _syncFor(AppUser? user) async {
    if (user == null || user.isGuest) return;
    if (!user.syncEnabled) return;
    try {
      await ref.read(syncServiceProvider).attach(user.id, enabled: true);
    } catch (_) {
      // Sync is best-effort; the app works offline.
    }
  }

  Future<void> _setCrashlyticsUser(AppUser? user) async {
    try {
      await FirebaseCrashlytics.instance.setUserIdentifier(
        user?.isGuest == true ? 'guest' : (user?.id ?? ''),
      );
      // Custom keys (never email/name).
      try {
        final PackageInfo info = await PackageInfo.fromPlatform();
        await FirebaseCrashlytics.instance.setCustomKey(
          'app_version',
          info.version,
        );
        await FirebaseCrashlytics.instance.setCustomKey(
          'build_number',
          info.buildNumber,
        );
      } catch (_) {}
      if (user != null) {
        await FirebaseCrashlytics.instance.setCustomKey(
          'sync_enabled',
          user.syncEnabled,
        );
        try {
          final ContentPreferences prefs = ref.read(contentPreferencesProvider);
          await FirebaseCrashlytics.instance.setCustomKey(
            'content_kinds',
            prefs.kinds.map((ContentKind k) => k.name).join(','),
          );
        } catch (_) {}
      }
    } catch (_) {
      // Crashlytics is best-effort.
    }
  }
}
