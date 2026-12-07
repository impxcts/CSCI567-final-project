import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

typedef SignUpForm = ({String username, String email, String password});

class SignUpViewModel extends ChangeNotifier {
  SignUpViewModel({required AuthRepository auth}) : _auth = auth {
    signUp = Command1<void, SignUpForm>(_signUp);
  }

  final AuthRepository _auth;

  /// On success the router notices the new sign-in and opens the feed.
  late final Command1<void, SignUpForm> signUp;

  bool _hidePassword = true;
  bool get hidePassword => _hidePassword;

  void togglePasswordVisibility() {
    _hidePassword = !_hidePassword;
    notifyListeners();
  }

  Future<Result<void>> _signUp(SignUpForm form) => _auth.signUp(
      username: form.username, email: form.email, password: form.password);

  @override
  void dispose() {
    signUp.dispose();
    super.dispose();
  }
}
