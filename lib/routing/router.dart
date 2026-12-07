import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/repositories/auth_repository.dart';
import '../ui/account/view_models/account_view_model.dart';
import '../ui/account/widgets/account_screen.dart';
import '../ui/auth/view_models/choose_username_view_model.dart';
import '../ui/auth/view_models/login_view_model.dart';
import '../ui/auth/view_models/sign_up_view_model.dart';
import '../ui/auth/widgets/choose_username_screen.dart';
import '../ui/auth/widgets/loading_screen.dart';
import '../ui/auth/widgets/login_screen.dart';
import '../ui/auth/widgets/sign_up_screen.dart';
import '../ui/check_in/view_models/check_in_view_model.dart';
import '../ui/check_in/widgets/check_in_screen.dart';
import '../ui/create_group/view_models/create_group_view_model.dart';
import '../ui/create_group/widgets/create_group_screen.dart';
import '../ui/feed/view_models/feed_view_model.dart';
import '../ui/feed/widgets/feed_screen.dart';
import '../ui/group_details/view_models/group_details_view_model.dart';
import '../ui/group_details/widgets/group_details_screen.dart';
import '../ui/my_classes/view_models/my_classes_view_model.dart';
import '../ui/my_classes/widgets/my_classes_screen.dart';
import 'routes.dart';

/// All navigation in one place.
///
/// Each route builds its screen's view model with repositories from
/// Provider. ChangeNotifierProvider creates the view model once and disposes
/// it (cancelling its live Firestore listeners) when the screen closes.
///
/// The redirect replaces AuthGate: whenever [auth] changes, go_router
/// re-checks it, so signing out anywhere returns to login, and an account
/// without a username can't get past the "Pick a username" screen.
GoRouter createRouter(AuthRepository auth) {
  return GoRouter(
    initialLocation: Routes.feed,
    refreshListenable: auth,
    redirect: (context, state) {
      final here = state.matchedLocation;
      final onAuthScreen = here == Routes.login || here == Routes.signUp;
      final onSetupScreen =
          here == Routes.chooseUsername || here == Routes.loading;

      switch (auth.status) {
        case AccountStatus.signedOut:
          return onAuthScreen ? null : Routes.login;
        case AccountStatus.loading:
          // Stay on login/sign-up (their button shows a spinner). Anywhere
          // else, wait on the loading screen and come back afterwards.
          if (onAuthScreen || here == Routes.loading) return null;
          return Uri(
            path: Routes.loading,
            queryParameters: {'from': state.uri.toString()},
          ).toString();
        case AccountStatus.needsUsername:
          return here == Routes.chooseUsername ? null : Routes.chooseUsername;
        case AccountStatus.ready:
          if (onAuthScreen || onSetupScreen) {
            final from = state.uri.queryParameters['from'];
            final safe =
                from != null && from.startsWith('/') && !from.startsWith('//');
            return safe ? from : Routes.feed;
          }
          return null;
      }
    },
    routes: [
      GoRoute(
        path: Routes.login,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => LoginViewModel(auth: context.read()),
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: Routes.signUp,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => SignUpViewModel(auth: context.read()),
          child: const SignUpScreen(),
        ),
      ),
      GoRoute(
        path: Routes.chooseUsername,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => ChooseUsernameViewModel(auth: context.read()),
          child: const ChooseUsernameScreen(),
        ),
      ),
      GoRoute(
        path: Routes.loading,
        builder: (context, state) => const LoadingScreen(),
      ),
      GoRoute(
        path: Routes.account,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => AccountViewModel(auth: context.read()),
          child: const AccountScreen(),
        ),
      ),
      GoRoute(
        path: Routes.feed,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => FeedViewModel(
            auth: context.read(),
            groups: context.read(),
            profile: context.read(),
            location: context.read(),
          ),
          child: const FeedScreen(),
        ),
      ),
      GoRoute(
        path: Routes.myClasses,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => MyClassesViewModel(profile: context.read()),
          child: const MyClassesScreen(),
        ),
      ),
      // Listed before /groups/:id so "new" isn't read as a group id.
      GoRoute(
        path: Routes.createGroup,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => CreateGroupViewModel(
            groups: context.read(),
            campus: context.read(),
            location: context.read(),
            profile: context.read(),
            maps: context.read(),
          ),
          child: const CreateGroupScreen(),
        ),
      ),
      GoRoute(
        path: Routes.groupDetailsPattern,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ChangeNotifierProvider(
            key: ValueKey('details-$id'),
            create: (context) => GroupDetailsViewModel(
              groupId: id,
              auth: context.read(),
              groups: context.read(),
              requests: context.read(),
              checkIns: context.read(),
              maps: context.read(),
            ),
            child: const GroupDetailsScreen(),
          );
        },
        routes: [
          GoRoute(
            path: 'check-in',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return ChangeNotifierProvider(
                key: ValueKey('check-in-$id'),
                create: (context) => CheckInViewModel(
                  groupId: id,
                  groups: context.read(),
                  location: context.read(),
                  checkIns: context.read(),
                ),
                child: const CheckInScreen(),
              );
            },
          ),
        ],
      ),
    ],
  );
}
