import '../../domain/models/geo_coordinate.dart';
import '../../domain/models/located_position.dart';
import '../../utils/app_exception.dart';
import '../../utils/result.dart';
import '../services/location_service.dart';

/// The device's location, as the app sees it.
abstract class LocationRepository {
  Future<Result<LocatedPosition>> currentPosition();
}

class DeviceLocationRepository implements LocationRepository {
  DeviceLocationRepository({required LocationService service})
      : _service = service;

  final LocationService _service;

  @override
  Future<Result<LocatedPosition>> currentPosition() async {
    try {
      final position = await _service.currentPosition();
      return Result.ok(LocatedPosition(
        coordinate: GeoCoordinate(position.latitude, position.longitude),
        accuracyMeters: position.accuracy,
        timestamp: position.timestamp,
      ));
    } on LocationException catch (e) {
      return Result.failure(AppException(e.message, cause: e));
    } catch (e) {
      return Result.failure(AppException(
          'Couldn’t get your location. Please try again.',
          cause: e));
    }
  }
}
