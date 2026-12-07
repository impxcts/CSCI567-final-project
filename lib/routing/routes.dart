/// Every screen's address. On the hosted web build these are real URLs,
/// so a link like /groups/abc123 opens that group directly.
abstract final class Routes {
  static const feed = '/';
  static const login = '/login';
  static const signUp = '/sign-up';
  static const chooseUsername = '/choose-username';
  static const loading = '/loading';
  static const account = '/account';
  static const myClasses = '/classes';
  static const createGroup = '/groups/new';
  static const groupDetailsPattern = '/groups/:id';
  static const checkInPattern = '/groups/:id/check-in';

  static String groupDetails(String id) => '/groups/$id';
  static String checkIn(String id) => '/groups/$id/check-in';
}
