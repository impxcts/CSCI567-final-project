import 'package:flutter_test/flutter_test.dart';
import 'package:studyspot/domain/models/study_group.dart';
import 'package:studyspot/ui/check_in/view_models/check_in_view_model.dart';
import 'package:studyspot/utils/app_exception.dart';
import 'package:studyspot/utils/result.dart';

import '../../fakes/fakes.dart';

void main() {
  final start = DateTime(2026, 12, 5, 16);
  final now = start.subtract(const Duration(minutes: 5)); // window is open

  late FakeStudyGroupRepository groups;
  late FakeLocationRepository location;
  late FakeCheckInRepository checkIns;
  late CheckInViewModel vm;

  setUp(() async {
    groups = FakeStudyGroupRepository();
    // A few meters from the BMU, where the sample group meets.
    location = FakeLocationRepository(
        FakeLocationRepository.at(39.72801, -121.84500, time: now));
    checkIns = FakeCheckInRepository();
    vm = CheckInViewModel(
      groupId: 'g1',
      groups: groups,
      location: location,
      checkIns: checkIns,
      clock: () => now,
    );
    groups.single.add(sampleGroup(start: start, organizerId: 'me'));
    await settle();
  });

  test('the button stays off until location and photo are both done', () async {
    expect(vm.canSubmit, isFalse);

    await vm.checkLocation.execute();
    expect(vm.locationConfirmed, isTrue);
    expect(vm.canSubmit, isFalse); // still needs a photo

    await vm.takePhoto.execute();
    expect(vm.photo, isNotNull);
    expect(vm.canSubmit, isTrue);

    await vm.submit.execute();
    expect(vm.submit.completed, isTrue);
    expect(checkIns.submitted, 1);
  });

  test('too far away explains the distance', () async {
    location.next =
        FakeLocationRepository.at(39.731040, -121.845382, time: now);
    await vm.checkLocation.execute();
    expect(vm.locationConfirmed, isFalse);
    expect(vm.readingProblem, contains('away'));
  });

  test('a poor GPS reading is rejected', () async {
    location.next = FakeLocationRepository.at(39.72801, -121.84500,
        time: now, accuracy: 900);
    await vm.checkLocation.execute();
    expect(vm.readingProblem, contains('accurate'));
  });

  test('backing out of the camera changes nothing', () async {
    checkIns.nextPhoto = const Result.ok(null);
    await vm.takePhoto.execute();
    expect(vm.photo, isNull);
    expect(vm.takePhoto.completed, isTrue);
  });

  test('a location error is reported', () async {
    location.next = const Result.failure(AppException('Location is off'));
    await vm.checkLocation.execute();
    expect(vm.checkLocation.error, isTrue);
  });

  test('a group that is already checked in is blocked', () async {
    groups.single.add(sampleGroup(
        start: start, organizerId: 'me', status: GroupStatus.active));
    await settle();
    expect(vm.blockingProblem, isNotNull);
  });
}
