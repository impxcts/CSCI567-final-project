import '../../domain/models/study_group.dart';
import '../../utils/app_exception.dart';
import '../../utils/result.dart';
import '../firebase_errors.dart';
import '../services/firestore_profile_service.dart';
import 'auth_repository.dart';

/// The signed-in student's profile, currently just their classes.
abstract class UserProfileRepository {
  /// The student's class codes, sorted A to Z, live.
  Stream<List<String>> watchMyClasses();

  Future<Result<void>> addClass(String classCode);
  Future<Result<void>> removeClass(String classCode);
}

class FirestoreUserProfileRepository implements UserProfileRepository {
  FirestoreUserProfileRepository({
    required FirestoreProfileService service,
    required AuthRepository auth,
  })  : _service = service,
        _auth = auth;

  final FirestoreProfileService _service;
  final AuthRepository _auth;

  @override
  Stream<List<String>> watchMyClasses() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(const []);
    return _service.watchProfile(user.id).withFriendlyErrors().map((doc) {
      final raw = doc.data()?['classes'];
      final list = raw is List ? raw.whereType<String>().toList() : <String>[];
      return list..sort();
    });
  }

  @override
  Future<Result<void>> addClass(String classCode) async {
    final user = _auth.currentUser;
    if (user == null) return const Result.failure(AppException.signedOut);
    return guard(() => _service.addClass(
        user.id, StudyGroup.normalizeClassCode(classCode)));
  }

  @override
  Future<Result<void>> removeClass(String classCode) async {
    final user = _auth.currentUser;
    if (user == null) return const Result.failure(AppException.signedOut);
    return guard(() => _service.removeClass(user.id, classCode));
  }
}
