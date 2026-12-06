import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/location_repository.dart';
import '../../../data/repositories/study_group_repository.dart';
import '../../../data/repositories/user_profile_repository.dart';
import '../../../domain/models/located_position.dart';
import '../../../domain/models/study_group.dart';
import '../../../utils/app_exception.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

enum FeedSort { soonest, nearest }

/// What the feed shows, how it's filtered and sorted.
class FeedViewModel extends ChangeNotifier {
  FeedViewModel({
    required AuthRepository auth,
    required StudyGroupRepository groups,
    required UserProfileRepository profile,
    required LocationRepository location,
  })  : _auth = auth,
        _location = location {
    sortByDistance = Command0<void>(_sortByDistance);
    signOut = Command0<void>(_auth.signOut);

    _groupsSub = groups.watchUpcoming().listen((list) {
      _allGroups = list;
      _loading = false;
      _error = null;
      notifyListeners();
    }, onError: (Object e) {
      _loading = false;
      _error =
          e is AppException ? e : const AppException('Could not load groups.');
      notifyListeners();
    });

    _classesSub = profile.watchMyClasses().listen((classes) {
      _myClasses = classes;
      notifyListeners();
    }, onError: (Object _) {});
  }

  final AuthRepository _auth;
  final LocationRepository _location;
  late final StreamSubscription<List<StudyGroup>> _groupsSub;
  late final StreamSubscription<List<String>> _classesSub;

  /// Gets the student's location and switches to "Nearest".
  late final Command0<void> sortByDistance;
  late final Command0<void> signOut;

  // ---- State ---------------------------------------------------------------

  List<StudyGroup> _allGroups = const [];
  List<String> _myClasses = const [];
  bool _loading = true;
  AppException? _error;
  bool _onlyMyClasses = false;
  FeedSort _sort = FeedSort.soonest;
  LocatedPosition? _position;

  bool get loading => _loading;
  AppException? get error => _error;
  bool get onlyMyClasses => _onlyMyClasses;
  FeedSort get sort => _sort;
  List<String> get myClasses => _myClasses;
  String? get userId => _auth.currentUser?.id;
  String get greetingName => _auth.currentUser?.displayName ?? 'there';

  /// The filter is on but there are no classes to filter by.
  bool get needsClasses => _onlyMyClasses && _myClasses.isEmpty;

  /// The groups to show, filtered and sorted.
  List<StudyGroup> get visibleGroups {
    var list = _allGroups;
    if (_onlyMyClasses) {
      final mine = _myClasses.toSet();
      list = list.where((g) => mine.contains(g.classCode)).toList();
    }
    if (_sort == FeedSort.nearest && _position != null) {
      double key(StudyGroup g) => distanceTo(g) ?? double.infinity;
      list = [...list]..sort((a, b) => key(a).compareTo(key(b)));
    }
    return list;
  }

  /// Meters from the student to the group's spot, once location is known.
  double? distanceTo(StudyGroup group) {
    final here = _position;
    final spot = group.location;
    if (here == null || spot == null) return null;
    return here.coordinate.distanceTo(spot);
  }

  // ---- Actions ---------------------------------------------------------------

  void setOnlyMyClasses(bool value) {
    _onlyMyClasses = value;
    notifyListeners();
  }

  void sortBySoonest() {
    _sort = FeedSort.soonest;
    notifyListeners();
  }

  Future<Result<void>> _sortByDistance() async {
    final result = await _location.currentPosition();
    switch (result) {
      case Ok(:final value):
        _position = value;
        _sort = FeedSort.nearest;
        notifyListeners();
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  void dispose() {
    _groupsSub.cancel();
    _classesSub.cancel();
    sortByDistance.dispose();
    signOut.dispose();
    super.dispose();
  }
}
