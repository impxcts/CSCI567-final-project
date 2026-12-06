import 'package:material_ui/material_ui.dart';

import '../../core/widgets/detail_row.dart';
import '../../core/widgets/loading_button.dart';
import '../view_models/group_details_view_model.dart';
import 'action_panel.dart';

/// What the organizer sees: check in, end the session, answer requests.
class OrganizerPanel extends StatelessWidget {
  const OrganizerPanel({
    super.key,
    required this.vm,
    required this.onCheckIn,
    required this.onEndSession,
  });

  final GroupDetailsViewModel vm;
  final VoidCallback onCheckIn;
  final VoidCallback onEndSession;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final group = vm.group!;
    final windowProblem = vm.checkInWindowProblem;

    final Widget checkInPanel;
    if (group.isEnded) {
      checkInPanel = const ActionPanel(
          icon: Icons.event_busy, text: 'This session has ended.');
    } else if (group.isCheckedIn) {
      checkInPanel = ActionPanel(
        icon: Icons.verified_outlined,
        text: 'You’re checked in. Students can see your photo.',
        button: LoadingButton(
          label: 'End session',
          icon: Icons.stop_circle_outlined,
          outlined: true,
          loading: vm.endSession.running,
          onPressed: vm.busy ? null : onEndSession,
        ),
      );
    } else {
      checkInPanel = ActionPanel(
        icon: Icons.photo_camera_outlined,
        text: windowProblem ??
            'When your group is together at ${group.locationName}, check in '
                'with a photo so others know it’s really happening.',
        button: LoadingButton(
          label: 'Check in',
          icon: Icons.photo_camera,
          onPressed: (vm.busy || windowProblem != null) ? null : onCheckIn,
        ),
      );
    }

    final pending = vm.pendingRequests;
    final members = vm.members;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Check-in', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        checkInPanel,
        const SizedBox(height: 24),
        Text('Join requests', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (pending.isEmpty)
          Text('No new requests.',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
        for (final request in pending)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(request.userName),
              subtitle: const Text('Wants to join'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Decline ${request.userName}',
                    icon: const Icon(Icons.close),
                    onPressed: vm.busy
                        ? null
                        : () => vm.decline.execute(request.userId),
                  ),
                  IconButton.filled(
                    tooltip: 'Accept ${request.userName}',
                    icon: const Icon(Icons.check),
                    onPressed: vm.busy
                        ? null
                        : () => vm.accept.execute(request.userId),
                  ),
                ],
              ),
            ),
          ),
        if (members.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Members', style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          for (final member in members)
            DetailRow(icon: Icons.person_outline, text: member.userName),
        ],
      ],
    );
  }
}
