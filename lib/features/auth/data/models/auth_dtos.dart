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

ListingPreferences? _listingPreferences(Object? raw) {
  if (raw is! Fields) return null;
  final locationRaw = raw['location'];
  ListingLocationPreference? location;
  if (locationRaw is Fields) {
    final region = locationRaw['region'] is Fields
        ? locationRaw['region'] as Fields
        : const <String, dynamic>{};
    final district = locationRaw['district'] is Fields
        ? locationRaw['district'] as Fields
        : const <String, dynamic>{};
    final township = locationRaw['township'] is Fields
        ? locationRaw['township'] as Fields
        : const <String, dynamic>{};
    location = ListingLocationPreference(
      id: _optionalInt(locationRaw, 'id'),
      slug:
          _optionalString(locationRaw, 'slug') ??
          _optionalString(township, 'slug'),
      name:
          _optionalString(locationRaw, 'name') ??
          _optionalString(township, 'name'),
      label: _optionalString(locationRaw, 'label'),
      regionId: _optionalInt(region, 'id'),
      districtId: _optionalInt(district, 'id'),
      townshipId:
          _optionalInt(township, 'id') ?? _optionalInt(locationRaw, 'id'),
    );
  }
  return ListingPreferences(
    location: location,
    address: _optionalString(raw, 'address'),
    locationPrivate: raw['location_private'] == true,
    phonePrivate: raw['phone_private'] == true,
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
      'phone': input.phone,
      'password': input.password,
      'device_name': input.deviceName ?? _deviceName(platform),
      'platform': platform,
      'app_version': input.appVersion ?? Environment.version,
    };
  }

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
    return {
      'name': input.name,
      'address': input.address,
      if (input.township != null && input.township!.isNotEmpty)
        'township': input.township,
      'phones': input.phones,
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
      phone: _string(map, 'phone'),
      accountType: _string(map, 'account_type'),
      accountTypeLabel: _string(map, 'account_type_label'),
      locale: _string(map, 'locale'),
      status: _string(map, 'status'),
      statusLabel: _string(map, 'status_label'),
      isVerified: _bool(map, 'is_verified'),
      unreadNotifications: _int(map, 'unread_notifications'),
      phoneVerifiedAt: _optionalDate(map, 'phone_verified_at'),
      email: _optionalString(map, 'email'),
      avatar: _optionalImage(map, 'avatar'),
      memberSince: _date(map, 'member_since'),
      lastLoginAt: _optionalDate(map, 'last_login_at'),
      listingPreferences: _listingPreferences(map['listing_preferences']),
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
      phone: _string(map, 'phone'),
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
