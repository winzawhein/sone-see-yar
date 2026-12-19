import 'auth_rules.dart';
import 'phone.dart';

/// Validates the profile name (2–100 characters).
String? validateProfileName(String input) => validateName(input);

/// Validates an optional email address. Empty means remove email.
String? validateProfileEmail(String? input) =>
    isValidOptionalEmail(input) ? null : 'email';

/// Validates the current password field on change-password.
String? validateCurrentPassword(String input) =>
    input.isEmpty ? 'current_password_required' : null;

/// Validates a new password against current password rules.
String? validatePasswordChange({
  required String currentPassword,
  required String newPassword,
  required String confirmation,
}) {
  final base = validateNewPassword(newPassword);
  if (base != null) return base;
  if (newPassword == currentPassword) return 'password_same';
  return validatePasswordConfirmation(newPassword, confirmation);
}

const shopSlugPattern = r'^[a-z0-9]+(?:-[a-z0-9]+)*$';
final _slugRegex = RegExp(shopSlugPattern);
final _facebookRegex = RegExp(
  r'^https://(www\.|m\.|web\.)?(facebook\.com|fb\.com)/',
);

String? validateShopName(String input) {
  final value = input.trim();
  if (value.length < 2 || value.length > 100) return 'shop_name';
  return null;
}

String? validateShopSlug(String input) {
  final value = input.trim();
  if (value.isEmpty) return null;
  if (value.length < 3 || value.length > 60 || !_slugRegex.hasMatch(value)) {
    return 'shop_slug';
  }
  return null;
}

String? validateFacebookUrl(String input) {
  final value = input.trim();
  if (value.isEmpty) return null;
  if (value.length > 255 || !_facebookRegex.hasMatch(value)) {
    return 'facebook_url';
  }
  return null;
}

String? validateShopDescription(String input) =>
    input.length > 2000 ? 'description_max' : null;

String? validateShopAddress(String input) =>
    input.length > 255 ? 'address_max' : null;

String? validateOpeningHours(String input) =>
    input.length > 255 ? 'opening_hours_max' : null;

/// Validates up to 3 Myanmar mobile numbers. Empty strings are ignored.
String? validateShopPhones(List<String> inputs) {
  final nonEmpty = inputs
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toList();
  if (nonEmpty.length > 3) return 'phones_max';
  for (final value in nonEmpty) {
    if (normalizeMyanmarPhone(value) == null) return 'phone';
  }
  return null;
}

String? validateTransactionRef(String input) {
  final value = input.trim();
  if (value.length < 3 || value.length > 100) return 'transaction_ref';
  return null;
}

String? validatePaidAmount(String input) {
  final value = int.tryParse(input.trim());
  if (value == null || value < 1 || value > 999999999) return 'paid_amount';
  return null;
}

String? validatePaymentMethodId(int? id) => id == null ? 'payment_method' : null;
