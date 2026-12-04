import 'package:dio/dio.dart';
import '../data/pakistan_locations.dart';

class InputValidators {
  static String normalizeEmail(String value) => value.trim().toLowerCase();

  static String? requiredText(String? value, {int max = 100, int min = 1}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'This field is required';
    if (text.length < min) return 'Use at least $min characters';
    if (text.length > max) return 'Use at most $max characters';
    return null;
  }

  static String? optionalText(String? value, {required int max}) =>
      (value?.trim().length ?? 0) > max ? 'Use at most $max characters' : null;

  static String? email(String? value) {
    final text = normalizeEmail(value ?? '');
    if (text.length > 254 || text.contains('..')) return 'Enter a valid email address';
    final parts = text.split('@');
    if (parts.length != 2) return 'Enter a valid email address';
    final local = parts[0];
    final labels = parts[1].split('.');
    if (local.length < 3 || local.length > 64 ||
        local.startsWith('.') || local.endsWith('.') ||
        !RegExp(r'^[a-z0-9._%+\-]+$').hasMatch(local) ||
        labels.length < 2 ||
        !RegExp(r'^[a-z]{2,10}$').hasMatch(labels.last)) {
      return 'Enter a valid email address';
    }
    for (final label in labels.take(labels.length - 1)) {
      if (label.length < 2 || label.length > 63 ||
          !RegExp(r'^[a-z0-9](?:[a-z0-9-]*[a-z0-9])$').hasMatch(label)) {
        return 'Enter a valid email address';
      }
    }
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.length < 8 || RegExp(r'\s').hasMatch(text) ||
        !RegExp(r'[A-Z]').hasMatch(text) ||
        !RegExp(r'[a-z]').hasMatch(text) ||
        !RegExp(r'[0-9]').hasMatch(text)) {
      return 'Use 8+ characters with uppercase, lowercase and a digit; no spaces';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) =>
      value == password && (value?.isNotEmpty ?? false)
          ? null : 'Passwords must match';

  static bool _repeated(String text) {
    final compact = text.toLowerCase().replaceAll(RegExp(r"[^\p{L}]", unicode: true), '');
    return compact.isEmpty || compact.split('').toSet().length == 1;
  }

  static String? fullName(String? value) {
    final text = value?.trim() ?? '';
    return requiredText(text, min: 3, max: 50) ??
        (!RegExp(r"^[\p{L} .'-]+$", unicode: true).hasMatch(text) || _repeated(text)
            ? 'Enter a valid full name using letters' : null);
  }

  static String? city(String? value) {
    final text = value?.trim() ?? '';
    return requiredText(text, min: 3, max: 100) ??
        (!RegExp(r'^[a-zA-Z ]+$').hasMatch(text) || _repeated(text) ||
                !RegExp(r'[aeiou]', caseSensitive: false).hasMatch(text) ||
                text.toLowerCase().split(' ').any((word) => word.length >= 4 &&
                  ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'].any((row) => row.contains(word)))
            ? 'Enter a valid city name' : null);
  }

  static String canonicalProvince(String value) =>
      value == 'KPK' || value == 'KP' ? 'Khyber Pakhtunkhwa' : value.trim();

  static String? province(String? value) =>
      pakistanLocations.containsKey(canonicalProvince(value ?? ''))
          ? null : 'Select a province or territory';

  static String? district(String? value, String? province) =>
      (pakistanLocations[canonicalProvince(province ?? '')] ?? [])
              .contains(value?.trim())
          ? null : 'Select a district in your province';

  static String? phone(String? value, {
    bool required = true, bool pakistaniMobileOnly = true,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty && !required) return null;
    return RegExp(r'^(?:03[0-9]{9}|\+923[0-9]{9})$').hasMatch(text)
        ? null : 'Enter a Pakistani mobile: 03XXXXXXXXX or +923XXXXXXXXX';
  }

  static String? normalizePakistaniMobile(String? value) {
    if (phone(value) != null) return null;
    final text = value!.trim();
    return text.startsWith('03') ? '+92${text.substring(1)}' : text;
  }

  static String? decimal(String? value, {
    bool allowZero = false, int wholeDigits = 10, double max = 1000000000,
  }) {
    final text = value?.trim() ?? '';
    if (!RegExp(r'^[0-9]+(\.[0-9]{1,2})?$').hasMatch(text)) {
      return 'Enter a number with at most 2 decimal places';
    }
    final number = double.tryParse(text);
    if (number == null || !number.isFinite || number < 0 ||
        (!allowZero && number == 0)) {
      return allowZero ? 'Must be zero or greater' : 'Must be greater than zero';
    }
    if (number > max || text.split('.').first.length > wholeDigits) {
      return 'Number is too large (maximum $max)';
    }
    return null;
  }

  static String? coordinate(String? value, {required bool latitude}) {
    if (value == null || value.trim().isEmpty) return null;
    final number = double.tryParse(value.trim());
    final limit = latitude ? 90 : 180;
    return number == null || !number.isFinite || number.abs() > limit
        ? 'Enter a value between -$limit and $limit' : null;
  }

  static String firebaseError(String code) => switch (code) {
    'email-already-in-use' => 'This email is already registered. Please sign in.',
    'invalid-email' => 'Enter a valid email address.',
    'weak-password' => 'Choose a stronger password.',
    'user-not-found' => 'No account was found for this email.',
    'wrong-password' || 'invalid-credential' => 'Email or password is incorrect.',
    'too-many-requests' => 'Too many attempts. Please try again later.',
    'network-request-failed' => 'Check your internet connection and try again.',
    _ => 'Authentication failed. Please try again.',
  };

  static String apiError(Object error) {
    if (error is DioException) {
      if (error.response?.statusCode == 400) {
        final data = error.response?.data;
        final messages = <String>[];
        void collect(dynamic value) {
          if (value is String && value.length <= 300) messages.add(value);
          if (value is List) { for (final item in value) { collect(item); } }
          if (value is Map) { for (final item in value.values) { collect(item); } }
        }
        final envelope = data is Map ? data['error'] : null;
        collect(envelope is Map ? envelope['details'] ?? envelope['message'] : data);
        if (messages.isNotEmpty) return messages.take(5).join('\n');
      }
      if (error.response?.statusCode == 401) return 'Please sign in again.';
      if (error.response?.statusCode == 403) {
        final data = error.response?.data;
        final envelope = data is Map ? data['error'] : null;
        final details = envelope is Map ? envelope['details'] : null;
        final detail = details is Map ? details['detail'] : null;
        final message = envelope is Map ? envelope['message'] : null;
        final reason = detail is String ? detail : message;
        final endpoint = error.requestOptions.path;
        if (reason is String && reason.isNotEmpty &&
            reason != 'You do not have permission to perform this action.') {
          return reason;
        }
        return 'Not allowed by the server ($endpoint). Check that you are signed in with the correct account role.';
      }
      if (error.response?.statusCode == 429) return 'Too many requests. Please try again later.';
      if (error.response == null) return 'Check your connection and try again.';
    }
    return 'Could not complete the request. Please try again.';
  }
}
