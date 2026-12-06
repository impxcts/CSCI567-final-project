import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/check_in_policy.dart';
import '../../domain/models/check_in.dart';
import '../../domain/models/located_position.dart';
import '../../domain/models/study_group.dart';
import '../../utils/app_exception.dart';
import '../../utils/result.dart';
import '../firebase_errors.dart';
import '../services/camera_service.dart';
import '../services/firestore_groups_service.dart';
import 'auth_repository.dart';

/// Photo check-ins: taking the photo, saving the check-in, showing it.
abstract class CheckInRepository {
  Stream<CheckIn?> watch(String groupId, String checkInId);

  /// Opens the camera. Ok(null) means the student backed out.
  Future<Result<Uint8List?>> takePhoto();

  /// Saves the check-in and marks the group as meeting now. Every rule in
  /// [CheckInPolicy] is checked again here before anything is written.
  Future<Result<void>> submit({
    required StudyGroup group,
    required LocatedPosition position,
    required Uint8List photo,
  });
}

class FirestoreCheckInRepository implements CheckInRepository {
  FirestoreCheckInRepository({
    required FirestoreGroupsService service,
    required CameraService camera,
    required AuthRepository auth,
    DateTime Function() clock = DateTime.now,
  })  : _service = service,
        _camera = camera,
        _auth = auth,
        _clock = clock;

  final FirestoreGroupsService _service;
  final CameraService _camera;
  final AuthRepository _auth;
  final DateTime Function() _clock;

  @override
  Stream<CheckIn?> watch(String groupId, String checkInId) {
    return _service
        .watchCheckIn(groupId, checkInId)
        .withFriendlyErrors()
        .map((doc) => doc.exists ? _fromDoc(doc) : null);
  }

  @override
  Future<Result<Uint8List?>> takePhoto() async {
    try {
      return Result.ok(await _camera.takePhoto());
    } catch (e) {
      return Result.failure(AppException(
          'Couldn’t open the camera. Make sure StudySpot is allowed to use '
          'it, then try again.',
          cause: e));
    }
  }

  @override
  Future<Result<void>> submit({
    required StudyGroup group,
    required LocatedPosition position,
    required Uint8List photo,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return const Result.failure(AppException.signedOut);
    if (!group.isHostedBy(user.id)) {
      return const Result.failure(
          AppException('Only the organizer can check this group in.'));
    }
    if (group.status != GroupStatus.scheduled) {
      return const Result.failure(
          AppException('This group is already checked in or has ended.'));
    }
    final spot = group.location;
    if (spot == null) {
      return const Result.failure(AppException(
          'This group has no saved coordinates, so it can’t be checked in.'));
    }

    final now = _clock();
    final distance = position.coordinate.distanceTo(spot);
    final problem = CheckInPolicy.windowProblem(group.startTime, now: now) ??
        CheckInPolicy.readingProblem(
          distanceMeters: distance,
          accuracyMeters: position.accuracyMeters,
          readingTime: position.timestamp,
          now: now,
        );
    if (problem != null) return Result.failure(AppException(problem));

    if (photo.lengthInBytes > CheckInPolicy.maxPhotoBytes) {
      return const Result.failure(
          AppException('That photo is too large. Try a simpler shot.'));
    }

    // Only the distance and accuracy are stored, not the organizer's exact
    // coordinates, so no one's precise location is shared.
    return guard(() => _service.createCheckIn(group.id, {
          'organizerId': user.id,
          'photoBase64': base64Encode(photo),
          'distanceMeters': distance,
          'accuracyMeters': position.accuracyMeters,
          'createdAt': FieldValue.serverTimestamp(),
        }));
  }

  static CheckIn _fromDoc(FirestoreDoc doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    double number(Object? value) => value is num ? value.toDouble() : 0.0;
    final photo = data['photoBase64'];
    final created = data['createdAt'];

    Uint8List? bytes;
    if (photo is String && photo.isNotEmpty) {
      try {
        bytes = base64Decode(photo);
      } on FormatException {
        bytes = null;
      }
    }

    return CheckIn(
      id: doc.id,
      photo: bytes,
      distanceMeters: number(data['distanceMeters']),
      accuracyMeters: number(data['accuracyMeters']),
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
