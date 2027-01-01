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
      (label ?? '').trim().isEmpty &&
      id == null &&
      townshipId == null;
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

class ProfileTabCounts {
  const ProfileTabCounts({
    this.publicCount = 0,
    this.favoritesCount = 0,
    this.purchasedCount = 0,
    this.privateCount = 0,
    this.soldCount = 0,
    this.rejectCount = 0,
  });

  final int publicCount;
  final int favoritesCount;
  final int purchasedCount;
  final int privateCount;
  final int soldCount;
  final int rejectCount;
}

class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.name,
    this.phone,
    this.pendingEmail,
    this.emailVerifiedAt,
    this.hasPassword = true,
    this.googleLinked = false,
    this.profilePhonePrivate = true,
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
    this.listingTownshipId,
    this.listingAddress,
    this.listingLocationPrivate = false,
    this.listingPhonePrivate = false,
    this.pointsBalance,
    this.tabCounts,
  });

  final String id;
  final String name;
  final String? phone;
  final String? pendingEmail;
  final DateTime? emailVerifiedAt;
  final bool hasPassword, googleLinked, profilePhonePrivate;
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
  final int? listingTownshipId;
  final String? listingAddress;
  final bool listingLocationPrivate;
  final bool listingPhonePrivate;
  final int? pointsBalance;
  final ProfileTabCounts? tabCounts;

  bool get isBusiness => accountType == 'business';
  bool get isSuspended => status == 'suspended';

  CurrentUser copyWith({
    String? name,
    String? phone,
    bool clearPhone = false,
    bool clearEmail = false,
    String? pendingEmail,
    bool clearPendingEmail = false,
    DateTime? emailVerifiedAt,
    bool clearEmailVerification = false,
    bool? hasPassword,
    bool? googleLinked,
    bool? profilePhonePrivate,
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
    int? listingTownshipId,
    bool clearListingTownship = false,
    String? listingAddress,
    bool clearListingAddress = false,
    bool? listingLocationPrivate,
    bool? listingPhonePrivate,
    int? pointsBalance,
    ProfileTabCounts? tabCounts,
  }) => CurrentUser(
    id: id,
    name: name ?? this.name,
    phone: clearPhone ? null : phone ?? this.phone,
    pendingEmail: clearPendingEmail ? null : pendingEmail ?? this.pendingEmail,
    emailVerifiedAt: clearEmailVerification
        ? null
        : emailVerifiedAt ?? this.emailVerifiedAt,
    hasPassword: hasPassword ?? this.hasPassword,
    googleLinked: googleLinked ?? this.googleLinked,
    profilePhonePrivate: profilePhonePrivate ?? this.profilePhonePrivate,
    accountType: accountType ?? this.accountType,
    accountTypeLabel: accountTypeLabel ?? this.accountTypeLabel,
    locale: locale ?? this.locale,
    status: status ?? this.status,
    statusLabel: statusLabel ?? this.statusLabel,
    isVerified: isVerified ?? this.isVerified,
    unreadNotifications: unreadNotifications ?? this.unreadNotifications,
    phoneVerifiedAt: phoneVerifiedAt ?? this.phoneVerifiedAt,
    email: clearEmail ? null : email ?? this.email,
    avatar: avatar ?? this.avatar,
    memberSince: memberSince ?? this.memberSince,
    lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    listingTownshipId: clearListingTownship
        ? null
        : (listingTownshipId ?? this.listingTownshipId),
    listingAddress: clearListingAddress
        ? null
        : (listingAddress ?? this.listingAddress),
    listingLocationPrivate:
        listingLocationPrivate ?? this.listingLocationPrivate,
    listingPhonePrivate: listingPhonePrivate ?? this.listingPhonePrivate,
    pointsBalance: pointsBalance ?? this.pointsBalance,
    tabCounts: tabCounts ?? this.tabCounts,
  );
}
