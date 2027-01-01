import 'dart:developer' as developer;

import '../../../../core/config/environment.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/payload.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/current_user.dart';
import '../../domain/entities/device_registration.dart';
import '../../domain/entities/login_input.dart';
import '../../domain/entities/otp_challenge.dart';
import '../../domain/entities/register_input.dart';
import '../../domain/entities/verification_token.dart';

const _invalid = AppFailure(FailureKind.invalidResponse);

Fields _asMap(Object? raw, String label) {
  if (raw is Fields) return raw;
  developer.log('Invalid $label response shape', name: 'auth');
  throw _invalid;
}

String _string(Fields map, String key) {
  final value = map[key];
  if (value is String && value.isNotEmpty) return value;
  developer.log('Invalid/missing string field $key', name: 'auth');
  throw _invalid;
}

String? _optionalString(Fields map, String key) {
  if (!map.containsKey(key) || map[key] == null) return null;
  final value = map[key];
  if (value is String) return value;
  throw _invalid;
}

bool _bool(Fields map, String key) {
  final value = map[key];
  if (value is bool) return value;
  throw _invalid;
}

int _int(Fields map, String key) {
  final value = map[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw _invalid;
}

int? _optionalInt(Fields map, String key) {
  final value = map[key];
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

bool? _optionalBool(Fields map, String key) {
  if (!map.containsKey(key) || map[key] == null) return null;
  final value = map[key];
  if (value is bool) return value;
  return null;
}

ProfileTabCounts? _tabCounts(Object? raw) {
  if (raw is! Fields) return null;
  int count(String key) {
    final value = raw[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }

  return ProfileTabCounts(
    publicCount: count('public'),
    favoritesCount: count('favorites'),
    purchasedCount: count('purchased'),
    privateCount: count('private'),
    soldCount: count('sold'),
    rejectCount: count('reject'),
  );
}

DateTime _date(Fields map, String key) {
  final value = map[key];
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw _invalid;
}

DateTime? _optionalDate(Fields map, String key) {
  final value = map[key];
  if (value == null) return null;
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw _invalid;
}

ImageUrls? _optionalImage(Fields map, String key) {
  final value = map[key];
  if (value == null) return null;
  final image = _asMap(value, key);
  return ImageUrls(
    thumb: _optionalString(image, 'thumb'),
    medium: _optionalString(image, 'medium'),
    large: _optionalString(image, 'large'),
  );
}

String _deviceName(String? platform) {
  final effectivePlatform = platform ?? Environment.apiPlatform;
  return 'Sone See Yar $effectivePlatform';
}

abstract final class AuthDtos {
  static Fields loginRequest(LoginInput input) {
    final platform = input.platform ?? Environment.apiPlatform;
    return {
      if (input.isEmail)
        'email': input.email!.trim().toLowerCase()
      else
        'phone': input.phone,
      'password': input.password,
      'device_name': input.deviceName ?? _deviceName(platform),
      'platform': platform,
      'app_version': input.appVersion ?? Environment.version,
    };
  }

  static Fields googleLoginRequest({
    required String idToken,
    String? deviceName,
    String? platform,
    String? appVersion,
  }) {
    final effectivePlatform = platform ?? Environment.apiPlatform;
    return {
      'id_token': idToken,
      'device_name': deviceName ?? _deviceName(effectivePlatform),
      'platform': effectivePlatform,
      'app_version': appVersion ?? Environment.version,
    };
  }

  static Fields emailRequest(String email) => {
    'email': email.trim().toLowerCase(),
  };

  static Fields registerRequest(RegisterInput input) {
    final platform = input.platform ?? Environment.apiPlatform;
    return {
      'registration_token': input.registrationToken,
      'name': input.name,
      'password': input.password,
      'password_confirmation': input.passwordConfirmation,
      'account_type': input.accountType,
      if (input.isBusiness && (input.address?.trim().isNotEmpty ?? false))
        'address': input.address!.trim(),
      if (input.isBusiness &&
          input.township != null &&
          input.township!.isNotEmpty)
        'township': input.township,
      'locale': input.locale,
      'device_name': input.deviceName ?? _deviceName(platform),
      'platform': platform,
      'app_version': input.appVersion ?? Environment.version,
    };
  }

  static Fields shopExtrasRequest(ShopExtrasInput input) {
    final description = input.descriptionText?.trim();
    final openingHours = input.openingHours?.trim();
    final phones = input.phones
        .map((phone) => phone.trim())
        .where((phone) => phone.isNotEmpty)
        .toList();
    return {
      'name': input.name,
      'address': input.address,
      if (input.township != null && input.township!.isNotEmpty)
        'township': input.township,
      if (phones.isNotEmpty) 'phones': phones,
      if (description != null && description.isNotEmpty)
        'description': {input.descriptionLocale: description},
      if (openingHours != null && openingHours.isNotEmpty)
        'opening_hours': openingHours,
    };
  }

  static Fields resetPasswordRequest({
    required String resetToken,
    required String password,
  }) => {
    'reset_token': resetToken,
    'password': password,
    'password_confirmation': password,
  };

  static Fields deviceRequest({
    required String fcmToken,
    required String platform,
    required String appVersion,
  }) => {
    'fcm_token': fcmToken,
    'platform': platform,
    'app_version': appVersion,
  };

  static CurrentUser currentUser(Object? raw) {
    final map = _asMap(raw, 'current user');
    return CurrentUser(
      id: _string(map, 'id'),
      name: _string(map, 'name'),
      phone: _optionalString(map, 'phone'),
      profilePhonePrivate: _optionalBool(map, 'profile_phone_private') ?? true,
      accountType: _string(map, 'account_type'),
      accountTypeLabel: _string(map, 'account_type_label'),
      locale: _string(map, 'locale'),
      status: _string(map, 'status'),
      statusLabel: _string(map, 'status_label'),
      isVerified: _bool(map, 'is_verified'),
      unreadNotifications: _int(map, 'unread_notifications'),
      phoneVerifiedAt: _optionalDate(map, 'phone_verified_at'),
      email: _optionalString(map, 'email'),
      pendingEmail: _optionalString(map, 'pending_email'),
      emailVerifiedAt: _optionalDate(map, 'email_verified_at'),
      hasPassword: _optionalBool(map, 'has_password') ?? true,
      googleLinked: _optionalBool(map, 'google_linked') ?? false,
      avatar: _optionalImage(map, 'avatar'),
      memberSince: _date(map, 'member_since'),
      lastLoginAt: _optionalDate(map, 'last_login_at'),
      listingTownshipId: _optionalInt(map, 'listing_township_id'),
      listingAddress: _optionalString(map, 'listing_address'),
      listingLocationPrivate:
          _optionalBool(map, 'listing_location_private') ?? false,
      listingPhonePrivate: _optionalBool(map, 'listing_phone_private') ?? false,
      pointsBalance: _optionalInt(map, 'points_balance'),
      tabCounts: _tabCounts(map['tab_counts']),
    );
  }

  static AuthSession authSession(Payload payload) {
    final map = _asMap(payload.data, 'auth session');
    final token = _string(map, 'access_token');
    final tokenType = _string(map, 'token_type');
    final days = _int(map, 'expires_after_inactive_days');
    final user = currentUser(map['user']);
    return AuthSession(
      accessToken: token,
      tokenType: tokenType,
      expiresAfterInactiveDays: days,
      user: user,
    );
  }

  static OtpChallenge otpChallenge(Payload payload) {
    final map = _asMap(payload.data, 'otp challenge');
    return OtpChallenge(
      phone: _optionalString(map, 'phone'),
      email: _optionalString(map, 'email'),
      expiresIn: _int(map, 'expires_in'),
      resendAfter: _int(map, 'resend_after'),
    );
  }

  static VerificationToken verificationToken(
    Payload payload, {
    required String tokenKey,
  }) {
    final map = _asMap(payload.data, 'verification token');
    return VerificationToken(
      token: _string(map, tokenKey),
      expiresIn: _int(map, 'expires_in'),
    );
  }

  static RegisteredDevice device(Payload payload) {
    final map = _asMap(payload.data, 'device');
    return RegisteredDevice(
      id: _string(map, 'id'),
      deviceName: _string(map, 'device_name'),
      platform: _string(map, 'platform'),
      appVersion: _string(map, 'app_version'),
      pushEnabled: _bool(map, 'push_enabled'),
      isCurrent: _bool(map, 'is_current'),
      lastSeenAt: _optionalDate(map, 'last_seen_at'),
      createdAt: _optionalDate(map, 'created_at'),
    );
  }
}
