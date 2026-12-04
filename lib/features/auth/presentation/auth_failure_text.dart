import 'package:material_ui/material_ui.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/theme/app_tokens.dart';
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
    };

/// Shows a small floating message above the form, using the active theme.
void showAuthMessage(BuildContext context, String message) {
  final ThemeData theme = Theme.of(context);
  final ColorScheme scheme = theme.colorScheme;
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: scheme.inverseSurface,
        margin: const EdgeInsets.all(AppSpacing.md),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.largeShape,
        ),
        content: Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onInverseSurface,
          ),
        ),
        duration: const Duration(seconds: 4),
      ),
    );
}
