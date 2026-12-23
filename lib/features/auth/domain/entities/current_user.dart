class ImageUrls {
  const ImageUrls({this.thumb, this.medium, this.large});
  final String? thumb;
  final String? medium;
  final String? large;
}

class ListingLocationPreference {
  const ListingLocationPreference({
    this.id,
    this.slug,
    this.name,
    this.label,
    this.regionId,
    this.districtId,
    this.townshipId,
  });

  final int? id;
  final String? slug;
  final String? name;
  final String? label;
  final int? regionId;
  final int? districtId;
  final int? townshipId;

  String? get townshipSlug =>
      slug != null && slug!.trim().isNotEmpty ? slug : null;

  bool get isEmpty =>
      (slug ?? '').trim().isEmpty &&
      (name ?? '').trim().isEmpty &&
      (label ?? '').trim().isEmpty;
}

class ListingPreferences {
  const ListingPreferences({
    this.location,
    this.address,
    this.locationPrivate = false,
    this.phonePrivate = false,
  });

  final ListingLocationPreference? location;
  final String? address;
  final bool locationPrivate;
  final bool phonePrivate;

  bool get hasLocation =>
      (location != null && !location!.isEmpty) ||
      (address != null && address!.trim().isNotEmpty);
}

class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.accountType,
    required this.accountTypeLabel,
    required this.locale,
    required this.status,
    required this.statusLabel,
    required this.isVerified,
    required this.unreadNotifications,
    this.phoneVerifiedAt,
    this.email,
    this.avatar,
    this.memberSince,
    this.lastLoginAt,
    this.listingPreferences,
  });

  final String id;
  final String name;
  final String phone;
  final String accountType;
  final String accountTypeLabel;
  final String locale;
  final String status;
  final String statusLabel;
  final bool isVerified;
  final int unreadNotifications;
  final DateTime? phoneVerifiedAt;
  final String? email;
  final ImageUrls? avatar;
  final DateTime? memberSince;
  final DateTime? lastLoginAt;
  final ListingPreferences? listingPreferences;

  bool get isBusiness => accountType == 'business';
  bool get isSuspended => status == 'suspended';

  CurrentUser copyWith({
    String? name,
    String? phone,
    String? accountType,
    String? accountTypeLabel,
    String? locale,
    String? status,
    String? statusLabel,
    bool? isVerified,
    int? unreadNotifications,
    DateTime? phoneVerifiedAt,
    String? email,
    ImageUrls? avatar,
    DateTime? memberSince,
    DateTime? lastLoginAt,
    ListingPreferences? listingPreferences,
  }) => CurrentUser(
    id: id,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    accountType: accountType ?? this.accountType,
    accountTypeLabel: accountTypeLabel ?? this.accountTypeLabel,
    locale: locale ?? this.locale,
    status: status ?? this.status,
    statusLabel: statusLabel ?? this.statusLabel,
    isVerified: isVerified ?? this.isVerified,
    unreadNotifications: unreadNotifications ?? this.unreadNotifications,
    phoneVerifiedAt: phoneVerifiedAt ?? this.phoneVerifiedAt,
    email: email ?? this.email,
    avatar: avatar ?? this.avatar,
    memberSince: memberSince ?? this.memberSince,
    lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    listingPreferences: listingPreferences ?? this.listingPreferences,
  );
}
