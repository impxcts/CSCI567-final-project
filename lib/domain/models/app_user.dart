import 'package:flutter/foundation.dart' show immutable;

/// The signed-in student, as the app sees them.
@immutable
class AppUser {
  const AppUser({required this.id, required this.displayName});

  final String id;
  final String displayName;

  @override
  bool operator ==(Object other) =>
      other is AppUser && other.id == id && other.displayName == displayName;

  @override
  int get hashCode => Object.hash(id, displayName);
}
