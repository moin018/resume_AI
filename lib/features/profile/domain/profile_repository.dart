import 'user_profile.dart';

abstract class ProfileRepository {
  Stream<UserProfile> watchProfile(String uid);

  Future<void> saveProfile(String uid, {required String displayName, required String targetRole});

  Future<void> setAiConsent(String uid, bool allowed);

  /// Everything the app stores about the user, as a JSON-friendly map (privacy: data export).
  Future<Map<String, dynamic>> exportAllData(String uid);
}
