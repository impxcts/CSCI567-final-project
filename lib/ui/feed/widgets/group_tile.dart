import 'package:material_ui/material_ui.dart';

import '../../../domain/models/study_group.dart';
import '../../../utils/geo.dart';
import '../../core/formatters.dart';
import '../../core/widgets/status_chip.dart';

/// One group in the feed.
class GroupTile extends StatelessWidget {
  const GroupTile({
    super.key,
    required this.group,
    required this.userId,
    required this.distanceMeters,
    required this.onTap,
  });

  final StudyGroup group;
  final String? userId;
  final double? distanceMeters;
  final VoidCallback onTap;

  String get _who {
    if (group.isHostedBy(userId)) return 'You’re hosting';
    if (group.hasMember(userId)) return 'You’re in';
    if (group.organizerName.isNotEmpty) {
      return 'Hosted by ${group.organizerName}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final extras = [
      if (_who.isNotEmpty) _who,
      if (distanceMeters != null) '${formatDistance(distanceMeters!)} away',
    ].join(' · ');
    final where =
        '${group.locationName} · ${formatWhen(context, group.startTime)}';

    return ListTile(
      isThreeLine: extras.isNotEmpty,
      leading: CircleAvatar(
        child: Icon(group.isCheckedIn ? Icons.photo_camera : Icons.groups),
      ),
      title: Text('${group.classCode} · ${group.title}'),
      subtitle: Text(extras.isEmpty ? where : '$where\n$extras'),
      trailing: group.isCheckedIn
          ? const StatusChip(label: 'Meeting now', highlighted: true)
          : group.isEnded
              ? const StatusChip(label: 'Ended')
              : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
