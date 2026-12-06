import 'package:flutter/foundation.dart' show immutable;

import 'geo_coordinate.dart';

/// One GPS reading, without any geolocator types leaking out.
@immutable
class LocatedPosition {
  const LocatedPosition({
    required this.coordinate,
    required this.accuracyMeters,
    required this.timestamp,
  });

  final GeoCoordinate coordinate;

  /// The GPS's own estimate of how far off it might be.
  final double accuracyMeters;

  /// When the reading was taken.
  final DateTime timestamp;
}
