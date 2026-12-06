import 'package:material_ui/material_ui.dart';

/// An icon, a sentence explaining where things stand, and an optional button.
class ActionPanel extends StatelessWidget {
  const ActionPanel({
    super.key,
    required this.icon,
    required this.text,
    this.button,
  });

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
            ExcludeSemantics(
              child: Icon(icon, color: Theme.of(context).colorScheme.primary),
            ),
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
