import 'package:flutter_test/flutter_test.dart';
import 'package:studyspot/data/repositories/campus_location_repository.dart';
import 'package:studyspot/ui/create_group/view_models/create_group_view_model.dart';
import 'package:studyspot/utils/app_exception.dart';
import 'package:studyspot/utils/result.dart';

import '../../fakes/fakes.dart';

void main() {
  final now = DateTime(2026, 12, 5, 12, 30);
  const campus = CampusLocationRepository();
  const form = (classCode: 'csci 567', title: 'Final review', details: '');

  late FakeStudyGroupRepository groups;
  late FakeLocationRepository location;
  late FakeUserProfileRepository profile;
  late FakeMapsRepository maps;
  late CreateGroupViewModel vm;

  setUp(() {
    groups = FakeStudyGroupRepository();
    location = FakeLocationRepository(
        FakeLocationRepository.at(39.72801, -121.84500, time: now));
    profile = FakeUserProfileRepository();
    maps = FakeMapsRepository();
    vm = CreateGroupViewModel(
      groups: groups,
      campus: campus,
      location: location,
      profile: profile,
      maps: maps,
      clock: () => now,
    );
  });

  test('defaults the start time to the next full hour', () {
    expect(vm.startTime, DateTime(2026, 12, 5, 13));
  });

  test('shows the student’s classes as quick picks', () async {
    profile.classes.add(['CSCI 567', 'MATH 217']);
    await settle();
    expect(vm.myClasses, ['CSCI 567', 'MATH 217']);
  });

  test('will not save without a meeting spot', () async {
    await vm.save.execute(form);
    expect(vm.save.error, isTrue);
    expect(groups.created, isEmpty);
  });

  test('will not save a start time in the past', () async {
    vm.selectSpot(campus.all.first);
    vm.setTime(9, 0);
    await vm.save.execute(form);
    expect(vm.save.error, isTrue);
    expect(groups.created, isEmpty);
  });

  test('saves a valid group and completes with its id', () async {
    final spot = campus.byId('bmu')!;
    vm.selectSpot(spot);
    await vm.save.execute(form);

    expect((vm.save.result as Ok<String>).value, 'group-1');
    expect(groups.created.single.spot, spot);
    expect(groups.created.single.startTime, DateTime(2026, 12, 5, 13));
  });

  test('passes repository errors through for the screen to show', () async {
    groups.nextCreateResult = const Result.failure(AppException('Offline'));
    vm.selectSpot(campus.all.first);
    await vm.save.execute(form);
    expect((vm.save.result as Failure<String>).error.userMessage, 'Offline');
  });

  test('closest spot picks the BMU when standing next to it', () async {
    await vm.useClosestSpot.execute();
    expect(vm.selectedSpot?.id, 'bmu');
    expect(vm.spotHint, contains('Bell Memorial Union'));
  });

  test('closest spot refuses to guess far from campus', () async {
    location.next = FakeLocationRepository.at(38.5816, -121.4944, time: now);
    await vm.useClosestSpot.execute();
    expect(vm.useClosestSpot.error, isTrue);
    expect(vm.selectedSpot, isNull);
  });

  test('opens the selected spot in Google Maps', () async {
    vm.selectSpot(campus.byId('holt'));
    await vm.viewSpotOnMap.execute();
    expect(maps.opened, ['place']);
  });
}
