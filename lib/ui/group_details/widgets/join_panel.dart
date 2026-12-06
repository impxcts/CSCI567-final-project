import 'package:material_ui/material_ui.dart';

import '../../core/widgets/loading_button.dart';
import '../view_models/group_details_view_model.dart';
import 'action_panel.dart';

/// What a student (not the organizer) sees: request, wait, or you're in.
class JoinPanel extends StatelessWidget {
  const JoinPanel({super.key, required this.vm, required this.onLeave});

  final GroupDetailsViewModel vm;

  /// Asks for confirmation first, so it lives in the screen.
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final group = vm.group!;
    final request = vm.myRequest;

    if (vm.isMember) {
      return ActionPanel(
        icon: Icons.check_circle_outline,
        text: 'You’re in! See you at ${group.locationName}.',
        button: LoadingButton(
          label: 'Leave group',
          icon: Icons.logout,
          outlined: true,
          loading: vm.leave.running,
          onPressed: vm.busy ? null : onLeave,
        ),
      );
    }
    if (request?.isPending ?? false) {
      return ActionPanel(
        icon: Icons.hourglass_top,
        text: 'Request sent. Waiting for ${group.organizerName} to respond.',
        button: LoadingButton(
          label: 'Cancel request',
          icon: Icons.close,
          outlined: true,
          loading: vm.cancelRequest.running,
          onPressed: vm.busy ? null : vm.cancelRequest.execute,
        ),
      );
    }
    if (request?.isDeclined ?? false) {
      return const ActionPanel(
        icon: Icons.block,
        text: 'The organizer declined your request.',
      );
    }
    if (group.isEnded) {
      return const ActionPanel(
        icon: Icons.event_busy,
        text: 'This session has ended.',
      );
    }
    return ActionPanel(
      icon: Icons.group_add_outlined,
      text:
          'Want to study with this group? The organizer will see your request.',
      button: LoadingButton(
        label: 'Request to join',
        icon: Icons.send,
        loading: vm.requestToJoin.running,
        onPressed: vm.busy ? null : vm.requestToJoin.execute,
      ),
    );
  }
}
