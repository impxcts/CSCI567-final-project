import '../../domain/models/campus_location.dart';
import '../../domain/models/geo_coordinate.dart';

/// The list of Chico State study spots.
///
/// A static list today. Because screens only see this repository, the list
/// could move to a Firestore `campus_locations` collection later without
/// changing any view model.
class CampusLocationRepository {
  const CampusLocationRepository();

  List<CampusLocation> get all => _spots;

  CampusLocation? byId(String id) {
    for (final spot in _spots) {
      if (spot.id == id) return spot;
    }
    return null;
  }

  /// The spot closest to [here], with its distance in meters.
  ({CampusLocation spot, double meters}) nearest(GeoCoordinate here) {
    var best = _spots.first;
    var bestMeters = here.distanceTo(best.coordinate);
    for (final spot in _spots.skip(1)) {
      final meters = here.distanceTo(spot.coordinate);
      if (meters < bestMeters) {
        best = spot;
        bestMeters = meters;
      }
    }
    return (spot: best, meters: bestMeters);
  }

  // Sources are documented in the project log, section 9.
  static const _library = GeoCoordinate(39.728066, -121.846302);

  static const _spots = <CampusLocation>[
    CampusLocation(
        id: 'library-1',
        name: 'Meriam Library, 1st floor',
        coordinate: _library),
    CampusLocation(
        id: 'library-2',
        name: 'Meriam Library, 2nd floor',
        coordinate: _library),
    CampusLocation(
        id: 'library-3',
        name: 'Meriam Library, 3rd floor',
        coordinate: _library),
    CampusLocation(
        id: 'library-4',
        name: 'Meriam Library, 4th floor',
        coordinate: _library),
    CampusLocation(
        id: 'bmu',
        name: 'Bell Memorial Union (BMU)',
        coordinate: GeoCoordinate(39.728004, -121.844983)),
    CampusLocation(
        id: 'ssc',
        name: 'Student Services Center (Student Learning Center)',
        coordinate: GeoCoordinate(39.727178, -121.845970)),
    CampusLocation(
        id: 'ocnl',
        name: "O'Connell Technology Center (OCNL)",
        coordinate: GeoCoordinate(39.727683, -121.847750)),
    CampusLocation(
        id: 'science',
        name: 'Science Building',
        coordinate: GeoCoordinate(39.728486, -121.847484)),
    CampusLocation(
        id: 'arts',
        name: 'Arts and Humanities Building',
        coordinate: GeoCoordinate(39.729063, -121.843134)),
    CampusLocation(
        id: 'holt',
        name: 'Holt Hall',
        coordinate: GeoCoordinate(39.731040, -121.845382)),
    CampusLocation(
        id: 'selvesters',
        name: "Selvester's Cafe-by-the-Creek",
        coordinate: GeoCoordinate(39.730980, -121.843278)),
  ];
}
