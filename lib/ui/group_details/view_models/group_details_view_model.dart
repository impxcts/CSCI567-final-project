import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/check_in_repository.dart';
import '../../../data/repositories/join_request_repository.dart';
import '../../../data/repositories/maps_repository.dart';
import '../../../data/repositories/study_group_repository.dart';
import '../../../domain/check_in_policy.dart';
import '../../../domain/models/check_in.dart';
import '../../../domain/models/join_request.dart';
import '../../../domain/models/study_group.dart';
import '../../../utils/app_exception.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Everything about one group, live: its details and check-in photo,
/// joining (for students) and managing it (for the organizer).
class GroupDetailsViewModel extends ChangeNotifier {
  GroupDetailsViewModel({
    required this.groupId,
    required AuthRepository auth,
    required StudyGroupRepository groups,
    required JoinRequestRepository requests,
    required CheckInRepository checkIns,
    required MapsRepository maps,
    DateTime Function() clock = DateTime.now,
  })  : _auth = auth,
        _groups = groups,
        _requests = requests,
        _checkIns = checkIns,
        _maps = maps,
        _clock = clock {
    requestToJoin = Command0<void>(() => _requests.request(groupId));
    cancelRequest = Command0<void>(() => _requests.cancel(groupId));
    leave = Command0<void>(() => _requests.leave(groupId));
    accept =
        Command1<void, String>((userId) => _requests.accept(groupId, userId));
    decline =
        Command1<void, String>((userId) => _requests.decline(groupId, userId));
    endSession = Command0<void>(() => _groups.endSession(groupId));
    delete = Command0<void>(() => _groups.delete(groupId));
    openInMaps = Command0<void>(_openInMaps);
    openDirections = Command0<void>(_openDirections);

    _subs.add(_groups.watchGroup(groupId).listen(_onGroup, onError: _onError));
    _subs.add(_requests.watchMine(groupId).listen((request) {
      _myRequest = request;
      notifyListeners();
    }, onError: (Object _) {}));
  }

  final String groupId;
  final AuthRepository _auth;
  final StudyGroupRepository _groups;
  final JoinRequestRepository _requests;
  final CheckInRepository _checkIns;
  final MapsRepository _maps;
  final DateTime Function() _clock;
  final _subs = <StreamSubscription<Object?>>[];
  StreamSubscription<Object?>? _requestsSub;
  StreamSubscription<Object?>? _checkInSub;
  String? _checkInIdWatched;

  late final Command0<void> requestToJoin;
  late final Command0<void> cancelRequest;
  late final Command0<void> leave;
  late final Command1<void, String> accept;
  late final Command1<void, String> decline;
  late final Command0<void> endSession;
  late final Command0<void> delete;
  late final Command0<void> openInMaps;
  late final Command0<void> openDirections;

  // ---- State ---------------------------------------------------------------

  bool _loading = true;
  bool _deleted = false;
  AppException? _error;
  StudyGroup? _group;
  JoinRequest? _myRequest;
  List<JoinRequest> _allRequests = const [];
  CheckIn? _checkIn;

  bool get loading => _loading;
  bool get deleted => _deleted;
  AppException? get error => _error;
  StudyGroup? get group => _group;
  JoinRequest? get myRequest => _myRequest;
  CheckIn? get checkIn => _checkIn;

  String? get _userId => _auth.currentUser?.id;
  bool get isHost => _group?.isHostedBy(_userId) ?? false;
  bool get isMember =>
      (_group?.hasMember(_userId) ?? false) ||
      (_myRequest?.isAccepted ?? false);

  List<JoinRequest> get pendingRequests =>
      _allRequests.where((r) => r.isPending).toList();
  List<JoinRequest> get members =>
      _allRequests.where((r) => r.isAccepted).toList();

  /// Null if the organizer can check in right now, otherwise why not.
  String? get checkInWindowProblem {
    final g = _group;
    if (g == null) return null;
    return CheckInPolicy.windowProblem(g.startTime, now: _clock());
  }

  /// True while any join or organizer action is running.
  bool get busy => [
        requestToJoin,
        cancelRequest,
        leave,
        accept,
        decline,
        endSession,
        delete
      ].any((command) => command.running);

  // ---- Live updates ----------------------------------------------------------

  void _onGroup(StudyGroup? group) {
    _loading = false;
    _error = null;
    _group = group;
    _deleted = group == null;

    if (group != null && group.isHostedBy(_userId) && _requestsSub == null) {
      _requestsSub = _requests.watchForGroup(groupId).listen((list) {
        _allRequests = list;
        notifyListeners();
      }, onError: (Object _) {});
    }

    final checkInId = group?.checkInId;
    if (checkInId != _checkInIdWatched) {
      _checkInIdWatched = checkInId;
      _checkInSub?.cancel();
      _checkIn = null;
      if (checkInId != null) {
        _checkInSub = _checkIns.watch(groupId, checkInId).listen((checkIn) {
          _checkIn = checkIn;
          notifyListeners();
        }, onError: (Object _) {});
      }
    }
    notifyListeners();
  }

  void _onError(Object error) {
    _loading = false;
    _error = error is AppException
        ? error
        : const AppException('Could not load this group.');
    notifyListeners();
  }

  Future<Result<void>> _openInMaps() async {
    final spot = _group?.location;
    if (spot == null) {
      return const Result.failure(
          AppException('This group has no map location.'));
    }
    return _maps.openPlace(spot);
  }

  Future<Result<void>> _openDirections() async {
    final spot = _group?.location;
    if (spot == null) {
      return const Result.failure(
          AppException('This group has no map location.'));
    }
    return _maps.openWalkingDirections(spot);
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _requestsSub?.cancel();
    _checkInSub?.cancel();
    for (final command in [
      requestToJoin,
      cancelRequest,
      leave,
      accept,
      decline,
      endSession,
      delete,
      openInMaps,
      openDirections,
    ]) {
      command.dispose();
    }
    super.dispose();
  }
}
