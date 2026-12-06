import 'package:flutter/foundation.dart' show immutable;

import '../../utils/geo.dart';

/// A latitude/longitude pair.
///
/// The domain uses its own type instead of Firestore's `GeoPoint`, so models,
/// view models and tests don't depend on Firebase. The repository converts
/// between the two.
@immutable
class GeoCoordinate {
  const GeoCoordinate(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  double distanceTo(GeoCoordinate other) =>
      distanceMeters(latitude, longitude, other.latitude, other.longitude);

  @override
  bool operator ==(Object other) =>
      other is GeoCoordinate &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'GeoCoordinate($latitude, $longitude)';
}
