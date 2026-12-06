import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../routing/routes.dart';
import '../../core/command_feedback.dart';
import '../../core/formatters.dart';
import '../../core/widgets/centered_message.dart';
import '../../core/widgets/detail_row.dart';
import '../view_models/group_details_view_model.dart';
import 'check_in_photo.dart';
import 'join_panel.dart';
import 'organizer_panel.dart';
import 'status_banner.dart';

class GroupDetailsScreen extends StatefulWidget {
  const GroupDetailsScreen({super.key});

  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen>
    with CommandFeedback<GroupDetailsScreen> {
  @override
  void initState() {
    super.initState();
    final vm = context.read<GroupDetailsViewModel>();
    watchCommand(vm.requestToJoin, successMessage: 'Request sent!');
    watchCommand(vm.cancelRequest, successMessage: 'Request canceled.');
    watchCommand(vm.leave, successMessage: 'You left the group.');
    watchCommand(vm.accept, successMessage: 'Request accepted.');
    watchCommand(vm.decline, successMessage: 'Request declined.');
    watchCommand(vm.endSession, successMessage: 'Session ended.');
    watchCommand(vm.delete, onSuccess: (_) => context.pop());
    watchCommand(vm.openInMaps);
    watchCommand(vm.openDirections);
  }

  Future<bool> _confirm(String title, String body, String yes) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(yes),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _delete(GroupDetailsViewModel vm) async {
    final ok = await _confirm('Delete this group?',
        '“${vm.group!.title}” will be removed for everyone.', 'Delete');
    if (ok) await vm.delete.execute();
  }

  Future<void> _endSession(GroupDetailsViewModel vm) async {
    final ok = await _confirm('End this session?',
        'The group will show as ended in the feed.', 'End session');
    if (ok) await vm.endSession.execute();
  }

  Future<void> _leave(GroupDetailsViewModel vm) async {
    final ok = await _confirm('Leave this group?',
        'You can send a new request later if you change your mind.', 'Leave');
    if (ok) await vm.leave.execute();
  }

  Future<void> _checkIn(GroupDetailsViewModel vm) async {
    final checkedIn = await context.push<bool>(Routes.checkIn(vm.groupId));
    if (checkedIn == true && mounted) {
      context.showMessage('Checked in! Your group shows as meeting now.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GroupDetailsViewModel>();

    if (vm.loading || vm.delete.running) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (vm.error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: CenteredMessage(
            icon: Icons.error_outline, message: vm.error!.userMessage),
      );
    }
    final group = vm.group;
    if (group == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const CenteredMessage(
            icon: Icons.delete_outline, message: 'This group was deleted.'),
      );
    }

    final theme = Theme.of(context);
    final going = group.memberIds.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(group.classCode),
        actions: [
          if (vm.isHost)
            PopupMenuButton<String>(
              tooltip: 'More options',
              onSelected: (choice) {
                if (choice == 'end') _endSession(vm);
                if (choice == 'delete') _delete(vm);
              },
              itemBuilder: (_) => [
                if (group.isCheckedIn)
                  const PopupMenuItem(value: 'end', child: Text('End session')),
                const PopupMenuItem(
                    value: 'delete', child: Text('Delete group')),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            vm.requestToJoin,
            vm.cancelRequest,
            vm.leave,
            vm.accept,
            vm.decline,
            vm.endSession,
          ]),
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(group.title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 12),
              StatusBanner(status: group.status),
              const SizedBox(height: 12),
              DetailRow(icon: Icons.place_outlined, text: group.locationName),
              if (group.location != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 4, 0, 4),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: vm.openInMaps.execute,
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Open in Google Maps'),
                      ),
                      OutlinedButton.icon(
                        onPressed: vm.openDirections.execute,
                        icon: const Icon(Icons.directions_walk),
                        label: const Text('Directions'),
                      ),
                    ],
                  ),
                ),
              DetailRow(
                  icon: Icons.schedule,
                  text: formatWhen(context, group.startTime)),
              DetailRow(
                icon: Icons.person_outline,
                text: vm.isHost
                    ? 'You’re hosting'
                    : 'Hosted by ${group.organizerName}',
              ),
              DetailRow(
                icon: Icons.people_outline,
                text: '$going ${going == 1 ? 'person' : 'people'} going',
              ),
              if (group.details.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(group.details, style: theme.textTheme.bodyLarge),
              ],
              if (group.checkInId != null) ...[
                const SizedBox(height: 20),
                CheckInPhoto(checkIn: vm.checkIn),
              ],
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 12),
              if (vm.isHost)
                OrganizerPanel(
                  vm: vm,
                  onCheckIn: () => _checkIn(vm),
                  onEndSession: () => _endSession(vm),
                )
              else
                JoinPanel(vm: vm, onLeave: () => _leave(vm)),
            ],
          ),
        ),
      ),
    );
  }
}
