import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'app_failure.dart';

/// Turns any thrown object into an [AppFailure] with a message safe to show.
AppFailure toFailure(Object error) {
  if (error is AppFailure) return error;

  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return const AppFailure('That email address looks invalid.');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return const AppFailure('Incorrect email or password.');
      case 'email-already-in-use':
        return const AppFailure('An account with this email already exists.');
      case 'weak-password':
        return const AppFailure('Please choose a stronger password (8+ characters).');
      case 'too-many-requests':
        return const AppFailure('Too many attempts. Please wait a moment and try again.');
      case 'network-request-failed':
        return const AppFailure('No internet connection.');
      case 'requires-recent-login':
        return const AppFailure('Please confirm your password again.', code: AppFailure.reauthRequired);
      case 'user-disabled':
        return const AppFailure('This account has been disabled.');
      default:
        return const AppFailure('Sign-in failed. Please try again.');
    }
  }

  if (error is FirebaseFunctionsException) {
    switch (error.code) {
      case 'unauthenticated':
        return const AppFailure('Please sign in again.');
      case 'failed-precondition':
        if (error.message == 'AI_CONSENT_REQUIRED') {
          return const AppFailure('Please allow AI processing in Profile > Privacy first.',
              code: AppFailure.consentRequired);
        }
        if (error.message == 'REAUTH_REQUIRED') {
          return const AppFailure('Please confirm your password again.', code: AppFailure.reauthRequired);
        }
        return AppFailure(error.message ?? 'That action is not available right now.');
      case 'invalid-argument':
        return AppFailure(error.message ?? 'Please check your input.');
      case 'resource-exhausted':
        return AppFailure(error.message ?? 'Daily AI limit reached. Try again tomorrow.');
      case 'deadline-exceeded':
        return const AppFailure('The AI took too long. Please try again.');
      case 'unavailable':
        return const AppFailure('Service unavailable. Check your connection and try again.');
      default:
        return AppFailure(error.message ?? 'The AI could not complete that. Please try again.');
    }
  }

  if (error is FirebaseException) {
    if (error.code == 'permission-denied') {
      return const AppFailure('You do not have permission to do that.');
    }
    if (error.code == 'unavailable') {
      return const AppFailure('No connection. Your changes were not saved.');
    }
    return const AppFailure('Something went wrong while saving. Please try again.');
  }

  return const AppFailure('Something went wrong. Please try again.');
}
