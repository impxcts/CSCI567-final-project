import 'package:material_ui/material_ui.dart';

import '../../../domain/models/study_group.dart';

/// "Meeting now", "Scheduled" or "Ended", spelled out in words.
class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.status});

  final GroupStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (IconData icon, String text, Color background, Color foreground) =
        switch (status) {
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
          ExcludeSemantics(child: Icon(icon, color: foreground)),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(color: foreground))),
        ],
      ),
    );
  }
}
