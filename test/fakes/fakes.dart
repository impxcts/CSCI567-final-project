// In-memory stand-ins for every repository, so view models can be tested
// with plain Dart: no Firebase, no GPS, no camera, no device.
import 'dart:async';
import 'dart:typed_data';

import 'package:studyspot/data/repositories/auth_repository.dart';
import 'package:studyspot/data/repositories/check_in_repository.dart';
import 'package:studyspot/data/repositories/join_request_repository.dart';
import 'package:studyspot/data/repositories/location_repository.dart';
import 'package:studyspot/data/repositories/maps_repository.dart';
import 'package:studyspot/data/repositories/study_group_repository.dart';
import 'package:studyspot/data/repositories/user_profile_repository.dart';
import 'package:studyspot/domain/models/app_user.dart';
import 'package:studyspot/domain/models/check_in.dart';
import 'package:studyspot/domain/models/geo_coordinate.dart';
import 'package:studyspot/domain/models/join_request.dart';
import 'package:studyspot/domain/models/located_position.dart';
import 'package:studyspot/domain/models/study_group.dart';
import 'package:studyspot/utils/result.dart';

/// Lets queued stream events and async work finish before checking results.
Future<void> settle() => Future<void>.delayed(Duration.zero);

const ok = Result<void>.ok(null);

class FakeAuthRepository extends AuthRepository {
  FakeAuthRepository([this._user = const AppUser(id: 'me', username: 'jesse')]);

  AppUser? _user;
  Result<void> nextResult = ok;
  final calls = <String>[];

  /// Set to test the loading and needs-username states.
  AccountStatus? statusOverride;

  @override
  AccountStatus get status =>
      statusOverride ??
      (_user == null ? AccountStatus.signedOut : AccountStatus.ready);

  @override
  AppUser? get currentUser => status == AccountStatus.ready ? _user : null;

  @override
  String? get accountId => _user?.id;

  @override
  String? get email => _user == null ? null : 'jesse@csuchico.edu';

  set user(AppUser? value) {
    _user = value;
    notifyListeners();
  }

  @override
  Future<Result<void>> signIn(
      {required String email, required String password}) async {
    calls.add('signIn:$email');
    return nextResult;
  }

  @override
  Future<Result<void>> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    calls.add('signUp:$username');
    return nextResult;
  }

  @override
  Future<Result<void>> chooseUsername(String username) async {
    calls.add('chooseUsername:$username');
    return nextResult;
  }

  @override
  Future<Result<void>> sendPasswordReset(String email) async {
    calls.add('reset:$email');
    return nextResult;
  }

  @override
  Future<Result<void>> signOut() async {
    calls.add('signOut');
    return nextResult;
  }
}

class FakeStudyGroupRepository implements StudyGroupRepository {
  final upcoming = StreamController<List<StudyGroup>>.broadcast();
  final single = StreamController<StudyGroup?>.broadcast();
  final created = <StudyGroupDraft>[];
  final calls = <String>[];
  Result<String> nextCreateResult = const Result.ok('group-1');

  @override
  Stream<List<StudyGroup>> watchUpcoming() => upcoming.stream;

  @override
  Stream<StudyGroup?> watchGroup(String id) => single.stream;

  @override
  Future<Result<String>> create(StudyGroupDraft draft) async {
    created.add(draft);
    return nextCreateResult;
  }

  @override
  Future<Result<void>> endSession(String id) async {
    calls.add('end:$id');
    return ok;
  }

  @override
  Future<Result<void>> delete(String id) async {
    calls.add('delete:$id');
    return ok;
  }
}

class FakeJoinRequestRepository implements JoinRequestRepository {
  final mine = StreamController<JoinRequest?>.broadcast();
  final all = StreamController<List<JoinRequest>>.broadcast();
  final calls = <String>[];

  @override
  Stream<JoinRequest?> watchMine(String groupId) => mine.stream;

  @override
  Stream<List<JoinRequest>> watchForGroup(String groupId) {
    calls.add('watchForGroup');
    return all.stream;
  }

  Future<Result<void>> _record(String call) async {
    calls.add(call);
    return ok;
  }

  @override
  Future<Result<void>> request(String groupId) => _record('request');
  @override
  Future<Result<void>> cancel(String groupId) => _record('cancel');
  @override
  Future<Result<void>> leave(String groupId) => _record('leave');
  @override
  Future<Result<void>> accept(String groupId, String userId) =>
      _record('accept:$userId');
  @override
  Future<Result<void>> decline(String groupId, String userId) =>
      _record('decline:$userId');
}

class FakeCheckInRepository implements CheckInRepository {
  final checkIns = StreamController<CheckIn?>.broadcast();
  Result<Uint8List?> nextPhoto = Result.ok(Uint8List.fromList([1, 2, 3]));
  Result<void> nextSubmit = ok;
  int submitted = 0;

  @override
  Stream<CheckIn?> watch(String groupId, String checkInId) => checkIns.stream;

  @override
  Future<Result<Uint8List?>> takePhoto() async => nextPhoto;

  @override
  Future<Result<void>> submit({
    required StudyGroup group,
    required LocatedPosition position,
    required Uint8List photo,
  }) async {
    submitted++;
    return nextSubmit;
  }
}

class FakeUserProfileRepository implements UserProfileRepository {
  final classes = StreamController<List<String>>.broadcast();
  final added = <String>[];
  final removed = <String>[];

  @override
  Stream<List<String>> watchMyClasses() => classes.stream;

  @override
  Future<Result<void>> addClass(String classCode) async {
    added.add(StudyGroup.normalizeClassCode(classCode));
    return ok;
  }

  @override
  Future<Result<void>> removeClass(String classCode) async {
    removed.add(classCode);
    return ok;
  }
}

class FakeLocationRepository implements LocationRepository {
  FakeLocationRepository(this.next);

  Result<LocatedPosition> next;

  /// A reading at the given spot, taken at [time], accurate to [accuracy] m.
  static Result<LocatedPosition> at(
    double latitude,
    double longitude, {
    required DateTime time,
    double accuracy = 10,
  }) =>
      Result.ok(LocatedPosition(
        coordinate: GeoCoordinate(latitude, longitude),
        accuracyMeters: accuracy,
        timestamp: time,
      ));

  @override
  Future<Result<LocatedPosition>> currentPosition() async => next;
}

class FakeMapsRepository implements MapsRepository {
  final opened = <String>[];

  @override
  Future<Result<void>> openPlace(GeoCoordinate spot) async {
    opened.add('place');
    return ok;
  }

  @override
  Future<Result<void>> openWalkingDirections(GeoCoordinate spot) async {
    opened.add('directions');
    return ok;
  }
}

/// A group at the BMU starting at [start], hosted by [organizerId].
StudyGroup sampleGroup({
  String id = 'g1',
  String classCode = 'CSCI 567',
  String organizerId = 'host',
  required DateTime start,
  GroupStatus status = GroupStatus.scheduled,
  List<String>? memberIds,
  String? checkInId,
}) =>
    StudyGroup(
      id: id,
      classCode: classCode,
      title: 'Final review',
      locationName: 'Bell Memorial Union (BMU)',
      location: const GeoCoordinate(39.728004, -121.844983),
      startTime: start,
      organizerId: organizerId,
      organizerName: 'Sam',
      memberIds: memberIds ?? [organizerId],
      status: status,
      checkInId: checkInId,
    );
