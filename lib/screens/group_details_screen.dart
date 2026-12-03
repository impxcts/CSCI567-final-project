import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/check_in.dart';
import '../models/join_request.dart';
import '../models/study_group.dart';
import '../services/study_group_service.dart';
import '../utils/geo.dart';
import '../utils/maps.dart';
import 'check_in_screen.dart';
import 'home_screen.dart' show formatWhen;

/// Everything about one group, live: details, the check-in photo, joining
/// (for students) and managing requests and check-ins (for the organizer).
class GroupDetailsScreen extends StatefulWidget {
  const GroupDetailsScreen({
    super.key,
    required this.groupId,
    required this.user,
  });

  final String groupId;
  final User user;

  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen> {
  final _service = StudyGroupService();

  late final Stream<StudyGroup?> _group = _service.group(widget.groupId);
  late final Stream<JoinRequest?> _myRequest =
      _service.myRequest(widget.groupId, widget.user.uid);

  // Created only when needed, and only once.
  Stream<List<JoinRequest>>? _requests;
  Stream<CheckIn?>? _checkIn;
  String? _checkInStreamId;

  bool _busy = false;
  bool _deleting = false;

  String get _uid => widget.user.uid;

  Stream<List<JoinRequest>> get _requestStream =>
      _requests ??= _service.requestsFor(widget.groupId);

  Stream<CheckIn?> _checkInStream(String checkInId) {
    if (_checkInStreamId != checkInId || _checkIn == null) {
      _checkInStreamId = checkInId;
      _checkIn = _service.watchCheckIn(widget.groupId, checkInId);
    }
    return _checkIn!;
  }

  /// Runs a database action with a spinner and a friendly error message.
  Future<void> _run(Future<void> Function() action, {String? done}) async {
    setState(() => _busy = true);
    try {
      await action();
      if (done != null) _showMessage(done);
    } catch (e) {
      _showMessage(friendlyFirestoreError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openMap(Uri uri) async {
    final opened = await GoogleMapsLinks.open(uri);
    if (!opened) _showMessage('Couldn’t open Google Maps.');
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

  Future<void> _delete(StudyGroup group) async {
    final ok = await _confirm('Delete this group?',
        '“${group.title}” will be removed for everyone.', 'Delete');
    if (!ok) return;
    setState(() => _deleting = true);
    try {
      await _service.deleteGroup(group.id);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _deleting = false);
      _showMessage(friendlyFirestoreError(e));
    }
  }

  Future<void> _endSession(StudyGroup group) async {
    final ok = await _confirm('End this session?',
        'The group will show as ended in the feed.', 'End session');
    if (!ok) return;
    await _run(() => _service.endSession(group.id), done: 'Session ended.');
  }

  Future<void> _leave(StudyGroup group) async {
    final ok = await _confirm('Leave this group?',
        'You can send a new request later if you change your mind.', 'Leave');
    if (!ok) return;
    await _run(() => _service.leaveGroup(group.id, _uid),
        done: 'You left the group.');
  }

  Future<void> _openCheckIn(StudyGroup group) async {
    final checkedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CheckInScreen(group: group, user: widget.user),
      ),
    );
    if (checkedIn == true) _showMessage('Checked in! Your group shows as meeting now.');
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<StudyGroup?>(
      stream: _group,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _SimplePage(
            child: Text(friendlyFirestoreError(snapshot.error!),
                textAlign: TextAlign.center),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting ||
            _deleting) {
          return const _SimplePage(child: CircularProgressIndicator());
        }
        final group = snapshot.data;
        if (group == null) {
          return const _SimplePage(
            child: Text('This group was deleted.', textAlign: TextAlign.center),
          );
        }
        return _buildGroup(context, group);
      },
    );
  }

  Widget _buildGroup(BuildContext context, StudyGroup group) {
    final theme = Theme.of(context);
    final isHost = group.isHostedBy(_uid);
    final going = group.memberIds.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(group.classCode),
        actions: [
          if (isHost)
            PopupMenuButton<String>(
              tooltip: 'More options',
              onSelected: (choice) {
                if (choice == 'end') _endSession(group);
                if (choice == 'delete') _delete(group);
              },
              itemBuilder: (_) => [
                if (group.isCheckedIn)
                  const PopupMenuItem(value: 'end', child: Text('End session')),
                const PopupMenuItem(value: 'delete', child: Text('Delete group')),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text(group.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 12),
            _StatusBanner(group: group),
            const SizedBox(height: 12),
            _DetailRow(icon: Icons.place_outlined, text: group.locationName),
            if (group.location != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 4, 0, 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _openMap(GoogleMapsLinks.place(
                          group.location!.latitude, group.location!.longitude)),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Open in Google Maps'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openMap(GoogleMapsLinks.walkingDirections(
                          group.location!.latitude, group.location!.longitude)),
                      icon: const Icon(Icons.directions_walk),
                      label: const Text('Directions'),
                    ),
                  ],
                ),
              ),
            _DetailRow(
                icon: Icons.schedule, text: formatWhen(context, group.startTime)),
            _DetailRow(
              icon: Icons.person_outline,
              text: isHost ? 'You’re hosting' : 'Hosted by ${group.organizerName}',
            ),
            _DetailRow(
              icon: Icons.people_outline,
              text: '$going ${going == 1 ? 'person' : 'people'} going',
            ),
            if (group.details.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(group.details, style: theme.textTheme.bodyLarge),
            ],
            if (group.checkInId != null) ...[
              const SizedBox(height: 20),
              _CheckInCard(stream: _checkInStream(group.checkInId!)),
            ],
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 12),
            if (isHost) ..._hostSection(context, group) else _joinSection(group),
          ],
        ),
      ),
    );
  }

  // ---- Students ----

  Widget _joinSection(StudyGroup group) {
    return StreamBuilder<JoinRequest?>(
      stream: _myRequest,
      builder: (context, snapshot) {
        final request = snapshot.data;
        final isMember = group.hasMember(_uid) ||
            request?.status == JoinStatus.accepted;

        if (isMember) {
          return _ActionPanel(
            icon: Icons.check_circle_outline,
            text: 'You’re in! See you at ${group.locationName}.',
            button: OutlinedButton(
              onPressed: _busy ? null : () => _leave(group),
              child: const Text('Leave group'),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (request?.status == JoinStatus.pending) {
          return _ActionPanel(
            icon: Icons.hourglass_top,
            text: 'Request sent. Waiting for ${group.organizerName} to respond.',
            button: TextButton(
              onPressed: _busy
                  ? null
                  : () => _run(() => _service.cancelRequest(group.id, _uid),
                      done: 'Request canceled.'),
              child: const Text('Cancel request'),
            ),
          );
        }
        if (request?.status == JoinStatus.declined) {
          return const _ActionPanel(
            icon: Icons.block,
            text: 'The organizer declined your request.',
          );
        }
        if (group.isEnded) {
          return const _ActionPanel(
            icon: Icons.event_busy,
            text: 'This session has ended.',
          );
        }
        return _ActionPanel(
          icon: Icons.group_add_outlined,
          text: 'Want to study with this group? The organizer will see your request.',
          button: FilledButton.icon(
            onPressed: _busy
                ? null
                : () => _run(() => _service.requestToJoin(group.id, widget.user),
                    done: 'Request sent!'),
            icon: const Icon(Icons.send),
            label: const Text('Request to join'),
          ),
        );
      },
    );
  }

  // ---- Organizer ----

  List<Widget> _hostSection(BuildContext context, StudyGroup group) {
    final theme = Theme.of(context);
    final windowProblem = CheckInRules.windowProblem(group.startTime);

    return [
      Text('Check-in', style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      if (group.isEnded)
        const _ActionPanel(icon: Icons.event_busy, text: 'This session has ended.')
      else if (group.isCheckedIn)
        _ActionPanel(
          icon: Icons.verified_outlined,
          text: 'You’re checked in. Students can see your photo.',
          button: OutlinedButton(
            onPressed: _busy ? null : () => _endSession(group),
            child: const Text('End session'),
          ),
        )
      else
        _ActionPanel(
          icon: Icons.photo_camera_outlined,
          text: windowProblem ??
              'When your group is together at ${group.locationName}, check in '
                  'with a photo so others know it’s really happening.',
          button: FilledButton.icon(
            onPressed: (_busy || windowProblem != null)
                ? null
                : () => _openCheckIn(group),
            icon: const Icon(Icons.photo_camera),
            label: const Text('Check in'),
          ),
        ),
      const SizedBox(height: 24),
      Text('Join requests', style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      StreamBuilder<List<JoinRequest>>(
        stream: _requestStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Text(friendlyFirestoreError(snapshot.error!));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.data!;
          final pending =
              all.where((r) => r.status == JoinStatus.pending).toList();
          final accepted =
              all.where((r) => r.status == JoinStatus.accepted).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (pending.isEmpty)
                Text(
                  'No new requests.',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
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
                          tooltip: 'Decline',
                          icon: const Icon(Icons.close),
                          onPressed: _busy
                              ? null
                              : () => _run(
                                  () => _service.declineRequest(
                                      group.id, request.userId),
                                  done: 'Request declined.'),
                        ),
                        IconButton.filled(
                          tooltip: 'Accept',
                          icon: const Icon(Icons.check),
                          onPressed: _busy
                              ? null
                              : () => _run(
                                  () => _service.acceptRequest(
                                      group.id, request.userId),
                                  done: '${request.userName} is in!'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (accepted.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Members', style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                for (final member in accepted)
                  _DetailRow(icon: Icons.person_outline, text: member.userName),
              ],
            ],
          );
        },
      ),
    ];
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.group});

  final StudyGroup group;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (IconData icon, String text, Color background, Color foreground) =
        switch (group.status) {
      GroupStatus.active => (
          Icons.verified,
          'Meeting now. The organizer checked in from the spot.',
          colors.primaryContainer,
          colors.onPrimaryContainer,
        ),
      GroupStatus.ended => (
          Icons.event_busy,
          'This session has ended.',
          colors.surfaceContainerHighest,
          colors.onSurfaceVariant,
        ),
      GroupStatus.scheduled => (
          Icons.event_available,
          'Scheduled. Not checked in yet.',
          colors.surfaceContainerHighest,
          colors.onSurfaceVariant,
        ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: foreground),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(color: foreground))),
        ],
      ),
    );
  }
}

class _CheckInCard extends StatelessWidget {
  const _CheckInCard({required this.stream});

  final Stream<CheckIn?> stream;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<CheckIn?>(
      stream: stream,
      builder: (context, snapshot) {
        final checkIn = snapshot.data;
        if (checkIn == null) {
          return const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final bytes = checkIn.photoBytes;
        final when = checkIn.createdAt == null
            ? ''
            : 'Checked in at ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(checkIn.createdAt!))} · ';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: bytes == null
                  ? Container(
                      height: 200,
                      color: theme.colorScheme.surfaceContainerHighest,
                      alignment: Alignment.center,
                      child: const Text('Photo unavailable'),
                    )
                  : Image.memory(
                      bytes,
                      height: 240,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              '$when${formatDistance(checkIn.distanceMeters)} from the spot',
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}

class _ActionPanel extends StatelessWidget {
  const _ActionPanel({required this.icon, required this.text, this.button});

  final IconData icon;
  final String text;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
        if (button != null) ...[
          const SizedBox(height: 12),
          button!,
        ],
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.outline),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _SimplePage extends StatelessWidget {
  const _SimplePage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(padding: const EdgeInsets.all(24), child: child),
      ),
    );
  }
}
