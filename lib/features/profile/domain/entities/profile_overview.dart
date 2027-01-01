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
    pointsBalance: clearPoints ? null : (pointsBalance ?? this.pointsBalance),
  );
}

class ProfileUpdateInput {
  const ProfileUpdateInput({
    this.name,
    this.email,
    this.clearEmail = false,
    this.locale,
    this.listingTownshipId,
    this.clearListingTownship = false,
    this.listingAddress,
    this.clearListingAddress = false,
    this.listingLocationPrivate,
    this.listingPhonePrivate,
    this.profilePhonePrivate,
  });

  final String? name;
  final String? email;
  final bool clearEmail;
  final String? locale;
  final int? listingTownshipId;
  final bool clearListingTownship;
  final String? listingAddress;
  final bool clearListingAddress;
  final bool? listingLocationPrivate;
  final bool? listingPhonePrivate;
  final bool? profilePhonePrivate;

  bool get isEmpty =>
      name == null &&
      locale == null &&
      !clearEmail &&
      email == null &&
      listingTownshipId == null &&
      !clearListingTownship &&
      listingAddress == null &&
      !clearListingAddress &&
      listingLocationPrivate == null &&
      listingPhonePrivate == null &&
      profilePhonePrivate == null;

  Map<String, dynamic> toJson() => {
    if (profilePhonePrivate != null)
      'profile_phone_private': profilePhonePrivate,
    if (name != null) 'name': name!.trim(),
    if (clearEmail)
      'email': null
    else if (email != null)
      'email': email!.trim().isEmpty ? null : email!.trim(),
    if (locale != null) 'locale': locale,
    if (clearListingTownship)
      'listing_township_id': null
    else if (listingTownshipId != null)
      'listing_township_id': listingTownshipId,
    if (clearListingAddress)
      'listing_address': null
    else if (listingAddress != null)
      'listing_address': listingAddress!.trim().isEmpty
          ? null
          : listingAddress!.trim(),
    if (listingLocationPrivate != null)
      'listing_location_private': listingLocationPrivate,
    if (listingPhonePrivate != null)
      'listing_phone_private': listingPhonePrivate,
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
