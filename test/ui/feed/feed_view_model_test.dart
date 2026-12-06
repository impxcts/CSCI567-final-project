import 'package:flutter_test/flutter_test.dart';
import 'package:studyspot/domain/models/geo_coordinate.dart';
import 'package:studyspot/ui/feed/view_models/feed_view_model.dart';
import 'package:studyspot/utils/app_exception.dart';
import 'package:studyspot/utils/result.dart';

import '../../fakes/fakes.dart';

void main() {
  final start = DateTime(2026, 12, 5, 16);

  late FakeStudyGroupRepository groups;
  late FakeUserProfileRepository profile;
  late FakeLocationRepository location;
  late FeedViewModel vm;

  setUp(() {
    groups = FakeStudyGroupRepository();
    profile = FakeUserProfileRepository();
    location = FakeLocationRepository(FakeLocationRepository.at(
        39.731040, -121.845382,
        time: start)); // Holt Hall
    vm = FeedViewModel(
      auth: FakeAuthRepository(),
      groups: groups,
      profile: profile,
      location: location,
    );
  });

  test('is loading until the first groups arrive', () async {
    expect(vm.loading, isTrue);
    groups.upcoming.add([sampleGroup(start: start)]);
    await settle();
    expect(vm.loading, isFalse);
    expect(vm.visibleGroups, hasLength(1));
  });

  test('"My classes" shows only the student’s classes', () async {
    groups.upcoming.add([
      sampleGroup(id: 'a', classCode: 'CSCI 567', start: start),
      sampleGroup(id: 'b', classCode: 'MATH 217', start: start),
    ]);
    profile.classes.add(['MATH 217']);
    await settle();

    vm.setOnlyMyClasses(true);
    expect(vm.visibleGroups.map((g) => g.id), ['b']);
  });

  test('"My classes" with no classes asks the student to add some', () async {
    groups.upcoming.add([sampleGroup(start: start)]);
    profile.classes.add([]);
    await settle();

    vm.setOnlyMyClasses(true);
    expect(vm.needsClasses, isTrue);
  });

  test('"Nearest" sorts by distance from the student', () async {
    final far = sampleGroup(id: 'far', start: start); // at the BMU
    final near = sampleGroup(id: 'near', start: start).copyWith(
      location: const GeoCoordinate(39.731040, -121.845382), // Holt Hall
    );
    groups.upcoming.add([far, near]);
    await settle();

    await vm.sortByDistance.execute();
    expect(vm.sort, FeedSort.nearest);
    expect(vm.visibleGroups.map((g) => g.id), ['near', 'far']);
    expect(vm.distanceTo(near), lessThan(5));
  });

  test('a location problem keeps "Soonest" and reports why', () async {
    location.next = const Result.failure(AppException('Location is off'));
    await vm.sortByDistance.execute();
    expect(vm.sort, FeedSort.soonest);
    expect(vm.sortByDistance.error, isTrue);
  });

  test('a database error is shown instead of spinning forever', () async {
    groups.upcoming.addError(const AppException('Can’t reach the database.'));
    await settle();
    expect(vm.loading, isFalse);
    expect(vm.error?.userMessage, 'Can’t reach the database.');
  });
}
