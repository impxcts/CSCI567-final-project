import '../utils/geo.dart';

/// Every rule a check-in must pass, in one place.
///
/// The view models use these to explain what's wrong before the student
/// taps "Check in", the repository checks them again before saving, and
/// firestore.rules repeats the numbers on the server. If you change a number
/// here, change it in firestore.rules too.
abstract final class CheckInPolicy {
  /// How close the organizer has to be to the posted spot. GPS can drift
  /// 20 to 50 m indoors and buildings are big, so this leaves room for that.
  static const radiusMeters = 150.0;

  /// Readings less certain than this are rejected. Phones are usually within
  /// 5 to 50 m; a laptop guessing from its internet connection can be off by
  /// a kilometer, which would make the distance meaningless.
  static const maxAccuracyMeters = 200.0;

  /// Readings older than this are rejected, so an old location can't be
  /// reused after walking away.
  static const maxReadingAge = Duration(minutes: 2);

  /// Check-ins open a little before the start time...
  static const opensBefore = Duration(minutes: 15);

  /// ...and close a while after it.
  static const closesAfter = Duration(hours: 3);

  /// Photos are stored in Firestore, whose documents max out at 1 MiB.
  static const maxPhotoBytes = 600 * 1024;

  /// Null if a check-in is allowed at [now], otherwise the reason it isn't.
  static String? windowProblem(DateTime start, {required DateTime now}) {
    if (now.isBefore(start.subtract(opensBefore))) {
      return 'Check-in opens 15 minutes before the start time.';
    }
    if (now.isAfter(start.add(closesAfter))) {
      return 'Check-in closed 3 hours after the start time.';
    }
    return null;
  }

  /// Null if a GPS reading is good enough to check in with, otherwise a
  /// plain explanation of what to do.
  static String? readingProblem({
    required double distanceMeters,
    required double accuracyMeters,
    required DateTime readingTime,
    required DateTime now,
  }) {
    if (accuracyMeters > maxAccuracyMeters) {
      return 'Your GPS is only accurate to about ${formatDistance(accuracyMeters)}. '
          'Step near a window or outside and check again.';
    }
    if (now.difference(readingTime) > maxReadingAge) {
      return 'That location reading is out of date. Check your location again.';
    }
    if (distanceMeters > radiusMeters) {
      return 'You’re about ${formatDistance(distanceMeters)} away. '
          'Get within ${formatDistance(radiusMeters)} of the spot.';
    }
    return null;
  }
}
