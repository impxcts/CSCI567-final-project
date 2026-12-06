import 'package:flutter_test/flutter_test.dart';
import 'package:studyspot/ui/auth/view_models/login_view_model.dart';
import 'package:studyspot/ui/auth/view_models/sign_up_view_model.dart';
import 'package:studyspot/utils/app_exception.dart';
import 'package:studyspot/utils/result.dart';

import '../../fakes/fakes.dart';

void main() {
  late FakeAuthRepository auth;

  setUp(() => auth = FakeAuthRepository(null));

  test('login passes the email and password to the repository', () async {
    final vm = LoginViewModel(auth: auth);
    await vm.login.execute((email: 'jesse@csuchico.edu', password: 'secret1'));
    expect(auth.calls, ['signIn:jesse@csuchico.edu']);
    expect(vm.login.completed, isTrue);
  });

  test('wrong password shows the repository’s message', () async {
    auth.nextResult =
        const Result.failure(AppException('Incorrect email or password.'));
    final vm = LoginViewModel(auth: auth);
    await vm.login.execute((email: 'jesse@csuchico.edu', password: 'nope123'));
    expect((vm.login.result as Failure<void>).error.userMessage,
        'Incorrect email or password.');
  });

  test('password reset needs an email typed first', () async {
    final vm = LoginViewModel(auth: auth);
    await vm.resetPassword.execute('');
    expect(vm.resetPassword.error, isTrue);
    expect(auth.calls, isEmpty);

    await vm.resetPassword.execute('jesse@csuchico.edu');
    expect(auth.calls, ['reset:jesse@csuchico.edu']);
  });

  test('show/hide password toggles', () {
    final vm = LoginViewModel(auth: auth);
    expect(vm.hidePassword, isTrue);
    vm.togglePasswordVisibility();
    expect(vm.hidePassword, isFalse);
  });

  test('sign up passes the form to the repository', () async {
    final vm = SignUpViewModel(auth: auth);
    await vm.signUp.execute(
        (name: 'Jesse', email: 'jesse@csuchico.edu', password: 'secret1'));
    expect(auth.calls, ['signUp:Jesse']);
  });
}
