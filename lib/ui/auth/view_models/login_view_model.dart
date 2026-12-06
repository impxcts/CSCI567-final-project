import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../utils/app_exception.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/validators.dart';

typedef LoginForm = ({String email, String password});

class LoginViewModel extends ChangeNotifier {
  LoginViewModel({required AuthRepository auth}) : _auth = auth {
    login = Command1<void, LoginForm>(_login);
    resetPassword = Command1<void, String>(_resetPassword);
  }

  final AuthRepository _auth;

  /// On success the router notices the sign-in and opens the feed by itself.
  late final Command1<void, LoginForm> login;
  late final Command1<void, String> resetPassword;

  bool _hidePassword = true;
  bool get hidePassword => _hidePassword;

  void togglePasswordVisibility() {
    _hidePassword = !_hidePassword;
    notifyListeners();
  }

  Future<Result<void>> _login(LoginForm form) =>
      _auth.signIn(email: form.email, password: form.password);

  Future<Result<void>> _resetPassword(String email) async {
    if (Validators.email(email) != null) {
      return const Result.failure(AppException(
          'Type your email above first, then tap “Forgot password?”'));
    }
    return _auth.sendPasswordReset(email);
  }

  @override
  void dispose() {
    login.dispose();
    resetPassword.dispose();
    super.dispose();
  }
}
