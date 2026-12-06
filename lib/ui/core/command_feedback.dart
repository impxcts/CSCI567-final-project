import 'package:material_ui/material_ui.dart';

import '../../utils/command.dart';
import '../../utils/result.dart';

extension ShowMessage on BuildContext {
  /// A snackbar at the bottom of the current screen.
  void showMessage(String message) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

/// Lets a screen react once to each command result: show the error, show a
/// success message, or run something (like closing the screen).
///
/// Every screen used to repeat its own try/catch and snackbar code; now each
/// one lists its commands and what to say, and this does the rest.
mixin CommandFeedback<W extends StatefulWidget> on State<W> {
  final _listeners = <Command<Object?>, VoidCallback>{};

  void watchCommand<T>(
    Command<T> command, {
    String? successMessage,
    void Function(T value)? onSuccess,
  }) {
    void listener() {
      final result = command.result;
      if (result == null || !mounted) return;
      command.clearResult();
      switch (result) {
        case Ok(:final value):
          if (successMessage != null) context.showMessage(successMessage);
          onSuccess?.call(value);
        case Failure(:final error):
          context.showMessage(error.userMessage);
      }
    }

    command.addListener(listener);
    _listeners[command] = listener;
  }

  @override
  void dispose() {
    _listeners.forEach((command, listener) => command.removeListener(listener));
    super.dispose();
  }
}
