import 'app_user.dart';

/// What the app needs from an authentication backend.
abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();

  AppUser? get currentUser;

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();

  /// Confirms the password again. Needed before sensitive actions such as deleting the account.
  Future<void> reauthenticate(String password);

  /// Deletes all server-side data and the auth account. Call [reauthenticate] first.
  Future<void> deleteAccount();
}
