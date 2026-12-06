import 'package:material_ui/material_ui.dart';

/// The app's look in one place (was inline in main.dart).
abstract final class AppTheme {
  static ThemeData get light => ThemeData(colorSchemeSeed: Colors.indigo);

  static ThemeData get dark => ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      );
}
