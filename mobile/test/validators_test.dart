import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/utils/validators.dart';
import 'package:roshan_khet/Core/data/pakistan_locations.dart';

void main() {
  test('email policy and canonicalization', () {
    for (final value in ['e@g.com', 'abc@x.c', 'a@b', 'abc@x.com',
      'abc..def@gmail.com', '.abc@gmail.com', 'abc.@gmail.com',
      'abc@-gmail.com', 'abc@gmail-.com', 'abc@gm ail.com',
      'abc@gmail.123', 'abc@gmail.abcdefghijk', 'ab c@gmail.com']) {
      expect(InputValidators.email(value), isNotNull, reason: value);
    }
    expect(InputValidators.email('ali.khan@gmail.com'), isNull);
    expect(InputValidators.email(' ALI.KHAN@GMAIL.COM '), isNull);
    expect(InputValidators.normalizeEmail(' ALI.KHAN@GMAIL.COM '), 'ali.khan@gmail.com');
  });

  test('registration password and confirmation', () {
    for (final value in ['', 'Abc12', 'abcdefgh1', 'ABCDEFG1',
      'Abcdefgh', 'Abc def1', 'Abcdef1\n']) {
      expect(InputValidators.password(value), isNotNull, reason: value);
    }
    expect(InputValidators.password('Strong123'), isNull);
    expect(InputValidators.confirmPassword('Strong123', 'Strong123'), isNull);
    expect(InputValidators.confirmPassword('Strong124', 'Strong123'), isNotNull);
  });

  test('full name boundaries and character rules', () {
    for (final value in ['', 'Al', 'Ali123', 'aaaa', 'a a a', 'ععع', '...' , 'A' * 51]) {
      expect(InputValidators.fullName(value), isNotNull, reason: value);
    }
    for (final value in [' Ali Khan ', "O'Neil Khan", 'Ali-Khan', 'Dr. Ali', 'علی خان']) {
      expect(InputValidators.fullName(value), isNull, reason: value);
    }
  });

  test('Pakistani phones normalize consistently', () {
    for (final value in ['03001234567', '+923001234567']) {
      expect(InputValidators.phone(value), isNull);
      expect(InputValidators.normalizePakistaniMobile(value), '+923001234567');
    }
    for (final value in ['12345', '0300123456', '04001234567',
      '+924001234567', '+9230012345678', '0300 1234567', '0300123456a']) {
      expect(InputValidators.phone(value), isNotNull, reason: value);
      expect(InputValidators.normalizePakistaniMobile(value), isNull);
    }
  });

  test('locations require district membership and plausible cities', () {
    expect(pakistanLocations.length, 7);
    expect(InputValidators.district('123', 'Punjab'), isNotNull);
    expect(InputValidators.district('Karachi East', 'Punjab'), isNotNull);
    expect(InputValidators.district('Lahore', 'Punjab'), isNull);
    expect(InputValidators.district('Peshawar', 'KPK'), isNull);
    for (final value in ['123', 'asdfgh', 'aaaa', 'b b b', 'Lahore1', 'ab']) {
      expect(InputValidators.city(value), isNotNull, reason: value);
    }
    expect(InputValidators.city('Lahore'), isNull);
    expect(InputValidators.city('Dera Ghazi Khan'), isNull);
  });

  test('numeric formats, finite values and limits', () {
    for (final value in ['0', '-1', 'NaN', 'Infinity', '1e3', '1.234', '1000000001']) {
      expect(InputValidators.decimal(value), isNotNull, reason: value);
    }
    expect(InputValidators.decimal('0.01'), isNull);
    expect(InputValidators.decimal('100', max: 100), isNull);
    expect(InputValidators.decimal('100.01', max: 100), isNotNull);
    expect(InputValidators.coordinate('-90', latitude: true), isNull);
    expect(InputValidators.coordinate('90.1', latitude: true), isNotNull);
    expect(InputValidators.coordinate('180', latitude: false), isNull);
    expect(InputValidators.coordinate('-181', latitude: false), isNotNull);
    expect(InputValidators.coordinate('NaN', latitude: true), isNotNull);
  });

  test('Firebase errors never expose raw exceptions', () {
    for (final code in ['email-already-in-use', 'invalid-email', 'weak-password',
      'user-not-found', 'wrong-password', 'invalid-credential',
      'too-many-requests', 'network-request-failed', 'internal-secret-error']) {
      final message = InputValidators.firebaseError(code);
      expect(message, isNotEmpty);
      expect(message, isNot(contains(code)));
    }
  });
}
