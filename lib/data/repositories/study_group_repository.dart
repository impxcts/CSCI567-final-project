import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/geo_coordinate.dart';
import '../../domain/models/study_group.dart';
import '../../utils/app_exception.dart';
import '../../utils/result.dart';
import '../firebase_errors.dart';
import '../services/firestore_groups_service.dart';
import 'auth_repository.dart';

/// Study groups as the app sees them: typed models in, typed models out.
abstract class StudyGroupRepository {
  /// Upcoming groups, soonest first, live. Sessions that started more than
  /// three hours ago are left out.
  Stream<List<StudyGroup>> watchUpcoming();

  /// One group, live (null once deleted).
  Stream<StudyGroup?> watchGroup(String id);

  /// Saves a new group and returns its id.
  Future<Result<String>> create(StudyGroupDraft draft);

  /// Organizer only: marks the session as over.
  Future<Result<void>> endSession(String id);

  /// Organizer only: deletes the group, its requests and its check-ins.
  Future<Result<void>> delete(String id);
}

class FirestoreStudyGroupRepository implements StudyGroupRepository {
  FirestoreStudyGroupRepository({
    required FirestoreGroupsService service,
    required AuthRepository auth,
  })  : _service = service,
        _auth = auth;

  final FirestoreGroupsService _service;
  final AuthRepository _auth;

  static const _hoursBack = 3;

  @override
  Stream<List<StudyGroup>> watchUpcoming() {
    final cutoff = DateTime.now().subtract(const Duration(hours: _hoursBack));
    return _service
        .watchStartingAfter(cutoff)
        .withFriendlyErrors()
        .map((docs) => docs.map(studyGroupFromDoc).toList());
  }

  @override
  Stream<StudyGroup?> watchGroup(String id) {
    return _service
        .watchGroup(id)
        .withFriendlyErrors()
        .map((doc) => doc.exists ? studyGroupFromDoc(doc) : null);
  }

  @override
  Future<Result<String>> create(StudyGroupDraft draft) async {
    final user = _auth.currentUser;
    if (user == null) return const Result.failure(AppException.signedOut);

    return guard(() => _service.createGroup({
          'classCode': StudyGroup.normalizeClassCode(draft.classCode),
          'title': draft.title.trim(),
          'details': draft.details.trim(),
          'locationName': draft.spot.name,
          'location': GeoPoint(
              draft.spot.coordinate.latitude, draft.spot.coordinate.longitude),
          'startTime': Timestamp.fromDate(draft.startTime),
          'organizerId': user.id,
          'organizerName': user.displayName,
          'memberIds': [user.id],
          'status': GroupStatus.scheduled.name,
          'checkInId': null,
          'checkedInAt': null,
          'createdAt': FieldValue.serverTimestamp(),
        }));
  }

  @override
  Future<Result<void>> endSession(String id) =>
      guard(() => _service.updateGroup(id, {'status': GroupStatus.ended.name}));

  @override
  Future<Result<void>> delete(String id) =>
      guard(() => _service.deleteGroupWithChildren(id));
}

/// Firestore document -> [StudyGroup]. Missing or wrongly typed fields fall
/// back to safe defaults, so one hand-edited document can't crash the feed.
StudyGroup studyGroupFromDoc(FirestoreDoc doc) {
  final data = doc.data() ?? const <String, dynamic>{};
  final start = data['startTime'];
  final location = data['location'];
  final status = data['status'];
  final members = data['memberIds'];
  final checkInId = data['checkInId'];
  final checkedInAt = data['checkedInAt'];

  String text(Object? value) => value is String ? value : '';

  return StudyGroup(
    id: doc.id,
    classCode: text(data['classCode']),
    title: text(data['title']),
    details: text(data['details']),
    locationName: text(data['locationName']),
    location: location is GeoPoint
        ? GeoCoordinate(location.latitude, location.longitude)
        : null,
    startTime: start is Timestamp ? start.toDate() : DateTime.now(),
    organizerId: text(data['organizerId']),
    organizerName: text(data['organizerName']),
    memberIds:
        members is List ? members.whereType<String>().toList() : const [],
    status: status is String
        ? (GroupStatus.values.asNameMap()[status] ?? GroupStatus.scheduled)
        : GroupStatus.scheduled,
    checkInId: checkInId is String ? checkInId : null,
    checkedInAt: checkedInAt is Timestamp ? checkedInAt.toDate() : null,
  );
}
