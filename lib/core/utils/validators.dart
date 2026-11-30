/// Form validators. Each returns an error message, or null when the value is valid.
class Validators {
  Validators._();

  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? required(String? value, {String label = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email is required';
    if (!_email.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  /// Optional email: empty is fine, otherwise must look like an email.
  static String? optionalEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    return _email.hasMatch(v) ? null : 'Enter a valid email address';
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < 8) return 'Use at least 8 characters';
    return null;
  }

  static String? Function(String?) minLength(int min, {String label = 'Text'}) {
    return (value) {
      final v = value?.trim() ?? '';
      if (v.isEmpty) return '$label is required';
      if (v.length < min) return '$label must be at least $min characters';
      return null;
    };
  }

  static String? Function(String?) maxLength(int max) {
    return (value) {
      if ((value?.length ?? 0) > max) return 'Keep this under $max characters';
      return null;
    };
  }
}
