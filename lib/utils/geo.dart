import 'dart:math' as math;

/// Straight-line distance between two coordinates in meters (haversine).
double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const earthRadius = 6371000.0;
  double rad(double degrees) => degrees * math.pi / 180;

  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * earthRadius * math.asin(math.min(1.0, math.sqrt(a)));
}

/// Friendly distance for US students: feet when close, miles otherwise.
String formatDistance(double meters) {
  final feet = meters * 3.28084;
  if (feet < 1000) {
    final rounded = (feet / 10).round() * 10;
    return '${rounded < 10 ? 10 : rounded} ft';
  }
  return '${(meters / 1609.344).toStringAsFixed(1)} mi';
}
