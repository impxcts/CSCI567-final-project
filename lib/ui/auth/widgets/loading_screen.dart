import 'package:material_ui/material_ui.dart';

/// Shown for a moment after sign-in while the profile loads.
class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
