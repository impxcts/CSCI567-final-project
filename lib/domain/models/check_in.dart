import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable;

/// Proof that the organizer was at the spot.
///
/// For privacy, this stores how far the organizer was from the posted spot
/// and how accurate the GPS was, but not their exact coordinates.
@immutable
class CheckIn {
  const CheckIn({
    required this.id,
    required this.photo,
    required this.distanceMeters,
    required this.accuracyMeters,
    this.createdAt,
  });

  final String id;

  /// JPEG bytes, or null if the stored photo couldn't be read.
  final Uint8List? photo;
  final double distanceMeters;
  final double accuracyMeters;
  final DateTime? createdAt;

  @override
  bool operator ==(Object other) =>
      other is CheckIn &&
      other.id == id &&
      other.distanceMeters == distanceMeters &&
      other.accuracyMeters == accuracyMeters &&
      other.createdAt == createdAt;

  @override
  int get hashCode =>
      Object.hash(id, distanceMeters, accuracyMeters, createdAt);
}
