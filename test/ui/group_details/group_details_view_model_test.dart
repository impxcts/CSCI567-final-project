import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:studyspot/domain/models/app_user.dart';
import 'package:studyspot/domain/models/check_in.dart';
import 'package:studyspot/domain/models/join_request.dart';
import 'package:studyspot/domain/models/study_group.dart';
import 'package:studyspot/ui/group_details/view_models/group_details_view_model.dart';

import '../../fakes/fakes.dart';

void main() {
  final start = DateTime(2026, 12, 5, 16);

  late FakeAuthRepository auth;
  late FakeStudyGroupRepository groups;
  late FakeJoinRequestRepository requests;
  late FakeCheckInRepository checkIns;
  late FakeMapsRepository maps;

  GroupDetailsViewModel makeVm({required String userId, DateTime? now}) {
    auth = FakeAuthRepository(AppUser(id: userId, displayName: 'Test'));
    return GroupDetailsViewModel(
      groupId: 'g1',
      auth: auth,
      groups: groups,
      requests: requests,
      checkIns: checkIns,
      maps: maps,
      clock: () => now ?? start,
    );
  }

  setUp(() {
    groups = FakeStudyGroupRepository();
    requests = FakeJoinRequestRepository();
    checkIns = FakeCheckInRepository();
    maps = FakeMapsRepository();
  });

  group('A student', () {
    test('can request to join, then sees it pending', () async {
      final vm = makeVm(userId: 'student');
      groups.single.add(sampleGroup(start: start));
      await settle();
      expect(vm.isHost, isFalse);
      expect(vm.isMember, isFalse);

      await vm.requestToJoin.execute();
      expect(requests.calls, contains('request'));

      requests.mine.add(const JoinRequest(
          userId: 'student', userName: 'Test', status: JoinStatus.pending));
      await settle();
      expect(vm.myRequest?.isPending, isTrue);
    });

    test('is a member once accepted', () async {
      final vm = makeVm(userId: 'student');
      groups.single
          .add(sampleGroup(start: start, memberIds: ['host', 'student']));
      await settle();
      expect(vm.isMember, isTrue);

      await vm.leave.execute();
      expect(requests.calls, contains('leave'));
    });

    test('never loads the organizer’s request list', () async {
      makeVm(userId: 'student');
      groups.single.add(sampleGroup(start: start));
      await settle();
      expect(requests.calls, isNot(contains('watchForGroup')));
    });
  });

  group('The organizer', () {
    test('sees pending requests and members, and can accept', () async {
      final vm = makeVm(userId: 'host');
      groups.single.add(sampleGroup(start: start));
      await settle();
      expect(vm.isHost, isTrue);

      requests.all.add(const [
        JoinRequest(userId: 'a', userName: 'Ana', status: JoinStatus.pending),
        JoinRequest(userId: 'b', userName: 'Ben', status: JoinStatus.accepted),
      ]);
      await settle();
      expect(vm.pendingRequests.map((r) => r.userName), ['Ana']);
      expect(vm.members.map((r) => r.userName), ['Ben']);

      await vm.accept.execute('a');
      expect(requests.calls, contains('accept:a'));
    });

    test('can check in only inside the time window', () async {
      final early =
          makeVm(userId: 'host', now: start.subtract(const Duration(hours: 1)));
      groups.single.add(sampleGroup(start: start));
      await settle();
      expect(early.checkInWindowProblem, isNotNull);

      final onTime = makeVm(
          userId: 'host', now: start.subtract(const Duration(minutes: 5)));
      groups.single.add(sampleGroup(start: start));
      await settle();
      expect(onTime.checkInWindowProblem, isNull);
    });
  });

  test('shows the check-in photo once the group is checked in', () async {
    final vm = makeVm(userId: 'student');
    groups.single.add(
        sampleGroup(start: start, status: GroupStatus.active, checkInId: 'c1'));
    await settle();
    checkIns.checkIns.add(CheckIn(
      id: 'c1',
      photo: Uint8List.fromList([1, 2, 3]),
      distanceMeters: 25,
      accuracyMeters: 12,
    ));
    await settle();
    expect(vm.checkIn?.distanceMeters, 25);
  });

  test('notices when the group is deleted', () async {
    final vm = makeVm(userId: 'student');
    groups.single.add(null);
    await settle();
    expect(vm.deleted, isTrue);
    expect(vm.group, isNull);
  });

  test('opens Google Maps and directions', () async {
    final vm = makeVm(userId: 'student');
    groups.single.add(sampleGroup(start: start));
    await settle();
    await vm.openInMaps.execute();
    await vm.openDirections.execute();
    expect(maps.opened, ['place', 'directions']);
  });
}
