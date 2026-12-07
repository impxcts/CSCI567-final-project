/// Form field checks shared by the app's forms.
/// Each returns an error message, or null if the value is fine.
class Validators {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// StudySpot is only for Chico State students. The same domain is checked
  /// in firestore.rules, which is what actually keeps other accounts out.
  static const schoolDomain = 'csuchico.edu';

  /// True for "name@csuchico.edu" in any capitalization. Look-alikes such as
  /// "name@notcsuchico.edu" or "name@csuchico.edu.example.com" don't count.
  static bool isSchoolEmail(String? value) =>
      (value ?? '').trim().toLowerCase().endsWith('@$schoolDomain');

  // Limits match firestore.rules, so the server never rejects a post
  // that the form allowed.
  static const maxClassCodeLength = 20;

  // Usernames: 3 to 20 characters, lowercase letters, numbers and
  // underscores, starting with a letter. Same pattern as firestore.rules.
  static final _usernamePattern = RegExp(r'^[a-z][a-z0-9_]{2,19}$');

  /// Names nobody can take, so no one can pose as the app or the school.
  /// The same list is in firestore.rules.
  static const reservedUsernames = {
    'admin',
    'administrator',
    'moderator',
    'mod',
    'staff',
    'support',
    'help',
    'official',
    'studyspot',
    'chicostate',
    'csuchico',
    'system',
    'root',
    'null',
    'undefined',
  };

  /// How usernames are stored: no spaces, no "@", all lowercase.
  /// "@Jesse_O " and "jesse_o" are the same username.
  static String normalizeUsername(String value) {
    final v = value.trim().toLowerCase();
    return v.startsWith('@') ? v.substring(1) : v;
  }

  static const maxTitleLength = 80;
  static const maxDetailsLength = 300;

  // ---- Accounts ----

  static String? username(String? value) {
    final v = normalizeUsername(value ?? '');
    if (v.isEmpty) return 'Pick a username';
    if (v.length < 3 || v.length > 20) return 'Use 3 to 20 characters';
    if (!RegExp(r'^[a-z]').hasMatch(v)) return 'Start with a letter';
    if (!_usernamePattern.hasMatch(v)) {
      return 'Use only letters, numbers and underscores';
    }
    if (reservedUsernames.contains(v)) return 'That username isn’t available';
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your email';
    if (!_emailPattern.hasMatch(v)) return 'Enter a valid email';
    if (!isSchoolEmail(v)) return 'Use your @$schoolDomain email';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter a password';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  // ---- Study group posts ----

  static String? classCode(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter a class, like CSCI 567';
    if (v.length > maxClassCodeLength) {
      return 'Keep it under $maxClassCodeLength characters';
    }
    return null;
  }

  static String? groupTitle(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Say what you’re studying';
    if (v.length > maxTitleLength) {
      return 'Keep it under $maxTitleLength characters';
    }
    return null;
  }

  static String? groupDetails(String? value) {
    if ((value ?? '').trim().length > maxDetailsLength) {
      return 'Keep it under $maxDetailsLength characters';
    }
    return null;
  }

  /// Start times can't be in the past. A few minutes of slack lets someone
  /// post a group that's starting right now.
  static String? startTime(DateTime start, {DateTime? now}) {
    final current = now ?? DateTime.now();
    if (start.isBefore(current.subtract(const Duration(minutes: 5)))) {
      return 'Pick a time that hasn’t passed yet';
    }
    return null;
  }
}
