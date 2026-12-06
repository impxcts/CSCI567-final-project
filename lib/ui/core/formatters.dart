import 'package:material_ui/material_ui.dart';

/// "Dec 5, 4:00 PM" in the device's own format.
String formatWhen(BuildContext context, DateTime time) {
  final localizations = MaterialLocalizations.of(context);
  return '${localizations.formatShortMonthDay(time)}, '
      '${formatClock(context, time)}';
}

/// "4:00 PM" in the device's own format.
String formatClock(BuildContext context, DateTime time) =>
    MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(time));
