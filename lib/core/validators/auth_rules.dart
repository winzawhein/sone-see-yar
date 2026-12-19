String? validateLoginPassword(String input) =>
    input.isEmpty ? 'password_required' : null;

String? validateNewPassword(String input) =>
    input.length < 8 ? 'password_min' : null;

String? validatePasswordConfirmation(String password, String confirmation) {
  if (confirmation.isEmpty) return 'confirm_required';
  if (confirmation != password) return 'password_mismatch';
  return null;
}

bool isValidOtpCode(String code) => RegExp(r'^[0-9]{4,8}$').hasMatch(code);

String? validateOtpCode(String code) =>
    isValidOtpCode(code) ? null : 'code_format';

String? validateName(String input) {
  final value = input.trim();
  if (value.length < 2 || value.length > 100) return 'name';
  return null;
}

bool isValidOptionalEmail(String? input) {
  final value = input?.trim() ?? '';
  if (value.isEmpty) return true;
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value) &&
      value.length <= 255;
}
