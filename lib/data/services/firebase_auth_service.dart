import 'package:firebase_auth/firebase_auth.dart';

/// Raw Firebase Authentication access. No messages, no app rules: the
/// repository decides what the rest of the app sees.
class FirebaseAuthService {
  FirebaseAuthService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  /// Fires on sign in, sign out and profile changes (like display name).
  Stream<User?> userChanges() => _auth.userChanges();

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  /// Creates the account (which also signs it in) and returns the new user.
  Future<User> createAccount(String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    return credential.user!;
  }

  Future<void> updateDisplayName(User user, String name) =>
      user.updateDisplayName(name);

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<void> signOut() => _auth.signOut();
}
