import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../utils/validators.dart';
import '../../core/command_feedback.dart';
import '../../core/widgets/loading_button.dart';
import '../view_models/sign_up_view_model.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen>
    with CommandFeedback<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Errors only; on success the router opens the feed.
    watchCommand(context.read<SignUpViewModel>().signUp);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _confirmPassword(String? value) {
    if ((value ?? '').isEmpty) return 'Confirm your password';
    if (value != _passwordController.text) return 'Passwords don’t match';
    return null;
  }

  void _submit(SignUpViewModel vm) {
    if (!_formKey.currentState!.validate()) return;
    vm.signUp.execute((
      username: _usernameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SignUpViewModel>();
    const gap = SizedBox(height: 16);

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: ListenableBuilder(
                  listenable: vm.signUp,
                  builder: (context, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                          'Join StudySpot to find and post study groups.'),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _usernameController,
                        autocorrect: false,
                        enableSuggestions: false,
                        autofillHints: const [AutofillHints.newUsername],
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          helperText: 'The only name others see. '
                              'Letters, numbers and _',
                          prefixIcon: Icon(Icons.alternate_email),
                          border: OutlineInputBorder(),
                        ),
                        validator: Validators.username,
                      ),
                      gap,
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Chico State email',
                          hintText: 'you@csuchico.edu',
                          helperText: 'Must end in @csuchico.edu. For logging '
                              'in only, never shown to anyone.',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: Validators.email,
                      ),
                      gap,
                      TextFormField(
                        controller: _passwordController,
                        obscureText: vm.hidePassword,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText: 'At least 6 characters',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            tooltip: vm.hidePassword
                                ? 'Show password'
                                : 'Hide password',
                            icon: Icon(vm.hidePassword
                                ? Icons.visibility
                                : Icons.visibility_off),
                            onPressed: vm.togglePasswordVisibility,
                          ),
                        ),
                        validator: Validators.password,
                      ),
                      gap,
                      TextFormField(
                        controller: _confirmController,
                        obscureText: vm.hidePassword,
                        onFieldSubmitted: (_) => _submit(vm),
                        decoration: const InputDecoration(
                          labelText: 'Confirm password',
                          prefixIcon: Icon(Icons.lock_outline),
                          border: OutlineInputBorder(),
                        ),
                        validator: _confirmPassword,
                      ),
                      const SizedBox(height: 24),
                      LoadingButton(
                        label: 'Sign up',
                        icon: Icons.person_add_alt_1,
                        loading: vm.signUp.running,
                        onPressed: () => _submit(vm),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
