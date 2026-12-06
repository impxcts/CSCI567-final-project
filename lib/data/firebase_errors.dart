import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../utils/app_exception.dart';
import '../utils/result.dart';

/// The one place Firebase error codes become student-friendly messages.
AppException toAppException(Object error) {
  if (error is AppException) return error;

  if (error is FirebaseAuthException) {
    final message = switch (error.code) {
      'invalid-email' => 'That email address doesn’t look right.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' || 'wrong-password' || 'invalid-credential' =>
        'Incorrect email or password.',
      'email-already-in-use' => 'An account with that email already exists.',
      'weak-password' =>
        'Please choose a stronger password (at least 6 characters).',
      'too-many-requests' =>
        'Too many attempts. Please wait a moment and try again.',
      'network-request-failed' =>
        'No internet connection. Check your network and try again.',
      _ => 'Something went wrong signing in. Please try again.',
    };
    return AppException(message, cause: error);
  }

  if (error is FirebaseException) {
    final message = switch (error.code) {
      'permission-denied' => 'The database said no. If the app was just '
          'updated, publish the latest firestore.rules.',
      'unavailable' =>
        'Can’t reach the database. Check your internet connection.',
      'not-found' => 'That item doesn’t exist anymore.',
      _ => 'Something went wrong. Please try again.',
    };
    return AppException(message, cause: error);
  }

  return AppException('Something went wrong. Please try again.', cause: error);
}

/// Runs [action] and wraps the outcome: Ok with its value, or Failure with
/// a friendly message. Keeps every repository method to one line of logic.
Future<Result<T>> guard<T>(Future<T> Function() action) async {
  try {
    return Result.ok(await action());
  } catch (e) {
    return Result.failure(toAppException(e));
  }
}

extension FriendlyStreamErrors<T> on Stream<T> {
  /// Converts any Firebase error in a live stream into an [AppException].
  Stream<T> withFriendlyErrors() => transform(
        StreamTransformer<T, T>.fromHandlers(
          handleError: (error, stackTrace, sink) =>
              sink.addError(toAppException(error), stackTrace),
        ),
      );
}
