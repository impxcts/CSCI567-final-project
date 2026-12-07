import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../utils/command.dart';

/// The signed-in student's own account details.
class AccountViewModel extends ChangeNotifier {
  AccountViewModel({required AuthRepository auth}) : _auth = auth {
    signOut = Command0<void>(_auth.signOut);
  }

  final AuthRepository _auth;

  late final Command0<void> signOut;

  String get username => _auth.currentUser?.username ?? '';

  /// Only shown here, to the account's owner.
  String get email => _auth.email ?? '';

  /// Firebase's permanent ID for the account. Handy for support requests
  /// or reporting a problem, since usernames are what people see.
  String get accountId => _auth.accountId ?? '';

  @override
  void dispose() {
    signOut.dispose();
    super.dispose();
  }
}
