import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../utils/validators.dart';
import '../../core/command_feedback.dart';
import '../../core/widgets/loading_button.dart';
import '../view_models/my_classes_view_model.dart';

class MyClassesScreen extends StatefulWidget {
  const MyClassesScreen({super.key});

  @override
  State<MyClassesScreen> createState() => _MyClassesScreenState();
}

class _MyClassesScreenState extends State<MyClassesScreen>
    with CommandFeedback<MyClassesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    final vm = context.read<MyClassesViewModel>();
    watchCommand(vm.add, onSuccess: (_) => _controller.clear());
    watchCommand(vm.remove);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add(MyClassesViewModel vm) {
    if (!_formKey.currentState!.validate()) return;
    vm.add.execute(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MyClassesViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('My classes')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Add the classes you’re taking. Turn on the “My classes” filter '
              'in the feed to see only groups for these.',
            ),
            const SizedBox(height: 16),
            Form(
              key: _formKey,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _controller,
                      textCapitalization: TextCapitalization.characters,
                      onFieldSubmitted: (_) => _add(vm),
                      decoration: const InputDecoration(
                        labelText: 'Class',
                        hintText: 'e.g. CSCI 567',
                        border: OutlineInputBorder(),
                      ),
                      validator: Validators.classCode,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: ListenableBuilder(
                      listenable: vm.add,
                      builder: (context, _) => LoadingButton(
                        label: 'Add',
                        icon: Icons.add,
                        loading: vm.add.running,
                        onPressed: () => _add(vm),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (vm.loading)
              const Center(child: CircularProgressIndicator())
            else if (vm.classes.isEmpty)
              Text('No classes yet.',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant))
            else
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final code in vm.classes)
                      ListTile(
                        leading: const Icon(Icons.class_outlined),
                        title: Text(code),
                        trailing: IconButton(
                          tooltip: 'Remove $code',
                          icon: const Icon(Icons.close),
                          onPressed: () => vm.remove.execute(code),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
