import 'package:flutter_test/flutter_test.dart';
import 'package:studyspot/data/repositories/campus_location_repository.dart';
import 'package:studyspot/data/repositories/maps_repository.dart';
import 'package:studyspot/domain/models/geo_coordinate.dart';

void main() {
  const campus = CampusLocationRepository();

  group('Campus locations', () {
    test('ids and names are unique', () {
      expect(campus.all.map((s) => s.id).toSet().length, campus.all.length);
      expect(campus.all.map((s) => s.name).toSet().length, campus.all.length);
    });

    test('every spot is on the Chico State campus', () {
      for (final spot in campus.all) {
        expect(spot.coordinate.latitude, inInclusiveRange(39.724, 39.735),
            reason: spot.name);
        expect(spot.coordinate.longitude, inInclusiveRange(-121.852, -121.840),
            reason: spot.name);
      }
    });

    test('finds the nearest spot', () {
      final nearest = campus.nearest(const GeoCoordinate(39.72801, -121.84500));
      expect(nearest.spot.id, 'bmu');
      expect(nearest.meters, lessThan(10));
    });
  });

  group('Google Maps links', () {
    const spot = GeoCoordinate(39.728066, -121.846302);

    test('place link pins the coordinates', () {
      final uri = GoogleMapsRepository.placeLink(spot);
      expect(uri.host, 'www.google.com');
      expect(uri.queryParameters['query'], '39.728066,-121.846302');
    });

    test('directions link walks there', () {
      final uri = GoogleMapsRepository.walkingDirectionsLink(spot);
      expect(uri.queryParameters['destination'], '39.728066,-121.846302');
      expect(uri.queryParameters['travelmode'], 'walking');
    });
  });
}
