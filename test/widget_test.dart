// Tests for the form checks, distance math and check-in rules.
// None of these need Firebase, so `flutter test` runs them anywhere.
import 'package:flutter_test/flutter_test.dart';
import 'package:studyspot/data/campus_locations.dart';
import 'package:studyspot/models/study_group.dart';
import 'package:studyspot/utils/geo.dart';
import 'package:studyspot/utils/maps.dart';
import 'package:studyspot/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('rejects empty and malformed emails', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('jesse'), isNotNull);
      expect(Validators.email('jesse@school'), isNotNull);
    });

    test('accepts a normal email', () {
      expect(Validators.email('jesse@csuchico.edu'), isNull);
      expect(Validators.email('  jesse@csuchico.edu  '), isNull);
    });
  });

  group('Validators.password', () {
    test('requires at least 6 characters', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });
  });

  group('Validators.name', () {
    test('rejects blank names', () {
      expect(Validators.name('   '), isNotNull);
      expect(Validators.name('Jesse'), isNull);
    });
  });

  group('Study group form', () {
    test('class code is required and has a length limit', () {
      expect(Validators.classCode(''), isNotNull);
      expect(Validators.classCode('CSCI 567'), isNull);
      expect(Validators.classCode('X' * 21), isNotNull);
    });

    test('title is required and has a length limit', () {
      expect(Validators.groupTitle('  '), isNotNull);
      expect(Validators.groupTitle('Midterm review'), isNull);
      expect(Validators.groupTitle('X' * 81), isNotNull);
    });

    test('details are optional but limited', () {
      expect(Validators.groupDetails(''), isNull);
      expect(Validators.groupDetails('X' * 301), isNotNull);
    });

    test('start time cannot be in the past', () {
      final now = DateTime(2026, 12, 3, 16, 0);
      expect(Validators.startTime(now.add(const Duration(hours: 1)), now: now), isNull);
      expect(Validators.startTime(now.subtract(const Duration(minutes: 2)), now: now), isNull);
      expect(Validators.startTime(now.subtract(const Duration(hours: 1)), now: now), isNotNull);
    });

    test('class codes are normalized', () {
      expect(StudyGroup.normalizeClassCode('  csci   567 '), 'CSCI 567');
    });
  });

  group('Distance', () {
    test('is zero for the same point', () {
      expect(distanceMeters(39.728, -121.846, 39.728, -121.846), closeTo(0, 0.001));
    });

    test('matches a known distance (Meriam Library to the BMU, about 113 m)', () {
      final meters = distanceMeters(39.728066, -121.846302, 39.728004, -121.844983);
      expect(meters, closeTo(113, 3));
    });

    test('one degree of latitude is about 111 km', () {
      expect(distanceMeters(39, -121, 40, -121), closeTo(111195, 200));
    });

    test('is formatted in feet when close and miles when far', () {
      expect(formatDistance(30), '100 ft');
      expect(formatDistance(1609.344), '1.0 mi');
    });
  });

  group('Check-in window', () {
    final start = DateTime(2026, 12, 3, 16, 0);

    test('is closed well before the start', () {
      expect(CheckInRules.windowProblem(start, now: start.subtract(const Duration(minutes: 30))), isNotNull);
    });

    test('opens 15 minutes before and stays open 3 hours after', () {
      expect(CheckInRules.windowProblem(start, now: start.subtract(const Duration(minutes: 10))), isNull);
      expect(CheckInRules.windowProblem(start, now: start.add(const Duration(hours: 2))), isNull);
    });

    test('is closed more than 3 hours after the start', () {
      expect(CheckInRules.windowProblem(start, now: start.add(const Duration(hours: 4))), isNotNull);
    });
  });

  group('Campus locations', () {
    test('names are unique', () {
      final names = campusLocations.map((spot) => spot.name).toSet();
      expect(names.length, campusLocations.length);
    });

    test('every spot is on the Chico State campus', () {
      for (final spot in campusLocations) {
        expect(spot.latitude, inInclusiveRange(39.724, 39.735), reason: spot.name);
        expect(spot.longitude, inInclusiveRange(-121.852, -121.840), reason: spot.name);
      }
    });

    test('nearest spot is found from a nearby point', () {
      // A few meters from the BMU.
      final nearest = nearestCampusLocation(39.72801, -121.84500);
      expect(nearest.spot.name, 'Bell Memorial Union (BMU)');
      expect(nearest.meters, lessThan(10));
    });
  });

  group('Google Maps links', () {
    test('place link pins the exact coordinates', () {
      final uri = GoogleMapsLinks.place(39.728066, -121.846302);
      expect(uri.host, 'www.google.com');
      expect(uri.path, '/maps/search/');
      expect(uri.queryParameters['api'], '1');
      expect(uri.queryParameters['query'], '39.728066,-121.846302');
    });

    test('directions link walks to the coordinates', () {
      final uri = GoogleMapsLinks.walkingDirections(39.728004, -121.844983);
      expect(uri.path, '/maps/dir/');
      expect(uri.queryParameters['destination'], '39.728004,-121.844983');
      expect(uri.queryParameters['travelmode'], 'walking');
    });
  });
}
