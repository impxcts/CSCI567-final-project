import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/user_profile_repository.dart';
import '../../../utils/command.dart';

/// The student's list of classes, used by the feed's "My classes" filter.
class MyClassesViewModel extends ChangeNotifier {
  MyClassesViewModel({required UserProfileRepository profile})
      : _profile = profile {
    add = Command1<void, String>(_profile.addClass);
    remove = Command1<void, String>(_profile.removeClass);

    _sub = _profile.watchMyClasses().listen((classes) {
      _classes = classes;
      _loading = false;
      notifyListeners();
    }, onError: (Object _) {
      _loading = false;
      notifyListeners();
    });
  }

  final UserProfileRepository _profile;
  late final StreamSubscription<List<String>> _sub;

  late final Command1<void, String> add;
  late final Command1<void, String> remove;

  bool _loading = true;
  List<String> _classes = const [];

  bool get loading => _loading;
  List<String> get classes => _classes;

  @override
  void dispose() {
    _sub.cancel();
    add.dispose();
    remove.dispose();
    super.dispose();
  }
}
