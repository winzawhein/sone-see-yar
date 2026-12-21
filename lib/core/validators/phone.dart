import 'package:flutter/services.dart';

/// Normalizes Myanmar mobile inputs to E.164 (`+959XXXXXXXXX`).
///
/// Accepts the 9-digit part typed after the `09` field prefix,
/// `9XXXXXXXXX`, `09XXXXXXXXX`, `959XXXXXXXXX`, `+959XXXXXXXXX` and
/// spaced/hyphenated variants. Returns `null` when the input is not a valid
/// Myanmar mobile number.
String? normalizeMyanmarPhone(String input) {
  var cleaned = input.trim().replaceAll(RegExp(r'[\s\-().]'), '');
  if (cleaned.isEmpty) return null;
  if (cleaned.startsWith('+')) {
    if (!cleaned.startsWith('+95')) return null;
    cleaned = cleaned.substring(3);
  } else if (cleaned.startsWith('0')) {
    if (cleaned.length != 11) return null;
    cleaned = cleaned.substring(1);
  } else if (cleaned.startsWith('95') && cleaned.length == 12) {
    cleaned = cleaned.substring(2);
  } else if (cleaned.length == 9) {
    // `09` is a fixed prefix in the phone field, so a bare 9-digit input is
    // the part after it. The mobile `9` still belongs in the E.164 value.
    cleaned = '9$cleaned';
  }
  if (!RegExp(r'^9\d{9}$').hasMatch(cleaned)) return null;
  return '+95$cleaned';
}

/// Formats the 9-digit part typed after the `09` prefix as `XXX XXX XXX`.
String formatMyanmarPhoneDigits(String input) {
  final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  final limited = digits.length > 9 ? digits.substring(0, 9) : digits;
  final buffer = StringBuffer();
  for (var i = 0; i < limited.length; i++) {
    if (i == 3 || i == 6) buffer.write(' ');
    buffer.write(limited[i]);
  }
  return buffer.toString();
}

/// Extracts the 9-digit part (or partial input) shown after the fixed `09`
/// prefix from any supported format.
String extractMyanmarPhoneDigits(String input) {
  var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  final cleaned = input.trim().replaceAll(RegExp(r'[\s\-().]'), '');
  final looksLikeFullNumber =
      cleaned.startsWith('+') || digits.startsWith('0') || digits.length >= 10;
  if (looksLikeFullNumber) {
    if (cleaned.startsWith('+') && digits.startsWith('95')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0')) {
      digits = digits.substring(1);
    } else if (digits.startsWith('95') && digits.length >= 12) {
      digits = digits.substring(2);
    }
    if (digits.length >= 10 && digits.startsWith('9')) {
      digits = digits.substring(1);
    }
  }
  if (digits.length > 9) digits = digits.substring(0, 9);
  return digits;
}

class MyanmarPhoneInputFormatter extends TextInputFormatter {
  const MyanmarPhoneInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = extractMyanmarPhoneDigits(newValue.text);
    final formatted = formatMyanmarPhoneDigits(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
