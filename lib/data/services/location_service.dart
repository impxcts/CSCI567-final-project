import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';

/// Why we couldn't get a location.
enum LocationProblem { serviceOff, denied, deniedForever, timedOut, unknown }

class LocationException implements Exception {
  const LocationException(this.problem);

  final LocationProblem problem;

  /// Whether sending the person to their settings could fix it.
  bool get canOpenSettings =>
      !kIsWeb &&
      (problem == LocationProblem.deniedForever ||
          problem == LocationProblem.serviceOff);

  String get message {
    switch (problem) {
      case LocationProblem.serviceOff:
        return 'Location is turned off on this device. Turn it on and try again.';
      case LocationProblem.denied:
        return 'StudySpot needs location access for this. Allow it when asked.';
      case LocationProblem.deniedForever:
        return kIsWeb
            ? 'Location is blocked for this site. Click the icon at the left of '
                'the address bar to allow it, then try again.'
            : 'Location access is turned off for StudySpot. Turn it on in Settings.';
      case LocationProblem.timedOut:
        return 'Couldn’t get your location in time. Try again, ideally near a window or outside.';
      case LocationProblem.unknown:
        return 'Couldn’t get your location. Please try again.';
    }
  }

  @override
  String toString() => message;
}

/// Asks for permission when needed and reads the device's location.
class LocationService {
  /// Returns the current position, or throws a [LocationException]
  /// that explains what went wrong in plain words.
  Future<Position> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(LocationProblem.serviceOff);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(LocationProblem.denied);
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(LocationProblem.deniedForever);
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 20),
        ),
      );
    } on TimeoutException {
      throw const LocationException(LocationProblem.timedOut);
    } on LocationServiceDisabledException {
      throw const LocationException(LocationProblem.serviceOff);
    } on PermissionDeniedException {
      throw const LocationException(LocationProblem.denied);
    } catch (_) {
      throw const LocationException(LocationProblem.unknown);
    }
  }

  /// Opens the right settings page for [problem] (phones only).
  Future<void> openSettingsFor(LocationProblem problem) async {
    if (kIsWeb) return;
    if (problem == LocationProblem.serviceOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}
