/// A failure the auth screens can show. It carries no raw backend error and no
/// credentials: the screens map each type to one localized message.
sealed class AuthFailure implements Exception {
  const AuthFailure();
}

/// The email/password pair does not match an account.
final class AuthInvalidCredentialsFailure extends AuthFailure {
  const AuthInvalidCredentialsFailure();
}

/// The email already belongs to an account.
final class AuthEmailInUseFailure extends AuthFailure {
  const AuthEmailInUseFailure();
}

/// The username is already taken.
final class AuthUsernameTakenFailure extends AuthFailure {
  const AuthUsernameTakenFailure();
}

/// The password does not meet the minimum length.
final class AuthWeakPasswordFailure extends AuthFailure {
  const AuthWeakPasswordFailure();
}

/// The network could not be reached.
final class AuthNetworkFailure extends AuthFailure {
  const AuthNetworkFailure();
}

/// No account exists for the address.
final class AuthUserNotFoundFailure extends AuthFailure {
  const AuthUserNotFoundFailure();
}

/// Anything else.
final class AuthUnknownFailure extends AuthFailure {
  const AuthUnknownFailure();
}

/// Google sign-in failed (not an email/password problem).
final class AuthGoogleSignInFailure extends AuthFailure {
  const AuthGoogleSignInFailure();
}
