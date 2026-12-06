import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/campus_location_repository.dart';
import '../../../data/repositories/location_repository.dart';
import '../../../data/repositories/maps_repository.dart';
import '../../../data/repositories/study_group_repository.dart';
import '../../../data/repositories/user_profile_repository.dart';
import '../../../domain/models/campus_location.dart';
import '../../../domain/models/study_group.dart';
import '../../../utils/app_exception.dart';
import '../../../utils/command.dart';
import '../../../utils/geo.dart';
import '../../../utils/result.dart';
import '../../../utils/validators.dart';

/// The text fields the screen hands over when the student taps "Post group".
typedef CreateGroupForm = ({String classCode, String title, String details});

/// All the logic for posting a group: the chosen spot, date and time,
/// finding the closest spot, and saving.
///
/// No widgets, no BuildContext and no Firebase, so it's tested with plain
/// Dart and fake repositories.
class CreateGroupViewModel extends ChangeNotifier {
  CreateGroupViewModel({
    required StudyGroupRepository groups,
    required CampusLocationRepository campus,
    required LocationRepository location,
    required UserProfileRepository profile,
    required MapsRepository maps,
    DateTime Function() clock = DateTime.now,
  })  : _groups = groups,
        _campus = campus,
        _location = location,
        _maps = maps,
        _clock = clock {
    final next = _clock().add(const Duration(hours: 1));
    _startTime = DateTime(next.year, next.month, next.day, next.hour);

    save = Command1<String, CreateGroupForm>(_save);
    useClosestSpot = Command0<CampusLocation>(_useClosestSpot);
    viewSpotOnMap = Command0<void>(_viewSpotOnMap);

    _classesSub = profile.watchMyClasses().listen((classes) {
      _myClasses = classes;
      notifyListeners();
    }, onError: (Object _) {});
  }

  final StudyGroupRepository _groups;
  final CampusLocationRepository _campus;
  final LocationRepository _location;
  final MapsRepository _maps;
  final DateTime Function() _clock;
  late final StreamSubscription<List<String>> _classesSub;

  /// If the closest spot is farther than this, the student probably isn't
  /// on campus, so we don't guess for them.
  static const maxSuggestMeters = 500.0;

  /// Saves the post. Completes with the new group's id.
  late final Command1<String, CreateGroupForm> save;

  /// Picks the spot nearest the student's GPS position.
  late final Command0<CampusLocation> useClosestSpot;

  /// Opens the selected spot in Google Maps, to double-check it.
  late final Command0<void> viewSpotOnMap;

  // ---- State ---------------------------------------------------------------

  List<CampusLocation> get spots => _campus.all;

  List<String> _myClasses = const [];
  List<String> get myClasses => _myClasses;

  CampusLocation? _selectedSpot;
  CampusLocation? get selectedSpot => _selectedSpot;

  late DateTime _startTime;
  DateTime get startTime => _startTime;

  String? _spotHint;
  String? get spotHint => _spotHint;

  DateTime get firstAllowedDate {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime get lastAllowedDate =>
      firstAllowedDate.add(const Duration(days: 60));

  // ---- Setters the view calls --------------------------------------------------

  void selectSpot(CampusLocation? spot) {
    _selectedSpot = spot;
    _spotHint = null;
    notifyListeners();
  }

  void setDate(DateTime date) {
    _startTime = DateTime(
        date.year, date.month, date.day, _startTime.hour, _startTime.minute);
    notifyListeners();
  }

  void setTime(int hour, int minute) {
    _startTime = DateTime(
        _startTime.year, _startTime.month, _startTime.day, hour, minute);
    notifyListeners();
  }

  // ---- Commands ----------------------------------------------------------------

  Future<Result<String>> _save(CreateGroupForm form) async {
    final spot = _selectedSpot;
    if (spot == null) {
      return const Result.failure(AppException('Pick a meeting spot.'));
    }
    final timeProblem = Validators.startTime(_startTime, now: _clock());
    if (timeProblem != null) return Result.failure(AppException(timeProblem));

    return _groups.create(StudyGroupDraft(
      classCode: form.classCode,
      title: form.title,
      details: form.details,
      spot: spot,
      startTime: _startTime,
    ));
  }

  Future<Result<CampusLocation>> _useClosestSpot() async {
    final result = await _location.currentPosition();
    switch (result) {
      case Failure(:final error):
        return Result.failure(error);
      case Ok(:final value):
        final nearest = _campus.nearest(value.coordinate);
        if (nearest.meters > maxSuggestMeters) {
          return Result.failure(AppException(
              'You’re about ${formatDistance(nearest.meters)} from campus, '
              'so pick a spot from the list.'));
        }
        _selectedSpot = nearest.spot;
        _spotHint =
            'Picked ${nearest.spot.name} (${formatDistance(nearest.meters)} away).';
        notifyListeners();
        return Result.ok(nearest.spot);
    }
  }

  Future<Result<void>> _viewSpotOnMap() async {
    final spot = _selectedSpot;
    if (spot == null) {
      return const Result.failure(AppException('Pick a meeting spot first.'));
    }
    return _maps.openPlace(spot.coordinate);
  }

  @override
  void dispose() {
    _classesSub.cancel();
    save.dispose();
    useClosestSpot.dispose();
    viewSpotOnMap.dispose();
    super.dispose();
  }
}
