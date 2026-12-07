import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../utils/command.dart';

/// For accounts made before usernames existed: pick one to continue.
class ChooseUsernameViewModel extends ChangeNotifier {
  ChooseUsernameViewModel({required AuthRepository auth}) : _auth = auth {
    save = Command1<void, String>(_auth.chooseUsername);
    signOut = Command0<void>(_auth.signOut);
  }

  final AuthRepository _auth;

  /// On success the router notices the username and opens the feed.
  late final Command1<void, String> save;
  late final Command0<void> signOut;

  @override
  void dispose() {
    save.dispose();
    signOut.dispose();
    super.dispose();
  }
}
