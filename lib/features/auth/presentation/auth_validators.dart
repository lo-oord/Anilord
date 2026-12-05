import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/features/auth/presentation/username_rules.dart';

final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
String? validateEmail(AppLocalizations l10n, String? value) {
  final String text = value?.trim() ?? '';
  if (text.isEmpty) return l10n.authEmailRequired;
  if (!_email.hasMatch(text)) return l10n.authEmailInvalid;
  return null;
}

String? validatePassword(AppLocalizations l10n, String? value) {
  final String text = value ?? '';
  if (text.isEmpty) return l10n.authPasswordRequired;
  if (text.length < 6) return l10n.authPasswordTooShort;
  return null;
}

String? validateDisplayName(AppLocalizations l10n, String? value) {
  final String text = value?.trim() ?? '';
  if (text.isEmpty) return l10n.authDisplayNameRequired;
  return null;
}

String? validateUsername(AppLocalizations l10n, String? value) {
  final String text = normalizeUsername(value ?? '');
  if (text.isEmpty) return l10n.authUsernameRequired;
  if (!isValidUsername(text)) return l10n.authUsernameInvalid;
  return null;
}

String? validateConfirmPassword(
  AppLocalizations l10n,
  String? value, {
  required String password,
}) {
  if ((value ?? '').isEmpty) return l10n.authPasswordRequired;
  if (value != password) return l10n.authPasswordMismatch;
  return null;
}
