import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../domain/models/app_user.dart';
import '../../utils/app_exception.dart';
import '../../utils/result.dart';
import '../../utils/validators.dart';
import '../firebase_errors.dart';
import '../services/firebase_auth_service.dart';
import '../services/firestore_profile_service.dart';

/// Where the current account is. The router sends people to the right
/// screen for each one.
enum AccountStatus {
  /// No one is signed in.
  signedOut,

  /// Signed in, still loading the profile (or still finishing sign-up).
  loading,

  /// Signed in, but the account has no username yet. Accounts made before
  /// usernames existed land here once.
  needsUsername,

  /// Signed in with a username. The whole app is open.
  ready,
}

/// Accounts for the whole app.
///
/// It's a [ChangeNotifier] so the router can listen to it: when someone signs
/// in or out, or picks a username, go_router re-checks its redirect.
/// Abstract so tests can use a fake without Firebase.
abstract class AuthRepository extends ChangeNotifier {
  AccountStatus get status;

  /// The signed-in student, once they have a username. Null otherwise.
  AppUser? get currentUser;
  bool get isSignedIn => currentUser != null;

  /// Firebase's ID for the signed-in account, even before it has a username.
  String? get accountId;

  /// The signed-in account's email. Only for that person's own Account page;
  /// it is never saved to Firestore or shown to anyone else.
  String? get email;

  Future<Result<void>> signIn(
      {required String email, required String password});

  /// Checks the username is free, creates the account, then reserves the
  /// username and creates the profile.
  Future<Result<void>> signUp({
    required String username,
    required String email,
    required String password,
  });

  /// For a signed-in account that has no username yet.
  Future<Result<void>> chooseUsername(String username);

  Future<Result<void>> sendPasswordReset(String email);
  Future<Result<void>> signOut();
}

class FirebaseAuthRepository extends AuthRepository {
  FirebaseAuthRepository({
    required FirebaseAuthService auth,
    required FirestoreProfileService profiles,
  })  : _auth = auth,
        _profiles = profiles {
    _authSubscription = _auth.userChanges().listen(_onUserChanged);
  }

  final FirebaseAuthService _auth;
  final FirestoreProfileService _profiles;
  late final StreamSubscription<User?> _authSubscription;

  // The signed-in account's profile, watched live.
  String? _watchedUid;
  StreamSubscription<Object?>? _profileSubscription;
  bool _profileLoaded = false;
  String? _username;

  // True while sign-up is between "account created" and "username saved",
  // so the app doesn't briefly ask for a username mid sign-up.
  bool _signingUp = false;

  void _onUserChanged(User? signedInUser) {
    // An account with another email (made before this rule, or outside the
    // app) is signed straight back out. The rules would refuse its data anyway.
    final User? user;
    if (signedInUser != null && !Validators.isSchoolEmail(signedInUser.email)) {
      unawaited(_auth.signOut());
      user = null;
    } else {
      user = signedInUser;
    }

    if (user?.uid != _watchedUid) {
      _profileSubscription?.cancel();
      _profileSubscription = null;
      _watchedUid = user?.uid;
      _profileLoaded = false;
      _username = null;
      if (user != null) {
        _profileSubscription = _profiles.watchProfile(user.uid).listen(
          (doc) {
            final name = doc.data()?['username'];
            _username = name is String && name.isNotEmpty ? name : null;
            _profileLoaded = true;
            notifyListeners();
          },
          // Can't read the profile: let them pick a username, which will show
          // the real error if something is wrong.
          onError: (Object _) {
            _profileLoaded = true;
            notifyListeners();
          },
        );
      }
    }
    notifyListeners();
  }

  @override
  AccountStatus get status {
    final user = _auth.currentUser;
    if (user == null || !Validators.isSchoolEmail(user.email)) {
      return AccountStatus.signedOut;
    }
    if (_signingUp || !_profileLoaded) return AccountStatus.loading;
    if (_username == null) return AccountStatus.needsUsername;
    return AccountStatus.ready;
  }

  @override
  AppUser? get currentUser {
    final user = _auth.currentUser;
    final username = _username;
    if (user == null || username == null || status != AccountStatus.ready) {
      return null;
    }
    return AppUser(id: user.uid, username: username);
  }

  @override
  String? get accountId => _auth.currentUser?.uid;

  @override
  String? get email => _auth.currentUser?.email;

  @override
  Future<Result<void>> signIn({
    required String email,
    required String password,
  }) =>
      guard(() async {
        if (!Validators.isSchoolEmail(email)) {
          throw AppException.schoolEmailOnly;
        }
        await _auth.signIn(email.trim(), password);
      });

  @override
  Future<Result<void>> signUp({
    required String username,
    required String email,
    required String password,
  }) =>
      guard(() async {
        // Checked before anything else, so no account is ever created for
        // another email.
        if (!Validators.isSchoolEmail(email)) {
          throw AppException.schoolEmailOnly;
        }
        final name = Validators.normalizeUsername(username);
        // Check first, so no account gets created for a taken username.
        if (await _profiles.usernameExists(name)) {
          throw AppException.usernameTaken;
        }
        _signingUp = true;
        notifyListeners();
        try {
          final user = await _auth.createAccount(email.trim(), password);
          try {
            await _profiles.claimUsername(
                userId: user.uid, username: name, newProfile: true);
          } catch (_) {
            // Someone took the name in the last second. The account exists
            // anyway, so the app will ask for a different username next.
          }
        } finally {
          _signingUp = false;
          notifyListeners();
        }
      });

  @override
  Future<Result<void>> chooseUsername(String username) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const Result.failure(AppException.signedOut);
    return guard(() async {
      final name = Validators.normalizeUsername(username);
      if (await _profiles.usernameExists(name)) {
        throw AppException.usernameTaken;
      }
      await _profiles.claimUsername(userId: uid, username: name);
    });
  }

  @override
  Future<Result<void>> sendPasswordReset(String email) => guard(() async {
        if (!Validators.isSchoolEmail(email)) {
          throw AppException.schoolEmailOnly;
        }
        await _auth.sendPasswordReset(email.trim());
      });

  @override
  Future<Result<void>> signOut() => guard(_auth.signOut);

  @override
  void dispose() {
    _authSubscription.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }
}
