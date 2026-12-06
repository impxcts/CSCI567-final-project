import '../../domain/models/geo_coordinate.dart';
import '../../utils/app_exception.dart';
import '../../utils/result.dart';
import '../services/maps_launcher_service.dart';

/// Google Maps through its public links. No API key or billing needed.
abstract class MapsRepository {
  Future<Result<void>> openPlace(GeoCoordinate spot);
  Future<Result<void>> openWalkingDirections(GeoCoordinate spot);
}

class GoogleMapsRepository implements MapsRepository {
  GoogleMapsRepository({required MapsLauncherService launcher})
      : _launcher = launcher;

  final MapsLauncherService _launcher;

  /// A pin at the exact coordinates.
  static Uri placeLink(GeoCoordinate spot) => Uri.https(
        'www.google.com',
        '/maps/search/',
        {'api': '1', 'query': '${spot.latitude},${spot.longitude}'},
      );

  /// Walking directions from wherever the student is.
  static Uri walkingDirectionsLink(GeoCoordinate spot) => Uri.https(
        'www.google.com',
        '/maps/dir/',
        {
          'api': '1',
          'destination': '${spot.latitude},${spot.longitude}',
          'travelmode': 'walking',
        },
      );

  @override
  Future<Result<void>> openPlace(GeoCoordinate spot) => _open(placeLink(spot));

  @override
  Future<Result<void>> openWalkingDirections(GeoCoordinate spot) =>
      _open(walkingDirectionsLink(spot));

  Future<Result<void>> _open(Uri uri) async {
    const failure = AppException('Couldn’t open Google Maps.');
    try {
      final opened = await _launcher.open(uri);
      return opened ? const Result.ok(null) : const Result.failure(failure);
    } catch (e) {
      return Result.failure(AppException(failure.userMessage, cause: e));
    }
  }
}
