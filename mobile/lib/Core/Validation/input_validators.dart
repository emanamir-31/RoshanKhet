class InputValidators {
  /// Required human-readable text. Trimming is for validation only; callers
  /// decide whether surrounding whitespace is meaningful when saving.
  static String? requiredText(String? value, {int max = 100}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'This field is required';
    if (text.length > max) return 'Use at most $max characters';
    return null;
  }

  static String? optionalText(String? value, {required int max}) {
    final text = value?.trim() ?? '';
    if (text.length > max) return 'Use at most $max characters';
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty || text.length > 254) return 'Enter a valid email address';
    // Keep this deliberately compatible with ordinary international email
    // addresses while rejecting whitespace, missing labels and empty domains.
    return RegExp(r'^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$').hasMatch(text)
        ? null
        : 'Enter a valid email address';
  }

  /// Validate a Pakistani mobile in local or international notation, or a
  /// generic international phone when [pakistaniMobileOnly] is false.
  static String? phone(
    String? value, {
    bool required = true,
    bool pakistaniMobileOnly = false,
  }) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return required ? 'Enter a phone number' : null;
    if (raw.startsWith('-')) return 'Enter a valid phone number';
    final compact = raw.replaceAll(RegExp(r'[\s()-]'), '');
    if (pakistaniMobileOnly) {
      return RegExp(r'^(?:03\d{9}|\+923\d{9})$').hasMatch(compact)
          ? null
          : 'Enter a valid Pakistani mobile number';
    }
    return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(compact)
        ? null
        : 'Enter a valid phone number (7-15 digits)';
  }

  static String? decimal(
    String? value, {
    bool allowZero = false,
    int wholeDigits = 10,
  }) {
    final text = value?.trim() ?? '';
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) {
      return 'Enter a number with at most 2 decimal places';
    }
    final number = double.tryParse(text);
    if (number == null ||
        !number.isFinite ||
        number < 0 ||
        (!allowZero && number == 0)) {
      return allowZero
          ? 'Must be zero or greater'
          : 'Must be greater than zero';
    }
    if (text.split('.').first.length > wholeDigits) {
      return 'Number is too large';
    }
    return null;
  }

  static String? normalizePakistaniMobile(String? value) {
    if (phone(value, pakistaniMobileOnly: true) != null) return null;
    final compact = value!.trim().replaceAll(RegExp(r'[\s()-]'), '');
    return compact.startsWith('03') ? '+92${compact.substring(1)}' : compact;
  }
}
