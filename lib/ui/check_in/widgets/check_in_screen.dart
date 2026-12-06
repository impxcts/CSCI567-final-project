import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/check_in_policy.dart';
import '../../../utils/geo.dart';
import '../../core/command_feedback.dart';
import '../../core/widgets/centered_message.dart';
import '../../core/widgets/loading_button.dart';
import '../view_models/check_in_view_model.dart';

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen>
    with CommandFeedback<CheckInScreen> {
  @override
  void initState() {
    super.initState();
    final vm = context.read<CheckInViewModel>();
    watchCommand(vm.checkLocation);
    watchCommand(vm.takePhoto);
    watchCommand(vm.submit, onSuccess: (_) => context.pop(true));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CheckInViewModel>();

    if (vm.loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Check in')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final group = vm.group;
    if (vm.error != null || group == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Check in')),
        body: CenteredMessage(
          icon: Icons.error_outline,
          message: vm.error?.userMessage ?? 'This group was deleted.',
        ),
      );
    }

    final theme = Theme.of(context);
    final blocking = vm.blockingProblem;

    return Scaffold(
      appBar: AppBar(title: const Text('Check in')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable:
              Listenable.merge([vm.checkLocation, vm.takePhoto, vm.submit]),
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('${group.classCode} · ${group.title}',
                  style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(group.locationName),
              if (blocking != null) ...[
                const SizedBox(height: 12),
                _Notice(
                    icon: Icons.info_outline, text: blocking, isError: true),
              ],
              const SizedBox(height: 20),
              _Step(
                number: 1,
                title: 'Confirm you’re at the spot',
                child: _LocationStep(vm: vm),
              ),
              const SizedBox(height: 16),
              _Step(
                number: 2,
                title: 'Take a photo',
                child: _PhotoStep(vm: vm),
              ),
              const SizedBox(height: 24),
              LoadingButton(
                label: 'Check in',
                icon: Icons.verified,
                loading: vm.submit.running,
                onPressed: vm.canSubmit ? vm.submit.execute : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationStep extends StatelessWidget {
  const _LocationStep({required this.vm});

  final CheckInViewModel vm;

  @override
  Widget build(BuildContext context) {
    final distance = vm.distanceMeters;
    final problem = vm.readingProblem;
    final position = vm.position;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('You need to be within '
            '${formatDistance(CheckInPolicy.radiusMeters)} of '
            '${vm.group!.locationName}.'),
        const SizedBox(height: 12),
        if (distance != null)
          _Notice(
            icon: problem == null ? Icons.check_circle : Icons.cancel,
            isError: problem != null,
            text: problem ??
                'You’re ${formatDistance(distance)} away. Good to go!',
          ),
        if (position != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'GPS accuracy: about ${formatDistance(position.accuracyMeters)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 8),
        LoadingButton(
          label: position == null ? 'Check my location' : 'Check again',
          icon: Icons.my_location,
          outlined: true,
          loading: vm.checkLocation.running,
          onPressed: vm.submit.running ? null : vm.checkLocation.execute,
        ),
      ],
    );
  }
}

class _PhotoStep extends StatelessWidget {
  const _PhotoStep({required this.vm});

  final CheckInViewModel vm;

  @override
  Widget build(BuildContext context) {
    final photo = vm.photo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
            'Snap your group or your table so others can see it’s real.'),
        if (kIsWeb)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'On a computer this opens a file picker instead of the camera.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 12),
        if (photo != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              photo,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              semanticLabel: 'Your check-in photo',
            ),
          ),
          const SizedBox(height: 8),
        ],
        LoadingButton(
          label: photo == null ? 'Take photo' : 'Retake photo',
          icon: Icons.photo_camera_outlined,
          outlined: true,
          loading: vm.takePhoto.running,
          onPressed: vm.submit.running ? null : vm.takePhoto.execute,
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.child});

  final int number;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 14, child: Text('$number')),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Step $number: $title',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, this.isError = false});

  final IconData icon;
  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = isError ? colors.error : colors.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(icon, color: color, size: 20)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(color: color))),
        ],
      ),
    );
  }
}
