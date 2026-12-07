import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../utils/validators.dart';
import '../../core/command_feedback.dart';
import '../../core/widgets/loading_button.dart';
import '../view_models/choose_username_view_model.dart';

class ChooseUsernameScreen extends StatefulWidget {
  const ChooseUsernameScreen({super.key});

  @override
  State<ChooseUsernameScreen> createState() => _ChooseUsernameScreenState();
}

class _ChooseUsernameScreenState extends State<ChooseUsernameScreen>
    with CommandFeedback<ChooseUsernameScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    final vm = context.read<ChooseUsernameViewModel>();
    // Errors only; on success the router opens the feed.
    watchCommand(vm.save);
    watchCommand(vm.signOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(ChooseUsernameViewModel vm) {
    if (!_formKey.currentState!.validate()) return;
    vm.save.execute(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ChooseUsernameViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick a username'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: vm.signOut.execute,
            child: const Text('Sign out'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: ListenableBuilder(
                  listenable: vm.save,
                  builder: (context, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'StudySpot now uses usernames, so your email and real '
                        'name are never shown to anyone. Pick one to keep '
                        'going. You can’t change it later.',
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _controller,
                        autofocus: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        onFieldSubmitted: (_) => _submit(vm),
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          helperText: 'Letters, numbers and _',
                          prefixIcon: Icon(Icons.alternate_email),
                          border: OutlineInputBorder(),
                        ),
                        validator: Validators.username,
                      ),
                      const SizedBox(height: 24),
                      LoadingButton(
                        label: 'Continue',
                        icon: Icons.arrow_forward,
                        loading: vm.save.running,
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
