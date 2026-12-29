String? validateLoginPassword(String input) =>
    input.isEmpty ? 'password_required' : null;

String? validateNewPassword(String input) =>
    input.length < 8 ? 'password_min' : null;

String? validatePasswordConfirmation(String password, String confirmation) {
  if (confirmation.isEmpty) return 'confirm_required';
  if (confirmation != password) return 'password_mismatch';
  return null;
}

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

bool isValidOtpCode(String code) => RegExp(r'^[0-9]{6}$').hasMatch(code);

String? validateOtpCode(String code) =>
    isValidOtpCode(code) ? null : 'code_format';

bool isValidEmail(String input) {
  final value = input.trim();
  return value.isNotEmpty &&
      value.length <= 255 &&
      _emailPattern.hasMatch(value);
}

String? validateEmail(String input) {
  final value = input.trim();
  if (value.isEmpty) return 'email_required';
  if (!isValidEmail(value)) return 'email_invalid';
  return null;
}

String? validateName(String input) {
  final value = input.trim();
  if (value.length < 2 || value.length > 100) return 'name';
  return null;
}

bool isValidOptionalEmail(String? input) {
  final value = input?.trim() ?? '';
  if (value.isEmpty) return true;
  return isValidEmail(value);
}
