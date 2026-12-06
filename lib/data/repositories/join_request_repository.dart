import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/join_request.dart';
import '../../utils/app_exception.dart';
import '../../utils/result.dart';
import '../firebase_errors.dart';
import '../services/firestore_groups_service.dart';
import 'auth_repository.dart';

/// Asking to join groups, and organizers answering.
abstract class JoinRequestRepository {
  /// The signed-in student's own request for a group (null if none), live.
  Stream<JoinRequest?> watchMine(String groupId);

  /// Organizer only: every request for the group, oldest first, live.
  Stream<List<JoinRequest>> watchForGroup(String groupId);

  Future<Result<void>> request(String groupId);
  Future<Result<void>> cancel(String groupId);
  Future<Result<void>> leave(String groupId);

  /// Organizer only.
  Future<Result<void>> accept(String groupId, String userId);

  /// Organizer only.
  Future<Result<void>> decline(String groupId, String userId);
}

class FirestoreJoinRequestRepository implements JoinRequestRepository {
  FirestoreJoinRequestRepository({
    required FirestoreGroupsService service,
    required AuthRepository auth,
  })  : _service = service,
        _auth = auth;

  final FirestoreGroupsService _service;
  final AuthRepository _auth;

  @override
  Stream<JoinRequest?> watchMine(String groupId) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);
    return _service
        .watchRequest(groupId, user.id)
        .withFriendlyErrors()
        .map((doc) => doc.exists ? _fromDoc(doc) : null);
  }

  @override
  Stream<List<JoinRequest>> watchForGroup(String groupId) {
    return _service.watchRequests(groupId).withFriendlyErrors().map((docs) {
      final list = docs.map(_fromDoc).toList();
      final never = DateTime(2100);
      list.sort(
          (a, b) => (a.createdAt ?? never).compareTo(b.createdAt ?? never));
      return list;
    });
  }

  @override
  Future<Result<void>> request(String groupId) async {
    final user = _auth.currentUser;
    if (user == null) return const Result.failure(AppException.signedOut);
    return guard(() => _service.createRequest(groupId, user.id, {
          'userId': user.id,
          'userName': user.displayName,
          'status': JoinStatus.pending.name,
          'createdAt': FieldValue.serverTimestamp(),
        }));
  }

  @override
  Future<Result<void>> cancel(String groupId) async {
    final user = _auth.currentUser;
    if (user == null) return const Result.failure(AppException.signedOut);
    return guard(() => _service.deleteRequest(groupId, user.id));
  }

  @override
  Future<Result<void>> leave(String groupId) async {
    final user = _auth.currentUser;
    if (user == null) return const Result.failure(AppException.signedOut);
    return guard(() => _service.leaveGroup(groupId, user.id));
  }

  @override
  Future<Result<void>> accept(String groupId, String userId) =>
      guard(() => _service.acceptRequest(groupId, userId));

  @override
  Future<Result<void>> decline(String groupId, String userId) =>
      guard(() => _service.updateRequest(
          groupId, userId, {'status': JoinStatus.declined.name}));

  static JoinRequest _fromDoc(FirestoreDoc doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final name = data['userName'];
    final status = data['status'];
    final created = data['createdAt'];
    return JoinRequest(
      userId: doc.id,
      userName: name is String && name.isNotEmpty ? name : 'A student',
      status: status is String
          ? (JoinStatus.values.asNameMap()[status] ?? JoinStatus.pending)
          : JoinStatus.pending,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
