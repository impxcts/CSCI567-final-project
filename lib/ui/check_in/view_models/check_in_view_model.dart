import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/check_in_repository.dart';
import '../../../data/repositories/location_repository.dart';
import '../../../data/repositories/study_group_repository.dart';
import '../../../domain/check_in_policy.dart';
import '../../../domain/models/located_position.dart';
import '../../../domain/models/study_group.dart';
import '../../../utils/app_exception.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// The organizer's three steps: confirm location, take a photo, check in.
/// Every problem is explained before the button turns on.
class CheckInViewModel extends ChangeNotifier {
  CheckInViewModel({
    required this.groupId,
    required StudyGroupRepository groups,
    required LocationRepository location,
    required CheckInRepository checkIns,
    DateTime Function() clock = DateTime.now,
  })  : _location = location,
        _checkIns = checkIns,
        _clock = clock {
    checkLocation = Command0<void>(_checkLocation);
    takePhoto = Command0<void>(_takePhoto);
    submit = Command0<void>(_submit);

    _groupSub = groups.watchGroup(groupId).listen((group) {
      _group = group;
      _loading = false;
      notifyListeners();
    }, onError: (Object e) {
      _loading = false;
      _error = e is AppException ? e : const AppException('Could not load this group.');
      notifyListeners();
    });
  }

  final String groupId;
  final LocationRepository _location;
  final CheckInRepository _checkIns;
  final DateTime Function() _clock;
  late final StreamSubscription<StudyGroup?> _groupSub;

  late final Command0<void> checkLocation;
  late final Command0<void> takePhoto;
  late final Command0<void> submit;

  // ---- State ---------------------------------------------------------------

  bool _loading = true;
  AppException? _error;
  StudyGroup? _group;
  LocatedPosition? _position;
  Uint8List? _photo;

  bool get loading => _loading;
  AppException? get error => _error;
  StudyGroup? get group => _group;
  LocatedPosition? get position => _position;
  Uint8List? get photo => _photo;

  /// Meters from the posted spot, once location has been checked.
  double? get distanceMeters {
    final here = _position;
    final spot = _group?.location;
    if (here == null || spot == null) return null;
    return here.coordinate.distanceTo(spot);
  }

  /// A reason the group can't be checked in at all right now.
  String? get blockingProblem {
    final g = _group;
    if (g == null) return null;
    if (g.location == null) {
      return 'This group has no saved coordinates, so it can’t be checked in.';
    }
    if (g.status != GroupStatus.scheduled) {
      return 'This group is already checked in or has ended.';
    }
    return CheckInPolicy.windowProblem(g.startTime, now: _clock());
  }

  /// A problem with the GPS reading (too far, inaccurate or stale).
  String? get readingProblem {
    final here = _position;
    final distance = distanceMeters;
    if (here == null || distance == null) return null;
    return CheckInPolicy.readingProblem(
      distanceMeters: distance,
      accuracyMeters: here.accuracyMeters,
      readingTime: here.timestamp,
      now: _clock(),
    );
  }

  bool get locationConfirmed => _position != null && readingProblem == null;

  bool get canSubmit =>
      blockingProblem == null &&
      locationConfirmed &&
      _photo != null &&
      !submit.running;

  // ---- Commands ----------------------------------------------------------------

  Future<Result<void>> _checkLocation() async {
    final result = await _location.currentPosition();
    switch (result) {
      case Ok(:final value):
        _position = value;
        notifyListeners();
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  Future<Result<void>> _takePhoto() async {
    final result = await _checkIns.takePhoto();
    switch (result) {
      case Ok(:final value):
        if (value != null) {
          _photo = value;
          notifyListeners();
        }
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  Future<Result<void>> _submit() async {
    final g = _group;
    final here = _position;
    final photo = _photo;
    if (g == null || here == null || photo == null) {
      return const Result.failure(
          AppException('Confirm your location and take a photo first.'));
    }
    return _checkIns.submit(group: g, position: here, photo: photo);
  }

  @override
  void dispose() {
    _groupSub.cancel();
    checkLocation.dispose();
    takePhoto.dispose();
    submit.dispose();
    super.dispose();
  }
}
