import 'package:cloud_firestore/cloud_firestore.dart';

typedef FirestoreDoc = DocumentSnapshot<Map<String, dynamic>>;

/// Raw Firestore access for `study_groups` and its two subcollections,
/// `join_requests` and `check_ins`.
///
/// They share one service because several operations must change a group
/// and a subcollection together in one batch (accepting a request, leaving,
/// checking in, deleting).
///
/// Services are deliberately thin: they know the database layout, but not
/// the app's rules, models or error messages.
class FirestoreGroupsService {
  FirestoreGroupsService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _db.collection('study_groups');

  DocumentReference<Map<String, dynamic>> _group(String id) => _groups.doc(id);

  CollectionReference<Map<String, dynamic>> _requests(String groupId) =>
      _group(groupId).collection('join_requests');

  CollectionReference<Map<String, dynamic>> _checkIns(String groupId) =>
      _group(groupId).collection('check_ins');

  // ---- Groups ---------------------------------------------------------------

  /// Groups starting at or after [cutoff], soonest first, live.
  Stream<List<FirestoreDoc>> watchStartingAfter(DateTime cutoff) {
    return _groups
        .where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .orderBy('startTime')
        .snapshots()
        .map((snapshot) => snapshot.docs);
  }

  Stream<FirestoreDoc> watchGroup(String id) => _group(id).snapshots();

  /// Writes a new group and returns its id.
  Future<String> createGroup(Map<String, dynamic> data) async {
    final ref = _groups.doc();
    await ref.set(data);
    return ref.id;
  }

  Future<void> updateGroup(String id, Map<String, dynamic> data) =>
      _group(id).update(data);

  /// Deletes a group with its join requests and check-ins in one batch.
  Future<void> deleteGroupWithChildren(String id) async {
    final requests = await _requests(id).get();
    final checkIns = await _checkIns(id).get();
    final batch = _db.batch();
    for (final doc in [...requests.docs, ...checkIns.docs]) {
      batch.delete(doc.reference);
    }
    batch.delete(_group(id));
    await batch.commit();
  }

  // ---- Join requests ------------------------------------------------------

  Stream<FirestoreDoc> watchRequest(String groupId, String userId) =>
      _requests(groupId).doc(userId).snapshots();

  Stream<List<FirestoreDoc>> watchRequests(String groupId) =>
      _requests(groupId).snapshots().map((snapshot) => snapshot.docs);

  Future<void> createRequest(
          String groupId, String userId, Map<String, dynamic> data) =>
      _requests(groupId).doc(userId).set(data);

  Future<void> updateRequest(
          String groupId, String userId, Map<String, dynamic> data) =>
      _requests(groupId).doc(userId).update(data);

  Future<void> deleteRequest(String groupId, String userId) =>
      _requests(groupId).doc(userId).delete();

  /// Adds the student to the group and marks their request, together.
  Future<void> acceptRequest(String groupId, String userId) {
    final batch = _db.batch()
      ..update(_group(groupId), {
        'memberIds': FieldValue.arrayUnion([userId]),
      })
      ..update(_requests(groupId).doc(userId), {'status': 'accepted'});
    return batch.commit();
  }

  /// Removes the student from the group and deletes their request, together.
  Future<void> leaveGroup(String groupId, String userId) {
    final batch = _db.batch()
      ..update(_group(groupId), {
        'memberIds': FieldValue.arrayRemove([userId]),
      })
      ..delete(_requests(groupId).doc(userId));
    return batch.commit();
  }

  // ---- Check-ins ------------------------------------------------------------

  Stream<FirestoreDoc> watchCheckIn(String groupId, String checkInId) =>
      _checkIns(groupId).doc(checkInId).snapshots();

  /// Saves a check-in and marks the group as meeting now, together.
  Future<void> createCheckIn(String groupId, Map<String, dynamic> data) {
    final ref = _checkIns(groupId).doc();
    final batch = _db.batch()
      ..set(ref, data)
      ..update(_group(groupId), {
        'status': 'active',
        'checkInId': ref.id,
        'checkedInAt': FieldValue.serverTimestamp(),
      });
    return batch.commit();
  }
}
