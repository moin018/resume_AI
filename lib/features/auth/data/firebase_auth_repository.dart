import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._functions);

  final FirebaseAuth _auth;
  final FirebaseFunctions _functions;

  AppUser? _map(User? user) {
    if (user == null) return null;
    return AppUser(uid: user.uid, email: user.email ?? '', displayName: user.displayName);
  }

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(_map);

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Future<AppUser> signIn({required String email, required String password}) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      return _map(cred.user)!;
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred =
          await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      await cred.user?.updateDisplayName(name.trim());
      return AppUser(uid: cred.user!.uid, email: email.trim(), displayName: name.trim());
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> reauthenticate(String password) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const AppFailure('Please sign in again.');
    }
    try {
      final credential = EmailAuthProvider.credential(email: user.email!, password: password);
      await user.reauthenticateWithCredential(credential);
      // Refresh the token so the server sees a fresh auth_time.
      await user.getIdToken(true);
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _functions.httpsCallable('deleteAccountData').call<dynamic>();
      // The server already deleted the auth user; clear the local session.
      await _auth.signOut();
    } catch (e) {
      throw toFailure(e);
    }
  }
}
