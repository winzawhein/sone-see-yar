abstract final class AccountTypes {
  static const individual = 'individual';
  static const business = 'business';
}

class RegisterInput {
  const RegisterInput({
    required this.registrationToken,
    required this.name,
    required this.password,
    required this.passwordConfirmation,
    this.accountType = AccountTypes.individual,
    this.address,
    this.township,
    this.locale = 'en',
    this.deviceName,
    this.platform,
    this.appVersion,
    this.openingHours,
    this.description,
  });

  final String registrationToken;
  final String name;
  final String password;
  final String passwordConfirmation;
  final String accountType;
  final String? address;
  final String? township;
  final String locale;
  final String? deviceName;
  final String? platform;
  final String? appVersion;

  /// Web-parity optional shop fields saved after registration via PUT /me/shop.
  final String? openingHours;
  final String? description;

  bool get isBusiness => accountType == AccountTypes.business;

  bool get hasShopExtras =>
      isBusiness &&
      ((description?.trim().isNotEmpty ?? false) ||
          (openingHours?.trim().isNotEmpty ?? false));
}

class ShopExtrasInput {
  const ShopExtrasInput({
    required this.name,
    required this.address,
    this.township,
    required this.phones,
    required this.descriptionLocale,
    this.descriptionText,
    this.openingHours,
  });

  final String name;
  final String address;
  final String? township;
  final List<String> phones;
  final String descriptionLocale;
  final String? descriptionText;
  final String? openingHours;
}
