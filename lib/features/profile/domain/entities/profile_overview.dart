import '../../../auth/domain/entities/current_user.dart';
import '../../../shop/domain/entities/shop.dart';

class ProfileOverview {
  const ProfileOverview({required this.user, this.shop, this.pointsBalance});

  final CurrentUser user;
  final Shop? shop;
  final int? pointsBalance;

  ProfileOverview copyWith({
    CurrentUser? user,
    Shop? shop,
    int? pointsBalance,
    bool clearShop = false,
    bool clearPoints = false,
  }) => ProfileOverview(
    user: user ?? this.user,
    shop: clearShop ? null : (shop ?? this.shop),
    pointsBalance: clearPoints
        ? null
        : (pointsBalance ?? this.pointsBalance),
  );
}

class ProfileUpdateInput {
  const ProfileUpdateInput({
    this.name,
    this.email,
    this.clearEmail = false,
    this.locale,
  });

  final String? name;
  final String? email;
  final bool clearEmail;
  final String? locale;

  bool get isEmpty =>
      name == null &&
      locale == null &&
      !clearEmail &&
      (email == null || email!.trim().isEmpty && false);

  Map<String, dynamic> toJson() => {
    if (name != null) 'name': name!.trim(),
    if (clearEmail)
      'email': null
    else if (email != null)
      'email': email!.trim().isEmpty ? null : email!.trim(),
    if (locale != null) 'locale': locale,
  };
}

class ProfileMutation<T> {
  const ProfileMutation({required this.data, this.message});
  final T data;
  final String? message;
}

class PhoneOtpChallenge {
  const PhoneOtpChallenge({
    required this.phone,
    required this.expiresIn,
    required this.resendAfter,
  });

  final String phone;
  final int expiresIn;
  final int resendAfter;
}
