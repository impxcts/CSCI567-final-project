import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/campus_locations.dart';
import '../services/location_service.dart';
import '../services/study_group_service.dart';
import '../utils/geo.dart';
import '../utils/maps.dart';
import '../utils/validators.dart';

/// Form for posting a new study group.
/// Closes with `true` when the post was saved.
class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({
    super.key,
    required this.user,
    this.myClasses = const [],
  });

  final User user;

  /// The user's classes, shown as quick picks under the class field.
  final List<String> myClasses;

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  /// If the nearest spot is farther than this, the person probably isn't on
  /// campus, so we don't guess a spot for them.
  static const _maxSuggestMeters = 500.0;

  final _formKey = GlobalKey<FormState>();
  final _classController = TextEditingController();
  final _titleController = TextEditingController();
  final _detailsController = TextEditingController();
  final _service = StudyGroupService();
  final _locationService = LocationService();

  CampusLocation? _location;
  late DateTime _date;
  late TimeOfDay _time;
  bool _saving = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    // Default to the start of the next hour.
    final nextHour = DateTime.now().add(const Duration(hours: 1));
    _date = DateUtils.dateOnly(nextHour);
    _time = TimeOfDay(hour: nextHour.hour, minute: 0);
  }

  @override
  void dispose() {
    _classController.dispose();
    _titleController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  DateTime get _startTime =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null && mounted) setState(() => _time = picked);
  }

  /// Picks the campus spot closest to where the person is standing.
  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    try {
      final here = await _locationService.currentPosition();
      final nearest = nearestCampusLocation(here.latitude, here.longitude);
      if (!mounted) return;
      if (nearest.meters > _maxSuggestMeters) {
        _showMessage('You’re about ${formatDistance(nearest.meters)} from '
            'campus, so pick a spot from the list.');
        return;
      }
      setState(() => _location = nearest.spot);
      _showMessage('Picked ${nearest.spot.name} '
          '(${formatDistance(nearest.meters)} away).');
    } on LocationException catch (e) {
      _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _viewOnMap(CampusLocation spot) async {
    final opened = await GoogleMapsLinks.open(
        GoogleMapsLinks.place(spot.latitude, spot.longitude));
    if (!opened) _showMessage('Couldn’t open Google Maps.');
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final timeError = Validators.startTime(_startTime);
    if (timeError != null) {
      _showMessage(timeError);
      return;
    }

    setState(() => _saving = true);
    try {
      await _service.createGroup(
        organizer: widget.user,
        classCode: _classController.text,
        title: _titleController.text,
        details: _detailsController.text,
        location: _location!,
        startTime: _startTime,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      _showMessage(friendlyFirestoreError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    const gap = SizedBox(height: 16);

    return Scaffold(
      appBar: AppBar(title: const Text('New study group')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextFormField(
                controller: _classController,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Class',
                  hintText: 'e.g. CSCI 567',
                  prefixIcon: Icon(Icons.class_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: Validators.classCode,
              ),
              if (widget.myClasses.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final code in widget.myClasses)
                      ActionChip(
                        label: Text(code),
                        onPressed: () => setState(() => _classController.text = code),
                      ),
                  ],
                ),
              ],
              gap,
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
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
                // A new key when the spot changes in code ("Use my location")
                // so the field shows the new choice.
                key: ValueKey(_location?.name),
                initialValue: _location,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Where on campus',
                  prefixIcon: Icon(Icons.place_outlined),
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final spot in campusLocations)
                    DropdownMenuItem(
                      value: spot,
                      child: Text(spot.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (spot) => setState(() => _location = spot),
                validator: (spot) => spot == null ? 'Pick a meeting spot' : null,
              ),
              Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: (_locating || _saving) ? null : _useMyLocation,
                    icon: _locating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: const Text('Use the spot I’m closest to'),
                  ),
                  if (_location != null)
                    TextButton.icon(
                      onPressed: () => _viewOnMap(_location!),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('View on Google Maps'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _PickerField(
                      label: 'Date',
                      icon: Icons.calendar_today_outlined,
                      value: localizations.formatMediumDate(_date),
                      onTap: _saving ? null : _pickDate,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _PickerField(
                      label: 'Time',
                      icon: Icons.schedule,
                      value: localizations.formatTimeOfDay(_time),
                      onTap: _saving ? null : _pickTime,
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
              FilledButton.icon(
                onPressed: _saving ? null : _submit,
                icon: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: const Text('Post group'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tappable box that looks like a text field, for the date and time.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.icon,
    required this.value,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
        child: Text(value),
      ),
    );
  }
}
