import 'package:flutter_test/flutter_test.dart';
import 'package:studyspot/domain/check_in_policy.dart';

void main() {
  final start = DateTime(2026, 12, 5, 16);

  group('Check-in window', () {
    test('closed 30 minutes early', () {
      expect(
          CheckInPolicy.windowProblem(start,
              now: start.subtract(const Duration(minutes: 30))),
          isNotNull);
    });

    test('open 10 minutes early and 2 hours late', () {
      expect(
          CheckInPolicy.windowProblem(start,
              now: start.subtract(const Duration(minutes: 10))),
          isNull);
      expect(
          CheckInPolicy.windowProblem(start,
              now: start.add(const Duration(hours: 2))),
          isNull);
    });

    test('closed 4 hours late', () {
      expect(
          CheckInPolicy.windowProblem(start,
              now: start.add(const Duration(hours: 4))),
          isNotNull);
    });
  });

  group('GPS reading', () {
    String? check({
      double distance = 40,
      double accuracy = 15,
      Duration age = const Duration(seconds: 10),
    }) =>
        CheckInPolicy.readingProblem(
          distanceMeters: distance,
          accuracyMeters: accuracy,
          readingTime: start.subtract(age),
          now: start,
        );

    test('a close, accurate, fresh reading is fine', () {
      expect(check(), isNull);
    });

    test('too far away', () {
      expect(check(distance: 300), contains('away'));
    });

    test('too inaccurate', () {
      expect(check(accuracy: 1500), contains('accurate'));
    });

    test('too old', () {
      expect(check(age: const Duration(minutes: 5)), contains('out of date'));
    });
  });
}
