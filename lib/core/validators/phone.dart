import 'package:flutter/services.dart';

/// Normalizes Myanmar mobile inputs to E.164 (`+959XXXXXXXXX`).
///
/// Accepts `9XXXXXXXXX`, `09XXXXXXXXX`, `959XXXXXXXXX`, `+959XXXXXXXXX` and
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
  }
  if (!RegExp(r'^9\d{9}$').hasMatch(cleaned)) return null;
  return '+95$cleaned';
}

/// Formats national digits as `9 XXX XXX XXX`.
String formatMyanmarPhoneDigits(String input) {
  final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  final limited = digits.length > 10 ? digits.substring(0, 10) : digits;
  final buffer = StringBuffer();
  for (var i = 0; i < limited.length; i++) {
    if (i == 1 || i == 4 || i == 7) buffer.write(' ');
    buffer.write(limited[i]);
  }
  return buffer.toString();
}

/// Extracts the national 10-digit part (or partial input) from any supported
/// format for display in the fixed `+95` field.
String extractMyanmarPhoneDigits(String input) {
  var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  final pasted = input.startsWith('+') || digits.length >= 11;
  if (pasted) {
    if (input.startsWith('+') && digits.startsWith('95')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0')) {
      digits = digits.substring(1);
    } else if (digits.startsWith('95') && digits.length >= 12) {
      digits = digits.substring(2);
    }
  }
  if (digits.startsWith('0')) digits = digits.replaceFirst(RegExp(r'^0+'), '');
  if (digits.length > 10) digits = digits.substring(0, 10);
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
