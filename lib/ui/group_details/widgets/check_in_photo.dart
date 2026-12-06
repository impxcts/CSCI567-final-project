import 'package:material_ui/material_ui.dart';

import '../../../domain/models/check_in.dart';
import '../../../utils/geo.dart';
import '../../core/formatters.dart';

/// The organizer's check-in photo, with when and how close they were.
class CheckInPhoto extends StatelessWidget {
  const CheckInPhoto({super.key, required this.checkIn});

  /// Null while it's loading.
  final CheckIn? checkIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = checkIn;
    if (c == null) {
      return const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final when = c.createdAt == null
        ? ''
        : 'Checked in at ${formatClock(context, c.createdAt!)} · ';
    final bytes = c.photo;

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
                  semanticLabel: 'Check-in photo from the study spot',
                ),
        ),
        const SizedBox(height: 8),
        Text(
          '$when${formatDistance(c.distanceMeters)} from the spot',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
