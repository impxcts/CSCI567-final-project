import 'package:flutter_test/flutter_test.dart';
import 'package:studyspot/domain/models/study_group.dart';
import 'package:studyspot/utils/command.dart';
import 'package:studyspot/utils/geo.dart';
import 'package:studyspot/utils/result.dart';
import 'package:studyspot/utils/validators.dart';

void main() {
  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('jesse@school'), isNotNull);
      expect(Validators.email('  jesse@csuchico.edu  '), isNull);
    });

    test('only Chico State emails are accepted', () {
      expect(
          Validators.email('jesse@gmail.com'), 'Use your @csuchico.edu email');
      expect(Validators.email('jesse@notcsuchico.edu'), isNotNull);
      expect(Validators.email('jesse@csuchico.edu.example.com'), isNotNull);
      expect(Validators.email('Jesse@CSUChico.edu'), isNull);
      expect(Validators.isSchoolEmail(' jesse@csuchico.edu '), isTrue);
      expect(Validators.isSchoolEmail(null), isFalse);
    });

    test('password needs at least 6 characters', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('usernames: 3 to 20 letters, numbers or _, starting with a letter',
        () {
      expect(Validators.username(''), isNotNull);
      expect(Validators.username('jo'), isNotNull);
      expect(Validators.username('a' * 21), isNotNull);
      expect(Validators.username('1jesse'), isNotNull);
      expect(Validators.username('jesse.o'), isNotNull);
      expect(Validators.username('jesse o'), isNotNull);
      expect(Validators.username('admin'), isNotNull, reason: 'reserved');
      expect(Validators.username('jesse_o'), isNull);
      expect(Validators.username('  @Jesse_O '), isNull);
    });

    test('usernames are stored lowercase without @ or spaces', () {
      expect(Validators.normalizeUsername('  @Jesse_O '), 'jesse_o');
    });

    test('post fields have limits that match firestore.rules', () {
      expect(Validators.classCode(''), isNotNull);
      expect(Validators.classCode('X' * 21), isNotNull);
      expect(Validators.groupTitle('X' * 81), isNotNull);
      expect(Validators.groupDetails('X' * 301), isNotNull);
      expect(Validators.groupDetails(''), isNull);
    });

    test('start time cannot be in the past', () {
      final now = DateTime(2026, 12, 5, 16);
      expect(Validators.startTime(now.add(const Duration(hours: 1)), now: now),
          isNull);
      expect(
          Validators.startTime(now.subtract(const Duration(hours: 1)),
              now: now),
          isNotNull);
    });
  });

  test('class codes are normalized', () {
    expect(StudyGroup.normalizeClassCode('  csci   567 '), 'CSCI 567');
  });

  group('Distance', () {
    test('Meriam Library to the BMU is about 113 m', () {
      expect(distanceMeters(39.728066, -121.846302, 39.728004, -121.844983),
          closeTo(113, 3));
    });

    test('one degree of latitude is about 111 km', () {
      expect(distanceMeters(39, -121, 40, -121), closeTo(111195, 200));
    });

    test('formats in feet when close and miles when far', () {
      expect(formatDistance(30), '100 ft');
      expect(formatDistance(1609.344), '1.0 mi');
    });
  });

  group('Command', () {
    test('tracks running, then the result', () async {
      final command = Command0<int>(() async => const Result.ok(42));
      final future = command.execute();
      expect(command.running, isTrue);
      await future;
      expect(command.running, isFalse);
      expect(command.completed, isTrue);
      expect((command.result as Ok<int>).value, 42);
    });

    test('ignores a second tap while running', () async {
      var calls = 0;
      final command = Command0<void>(() async {
        calls++;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return const Result.ok(null);
      });
      final first = command.execute();
      await command.execute();
      await first;
      expect(calls, 1);
    });

    test('clearResult resets it', () async {
      final command = Command0<int>(() async => const Result.ok(1));
      await command.execute();
      command.clearResult();
      expect(command.result, isNull);
    });
  });
}
