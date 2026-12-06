import 'package:material_ui/material_ui.dart';

/// An icon and a line of text, like a pin icon next to "Meriam Library, 3rd floor".
class DetailRow extends StatelessWidget {
  const DetailRow({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Icon(icon,
                size: 20, color: Theme.of(context).colorScheme.outline),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
