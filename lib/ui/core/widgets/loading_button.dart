import 'package:material_ui/material_ui.dart';

/// The main action button, with a spinner while its command runs.
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.outlined = false,
  });

  final String label;
  final IconData? icon;
  final bool loading;
  final bool outlined;

  /// Null disables the button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final Widget iconWidget = loading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(icon ?? Icons.check);
    final action = loading ? null : onPressed;

    return outlined
        ? OutlinedButton.icon(
            onPressed: action, icon: iconWidget, label: Text(label))
        : FilledButton.icon(
            onPressed: action, icon: iconWidget, label: Text(label));
  }
}
