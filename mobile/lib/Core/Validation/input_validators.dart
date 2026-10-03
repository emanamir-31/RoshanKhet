class InputValidators {
  static String? requiredText(String? value, {int max = 100}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Required';
    if (text.length > max) return 'Use at most $max characters';
    return null;
  }
  static String? email(String? value) {
    if (requiredText(value, max: 254) != null) return 'Enter a valid email address';
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value!.trim()) ? null : 'Enter a valid email address';
  }
  static String? phone(String? value) {
    if ((value ?? '').trim().startsWith('-')) return 'Enter a valid phone number';
    final phone = (value ?? '').trim().replaceAll(RegExp(r'[\s()-]'), '');
    return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone) ? null : 'Enter a valid phone number (7-15 digits)';
  }
  static String? decimal(String? value, {bool allowZero = false, int wholeDigits = 10}) {
    final text = value?.trim() ?? '';
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) return 'Enter a number with at most 2 decimal places';
    final number = double.tryParse(text);
    if (number == null || !number.isFinite || number < 0 || (!allowZero && number == 0)) return allowZero ? 'Must be zero or greater' : 'Must be greater than zero';
    if (text.split('.').first.length > wholeDigits) return 'Number is too large';
    return null;
  }
}
