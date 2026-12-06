import 'package:flutter/foundation.dart' show immutable;

import 'geo_coordinate.dart';

/// A study spot on the Chico State campus.
///
/// It now has a stable [id], so it could later live in a Firestore
/// `campus_locations` collection without changing anything that uses it.
@immutable
class CampusLocation {
  const CampusLocation({
    required this.id,
    required this.name,
    required this.coordinate,
  });

  final String id;
  final String name;
  final GeoCoordinate coordinate;

  @override
  bool operator ==(Object other) => other is CampusLocation && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
