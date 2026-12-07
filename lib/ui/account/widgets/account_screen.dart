import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/command_feedback.dart';
import '../view_models/account_view_model.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen>
    with CommandFeedback<AccountScreen> {
  @override
  void initState() {
    super.initState();
    watchCommand(context.read<AccountViewModel>().signOut);
  }

  Future<void> _copyId(String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (mounted) context.showMessage('Account ID copied.');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<AccountViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.alternate_email),
                        title: Text(vm.username,
                            style: theme.textTheme.titleMedium),
                        subtitle:
                            const Text('Username. This is what others see.'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.email_outlined),
                        title: Text(vm.email),
                        subtitle: const Text('Email. Only you can see this.'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.badge_outlined),
                        title: SelectableText(
                          vm.accountId,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(fontFamily: 'monospace'),
                        ),
                        subtitle: const Text('Account ID. Include this if you '
                            'ever need help with your account.'),
                        trailing: IconButton(
                          tooltip: 'Copy account ID',
                          icon: const Icon(Icons.copy),
                          onPressed: () => _copyId(vm.accountId),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: vm.signOut.execute,
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
