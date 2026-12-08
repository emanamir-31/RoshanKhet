import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import '../Localization/app_language.dart';
import '../data/pakistan_locations.dart';

class InputValidators {
  static bool get _ur => AppLanguageController.instance.isUrdu;

  static String normalizeEmail(String value) => value.trim().toLowerCase();

  static final TextInputFormatter fullNameInputFormatter =
      FilteringTextInputFormatter.allow(RegExp(r'[\p{L} ]', unicode: true));

  static String? requiredText(String? value, {int max = 100, int min = 1}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return _ur ? 'یہ خانہ لازمی ہے' : 'This field is required';
    if (text.length < min) {
      return _ur ? 'کم از کم $min حروف درج کریں' : 'Use at least $min characters';
    }
    if (text.length > max) {
      return _ur ? 'زیادہ سے زیادہ $max حروف درج کریں' : 'Use at most $max characters';
    }
    return null;
  }

  static String? optionalText(String? value, {required int max}) =>
      (value?.trim().length ?? 0) > max
          ? (_ur ? 'زیادہ سے زیادہ $max حروف درج کریں' : 'Use at most $max characters')
          : null;

  static String? email(String? value) {
    final invalid = _ur
        ? 'براہ کرم جی میل ایڈریس درج کریں (example@gmail.com)'
        : 'Please enter a Gmail address (example@gmail.com).';
    final text = normalizeEmail(value ?? '');
    final parts = text.split('@');
    if (parts.length != 2 || parts[1] != 'gmail.com') return invalid;
    final local = parts[0];
    if (local.length < 6 || local.length > 30 ||
        !RegExp(r'^[a-z0-9.]+$').hasMatch(local) ||
        local.startsWith('.') || local.endsWith('.') || local.contains('..')) {
      return invalid;
    }
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.length < 8 || RegExp(r'\s').hasMatch(text) ||
        !RegExp(r'[A-Z]').hasMatch(text) ||
        !RegExp(r'[a-z]').hasMatch(text) ||
        !RegExp(r'[0-9]').hasMatch(text)) {
      return _ur
          ? 'بغیر وقفے کے 8+ حروف، بڑے و چھوٹے حروف اور عدد استعمال کریں'
          : 'Use 8+ characters with uppercase, lowercase and a digit; no spaces';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) =>
      value == password && (value?.isNotEmpty ?? false)
          ? null
          : (_ur ? 'پاس ورڈز مماثل ہونے چاہئیں' : 'Passwords must match');

  static bool _repeated(String text) {
    final compact = text.toLowerCase().replaceAll(RegExp(r"[^\p{L}]", unicode: true), '');
    return compact.isEmpty || compact.split('').toSet().length == 1;
  }

  static String? fullName(String? value) {
    final text = value?.trim() ?? '';
    return requiredText(text, min: 2, max: 50) ??
        (!RegExp(r'^\p{L}+(?: \p{L}+)*$', unicode: true).hasMatch(text)
            ? (_ur
                ? 'نام میں صرف حروف اور ایک ایک خالی جگہ استعمال کریں'
                : 'Name can only contain letters and spaces.')
            : null);
  }

  static String? city(String? value) {
    final text = value?.trim() ?? '';
    return requiredText(text, min: 3, max: 100) ??
        (!RegExp(r'^[a-zA-Z ]+$').hasMatch(text) || _repeated(text) ||
                !RegExp(r'[aeiou]', caseSensitive: false).hasMatch(text) ||
                text.toLowerCase().split(' ').any((word) => word.length >= 4 &&
                  ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'].any((row) => row.contains(word)))
            ? (_ur ? 'درست شہر کا نام درج کریں' : 'Enter a valid city name')
            : null);
  }

  static String canonicalProvince(String value) =>
      value == 'KPK' || value == 'KP' ? 'Khyber Pakhtunkhwa' : value.trim();

  static String? province(String? value) =>
      pakistanLocations.containsKey(canonicalProvince(value ?? ''))
          ? null
          : (_ur ? 'صوبہ یا علاقہ منتخب کریں' : 'Select a province or territory');

  static String? district(String? value, String? province) =>
      (pakistanLocations[canonicalProvince(province ?? '')] ?? [])
              .contains(value?.trim())
          ? null
          : (_ur ? 'اپنے صوبے کا ضلع منتخب کریں' : 'Select a district in your province');

  static String? phone(String? value, {
    bool required = true, bool pakistaniMobileOnly = true,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty && !required) return null;
    final compact = text.replaceAll(RegExp(r'[\s\-()]'), '');
    final allowedCharacters = RegExp(r'^\+?[0-9]+$').hasMatch(compact);
    final validPakistaniMobile =
        RegExp(r'^(?:03[0-9]{9}|\+923[0-9]{9})$').hasMatch(compact);
    return allowedCharacters && validPakistaniMobile
        ? null
        : (_ur
            ? 'پاکستانی موبائل نمبر درج کریں: 11 ہندسے، 03 سے شروع ہو، یا +923XXXXXXXXX'
            : 'Enter a valid Pakistani mobile number (11 digits starting with 03).');
  }

  static String? normalizePakistaniMobile(String? value) {
    if (phone(value) != null) return null;
    final compact = value!.trim().replaceAll(RegExp(r'[\s\-()]'), '');
    return compact.startsWith('+92') ? '0${compact.substring(3)}' : compact;
  }

  static String? decimal(String? value, {
    bool allowZero = false, int wholeDigits = 10, double max = 1000000000,
  }) {
    final text = value?.trim() ?? '';
    if (!RegExp(r'^[0-9]+(\.[0-9]{1,2})?$').hasMatch(text)) {
      return _ur
          ? 'زیادہ سے زیادہ 2 اعشاری ہندسوں والا عدد درج کریں'
          : 'Enter a number with at most 2 decimal places';
    }
    final number = double.tryParse(text);
    if (number == null || !number.isFinite || number < 0 ||
        (!allowZero && number == 0)) {
      return allowZero
          ? (_ur ? 'صفر یا اس سے بڑا ہونا چاہیے' : 'Must be zero or greater')
          : (_ur ? 'صفر سے بڑا ہونا چاہیے' : 'Must be greater than zero');
    }
    if (number > max || text.split('.').first.length > wholeDigits) {
      return _ur ? 'عدد بہت بڑا ہے (زیادہ سے زیادہ $max)' : 'Number is too large (maximum $max)';
    }
    return null;
  }

  static String? coordinate(String? value, {required bool latitude}) {
    if (value == null || value.trim().isEmpty) return null;
    final number = double.tryParse(value.trim());
    final limit = latitude ? 90 : 180;
    return number == null || !number.isFinite || number.abs() > limit
        ? (_ur ? '-$limit اور $limit کے درمیان قدر درج کریں' : 'Enter a value between -$limit and $limit')
        : null;
  }

  static String firebaseError(String code) => switch (code) {
    'email-already-in-use' => _ur ? 'یہ ای میل پہلے سے رجسٹرڈ ہے۔ براہ کرم سائن ان کریں۔' : 'This email is already registered. Please sign in.',
    'invalid-email' => _ur ? 'درست ای میل ایڈریس درج کریں۔' : 'Enter a valid email address.',
    'weak-password' => _ur ? 'مضبوط پاس ورڈ منتخب کریں۔' : 'Choose a stronger password.',
    'user-not-found' => _ur ? 'اس ای میل کے لیے کوئی اکاؤنٹ نہیں ملا۔' : 'No account was found for this email.',
    'wrong-password' || 'invalid-credential' => _ur ? 'ای میل یا پاس ورڈ غلط ہے۔' : 'Email or password is incorrect.',
    'too-many-requests' => _ur ? 'بہت زیادہ کوششیں کی گئیں۔ براہ کرم بعد میں دوبارہ کوشش کریں۔' : 'Too many attempts. Please try again later.',
    'network-request-failed' => _ur ? 'اپنا انٹرنیٹ کنکشن چیک کریں اور دوبارہ کوشش کریں۔' : 'Check your internet connection and try again.',
    _ => _ur ? 'توثیق ناکام ہو گئی۔ براہ کرم دوبارہ کوشش کریں۔' : 'Authentication failed. Please try again.',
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
      if (error.response?.statusCode == 401) {
        return _ur ? 'براہ کرم دوبارہ سائن ان کریں۔' : 'Please sign in again.';
      }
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
        return _ur
            ? 'سرور کی جانب سے اجازت نہیں ($endpoint)۔ چیک کریں کہ آپ درست اکاؤنٹ رول سے لاگ ان ہیں۔'
            : 'Not allowed by the server ($endpoint). Check that you are signed in with the correct account role.';
      }
      if (error.response?.statusCode == 429) {
        return _ur ? 'بہت زیادہ درخواستیں۔ براہ کرم بعد میں دوبارہ کوشش کریں۔' : 'Too many requests. Please try again later.';
      }
      if (error.response == null) {
        return _ur ? 'اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔' : 'Check your connection and try again.';
      }
    }
    return _ur ? 'درخواست مکمل نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔' : 'Could not complete the request. Please try again.';
  }
}
