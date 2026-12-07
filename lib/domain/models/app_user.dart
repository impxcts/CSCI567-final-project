import 'package:flutter/foundation.dart' show immutable;

/// The signed-in student, as the app sees them.
///
/// [username] is the only name other people ever see. Emails and real
/// names are never shown or copied into shared data.
@immutable
class AppUser {
  const AppUser({required this.id, required this.username});

  /// Firebase's ID for the account, shown on the Account page.
  final String id;

  /// Unique, lowercase, picked at sign-up (e.g. "jesse_o").
  final String username;

  @override
  bool operator ==(Object other) =>
      other is AppUser && other.id == id && other.username == username;

  @override
  int get hashCode => Object.hash(id, username);
}
