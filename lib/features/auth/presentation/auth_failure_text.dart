import 'package:material_ui/material_ui.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/widgets/app_toast.dart';
import 'package:anilord/features/auth/domain/auth_failure.dart';

/// The one friendly line shown for a failure.
String authFailureMessage(AppLocalizations l10n, AuthFailure failure) =>
    switch (failure) {
      AuthInvalidCredentialsFailure() => l10n.authErrorInvalidCredentials,
      AuthEmailInUseFailure() => l10n.authErrorEmailInUse,
      AuthUsernameTakenFailure() => l10n.authErrorUsernameTaken,
      AuthWeakPasswordFailure() => l10n.authErrorWeakPassword,
      AuthNetworkFailure() => l10n.authErrorNetwork,
      AuthUserNotFoundFailure() => l10n.authErrorUserNotFound,
      AuthUnknownFailure() => l10n.authErrorUnknown,
      AuthGoogleSignInFailure() => l10n.authErrorGoogleSignIn,
    };

/// Shows a small floating message above the form, using the active theme.
void showAuthMessage(BuildContext context, String message) {
  AppToast.error(context, message);
}
