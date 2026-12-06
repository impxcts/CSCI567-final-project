import 'app_exception.dart';

/// The outcome of an operation that can fail, returned instead of throwing.
///
/// Repositories return a [Result] so view models handle success and failure
/// explicitly with a `switch`, and errors never escape as surprise exceptions.
///
/// ```dart
/// switch (await repository.create(draft)) {
///   case Ok(:final value): ...      // success
///   case Failure(:final error): ... // show error.userMessage
/// }
/// ```
sealed class Result<T> {
  const Result();

  const factory Result.ok(T value) = Ok<T>._;
  const factory Result.failure(AppException error) = Failure<T>._;
}

final class Ok<T> extends Result<T> {
  const Ok._(this.value);
  final T value;

  @override
  String toString() => 'Result<$T>.ok($value)';
}

final class Failure<T> extends Result<T> {
  const Failure._(this.error);
  final AppException error;

  @override
  String toString() => 'Result<$T>.failure($error)';
}
