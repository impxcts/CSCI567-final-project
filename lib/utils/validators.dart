/// Form field checks shared by the app's forms.
/// Each returns an error message, or null if the value is fine.
class Validators {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  // Limits match firestore.rules, so the server never rejects a post
  // that the form allowed.
  static const maxClassCodeLength = 20;
  static const maxTitleLength = 80;
  static const maxDetailsLength = 300;

  // ---- Accounts ----

  static String? name(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Enter your name';
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your email';
    if (!_emailPattern.hasMatch(v)) return 'Enter a valid email';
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
