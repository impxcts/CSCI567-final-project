import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../domain/models/app_user.dart';
import '../../utils/result.dart';
import '../firebase_errors.dart';
import '../services/firebase_auth_service.dart';
import '../services/firestore_profile_service.dart';

/// Accounts for the whole app.
///
/// It's a [ChangeNotifier] so the router can listen to it: when someone signs
/// in or out, go_router re-checks its redirect (this replaces AuthGate).
/// Abstract so tests can use a fake without Firebase.
abstract class AuthRepository extends ChangeNotifier {
  AppUser? get currentUser;
  bool get isSignedIn => currentUser != null;

  Future<Result<void>> signIn(
      {required String email, required String password});

  /// Creates the account, sets the display name and writes the profile.
  Future<Result<void>> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<Result<void>> sendPasswordReset(String email);
  Future<Result<void>> signOut();
}

class FirebaseAuthRepository extends AuthRepository {
  FirebaseAuthRepository({
    required FirebaseAuthService auth,
    required FirestoreProfileService profiles,
  })  : _auth = auth,
        _profiles = profiles {
    _subscription = _auth.userChanges().listen((_) => notifyListeners());
  }

  final FirebaseAuthService _auth;
  final FirestoreProfileService _profiles;
  late final StreamSubscription<User?> _subscription;

  @override
  AppUser? get currentUser {
    final user = _auth.currentUser;
    if (user == null) return null;
    final name = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : (user.email ?? 'A student');
    return AppUser(id: user.uid, displayName: name);
  }

  @override
  Future<Result<void>> signIn({
    required String email,
    required String password,
  }) =>
      guard(() => _auth.signIn(email.trim(), password));

  @override
  Future<Result<void>> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      guard(() async {
        final user = await _auth.createAccount(email.trim(), password);
        await _auth.updateDisplayName(user, name.trim());
        await _profiles.createProfile(
          userId: user.uid,
          displayName: name.trim(),
          email: email.trim(),
        );
      });

  @override
  Future<Result<void>> sendPasswordReset(String email) =>
      guard(() => _auth.sendPasswordReset(email.trim()));

  @override
  Future<Result<void>> signOut() => guard(_auth.signOut);

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
