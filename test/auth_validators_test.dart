import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/core/config/environment.dart';
import 'package:sone_see_yar/core/validators/auth_rules.dart';
import 'package:sone_see_yar/core/validators/phone.dart';
import 'package:sone_see_yar/features/auth/application/services/auth_deep_link_guard.dart';

void main() {
  group('Myanmar phone normalization', () {
    test('accepts all documented formats and returns E.164', () {
      for (final input in [
        '09791234567',
        '959791234567',
        '+95 9 791 234 567',
        '9 791 234 567',
        '+959791234567',
        '09 791 234 567',
      ]) {
        expect(normalizeMyanmarPhone(input), '+959791234567', reason: input);
      }
    });

    test('accepts the 9-digit part typed after the 09 prefix', () {
      expect(normalizeMyanmarPhone('791234567'), '+959791234567');
      expect(normalizeMyanmarPhone('776034677'), '+959776034677');
      expect(normalizeMyanmarPhone('977603467'), '+959977603467');
    });

    test('rejects invalid numbers', () {
      for (final input in [
        '',
        '12345',
        '0112345678',
        '097912345',
        '+951234567890',
        '09abc1234567',
        '97912345678',
      ]) {
        expect(normalizeMyanmarPhone(input), isNull, reason: input);
      }
    });

    test('formats the part after 09 and extracts pasted input', () {
      expect(formatMyanmarPhoneDigits('791234567'), '791 234 567');
      expect(formatMyanmarPhoneDigits('79'), '79');
      expect(extractMyanmarPhoneDigits('09791234567'), '791234567');
      expect(extractMyanmarPhoneDigits('959791234567'), '791234567');
      expect(extractMyanmarPhoneDigits('+95 9 791 234 567'), '791234567');
      expect(extractMyanmarPhoneDigits('9 791 234 567'), '791234567');
      expect(extractMyanmarPhoneDigits('791 234 567'), '791234567');
    });

    test('input formatter groups and limits digits', () {
      const formatter = MyanmarPhoneInputFormatter();
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '09791234567'),
      );
      expect(result.text, '791 234 567');
      final long = formatter.formatEditUpdate(
        result,
        TextEditingValue(text: '${result.text}999'),
      );
      expect(long.text, '791 234 567');
    });
  });

  group('Auth rules', () {
    test('login password only requires non-empty', () {
      expect(validateLoginPassword(''), 'password_required');
      expect(validateLoginPassword('a'), isNull);
      expect(validateLoginPassword('secret-pass'), isNull);
    });

    test('new password requires 8 characters and confirmation', () {
      expect(validateNewPassword('short'), 'password_min');
      expect(validateNewPassword('12345678'), isNull);
      expect(validatePasswordConfirmation('12345678', ''), 'confirm_required');
      expect(
        validatePasswordConfirmation('12345678', '12345679'),
        'password_mismatch',
      );
      expect(validatePasswordConfirmation('12345678', '12345678'), isNull);
    });

    test('OTP is exactly 6 digits', () {
      expect(isValidOtpCode('123456'), isTrue);
      expect(isValidOtpCode('1234'), isFalse);
      expect(isValidOtpCode('12345678'), isFalse);
      expect(isValidOtpCode('123'), isFalse);
      expect(isValidOtpCode('12a456'), isFalse);
      expect(validateOtpCode('12'), 'code_format');
      expect(validateOtpCode('123456'), isNull);
    });

    test('email validation and name', () {
      expect(validateName(' A '), 'name');
      expect(validateName('Ko Aung'), isNull);
      expect(validateName('a' * 101), 'name');
      expect(validateEmail(''), 'email_required');
      expect(validateEmail('not-an-email'), 'email_invalid');
      expect(validateEmail('user@example.com'), isNull);
      expect(validateEmail(' Aung@Example.com '), isNull);
      expect(isValidOptionalEmail(null), isTrue);
      expect(isValidOptionalEmail(''), isTrue);
      expect(isValidOptionalEmail('not-an-email'), isFalse);
      expect(isValidOptionalEmail('user@example.com'), isTrue);
    });
  });

  group('safeNext and route classification', () {
    test('accepts safe internal paths including query', () {
      expect(safeNext('/favorites'), '/favorites');
      expect(safeNext('/profile?tab=public'), '/profile?tab=public');
      expect(safeNext('/profile/settings'), '/profile/settings');
      expect(safeNext('/chat/abc?x=1'), '/chat/abc?x=1');
      expect(safeNext('/alerts'), '/alerts');
      expect(safeNext('/home'), '/home');
      expect(safeNext('/pages/terms'), '/pages/terms');
      expect(safeNext('/listings/01ABC'), '/listings/01ABC');
      expect(safeNext('/sell'), '/sell');
    });

    test('rejects unsafe or unknown targets', () {
      for (final input in [
        null,
        '',
        'https://evil.example/favorites',
        '//evil.example/favorites',
        '/login',
        '/register',
        '/forgot-password',
        '/login?next=/favorites',
        '/unknown',
        '/profile/../login',
        '/\\evil',
        'favorites',
      ]) {
        expect(safeNext(input), isNull, reason: '$input');
      }
    });

    test('route classification', () {
      expect(isAuthPath('/login'), isTrue);
      expect(isAuthPath('/register'), isTrue);
      expect(isAuthPath('/forgot-password'), isTrue);
      expect(isAuthPath('/profile'), isFalse);

      expect(isPrivatePath('/favorites'), isTrue);
      expect(isPrivatePath('/alerts'), isTrue);
      expect(isPrivatePath('/alerts/settings'), isTrue);
      expect(isPrivatePath('/notifications'), isTrue);
      expect(isPrivatePath('/settings'), isTrue);
      expect(isPrivatePath('/chat'), isTrue);
      expect(isPrivatePath('/chat/abc'), isTrue);
      expect(isPrivatePath('/messages/abc'), isTrue);
      expect(isPrivatePath('/publish'), isTrue);
      expect(isPrivatePath('/sell'), isTrue);
      expect(isPrivatePath('/profile/settings'), isTrue);
      expect(isPrivatePath('/profile'), isFalse);
      expect(isPrivatePath('/profile?tab=public'), isFalse);
      expect(isPrivatePath('/'), isFalse);
      expect(isPrivatePath('/listings/123'), isFalse);
    });
  });

  test('Environment.apiPlatform is lowercase backend value', () {
    expect(Environment.apiPlatform, isIn(['android', 'ios', 'web']));
    expect(Environment.platform, Environment.apiPlatform);
  });
}
