import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_groups_service.dart' show FirestoreDoc;

/// Raw Firestore access for `users/{userId}`.
class FirestoreProfileService {
  FirestoreProfileService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String userId) =>
      _db.collection('users').doc(userId);

  Future<void> createProfile({
    required String userId,
    required String displayName,
    required String email,
  }) {
    return _doc(userId).set({
      'displayName': displayName,
      'email': email,
      'classes': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<FirestoreDoc> watchProfile(String userId) =>
      _doc(userId).snapshots();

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
