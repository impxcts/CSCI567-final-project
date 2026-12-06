import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/campus_location_repository.dart';
import '../data/repositories/check_in_repository.dart';
import '../data/repositories/join_request_repository.dart';
import '../data/repositories/location_repository.dart';
import '../data/repositories/maps_repository.dart';
import '../data/repositories/study_group_repository.dart';
import '../data/repositories/user_profile_repository.dart';
import '../data/services/camera_service.dart';
import '../data/services/firebase_auth_service.dart';
import '../data/services/firestore_groups_service.dart';
import '../data/services/firestore_profile_service.dart';
import '../data/services/location_service.dart';
import '../data/services/maps_launcher_service.dart';

/// Every service and repository, created once and shared app-wide.
///
/// View models get what they need with `context.read()` in the router.
/// To point the app at the Firebase Emulator or use fakes, change it here.
List<SingleChildWidget> get appProviders => [
      // ---- Services: talk to Firebase and the device -------------------------
      Provider(create: (_) => FirebaseAuthService()),
      Provider(create: (_) => FirestoreProfileService()),
      Provider(create: (_) => FirestoreGroupsService()),
      Provider(create: (_) => LocationService()),
      Provider(create: (_) => CameraService()),
      Provider(create: (_) => MapsLauncherService()),

      // ---- Repositories: what the rest of the app uses -------------------------
      ChangeNotifierProvider<AuthRepository>(
        create: (context) => FirebaseAuthRepository(
          auth: context.read(),
          profiles: context.read(),
        ),
      ),
      Provider(create: (_) => const CampusLocationRepository()),
      Provider<UserProfileRepository>(
        create: (context) => FirestoreUserProfileRepository(
          service: context.read(),
          auth: context.read(),
        ),
      ),
      Provider<StudyGroupRepository>(
        create: (context) => FirestoreStudyGroupRepository(
          service: context.read(),
          auth: context.read(),
        ),
      ),
      Provider<JoinRequestRepository>(
        create: (context) => FirestoreJoinRequestRepository(
          service: context.read(),
          auth: context.read(),
        ),
      ),
      Provider<CheckInRepository>(
        create: (context) => FirestoreCheckInRepository(
          service: context.read(),
          camera: context.read(),
          auth: context.read(),
        ),
      ),
      Provider<LocationRepository>(
        create: (context) => DeviceLocationRepository(service: context.read()),
      ),
      Provider<MapsRepository>(
        create: (context) => GoogleMapsRepository(launcher: context.read()),
      ),
    ];
