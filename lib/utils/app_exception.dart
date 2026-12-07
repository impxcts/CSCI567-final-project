/// One error type for the whole app, always carrying a message that's safe
/// to show a student. The data layer converts Firebase, GPS and other errors
/// into this, so screens never deal with raw exception types.
class AppException implements Exception {
  const AppException(this.userMessage, {this.cause});

  /// Plain-language text for a snackbar or error panel.
  final String userMessage;

  /// The original error, for logging and debugging.
  final Object? cause;

  static const signedOut =
      AppException('Your session expired. Please log in again.');

  static const schoolEmailOnly = AppException(
      'StudySpot is only for Chico State. Use your @csuchico.edu email.');

  static const usernameTaken =
      AppException('That username is taken. Try another one.');

  @override
  String toString() => userMessage;
}
