import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/error_mapper.dart';
import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection('users').doc(uid);

  @override
  Stream<UserProfile> watchProfile(String uid) {
    return _doc(uid).snapshots().map((snap) {
      final data = snap.data();
      if (data == null) return const UserProfile();
      return UserProfile(
        displayName: (data['displayName'] as String?) ?? '',
        targetRole: (data['targetRole'] as String?) ?? '',
        aiConsent: data['aiConsent'] == true,
      );
    });
  }

  @override
  Future<void> saveProfile(String uid,
      {required String displayName, required String targetRole}) async {
    try {
      await _doc(uid).set({
        'displayName': displayName.trim(),
        'targetRole': targetRole.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<void> setAiConsent(String uid, bool allowed) async {
    try {
      await _doc(uid).set({
        'aiConsent': allowed,
        'aiConsentAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<Map<String, dynamic>> exportAllData(String uid) async {
    try {
      final profile = await _doc(uid).get();
      final resumes = await _doc(uid).collection('resumes').get();
      final documents = await _doc(uid).collection('documents').get();

      final resumeList = <Map<String, dynamic>>[];
      for (final r in resumes.docs) {
        final versions = await r.reference.collection('versions').orderBy('number').get();
        resumeList.add({
          'id': r.id,
          ..._jsonSafe(r.data()),
          'versions': versions.docs.map((v) => {'id': v.id, ..._jsonSafe(v.data())}).toList(),
        });
      }

      return {
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'profile': _jsonSafe(profile.data() ?? <String, dynamic>{}),
        'resumes': resumeList,
        'documents': documents.docs.map((d) => {'id': d.id, ..._jsonSafe(d.data())}).toList(),
      };
    } catch (e) {
      throw toFailure(e);
    }
  }

  /// Converts Firestore Timestamps to ISO strings so the map can be JSON-encoded.
  Map<String, dynamic> _jsonSafe(Map<String, dynamic> input) {
    return input.map((key, value) => MapEntry(key, _convert(value)));
  }

  dynamic _convert(dynamic value) {
    if (value is Timestamp) return value.toDate().toUtc().toIso8601String();
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), _convert(v)));
    }
    if (value is List) return value.map(_convert).toList();
    return value;
  }
}
