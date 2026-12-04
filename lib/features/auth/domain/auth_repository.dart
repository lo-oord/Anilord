import 'package:anilord/features/auth/domain/app_user.dart';

/// The authentication backend. The screens depend on this interface only, so
/// replacing the local mock with Firebase means replacing one implementation.
abstract interface class AuthRepository {
  /// The current session, then every later change: sign-in, sign-out, upgrade.
  Stream<AppUser?> authStateChanges();

  Future<AppUser> signInWithEmail(String email, String password);

  Future<AppUser> registerWithEmail({
    required String displayName,
    required String username,
    required String email,
    required String password,
  });

  Future<AppUser> signInWithGoogle();

  Future<AppUser> continueAsGuest();

  Future<void> sendPasswordReset(String email);

  /// Updates the signed-in account's profile. A null [avatarUrl] keeps the
  /// current photo.
  Future<AppUser> updateProfile({
    required String displayName,
    required String username,
    String? avatarUrl,
  });

  Future<void> signOut();
}
