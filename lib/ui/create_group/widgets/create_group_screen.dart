import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/campus_location.dart';
import '../../../utils/validators.dart';
import '../../core/command_feedback.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/picker_field.dart';
import '../view_models/create_group_view_model.dart';

/// Draws the view model's state and forwards taps to it. No service calls,
/// no try/catch, no `_saving` flags.
class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen>
    with CommandFeedback<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _classController = TextEditingController();
  final _titleController = TextEditingController();
  final _detailsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final vm = context.read<CreateGroupViewModel>();
    // Back to the feed, which shows "posted".
    watchCommand(vm.save, onSuccess: (_) => context.pop(true));
    watchCommand(vm.useClosestSpot);
    watchCommand(vm.viewSpotOnMap);
  }

  @override
  void dispose() {
    _classController.dispose();
    _titleController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  void _submit(CreateGroupViewModel vm) {
    if (!_formKey.currentState!.validate()) return;
    vm.save.execute((
      classCode: _classController.text,
      title: _titleController.text,
      details: _detailsController.text,
    ));
  }

  Future<void> _pickDate(CreateGroupViewModel vm) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: vm.startTime,
      firstDate: vm.firstAllowedDate,
      lastDate: vm.lastAllowedDate,
    );
    if (picked != null) vm.setDate(picked);
  }

  Future<void> _pickTime(CreateGroupViewModel vm) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(vm.startTime),
    );
    if (picked != null) vm.setTime(picked.hour, picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CreateGroupViewModel>();
    final localizations = MaterialLocalizations.of(context);
    const gap = SizedBox(height: 16);

    return Scaffold(
      appBar: AppBar(title: const Text('New study group')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListenableBuilder(
            listenable: Listenable.merge([vm.save, vm.useClosestSpot]),
            builder: (context, _) {
              final busy = vm.save.running;
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  TextFormField(
                    controller: _classController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Class',
                      hintText: 'e.g. CSCI 567',
                      prefixIcon: Icon(Icons.class_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: Validators.classCode,
                  ),
                  if (vm.myClasses.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final code in vm.myClasses)
                          ActionChip(
                            label: Text(code),
                            onPressed: () => _classController.text = code,
                          ),
                      ],
                    ),
                  ],
                  gap,
                  TextFormField(
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: Validators.maxTitleLength,
                    decoration: const InputDecoration(
                      labelText: 'What are you studying?',
                      hintText: 'e.g. Midterm review',
                      prefixIcon: Icon(Icons.menu_book_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: Validators.groupTitle,
                  ),
                  gap,
                  DropdownButtonFormField<CampusLocation>(
                    // New key when the spot changes in code, so it redraws.
                    key: ValueKey(vm.selectedSpot?.id),
                    initialValue: vm.selectedSpot,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Where on campus',
                      prefixIcon: Icon(Icons.place_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final spot in vm.spots)
                        DropdownMenuItem(
                          value: spot,
                          child:
                              Text(spot.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: vm.selectSpot,
                    validator: (spot) =>
                        spot == null ? 'Pick a meeting spot' : null,
                  ),
                  Wrap(
                    spacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: (busy || vm.useClosestSpot.running)
                            ? null
                            : vm.useClosestSpot.execute,
                        icon: const Icon(Icons.my_location),
                        label: Text(vm.useClosestSpot.running
                            ? 'Finding you…'
                            : 'Use the spot I’m closest to'),
                      ),
                      if (vm.selectedSpot != null)
                        TextButton.icon(
                          onPressed: vm.viewSpotOnMap.execute,
                          icon: const Icon(Icons.map_outlined),
                          label: const Text('View on Google Maps'),
                        ),
                    ],
                  ),
                  if (vm.spotHint != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 12, bottom: 8),
                      child: Text(vm.spotHint!,
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: PickerField(
                          label: 'Date',
                          icon: Icons.calendar_today_outlined,
                          value: localizations.formatMediumDate(vm.startTime),
                          onTap: busy ? null : () => _pickDate(vm),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: PickerField(
                          label: 'Time',
                          icon: Icons.schedule,
                          value: localizations.formatTimeOfDay(
                              TimeOfDay.fromDateTime(vm.startTime)),
                          onTap: busy ? null : () => _pickTime(vm),
                        ),
                      ),
                    ],
                  ),
                  gap,
                  TextFormField(
                    controller: _detailsController,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: Validators.maxDetailsLength,
                    decoration: const InputDecoration(
                      labelText: 'Details (optional)',
                      hintText:
                          'e.g. Bring the practice exam. Look for the blue backpack.',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                    validator: Validators.groupDetails,
                  ),
                  const SizedBox(height: 24),
                  LoadingButton(
                    label: 'Post group',
                    icon: Icons.check,
                    loading: busy,
                    onPressed: () => _submit(vm),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
