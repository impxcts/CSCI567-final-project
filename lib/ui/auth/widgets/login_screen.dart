import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../routing/routes.dart';
import '../../../utils/validators.dart';
import '../../core/command_feedback.dart';
import '../../core/widgets/loading_button.dart';
import '../view_models/login_view_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with CommandFeedback<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final vm = context.read<LoginViewModel>();
    watchCommand(vm.login); // errors only; success is handled by the router
    watchCommand(vm.resetPassword,
        successMessage: 'Password reset email sent.');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit(LoginViewModel vm) {
    if (!_formKey.currentState!.validate()) return;
    vm.login.execute(
        (email: _emailController.text, password: _passwordController.text));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: ListenableBuilder(
                  listenable: Listenable.merge([vm.login, vm.resetPassword]),
                  builder: (context, _) {
                    final busy = vm.login.running || vm.resetPassword.running;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(Icons.groups_rounded,
                            size: 64, color: theme.colorScheme.primary),
                        const SizedBox(height: 12),
                        Text(
                          'StudySpot',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Find study groups happening on campus right now.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 32),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Chico State email',
                            hintText: 'you@csuchico.edu',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: Validators.email,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: vm.hidePassword,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(vm),
                          decoration: InputDecoration(
                            labelText: 'Password',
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
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: busy
                                ? null
                                : () => vm.resetPassword
                                    .execute(_emailController.text),
                            child: const Text('Forgot password?'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        LoadingButton(
                          label: 'Log in',
                          icon: Icons.login,
                          loading: vm.login.running,
                          onPressed: busy ? null : () => _submit(vm),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Don’t have an account?'),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => context.push(Routes.signUp),
                              child: const Text('Sign up'),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
