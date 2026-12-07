import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_groups_service.dart' show FirestoreDoc;

/// Raw Firestore access for `users/{userId}` (private profiles) and
/// `usernames/{username}` (which account owns each username).
class FirestoreProfileService {
  FirestoreProfileService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String userId) =>
      _db.collection('users').doc(userId);

  DocumentReference<Map<String, dynamic>> _username(String username) =>
      _db.collection('usernames').doc(username);

  Future<bool> usernameExists(String username) async =>
      (await _username(username).get()).exists;

  /// Reserves [username] for [userId] and saves it on their profile, in one
  /// batch: both happen or neither does. The rules refuse it if the name is
  /// already reserved, so two people can't end up with the same one.
  ///
  /// With [newProfile] it also creates the profile (sign-up). Otherwise it
  /// adds the username to an existing profile (accounts made before
  /// usernames existed).
  ///
  /// No email or real name is stored. Firebase Auth already keeps the
  /// email privately, and anything in Firestore is data the app has to
  /// protect.
  Future<void> claimUsername({
    required String userId,
    required String username,
    bool newProfile = false,
  }) {
    final batch = _db.batch()..set(_username(username), {'uid': userId});
    if (newProfile) {
      batch.set(_doc(userId), {
        'username': username,
        'classes': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      batch.set(_doc(userId), {'username': username}, SetOptions(merge: true));
    }
    return batch.commit();
  }

  Stream<FirestoreDoc> watchProfile(String userId) => _doc(userId).snapshots();

  Future<void> addClass(String userId, String classCode) {
    // merge: true also creates the profile if it's somehow missing.
    return _doc(userId).set({
      'classes': FieldValue.arrayUnion([classCode]),
    }, SetOptions(merge: true));
  }

  Future<void> removeClass(String userId, String classCode) {
    return _doc(userId).set({
      'classes': FieldValue.arrayRemove([classCode]),
    }, SetOptions(merge: true));
  }
}
