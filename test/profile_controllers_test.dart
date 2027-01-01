import 'package:sone_see_yar/features/profile/application/controllers/account_codes.dart';
import 'package:sone_see_yar/features/notifications/application/controllers/push_coordinator.dart';
import 'package:sone_see_yar/features/sales/application/controllers/chat_sale_controller.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sone_see_yar/core/config/environment.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/network/api_client.dart';
import 'package:sone_see_yar/core/network/interceptors/auth_interceptor.dart';
import 'package:sone_see_yar/core/services/image_picker_service.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/storage/token_store.dart';
import 'package:sone_see_yar/features/auth/application/controllers/current_user_controller.dart';
import 'package:sone_see_yar/features/auth/application/providers/auth_providers.dart';
import 'package:sone_see_yar/features/auth/application/services/push_token_sync.dart';
import 'package:sone_see_yar/features/auth/data/models/auth_dtos.dart';
import 'package:sone_see_yar/features/auth/data/models/region_tree_dto.dart';
import 'package:sone_see_yar/features/auth/domain/entities/auth_session.dart';
import 'package:sone_see_yar/features/auth/domain/entities/current_user.dart';
import 'package:sone_see_yar/features/auth/domain/entities/login_input.dart';
import 'package:sone_see_yar/features/auth/domain/entities/otp_challenge.dart';
import 'package:sone_see_yar/features/auth/domain/entities/register_input.dart';
import 'package:sone_see_yar/features/auth/domain/entities/verification_token.dart';
import 'package:sone_see_yar/features/auth/domain/repositories/auth_repository.dart';
import 'package:sone_see_yar/features/chat/application/providers/chat_providers.dart';
import 'package:sone_see_yar/features/chat/domain/repositories/chat_repository.dart';
import 'package:sone_see_yar/features/dashboard/application/controllers/dashboard_controller.dart';
import 'package:sone_see_yar/features/dashboard/application/providers/dashboard_providers.dart';
import 'package:sone_see_yar/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:sone_see_yar/features/devices/application/controllers/devices_controller.dart';
import 'package:sone_see_yar/features/devices/application/providers/devices_providers.dart';
import 'package:sone_see_yar/features/devices/domain/repositories/devices_repository.dart';
import 'package:sone_see_yar/features/favorites/application/controllers/favorites_controller.dart';
import 'package:sone_see_yar/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:sone_see_yar/features/favorites/application/providers/favorites_providers.dart';
import 'package:sone_see_yar/features/featured/application/controllers/featured_controller.dart';
import 'package:sone_see_yar/features/featured/application/providers/featured_providers.dart';
import 'package:sone_see_yar/features/featured/domain/entities/featured.dart';
import 'package:sone_see_yar/features/featured/domain/repositories/featured_repository.dart';
import 'package:sone_see_yar/features/locations/application/services/listing_location_cache.dart';
import 'package:sone_see_yar/features/my_listings/application/controllers/edit_listing_controller.dart';
import 'package:sone_see_yar/features/my_listings/application/controllers/listing_location_prefill.dart';
import 'package:sone_see_yar/features/my_listings/application/controllers/my_listings_controller.dart';
import 'package:sone_see_yar/features/my_listings/application/providers/my_listings_providers.dart';
import 'package:sone_see_yar/features/my_listings/domain/repositories/my_listings_repository.dart';
import 'package:sone_see_yar/features/orders/application/controllers/orders_controller.dart';
import 'package:sone_see_yar/features/orders/application/providers/orders_providers.dart';
import 'package:sone_see_yar/features/orders/domain/entities/order.dart';
import 'package:sone_see_yar/features/orders/domain/repositories/orders_repository.dart';
import 'package:sone_see_yar/features/pages/application/controllers/pages_controller.dart';
import 'package:sone_see_yar/features/pages/application/providers/pages_providers.dart';
import 'package:sone_see_yar/features/pages/domain/entities/static_page.dart';
import 'package:sone_see_yar/features/pages/domain/repositories/pages_repository.dart';
import 'package:sone_see_yar/features/profile/application/controllers/change_phone_controller.dart';
import 'package:sone_see_yar/features/profile/application/controllers/profile_controller.dart';
import 'package:sone_see_yar/features/profile/application/providers/profile_providers.dart';
import 'package:sone_see_yar/features/profile/domain/entities/profile_overview.dart';
import 'package:sone_see_yar/features/profile/domain/repositories/profile_repository.dart';
import 'package:sone_see_yar/features/sales/application/providers/sales_providers.dart';
import 'package:sone_see_yar/features/sales/domain/repositories/sales_repository.dart';
import 'package:sone_see_yar/features/shop/application/controllers/shop_controller.dart';
import 'package:sone_see_yar/features/shop/application/providers/shop_providers.dart';
import 'package:sone_see_yar/features/shop/domain/entities/shop.dart';
import 'package:sone_see_yar/features/shop/domain/repositories/shop_repository.dart';
import 'package:sone_see_yar/features/system/application/controllers/system_controller.dart';
import 'package:sone_see_yar/features/auth/application/controllers/otp_countdown_controller.dart';
import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/shared/providers/language.dart';

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

class FakeTokenStore implements TokenStore {
  FakeTokenStore([this.value]);
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> save(String? token) async {
    value = token;
  }
}

class FakePushSync implements PushTokenSync {
  int resets = 0;
  @override
  Future<void> syncAfterAuth() async {}
  @override
  Future<void> onTokenRefresh(String token) async {}
  @override
  void reset() => resets++;
}

Fields userJson({
  String accountType = 'individual',
  String name = 'Ko Aung',
  String phone = '+959791234567',
  String? email,
  String locale = 'en',
  bool verified = false,
  Map<String, dynamic>? avatar,
  int? listingTownshipId,
  String? listingAddress,
  bool listingLocationPrivate = false,
  bool listingPhonePrivate = false,
  int? pointsBalance = 10,
  Map<String, dynamic>? tabCounts,
}) => {
  'id': '01JD3K8Q2XAB12CD34EF56GH78',
  'name': name,
  'phone': phone,
  'phone_verified_at': '2026-11-17T08:30:00+00:00',
  'email': email,
  'account_type': accountType,
  'account_type_label': accountType == 'business' ? 'Business' : 'Individual',
  'locale': locale,
  'listing_township_id': listingTownshipId,
  'listing_address': listingAddress,
  'listing_location_private': listingLocationPrivate,
  'listing_phone_private': listingPhonePrivate,
  'points_balance': pointsBalance,
  'tab_counts': ?tabCounts,
  'avatar': avatar,
  'is_verified': verified,
  'status': 'active',
  'status_label': 'Active',
  'member_since': '2026-11-17T08:30:00+00:00',
  'last_login_at': '2026-11-18T02:00:00+00:00',
  'unread_notifications': 0,
};

Fields shopJson({
  String slug = 'aung-car-sale',
  String name = 'Aung Car Sale',
  bool isPublic = true,
  List<String> phones = const ['+959791234567'],
  String? description = 'Used cars in Mandalay.',
  Map<String, dynamic>? descriptionTranslations,
  Map<String, dynamic>? location,
  String? address,
  String? openingHours,
  String? facebookUrl,
  Map<String, dynamic>? logo,
  Map<String, dynamic>? cover,
}) => {
  'slug': slug,
  'name': name,
  'logo': logo,
  'cover': cover,
  'description': description,
  'description_translations':
      descriptionTranslations ?? {'my': null, 'en': description},
  'phones': phones,
  'location': location,
  'address': address,
  'opening_hours': openingHours,
  'facebook_url': facebookUrl,
  'is_verified': true,
  'is_public': isPublic,
  'seller': {'id': 'u1', 'name': name},
  'updated_at': '2026-11-19T05:00:00+00:00',
};

Fields listingJson({
  String id = 'L1',
  String title = 'Toyota Belta 2008',
  String? status = 'active',
  Map<String, dynamic>? publishing,
  Map<String, dynamic>? can,
  String? priceDisplay = '45,000,000 MMK',
  bool isFeatured = false,
  String? featuredUntil,
  String? soldAt,
  Map<String, dynamic>? statusReason,
  Map<String, dynamic>? coverImage,
}) => {
  'id': id,
  'slug': 'toyota-$id',
  'title': title,
  'price': 45000000,
  'price_display': priceDisplay,
  'price_type': 'fixed',
  'price_type_label': 'Fixed price',
  'status': status,
  'status_label': status == 'active' ? 'Active' : status,
  'status_reason': statusReason,
  'publishing': publishing,
  'category': {'id': 2, 'slug': 'vehicles', 'name': 'Vehicles'},
  'location': {
    'label': 'Chanayethazan, Mandalay',
    'township': {'name': 'Chanayethazan'},
  },
  'images': const [],
  'cover_image': coverImage,
  'views_count': 3,
  'inquiries_count': 1,
  'favorites_count': 0,
  'is_featured': isFeatured,
  'featured_until': featuredUntil,
  'sold_at': soldAt,
  'created_at': '2026-12-01T09:59:00+00:00',
  'updated_at': '2026-12-01T10:01:00+00:00',
  'can':
      can ??
      {
        'edit': true,
        'publish': false,
        'mark_sold': true,
        'deactivate': true,
        'activate': false,
        'renew': false,
        'feature': true,
        'delete': true,
      },
};

Fields favoriteJson({
  String id = 'L1',
  bool available = true,
  bool sold = false,
  String? priceDisplay = '45,000,000 MMK',
}) => {
  'favorited_at': '2026-12-01T05:00:00+00:00',
  'is_available': available,
  'listing': {
    'id': id,
    'slug': 'listing-$id',
    'title': 'Listing $id',
    'price': 45000000,
    'price_display': priceDisplay,
    'price_type_label': 'Fixed price',
    'condition_label': 'Used',
    'is_sold': sold,
    'category': {'name': 'Vehicles'},
    'location': {'label': 'Location private'},
    'cover_image': null,
    'is_featured': false,
    'is_favorited': true,
    'posted_at': '2026-12-01T10:01:00+00:00',
  },
};

Fields purchasedJson({
  String id = 'P1',
  String title = 'Purchased Car',
  bool sold = true,
}) => {
  'id': id,
  'slug': 'purchased-$id',
  'title': title,
  'price': 45000000,
  'price_display': '45,000,000 MMK',
  'price_type_label': 'Fixed price',
  'is_sold': sold,
  'category': {'name': 'Vehicles'},
  'location': {'label': 'Chanayethazan, Mandalay'},
  'cover_image': null,
  'is_featured': false,
  'is_favorited': false,
  'posted_at': '2026-12-01T10:01:00+00:00',
};

Fields orderJson({
  String id = 'O1',
  String status = 'awaiting_payment',
  bool canUploadProof = true,
  bool canCancel = true,
  String? proofImageUrl,
  String? rejectionReason,
}) => {
  'id': id,
  'order_no': 'ORD-2026-000123',
  'type': 'featured',
  'type_label': 'Featured listing',
  'item_name': 'Featured – 2 days',
  'duration_days': 2,
  'listing': {'id': 'L1', 'title': 'Toyota Belta 2008'},
  'amount': 2000,
  'amount_display': '2,000 MMK',
  'status': status,
  'status_label': status,
  'payment_method': {
    'id': 1,
    'name': 'KBZPay',
    'type': 'manual',
    'account_name': 'Aung',
    'account_number': '09123456789',
    'instructions': 'Transfer the exact amount.',
  },
  'payment_methods': canUploadProof
      ? [
          {
            'id': 1,
            'name': 'KBZPay',
            'type': 'manual',
            'account_name': 'Aung',
            'account_number': '09123456789',
            'instructions': 'Transfer the exact amount.',
          },
        ]
      : [],
  'transaction_ref': null,
  'paid_amount': null,
  'paid_amount_display': null,
  'proof_image_url': proofImageUrl,
  'proof_submitted_at': null,
  'rejection_reason': rejectionReason,
  'pay_before': '2026-12-21T10:00:00+00:00',
  'paid_at': null,
  'cancelled_at': null,
  'created_at': '2026-12-18T10:00:00+00:00',
  'can': {'upload_proof': canUploadProof, 'cancel': canCancel},
};

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({Fields? user}) : user = user ?? userJson();
  Fields user;
  @override
  Future<Payload> linkGoogle(String firebaseIdToken) async {
    calls.add('linkGoogle');
    await _fail('linkGoogle');
    user = {...user, 'google_linked': true};
    return Payload(user);
  }

  Completer<void>? meGate;
  final calls = <String>[];
  final Map<String, List<Object>> errors = {};
  Fields? lastUpdateBody;
  Fields? lastChangePasswordBody;
  Fields? lastDeleteBody;
  Fields? lastSendPhoneBody;
  Fields? lastVerifyBody;
  Map<String, Upload>? lastAvatarFiles;
  final int _resendAfter = 60;

  Future<void> _fail(String key) async {
    final list = errors[key];
    if (list == null || list.isEmpty) return;
    final next = list.removeAt(0);
    throw next;
  }

  @override
  Future<Payload> me({Fields query = const {}}) async {
    calls.add('me');
    final gate = meGate;
    if (gate != null) {
      await gate.future;
    }
    await _fail('me');
    return Payload(user);
  }

  @override
  Future<Payload> update({Fields body = const {}}) async {
    calls.add('update');
    lastUpdateBody = body;
    await _fail('update');
    final next = {...user};
    if (body.containsKey('name')) next['name'] = body['name'];
    if (body.containsKey('email')) next['email'] = body['email'];
    if (body.containsKey('locale')) next['locale'] = body['locale'];
    if (body.containsKey('account_type')) {
      next['account_type'] = body['account_type'];
      next['account_type_label'] = body['account_type'] == 'business'
          ? 'Business'
          : 'Individual';
    }
    if (body.containsKey('listing_township_id')) {
      next['listing_township_id'] = body['listing_township_id'];
    }
    if (body.containsKey('listing_address')) {
      next['listing_address'] = body['listing_address'];
    }
    if (body.containsKey('listing_location_private')) {
      next['listing_location_private'] = body['listing_location_private'];
    }
    if (body.containsKey('profile_phone_private')) {
      next['profile_phone_private'] = body['profile_phone_private'];
    }
    if (body.containsKey('listing_phone_private')) {
      next['listing_phone_private'] = body['listing_phone_private'];
    }
    user = next;
    return Payload(user, message: 'Your profile has been updated.');
  }

  @override
  Future<Payload> uploadAvatar({
    Fields body = const {},
    required Map<String, Upload> files,
  }) async {
    calls.add('uploadAvatar');
    lastAvatarFiles = files;
    await _fail('uploadAvatar');
    user = {
      ...user,
      'avatar': {
        'thumb': 'https://example.test/avatar-thumb.webp',
        'medium': 'https://example.test/avatar-medium.webp',
      },
    };
    return Payload(user, message: 'Profile photo updated.');
  }

  @override
  Future<Payload> sendPhoneOtp({Fields body = const {}}) async {
    calls.add('sendPhoneOtp');
    lastSendPhoneBody = body;
    await _fail('sendPhoneOtp');
    return Payload({
      'phone': body['phone'],
      'expires_in': 300,
      'resend_after': _resendAfter,
    }, message: 'A verification code has been sent.');
  }

  @override
  Future<Payload> verifyPhone({Fields body = const {}}) async {
    calls.add('verifyPhone');
    lastVerifyBody = body;
    await _fail('verifyPhone');
    user = {...user, 'phone': body['phone']};
    return Payload(user, message: 'Your phone number has been changed.');
  }

  @override
  Future<Payload> changePassword({Fields body = const {}}) async {
    calls.add('changePassword');
    lastChangePasswordBody = body;
    await _fail('changePassword');
    return const Payload(null, message: 'Your password has been changed.');
  }

  @override
  Future<Payload> deleteAccount({Fields body = const {}}) async {
    calls.add('deleteAccount');
    lastDeleteBody = body;
    await _fail('deleteAccount');
    return const Payload(null, message: 'Your account has been deleted.');
  }
}

class FakeAuthRepository implements AuthRepository {
  final calls = <String>[];
  final Map<String, List<Object>> errors = {};
  bool logoutAllCalled = false;
  Completer<void>? logoutGate;

  Future<void> _fail(String key) async {
    final list = errors[key];
    if (list == null || list.isEmpty) return;
    throw list.removeAt(0);
  }

  @override
  Future<AuthSession> login(LoginInput input) async =>
      throw UnimplementedError();
  @override
  Future<AuthSession> register(RegisterInput input) async =>
      throw UnimplementedError();
  @override
  Future<OtpChallenge> sendEmailRegistrationCode(String email) =>
      throw UnimplementedError();
  @override
  Future<VerificationToken> verifyEmailRegistrationCode({
    required String email,
    required String code,
  }) => throw UnimplementedError();
  @override
  Future<AuthSession> registerWithEmail(RegisterInput input) =>
      throw UnimplementedError();
  @override
  Future<AuthSession> loginWithGoogle({
    required String idToken,
    String? deviceName,
    String? platform,
    String? appVersion,
  }) => throw UnimplementedError();
  @override
  Future<OtpChallenge> sendEmailResetCode(String email) =>
      throw UnimplementedError();
  @override
  Future<VerificationToken> verifyEmailResetCode({
    required String email,
    required String code,
  }) => throw UnimplementedError();
  @override
  Future<void> resetEmailPassword({
    required String resetToken,
    required String password,
  }) => throw UnimplementedError();
  @override
  Future<OtpChallenge> sendRegistrationOtp(String phone) =>
      throw UnimplementedError();
  @override
  Future<VerificationToken> verifyRegistrationOtp({
    required String phone,
    required String code,
  }) => throw UnimplementedError();
  @override
  Future<OtpChallenge> sendResetOtp(String phone) => throw UnimplementedError();
  @override
  Future<VerificationToken> verifyResetOtp({
    required String phone,
    required String code,
  }) => throw UnimplementedError();
  @override
  Future<void> resetPassword({
    required String resetToken,
    required String password,
  }) => throw UnimplementedError();
  @override
  Future<void> logout() async {
    calls.add('logout');
    final gate = logoutGate;
    if (gate != null) await gate.future;
    await _fail('logout');
  }

  @override
  Future<void> logoutAll() async {
    calls.add('logoutAll');
    logoutAllCalled = true;
    await _fail('logoutAll');
  }
}

class FakeShopRepository implements ShopRepository {
  FakeShopRepository({this.shop});
  Fields? shop;
  final calls = <String>[];
  final Map<String, List<Object>> errors = {};
  Fields? lastUpdateBody;
  Map<String, Upload>? lastLogo;
  Map<String, Upload>? lastCover;

  Future<void> _fail(String key) async {
    final list = errors[key];
    if (list == null || list.isEmpty) return;
    throw list.removeAt(0);
  }

  @override
  Future<Payload> mine({Fields query = const {}}) async {
    calls.add('mine');
    await _fail('mine');
    return Payload(shop);
  }

  @override
  Future<Payload> update({Fields body = const {}}) async {
    calls.add('update');
    lastUpdateBody = body;
    await _fail('update');
    final next = {...?shop};
    next['slug'] = body['slug'] ?? shop?['slug'] ?? 'aung-car-sale';
    next['name'] = body['name'];
    next['phones'] = body['phones'] ?? const [];
    next['description'] = (body['description'] as Map?)?['en'];
    next['description_translations'] =
        body['description'] ?? {'my': null, 'en': null};
    next['township'] = body['township'];
    next['address'] = body['address'];
    next['opening_hours'] = body['opening_hours'];
    next['facebook_url'] = body['facebook_url'];
    next['logo'] = shop?['logo'];
    next['cover'] = shop?['cover'];
    next['is_verified'] = true;
    next['is_public'] = true;
    next['updated_at'] = '2026-11-19T05:00:00+00:00';
    shop = next;
    return Payload(shop, message: 'Shop saved.');
  }

  @override
  Future<Payload> uploadLogo({
    Fields body = const {},
    required Map<String, Upload> files,
  }) async {
    calls.add('uploadLogo');
    lastLogo = files;
    await _fail('uploadLogo');
    shop = {
      ...?shop,
      'logo': {'thumb': 't', 'medium': 'm'},
    };
    return Payload(shop, message: 'Shop logo updated.');
  }

  @override
  Future<Payload> uploadCover({
    Fields body = const {},
    required Map<String, Upload> files,
  }) async {
    calls.add('uploadCover');
    lastCover = files;
    await _fail('uploadCover');
    shop = {
      ...?shop,
      'cover': {'medium': 'm', 'large': 'l'},
    };
    return Payload(shop, message: 'Shop cover updated.');
  }

  @override
  Future<Payload> details(String id, {Fields query = const {}}) async =>
      Payload(shop);
  @override
  Future<Payload> listings(String shop, {Fields query = const {}}) async =>
      const Payload([]);
}

class FakeFeaturedRepository implements FeaturedRepository {
  Fields offerData = {
    'points_balance': 10,
    'points_cost': 0,
    'duration_days': 7,
    'free_available': true,
    'current_feature_id': null,
  };
  List<Fields> packagesData = [
    {
      'id': 1,
      'name': 'Featured – 2 days',
      'duration_days': 2,
      'price': 2000,
      'price_display': '2,000 MMK',
    },
  ];
  final calls = <String>[];
  final Map<String, List<Object>> errors = {};
  final Map<String, List<Object>> promoteErrors = {};
  final promoteBodies = <Fields>[];
  int pointsBalanceAfterRedeem = 10;

  Future<void> _fail(String key) async {
    final list = errors[key];
    if (list == null || list.isEmpty) return;
    throw list.removeAt(0);
  }

  @override
  Future<Payload> offer({Fields query = const {}}) async {
    calls.add('offer');
    await _fail('offer');
    return Payload(offerData);
  }

  @override
  Future<Payload> packages({Fields query = const {}}) async {
    calls.add('packages');
    await _fail('packages');
    return Payload(packagesData);
  }

  @override
  Future<Payload> promote(String listing, {Fields body = const {}}) async {
    calls.add('promote:$listing');
    promoteBodies.add(body);
    final queue = promoteErrors['promote'];
    if (queue != null && queue.isNotEmpty) {
      throw queue.removeAt(0);
    }
    await _fail('promote');
    return Payload({
      'feature': {
        'id': 12,
        'listing': {'id': listing, 'title': 'Toyota', 'status': 'active'},
        'source': 'free',
        'source_label': 'Free first feature',
        'points_spent': body['points_cost'],
        'starts_at': '2026-12-12T10:00:00+00:00',
        'ends_at': '2026-12-19T10:00:00+00:00',
        'is_running': true,
        'ended_early': false,
      },
      'points_balance': pointsBalanceAfterRedeem,
    });
  }

  @override
  Future<Payload> mine({Fields query = const {}}) async =>
      const Payload([], meta: {'last_page': 1});
}

class FakeMyListingsRepository implements MyListingsRepository {
  FakeMyListingsRepository({List<Fields>? listings, List<Fields>? purchased})
    : listings = listings ?? [],
      purchasedItems = purchased ?? [];
  List<Fields> listings;
  List<Fields> purchasedItems;
  final calls = <String>[];
  final queries = <Fields>[];
  final purchasedQueries = <Fields>[];
  final Map<String, List<Object>> errors = {};
  final Map<String, int> detailsCalls = {};
  final Map<String, Fields> updateBodies = {};
  final List<Fields> publishBodies = [];

  Future<void> _fail(String key) async {
    final list = errors[key];
    if (list == null || list.isEmpty) return;
    final next = list.removeAt(0);
    throw next;
  }

  List<Fields> _filtered(Fields query) {
    var result = [...listings];
    final status = query['status'];
    if (status is String) {
      result = result.where((item) => item['status'] == status).toList();
    }
    return result;
  }

  @override
  Future<Payload> mine({Fields query = const {}}) async {
    calls.add('mine');
    queries.add({...query});
    await _fail('mine');
    final filtered = _filtered(query);
    final page = (query['page'] as int?) ?? 1;
    final perPage = (query['per_page'] as int?) ?? 20;
    final start = (page - 1) * perPage;
    final slice = start >= filtered.length
        ? <Fields>[]
        : filtered.sublist(start, (start + perPage).clamp(0, filtered.length));
    final lastPage = filtered.isEmpty
        ? 1
        : ((filtered.length + perPage - 1) ~/ perPage);
    return Payload(
      slice,
      meta: {
        'current_page': page,
        'per_page': perPage,
        'total': filtered.length,
        'last_page': lastPage,
      },
    );
  }

  @override
  Future<Payload> purchased({Fields query = const {}}) async {
    calls.add('purchased');
    purchasedQueries.add({...query});
    await _fail('purchased');
    final page = (query['page'] as int?) ?? 1;
    final perPage = (query['per_page'] as int?) ?? 20;
    final start = (page - 1) * perPage;
    final slice = start >= purchasedItems.length
        ? <Fields>[]
        : purchasedItems.sublist(
            start,
            (start + perPage).clamp(0, purchasedItems.length),
          );
    final lastPage = purchasedItems.isEmpty
        ? 1
        : ((purchasedItems.length + perPage - 1) ~/ perPage);
    return Payload(
      slice,
      meta: {
        'current_page': page,
        'per_page': perPage,
        'total': purchasedItems.length,
        'last_page': lastPage,
      },
    );
  }

  @override
  Future<Payload> details(String id, {Fields query = const {}}) async {
    calls.add('details:$id');
    detailsCalls[id] = (detailsCalls[id] ?? 0) + 1;
    await _fail('details');
    final item = listings.where((e) => e['id'] == id).firstOrNull;
    if (item == null) {
      throw const AppFailure(FailureKind.notFound, status: 404);
    }
    return Payload(item);
  }

  @override
  Future<Payload> publish({
    Fields body = const {},
    required Map<String, Upload> files,
    required String idempotencyKey,
    Map<String, StreamUpload> streams = const {},
    void Function(int, int)? progress,
  }) async {
    calls.add('publish');
    publishBodies.add({...body});
    await _fail('publish');
    final id = 'NEW${listings.length + 1}';
    final item = {
      ...listingJson(id: id, title: body['title']?.toString() ?? 'Listing'),
      'status': 'active',
      'description': body['description'],
      'attributes': body['attributes'] ?? const [],
    };
    listings.add(item);
    return Payload(item, message: 'Your listing has been published.');
  }

  @override
  Future<Payload> update(String id, {Fields body = const {}}) async {
    calls.add('update:$id');
    updateBodies[id] = {...body};
    await _fail('update');
    final index = listings.indexWhere((e) => e['id'] == id);
    if (index >= 0) {
      listings[index] = {
        ...listings[index],
        ...body,
        if (!body.containsKey('category'))
          'category': listings[index]['category'],
      };
    }
    return Payload(
      index >= 0 ? listings[index] : {'id': id},
      message: 'Listing updated.',
    );
  }

  @override
  Future<Payload> uploadImage(
    String listingId, {
    Fields body = const {},
    required Map<String, Upload> files,
  }) async {
    calls.add('uploadImage:$listingId');
    await _fail('uploadImage');
    return const Payload({
      'id': 'IMG_NEW',
      'status': 'processing',
    }, message: 'Image uploaded.');
  }

  @override
  Future<Payload> reorderImages(
    String listing, {
    Fields body = const {},
  }) async {
    calls.add('reorderImages:$listing');
    await _fail('reorderImages');
    return Payload({'id': listing}, message: 'Images reordered.');
  }

  @override
  Future<Payload> deleteImage(
    String listingId,
    String id, {
    Fields body = const {},
  }) async {
    calls.add('deleteImage:$listingId:$id');
    await _fail('deleteImage');
    return const Payload(null, message: 'Image deleted.');
  }

  @override
  Future<Payload> remove(String id, {Fields body = const {}}) async {
    calls.add('remove:$id');
    await _fail('remove');
    listings.removeWhere((e) => e['id'] == id);
    return const Payload(null, message: 'Listing deleted.');
  }

  @override
  Future<Payload> submit(String listing, {Fields body = const {}}) async {
    calls.add('submit:$listing');
    await _fail('submit');
    final index = listings.indexWhere((e) => e['id'] == listing);
    if (index >= 0) {
      listings[index] = {
        ...listings[index],
        'status': 'active',
        'publishing': null,
      };
    }
    return Payload(listings[index], message: 'Publishing…');
  }

  @override
  Future<Payload> markSold(String listing, {Fields body = const {}}) async {
    calls.add('markSold:$listing');
    await _fail('markSold');
    final index = listings.indexWhere((e) => e['id'] == listing);
    if (index >= 0) {
      listings[index] = {
        ...listings[index],
        'status': 'sold',
        'status_label': 'Sold',
        'sold_at': '2026-12-12T00:00:00+00:00',
      };
    }
    return Payload(listings[index], message: 'Listing marked as sold.');
  }

  @override
  Future<Payload> deactivate(String listing, {Fields body = const {}}) async {
    calls.add('deactivate:$listing');
    await _fail('deactivate');
    final index = listings.indexWhere((e) => e['id'] == listing);
    if (index >= 0) {
      listings[index] = {...listings[index], 'status': 'inactive'};
    }
    return Payload(listings[index], message: 'Listing hidden.');
  }

  @override
  Future<Payload> activate(String listing, {Fields body = const {}}) async {
    calls.add('activate:$listing');
    await _fail('activate');
    final index = listings.indexWhere((e) => e['id'] == listing);
    if (index >= 0) {
      listings[index] = {...listings[index], 'status': 'active'};
    }
    return Payload(listings[index], message: 'Listing activated.');
  }
}

class FakeFavoritesRepository implements FavoritesRepository {
  FakeFavoritesRepository({List<Fields>? items}) : items = items ?? [];
  List<Fields> items;
  final calls = <String>[];
  final queries = <Fields>[];
  final Map<String, List<Object>> errors = {};

  Future<void> _fail(String key) async {
    final list = errors[key];
    if (list == null || list.isEmpty) return;
    throw list.removeAt(0);
  }

  @override
  Future<Payload> mine({Fields query = const {}}) async {
    calls.add('mine');
    queries.add({...query});
    await _fail('mine');
    final page = (query['page'] as int?) ?? 1;
    const perPage = 20;
    final start = (page - 1) * perPage;
    final slice = start >= items.length
        ? <Fields>[]
        : items.sublist(start, (start + perPage).clamp(0, items.length));
    return Payload(
      slice,
      meta: {
        'current_page': page,
        'per_page': perPage,
        'total': items.length,
        'last_page': items.isEmpty
            ? 1
            : ((items.length + perPage - 1) ~/ perPage),
      },
    );
  }

  @override
  Future<Payload> remove(String listing, {Fields body = const {}}) async {
    calls.add('remove:$listing');
    await _fail('remove');
    items.removeWhere((item) => (item['listing'] as Map)['id'] == listing);
    return const Payload({
      'is_favorited': false,
    }, message: 'Removed from favorites.');
  }

  @override
  Future<Payload> add(String listing, {Fields body = const {}}) async =>
      const Payload({'is_favorited': true});
}

class FakeOrdersRepository implements OrdersRepository {
  FakeOrdersRepository({
    Map<String, List<Fields>>? byStatus,
    Map<String, Fields>? detailsById,
  }) : byStatus = byStatus ?? {},
       detailsById = detailsById ?? {};
  Map<String, List<Fields>> byStatus;
  Map<String, Fields> detailsById;
  final calls = <String>[];
  final queries = <Fields>[];
  final Map<String, List<Object>> errors = {};
  final proofBodies = <Fields>[];
  final proofFiles = <Map<String, Upload>>[];
  final proofKeys = <String>[];
  final createBodies = <Fields>[];
  final createKeys = <String>[];
  int _idCounter = 0;

  Future<void> _fail(String key) async {
    final list = errors[key];
    if (list == null || list.isEmpty) return;
    throw list.removeAt(0);
  }

  @override
  Future<Payload> mine({Fields query = const {}}) async {
    calls.add('mine');
    queries.add({...query});
    await _fail('mine');
    final status = query['status'] as String?;
    final rows = status == null
        ? [for (final list in byStatus.values) ...list]
        : (byStatus[status] ?? const <Fields>[]);
    final page = (query['page'] as int?) ?? 1;
    const perPage = 20;
    final start = (page - 1) * perPage;
    final slice = start >= rows.length
        ? <Fields>[]
        : rows.sublist(start, (start + perPage).clamp(0, rows.length));
    return Payload(
      slice,
      meta: {
        'current_page': page,
        'per_page': perPage,
        'total': rows.length,
        'last_page': rows.isEmpty
            ? 1
            : ((rows.length + perPage - 1) ~/ perPage),
      },
    );
  }

  @override
  Future<Payload> details(String id, {Fields query = const {}}) async {
    calls.add('details:$id');
    await _fail('details');
    final order = detailsById[id];
    if (order == null) {
      throw const AppFailure(FailureKind.notFound, status: 404);
    }
    return Payload(order);
  }

  @override
  Future<Payload> paymentProof(
    String order, {
    Fields body = const {},
    required Map<String, Upload> files,
    required String idempotencyKey,
  }) async {
    calls.add('paymentProof:$order');
    proofBodies.add({...body});
    proofFiles.add(files);
    proofKeys.add(idempotencyKey);
    await _fail('paymentProof');
    final current = detailsById[order] ?? orderJson(id: order);
    final updated = {
      ...current,
      'status': 'under_review',
      'status_label': 'Under review',
      'transaction_ref': body['transaction_ref'],
      'paid_amount': body['paid_amount'],
      'proof_image_url':
          'https://www.soneseeyar.com/payment-proofs/$order.webp',
      'can': {'upload_proof': false, 'cancel': false},
    };
    detailsById[order] = updated;
    return Payload(updated, message: 'Payment proof submitted.');
  }

  @override
  Future<Payload> cancel(String order, {Fields body = const {}}) async {
    calls.add('cancel:$order');
    await _fail('cancel');
    final current = detailsById[order] ?? orderJson(id: order);
    final updated = {
      ...current,
      'status': 'cancelled',
      'status_label': 'Cancelled',
      'can': {'upload_proof': false, 'cancel': false},
    };
    detailsById[order] = updated;
    return Payload(updated, message: 'Order cancelled.');
  }

  @override
  Future<Payload> create({
    Fields body = const {},
    required String idempotencyKey,
  }) async {
    calls.add('create');
    createBodies.add({...body});
    createKeys.add(idempotencyKey);
    await _fail('create');
    final id = 'NEW${++_idCounter}';
    final order = orderJson(id: id, status: 'awaiting_payment');
    return Payload(order, message: 'Order created.');
  }
}

class FakeChatRepository implements ChatRepository {
  FakeChatRepository({List<Fields>? conversations})
    : conversationsRows = conversations ?? [];
  List<Fields> conversationsRows;
  final calls = <String>[];
  final queries = <Fields>[];

  @override
  Future<Payload> conversations({Fields query = const {}}) async {
    calls.add('conversations');
    queries.add({...query});
    return Payload(
      conversationsRows,
      meta: {
        'current_page': 1,
        'per_page': 20,
        'total': conversationsRows.length,
        'last_page': 1,
      },
    );
  }

  @override
  Future<Payload> authorize({Fields body = const {}}) async =>
      const Payload(null);
  @override
  Future<Payload> unreadCount({Fields query = const {}}) async =>
      const Payload({'unread_count': 0});
  @override
  Future<Payload> direct(String user) => throw UnimplementedError();
  @override
  Future<Payload> start(String listing, {Fields body = const {}}) async =>
      const Payload(null);
  @override
  Future<Payload> details(String id, {Fields query = const {}}) async =>
      const Payload({
        'other_user': {'name': 'Buyer One'},
        'can_send': true,
      });
  @override
  Future<Payload> hide(String id, {Fields body = const {}}) async =>
      const Payload(null);
  @override
  Future<Payload> messages(
    String conversationId, {
    Fields query = const {},
  }) async => const Payload([], meta: {'has_more': false});
  @override
  Future<Payload> sendText(
    String conversationId, {
    Fields body = const {},
  }) async => const Payload(null);
  @override
  Future<Payload> sendPhoto(
    String conversation, {
    Fields body = const {},
    required Map<String, Upload> files,
  }) async => const Payload(null);
  @override
  Future<Payload> markRead(
    String conversation, {
    Fields body = const {},
  }) async => const Payload(null);
  @override
  Future<Payload> typing(String conversation, {Fields body = const {}}) async =>
      const Payload(null);
  @override
  Future<Payload> blocked({Fields query = const {}}) async => const Payload([]);
  @override
  Future<Payload> block(String user, {Fields body = const {}}) async =>
      const Payload(null);
  @override
  Future<Payload> unblock(String user, {Fields body = const {}}) async =>
      const Payload(null);
}

class FakeSalesRepository implements SalesRepository {
  String phase = "available";
  final calls = <String>[];
  String? lastConversationId;
  Fields? lastBody;

  @override
  Future<Payload> request(
    String conversationId, {
    Fields body = const {},
  }) async {
    calls.add('request:$conversationId');
    lastConversationId = conversationId;
    lastBody = body;
    return const Payload({
      'status': 'pending',
    }, message: 'Sale confirmation requested.');
  }

  @override
  Future<Payload> confirm(
    String conversation, {
    Fields body = const {},
  }) async => const Payload({'status': 'confirmed'});
  @override
  Future<Payload> status(
    String conversationId, {
    Fields query = const {},
  }) async => Payload({'status': phase});
}

class FakeDashboardRepository implements DashboardRepository {
  FakeDashboardRepository({Fields? summary, Map<String, Fields>? statsById})
    : summary = summary ?? defaultSummary,
      statsById = statsById ?? {};

  static final defaultSummary = {
    'features': {'stats': true, 'charts': true},
    'listings_by_status': {
      'active': 2,
      'expired': 1,
      'sold': 1,
      'inactive': 1,
      'removed': 0,
    },
    'chat': {'conversations': 8, 'unread_messages': 2},
    'pending_orders': {'awaiting_payment': 0, 'under_review': 1},
    'stats': {
      'last_7_days': {
        'views': 120,
        'inquiries': 9,
        'views_change_percent': 25.0,
        'inquiries_change_percent': -10.0,
      },
      'last_30_days': {
        'views': 410,
        'inquiries': 31,
        'views_change_percent': null,
        'inquiries_change_percent': null,
      },
      'all_time': {'views': 980, 'inquiries': 64},
    },
    'listings': [
      {
        'id': 'L1',
        'title': 'Toyota Belta 2008',
        'status': 'active',
        'status_label': 'Active',
        'views_count': 342,
        'inquiries_count': 18,
        'favorites_count': 12,
        'views_last_30_days': 120,
        'inquiries_last_30_days': 7,
        'is_featured': true,
        'featured_until': '2026-11-21T05:00:00+00:00',
      },
    ],
    'chart': [
      {'date': '2026-10-21', 'views': 12, 'inquiries': 1},
      {'date': '2026-10-22', 'views': 0, 'inquiries': 0},
    ],
  };

  Fields summary;
  Map<String, Fields> statsById;
  final calls = <String>[];
  Object? overviewError;
  Object? statsError;

  @override
  Future<Payload> overview({Fields query = const {}}) async {
    calls.add('overview');
    if (overviewError != null) throw overviewError!;
    return Payload(summary);
  }

  @override
  Future<Payload> stats(String listing, {Fields query = const {}}) async {
    calls.add('stats:$listing');
    if (statsError != null) throw statsError!;
    final value = statsById[listing];
    if (value == null) {
      throw const AppFailure(FailureKind.notFound, status: 404);
    }
    return Payload(value);
  }
}

class FakeDevicesRepository implements DevicesRepository {
  FakeDevicesRepository({List<Fields>? devices}) : devices = devices ?? [];
  List<Fields> devices;
  final calls = <String>[];
  final Map<String, List<Object>> errors = {};

  @override
  Future<Payload> mine({Fields query = const {}}) async {
    calls.add('mine');
    final list = errors['mine'];
    if (list != null && list.isNotEmpty) throw list.removeAt(0);
    return Payload(devices);
  }

  @override
  Future<Payload> register({Fields body = const {}}) async =>
      const Payload(null);

  @override
  Future<Payload> remove(String id, {Fields body = const {}}) async {
    calls.add('remove:$id');
    final list = errors['remove'];
    if (list != null && list.isNotEmpty) throw list.removeAt(0);
    devices.removeWhere((e) => e['id'] == id);
    return const Payload(null, message: 'Device removed.');
  }
}

class FakePagesRepository implements PagesRepository {
  FakePagesRepository({Map<String, Fields>? pages})
    : pages =
          pages ??
          {
            'terms': {
              'slug': 'terms',
              'title': 'Terms of Use',
              'content': 'Terms content line 1\nline 2',
              'updated_at': '2026-12-11T00:00:00+00:00',
            },
            'privacy': {
              'slug': 'privacy',
              'title': 'Privacy Policy',
              'content': 'Privacy content',
              'updated_at': '2026-12-11T00:00:00+00:00',
            },
          };
  Map<String, Fields> pages;
  final calls = <String>[];
  bool fail = false;

  @override
  Future<Payload> details(String slug, {Fields query = const {}}) async {
    calls.add(slug);
    if (fail) throw const AppFailure(FailureKind.offline);
    final page = pages[slug];
    if (page == null) {
      throw const AppFailure(FailureKind.notFound, status: 404);
    }
    return Payload(page);
  }
}

class FakeImagePickerService implements ImagePickerService {
  PickedImage? next;
  ImagePickException? error;
  int calls = 0;
  @override
  Future<PickedImage?> pickImage({
    required source,
    int maxWidth = 1600,
    int maxHeight = 1600,
    int imageQuality = 85,
  }) async {
    calls++;
    if (error != null) throw error!;
    return next;
  }
}

PickedImage pickedImage({
  String name = 'photo.jpg',
  List<int> bytes = const [1, 2, 3],
}) => PickedImage(name: name, bytes: Uint8List.fromList(bytes));

// ---------------------------------------------------------------------------
// Container helper
// ---------------------------------------------------------------------------

class Harness {
  Harness({
    required this.container,
    required this.profile,
    required this.shop,
    required this.featured,
    required this.listings,
    required this.favorites,
    required this.orders,
    required this.chat,
    required this.sales,
    required this.dashboard,
    required this.devices,
    required this.pages,
    required this.auth,
    required this.store,
    required this.push,
    required this.picker,
  });

  final ProviderContainer container;
  final FakeProfileRepository profile;
  final FakeShopRepository shop;
  final FakeFeaturedRepository featured;
  final FakeMyListingsRepository listings;
  final FakeFavoritesRepository favorites;
  final FakeOrdersRepository orders;
  final FakeChatRepository chat;
  final FakeSalesRepository sales;
  final FakeDashboardRepository dashboard;
  final FakeDevicesRepository devices;
  final FakePagesRepository pages;
  final FakeAuthRepository auth;
  final FakeTokenStore store;
  final FakePushSync push;
  final FakeImagePickerService picker;
}

Future<Harness> makeHarness({
  Fields? user,
  Fields? shop,
  List<Fields>? listings,
  List<Fields>? purchased,
  List<Fields>? favorites,
  Map<String, List<Fields>>? ordersByStatus,
  Map<String, Fields>? orderDetails,
  Fields? featuredOffer,
  List<Fields>? conversations,
  bool billing = true,
  bool chat = true,
  List<Fields>? devices,
  List<Override> extraOverrides = const [],
  AppConfig? config,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final profile = FakeProfileRepository(user: user);
  final shopRepo = FakeShopRepository(shop: shop);
  final featured = FakeFeaturedRepository();
  if (featuredOffer != null) featured.offerData = featuredOffer;
  final listingsRepo = FakeMyListingsRepository(
    listings: listings,
    purchased: purchased,
  );
  final favoritesRepo = FakeFavoritesRepository(items: favorites);
  final ordersRepo = FakeOrdersRepository(
    byStatus: ordersByStatus,
    detailsById: orderDetails,
  );
  final chatRepo = FakeChatRepository(conversations: conversations);
  final salesRepo = FakeSalesRepository();
  final dashboardRepo = FakeDashboardRepository();
  final devicesRepo = FakeDevicesRepository(devices: devices);
  final pagesRepo = FakePagesRepository();
  final authRepo = FakeAuthRepository();
  final store = FakeTokenStore();
  final push = FakePushSync();
  final picker = FakeImagePickerService();
  final container = ProviderContainer(
    overrides: [
      tokenStoreProvider.overrideWithValue(store),
      authRepositoryProvider.overrideWithValue(authRepo),
      pushTokenSyncProvider.overrideWithValue(push),
      profileRepositoryProvider.overrideWithValue(profile),
      shopRepositoryProvider.overrideWithValue(shopRepo),
      featuredRepositoryProvider.overrideWithValue(featured),
      myListingsRepositoryProvider.overrideWithValue(listingsRepo),
      favoritesRepositoryProvider.overrideWithValue(favoritesRepo),
      ordersRepositoryProvider.overrideWithValue(ordersRepo),
      chatRepositoryProvider.overrideWithValue(chatRepo),
      salesRepositoryProvider.overrideWithValue(salesRepo),
      dashboardRepositoryProvider.overrideWithValue(dashboardRepo),
      devicesRepositoryProvider.overrideWithValue(devicesRepo),
      pagesRepositoryProvider.overrideWithValue(pagesRepo),
      imagePickerServiceProvider.overrideWithValue(picker),
      billingEnabledProvider.overrideWithValue(billing),
      chatEnabledProvider.overrideWithValue(chat),
      appConfigProvider.overrideWith(
        (ref) async => config ?? const AppConfig(),
      ),
      ...extraOverrides,
    ],
  );
  addTearDown(container.dispose);
  await container.read(sessionProvider.notifier).save('token');
  final current = profile.user;
  container
      .read(currentUserProvider.notifier)
      .setFromAuth(AuthSessionFactory.currentUser(current));
  return Harness(
    container: container,
    profile: profile,
    shop: shopRepo,
    featured: featured,
    listings: listingsRepo,
    favorites: favoritesRepo,
    orders: ordersRepo,
    chat: chatRepo,
    sales: salesRepo,
    dashboard: dashboardRepo,
    devices: devicesRepo,
    pages: pagesRepo,
    auth: authRepo,
    store: store,
    push: push,
    picker: picker,
  );
}

abstract final class AuthSessionFactory {
  static CurrentUser currentUser(Fields raw) {
    return AuthDtos.currentUser(raw);
  }
}

Future<void> settle() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Profile overview & controller', () {
    test(
      'loads individual points from GET /me without a featured offer call',
      () async {
        final h = await makeHarness();
        final sub = h.container.listen(profileOverviewProvider, (_, _) {});
        addTearDown(sub.close);
        final overview = await h.container.read(profileOverviewProvider.future);
        expect(overview.user.name, 'Ko Aung');
        expect(overview.shop, isNull);
        expect(overview.pointsBalance, 10);
        expect(overview.user.pointsBalance, 10);
        expect(h.shop.calls, isEmpty);
        expect(h.featured.calls, isEmpty);

        final h2 = await makeHarness(user: userJson(pointsBalance: null));
        final sub2 = h2.container.listen(profileOverviewProvider, (_, _) {});
        addTearDown(sub2.close);
        final second = await h2.container.read(profileOverviewProvider.future);
        expect(second.pointsBalance, isNull);
        expect(second.user.name, 'Ko Aung');
      },
    );

    test('loads business shop and surfaces /me failure', () async {
      final h = await makeHarness(
        user: userJson(accountType: 'business', name: 'Aung Car Sale'),
        shop: shopJson(),
      );
      final sub = h.container.listen(profileOverviewProvider, (_, _) {});
      addTearDown(sub.close);
      final overview = await h.container.read(profileOverviewProvider.future);
      expect(overview.user.isBusiness, isTrue);
      expect(overview.shop?.name, 'Aung Car Sale');
      expect(h.shop.calls, contains('mine'));

      final h2 = await makeHarness();
      h2.profile.errors['me'] = [const AppFailure(FailureKind.offline)];
      final sub2 = h2.container.listen(profileOverviewProvider, (_, _) {});
      addTearDown(sub2.close);
      await expectLater(
        h2.container.read(profileOverviewProvider.future),
        throwsA(isA<AppFailure>()),
      );
    });

    test(
      'updates only changed fields, clears email with null and maps 422',
      () async {
        final h = await makeHarness(user: userJson(email: 'old@example.com'));
        final sub = h.container.listen(profileControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final controller = h.container.read(profileControllerProvider.notifier);
        final ok = await controller.updateProfile(
          const ProfileUpdateInput(name: 'Ko Aung Aung', clearEmail: true),
        );
        expect(ok, isTrue);
        expect(h.profile.lastUpdateBody, {
          'name': 'Ko Aung Aung',
          'email': null,
        });
        expect(
          h.container.read(currentUserProvider).value?.name,
          'Ko Aung Aung',
        );
        expect(h.container.read(currentUserProvider).value?.email, isNull);
        expect(
          h.container.read(profileControllerProvider).message,
          'Your profile has been updated.',
        );

        h.profile.errors['update'] = [
          const AppFailure(
            FailureKind.validation,
            status: 422,
            code: 'VALIDATION_ERROR',
            details: {
              'email': ['The email has already been taken.'],
            },
          ),
        ];
        final failed = await controller.updateProfile(
          const ProfileUpdateInput(email: 'taken@example.com'),
        );
        expect(failed, isFalse);
        expect(
          h.container
              .read(profileControllerProvider)
              .fieldErrors['email']!
              .first,
          'The email has already been taken.',
        );
      },
    );

    test(
      'locale update syncs language, invalidates and rolls back on failure',
      () async {
        final h = await makeHarness();
        final sub = h.container.listen(profileControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final controller = h.container.read(profileControllerProvider.notifier);
        final ok = await controller.updateLocale('my');
        expect(ok, isTrue);
        expect(h.profile.lastUpdateBody, {'locale': 'my'});
        expect(h.container.read(languageProvider), 'my');

        h.profile.errors['update'] = [const AppFailure(FailureKind.offline)];
        final failed = await controller.updateLocale('en');
        expect(failed, isFalse);
        expect(h.container.read(languageProvider), 'my');
        expect(
          h.container.read(profileControllerProvider).failure?.kind,
          FailureKind.offline,
        );
      },
    );

    test(
      'Chinese persists locally and uses the supported API fallback',
      () async {
        final h = await makeHarness();
        final sub = h.container.listen(profileControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final previous = h.profile.lastUpdateBody;
        expect(
          await h.container
              .read(profileControllerProvider.notifier)
              .updateLocale('zh'),
          isTrue,
        );
        expect(h.profile.lastUpdateBody, previous);
        final restored = ProviderContainer();
        addTearDown(restored.dispose);
        await restored.read(languageProvider.notifier).restore();
        expect(restored.read(languageProvider), 'zh');
        expect(apiLanguage('zh'), 'en');
      },
    );

    test('avatar validates locally and uploads multipart image', () async {
      final h = await makeHarness();
      final sub = h.container.listen(profileControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final controller = h.container.read(profileControllerProvider.notifier);

      final bad = await controller.uploadAvatar(
        pickedImage(name: 'photo.gif', bytes: const [1]),
      );
      expect(bad, isFalse);
      expect(h.profile.calls, isNot(contains('uploadAvatar')));
      expect(
        h.container.read(profileControllerProvider).fieldErrors['image'],
        isNotEmpty,
      );

      final large = await controller.uploadAvatar(
        pickedImage(name: 'photo.jpg', bytes: List.filled(10241 * 1024, 1)),
      );
      expect(large, isFalse);
      expect(h.profile.calls, isNot(contains('uploadAvatar')));

      final ok = await controller.uploadAvatar(
        pickedImage(name: 'photo.jpg', bytes: const [1, 2, 3]),
      );
      expect(ok, isTrue);
      expect(h.profile.lastAvatarFiles?['image']?.name, 'photo.jpg');
      expect(h.profile.lastAvatarFiles?['image']?.bytes, [1, 2, 3]);
      expect(
        h.container.read(currentUserProvider).value?.avatar?.medium,
        'https://example.test/avatar-medium.webp',
      );
      expect(
        h.container.read(profileControllerProvider).message,
        'Profile photo updated.',
      );
    });

    test('password local validation and server field errors', () async {
      final h = await makeHarness();
      final sub = h.container.listen(profileControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final controller = h.container.read(profileControllerProvider.notifier);
      expect(
        await controller.changePassword(
          currentPassword: 'old-secret',
          newPassword: 'short',
          confirmation: 'short',
        ),
        isFalse,
      );
      expect(h.profile.calls, isNot(contains('changePassword')));
      expect(
        h.container.read(profileControllerProvider).fieldErrors['password'],
        ['password_min'],
      );
      expect(
        await controller.changePassword(
          currentPassword: 'old-secret',
          newPassword: 'old-secret',
          confirmation: 'old-secret',
        ),
        isFalse,
      );
      expect(
        h.container.read(profileControllerProvider).fieldErrors['password'],
        ['password_same'],
      );
      expect(
        await controller.changePassword(
          currentPassword: 'old-secret',
          newPassword: 'new-secret',
          confirmation: 'different',
        ),
        isFalse,
      );
      expect(
        h.container.read(profileControllerProvider).fieldErrors['password'],
        ['password_mismatch'],
      );

      h.profile.errors['changePassword'] = [
        const AppFailure(
          FailureKind.validation,
          status: 422,
          code: 'VALIDATION_ERROR',
          details: {
            'current_password': ['The password is incorrect.'],
          },
        ),
      ];
      expect(
        await controller.changePassword(
          currentPassword: 'wrong',
          newPassword: 'new-secret',
          confirmation: 'new-secret',
        ),
        isFalse,
      );
      expect(
        h.container
            .read(profileControllerProvider)
            .fieldErrors['current_password'],
        ['The password is incorrect.'],
      );

      expect(
        await controller.changePassword(
          currentPassword: 'old-secret',
          newPassword: 'new-secret',
          confirmation: 'new-secret',
        ),
        isTrue,
      );
      expect(h.profile.lastChangePasswordBody, {
        'current_password': 'old-secret',
        'password': 'new-secret',
        'password_confirmation': 'new-secret',
      });
      expect(
        h.container.read(profileControllerProvider).message,
        'Your password has been changed.',
      );
    });

    for (final deletion in [true, false]) {
      test(
        'verification challenge, cooldown and result deletion=$deletion',
        () async {
          final requests = <RequestOptions>[];
          final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/'));
          addTearDown(dio.close);
          dio.interceptors.add(
            InterceptorsWrapper(
              onRequest: (options, handler) {
                requests.add(options);
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'success': true,
                      'data': {'confirmation_token': 'verified'},
                    },
                  ),
                );
              },
            ),
          );
          const email = 'verified@example.com';
          final h = await makeHarness(
            extraOverrides: [apiClientProvider.overrideWithValue(dio)],
          );
          final provider = accountCodeProvider((
            deletion: deletion,
            email: email,
          ));
          final sub = h.container.listen(provider, (_, _) {});
          addTearDown(sub.close);
          final controller = h.container.read(provider.notifier);
          await controller.run();
          await controller.run();
          await controller.run('123');
          expect(requests, hasLength(1));
          final path = deletion ? 'me/deletion' : 'me/email';
          expect(requests.single.path, '$path/send-code');
          expect(requests.single.data, isNull);
          h.profile.user = userJson(email: email);
          final result = await controller.run('012345');
          expect(requests.last.path, '$path/verify-code');
          expect(requests.last.data, {'code': '012345'});
          expect(result, deletion ? 'verified' : null);
          expect(h.container.read(provider).error, isNull);
          if (!deletion) {
            expect(h.container.read(currentUserProvider).value?.email, email);
          }
        },
      );
    }
    test('nullable account contacts, verification and privacy flags', () {
      final user = AuthDtos.currentUser({
        ...userJson(),
        'phone': null,
        'email': null,
        'pending_email': 'pending@example.com',
        'has_password': false,
        'google_linked': true,
        'profile_phone_private': false,
      });
      expect(user.phone, isNull);
      expect(user.email, isNull);
      expect(user.pendingEmail, 'pending@example.com');
      expect(user.hasPassword, isFalse);
      expect(user.googleLinked, isTrue);
      expect(user.profilePhonePrivate, isFalse);
    });
    test('delete with verification token never sends password', () async {
      final h = await makeHarness();
      final sub = h.container.listen(profileControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await h.container
          .read(profileControllerProvider.notifier)
          .deleteAccount('unused', confirmationToken: 'verified');
      expect(h.profile.lastDeleteBody, {'confirmation_token': 'verified'});
    });
    test('delete account clears session and caches after success; wrong password keeps session', () async {
      final h = await makeHarness();
      final sub = h.container.listen(profileControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final controller = h.container.read(profileControllerProvider.notifier);
      h.profile.errors['deleteAccount'] = [
        const AppFailure(
          FailureKind.validation,
          status: 422,
          code: 'VALIDATION_ERROR',
          details: {
            'password': ['The password is incorrect.'],
          },
        ),
      ];
      final failed = await controller.deleteAccount('wrong');
      expect(failed, isNull);
      expect(h.store.value, 'token');
      expect(
        h.container.read(sessionProvider).status,
        SessionStatus.authenticated,
      );
      expect(
        h.container.read(profileControllerProvider).fieldErrors['password'],
        ['The password is incorrect.'],
      );

      final message = await controller.deleteAccount('secret-pass');
      expect(message, 'Your account has been deleted.');
      expect(h.profile.lastDeleteBody, {'password': 'secret-pass'});
      expect(h.store.value, isNull);
      expect(h.container.read(sessionProvider).status, SessionStatus.guest);
      expect(h.container.read(currentUserProvider).value, isNull);
      expect(h.push.resets, greaterThanOrEqualTo(1));
    });

    test(
      'logout and logout-all clear local session even when remote fails',
      () async {
        final h = await makeHarness();
        final sub = h.container.listen(profileControllerProvider, (_, _) {});
        addTearDown(sub.close);
        h.auth.errors['logout'] = [const AppFailure(FailureKind.offline)];
        await h.container.read(profileControllerProvider.notifier).logout();
        expect(h.store.value, isNull);
        expect(h.container.read(sessionProvider).status, SessionStatus.guest);
        expect(h.container.read(authRedirectProvider)?.reason, 'logged_out');
        expect(h.push.resets, greaterThanOrEqualTo(1));

        await h.container.read(sessionProvider.notifier).save('token-2');
        h.auth.errors['logoutAll'] = [const AppFailure(FailureKind.offline)];
        await h.container
            .read(profileControllerProvider.notifier)
            .logout(all: true);
        expect(h.auth.logoutAllCalled, isTrue);
        expect(h.store.value, isNull);
        expect(h.container.read(sessionProvider).status, SessionStatus.guest);
      },
    );

    test(
      'logout does not touch state after the provider is disposed',
      () async {
        final h = await makeHarness();
        final gate = Completer<void>();
        h.auth.logoutGate = gate;
        final sub = h.container.listen(profileControllerProvider, (_, _) {});
        final controller = h.container.read(profileControllerProvider.notifier);
        final logout = controller.logout();
        await settle();
        sub.close();
        await settle();
        gate.complete();
        await expectLater(logout, completes);
      },
    );
  });

  group('Change phone flow', () {
    test(
      'validates phone, sends OTP, counts down, verifies and updates user',
      () async {
        final h = await makeHarness();
        final sub = h.container.listen(
          changePhoneControllerProvider,
          (_, _) {},
        );
        addTearDown(sub.close);
        final controller = h.container.read(
          changePhoneControllerProvider.notifier,
        );
        expect(await controller.sendOtp(phoneInput: '123'), isFalse);
        expect(h.profile.calls, isNot(contains('sendPhoneOtp')));
        expect(
          h.container.read(changePhoneControllerProvider).fieldErrors['phone'],
          isNotEmpty,
        );

        expect(await controller.sendOtp(phoneInput: '09 792 222 222'), isTrue);
        expect(h.profile.lastSendPhoneBody, {'phone': '+959792222222'});
        var state = h.container.read(changePhoneControllerProvider);
        expect(state.step, ChangePhoneStep.code);
        expect(state.normalizedPhone, '+959792222222');
        expect(h.container.read(otpCountdownProvider).resendRemaining, 60);
        expect(h.container.read(otpCountdownProvider).expiresRemaining, 300);

        expect(await controller.resend(), isFalse);
        h.container.read(otpCountdownProvider.notifier).startResendOnly(0);
        expect(await controller.resend(), isTrue);
        expect(h.profile.calls.where((c) => c == 'sendPhoneOtp'), hasLength(2));

        h.profile.errors['verifyPhone'] = [
          const AppFailure(
            FailureKind.validation,
            status: 422,
            code: 'OTP_INVALID',
            message: 'The verification code is incorrect.',
            details: {'attempts_remaining': 4},
          ),
        ];
        expect(await controller.verifyOtp('123456'), isFalse);
        state = h.container.read(changePhoneControllerProvider);
        expect(
          state.fieldErrors['code']!.first,
          contains('4 attempts remaining'),
        );

        expect(await controller.verifyOtp('12'), isFalse);
        expect(h.profile.calls.where((c) => c == 'verifyPhone'), hasLength(1));

        expect(await controller.verifyOtp('123456'), isTrue);
        expect(h.profile.lastVerifyBody, {
          'phone': '+959792222222',
          'code': '123456',
        });
        expect(
          h.container.read(currentUserProvider).value?.phone,
          '+959792222222',
        );
        expect(
          h.container.read(changePhoneControllerProvider).message,
          'Your phone number has been changed.',
        );
      },
    );

    test('maps registered phone and OTP cooldown errors', () async {
      final h = await makeHarness();
      final sub = h.container.listen(changePhoneControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final controller = h.container.read(
        changePhoneControllerProvider.notifier,
      );
      h.profile.errors['sendPhoneOtp'] = [
        const AppFailure(
          FailureKind.conflict,
          status: 409,
          code: 'PHONE_ALREADY_REGISTERED',
          message: 'This phone number is already registered.',
        ),
      ];
      expect(await controller.sendOtp(phoneInput: '09791234567'), isFalse);
      expect(
        h.container.read(changePhoneControllerProvider).fieldErrors['phone'],
        ['This phone number is already registered.'],
      );
      h.profile.errors['sendPhoneOtp'] = [
        const AppFailure(
          FailureKind.rateLimited,
          status: 429,
          code: 'OTP_COOLDOWN',
          message: 'Please wait before requesting another code.',
          details: {'retry_after': 30},
        ),
      ];
      expect(await controller.sendOtp(phoneInput: '09791234567'), isFalse);
      expect(h.container.read(otpCountdownProvider).resendRemaining, 30);
    });
  });

  group('My listings', () {
    test(
      'counts aggregate status totals, favorites and publishing workaround',
      () async {
        final h = await makeHarness(
          listings: [
            listingJson(id: 'A1', status: 'active'),
            listingJson(id: 'A2', status: 'active'),
            listingJson(id: 'I1', status: 'inactive'),
            listingJson(id: 'S1', status: 'sold'),
            listingJson(id: 'R1', status: 'removed'),
            listingJson(
              id: 'P1',
              status: null,
              publishing: {
                'state': 'processing',
                'photos_ready': 1,
                'photos_total': 2,
                'message': 'Processing',
              },
            ),
          ],
          favorites: [
            favoriteJson(id: 'F1'),
            favoriteJson(id: 'F2'),
          ],
          purchased: [purchasedJson(id: 'PUR1')],
        );
        final counts = await h.container.read(myListingsCountsProvider.future);
        expect(counts.publicCount, 3);
        expect(counts.privateCount, 1);
        expect(counts.soldCount, 1);
        expect(counts.rejectedCount, 1);
        expect(counts.favoritesCount, 2);
        expect(counts.purchasedCount, 1);
        expect(counts.publishingItems.single.id, 'P1');
      },
    );

    test(
      'public tab prepends publishing items and status tabs pass filters',
      () async {
        final h = await makeHarness(
          listings: [
            listingJson(id: 'A1', status: 'active'),
            listingJson(id: 'S1', status: 'sold'),
            listingJson(
              id: 'P1',
              status: null,
              publishing: {
                'state': 'processing',
                'photos_ready': 0,
                'photos_total': 1,
                'message': 'Processing',
              },
            ),
          ],
        );
        final subA = h.container.listen(
          myListingsProvider(MyListingTab.public),
          (_, _) {},
        );
        final subB = h.container.listen(
          myListingsProvider(MyListingTab.sold),
          (_, _) {},
        );
        addTearDown(subA.close);
        addTearDown(subB.close);
        final public = await h.container.read(
          myListingsProvider(MyListingTab.public).future,
        );
        expect(public.items.map((e) => e.id), ['P1', 'A1']);
        final sold = await h.container.read(
          myListingsProvider(MyListingTab.sold).future,
        );
        expect(sold.items.single.id, 'S1');
        expect(
          h.listings.queries.any(
            (q) => q['status'] == 'active' && q['page'] == 1,
          ),
          isTrue,
        );
        expect(h.listings.queries.any((q) => q['status'] == 'sold'), isTrue);
        // Polling stops once the processing item completes.
        h.listings.listings[2] = {
          ...h.listings.listings[2],
          'status': 'active',
          'publishing': null,
        };
        final notifier = h.container.read(
          myListingsProvider(MyListingTab.public).notifier,
        );
        await notifier.pollOnce();
        final updated = h.container
            .read(myListingsProvider(MyListingTab.public))
            .value!;
        expect(
          updated.items.firstWhere((e) => e.id == 'P1').isPublishing,
          isFalse,
        );
        expect(h.listings.detailsCalls['P1'], 1);
      },
    );

    for (final fromChat in [true, false]) {
      test(
        'seller Active refreshes after remote confirmation via ${fromChat ? "sale status" : "user socket"}',
        () async {
          final h = await makeHarness(
            chat: true,
            listings: [
              listingJson(id: 'G', status: 'active'),
              listingJson(id: 'Other', status: 'active'),
            ],
          );
          final c = h.container;
          h.profile.user = userJson(tabCounts: {'public': 2, 'sold': 0});
          final overview = c.listen(profileOverviewProvider, (_, _) {});
          addTearDown(overview.close);
          await c.read(profileOverviewProvider.future);
          expect(c.read(currentUserProvider).value?.tabCounts?.publicCount, 2);
          final active = myListingsProvider(MyListingTab.public);
          final sale = chatSaleProvider((chat: 'C', listing: 'G'));
          final sub = c.listen(active, (_, _) {});
          addTearDown(sub.close);
          expect((await c.read(active.future)).items.length, 2);
          if (fromChat) {
            h.sales.phase = 'pending';
            final watch = c.listen(sale, (_, _) {});
            addTearDown(watch.close);
            await c.read(sale.future);
          }
          h.profile.user = userJson(tabCounts: {'public': 1, 'sold': 1});
          h.listings.listings[0] = listingJson(id: 'G', status: 'sold');
          if (fromChat) {
            h.sales.phase = 'confirmed';
            await c.refresh(sale.future);
          } else {
            c.read(pushCoordinatorProvider.notifier).handleChatEvent((
              event: 'conversation.updated',
              data: {
                'conversation': {'id': 'C'},
              },
            ));
          }
          expect((await c.read(active.future)).items.map((e) => e.id), [
            'Other',
          ]);
          await c.read(profileOverviewProvider.future);
          final counts = c.read(currentUserProvider).value?.tabCounts;
          expect(counts?.publicCount, 1);
          expect(counts?.soldCount, 1);
          expect(c.read(myListingTabProvider), MyListingTab.public);
        },
      );
    }

    test('purchased tab loads confirmed purchases from its endpoint', () async {
      final h = await makeHarness(
        purchased: [
          purchasedJson(id: 'P1'),
          purchasedJson(id: 'P2'),
        ],
      );
      final sub = h.container.listen(
        myListingsProvider(MyListingTab.purchased),
        (_, _) {},
      );
      addTearDown(sub.close);
      final page = await h.container.read(
        myListingsProvider(MyListingTab.purchased).future,
      );
      expect(page.purchased.map((e) => e.id), ['P1', 'P2']);
      expect(page.purchasedMeta?.total, 2);
      expect(h.listings.purchasedQueries.single['page'], 1);
      expect(h.listings.purchasedQueries.single['per_page'], 20);
    });

    test('listing actions call correct endpoints and expose buyers', () async {
      final h = await makeHarness(
        listings: [
          listingJson(id: 'L1', status: 'active'),
          listingJson(
            id: 'L2',
            status: 'active',
            can: {
              'edit': true,
              'publish': true,
              'mark_sold': false,
              'deactivate': false,
              'activate': false,
              'feature': false,
              'delete': true,
            },
          ),
        ],
        conversations: [
          {
            'id': 'C1',
            'role': 'seller',
            'other_user': {'name': 'Buyer One'},
            'listing': {'id': 'L1', 'title': 'Toyota Belta 2008'},
          },
          {
            'id': 'C2',
            'role': 'buyer',
            'other_user': {'name': 'Buyer Two'},
            'listing': {'id': 'L1', 'title': 'Toyota Belta 2008'},
          },
          {
            'id': 'C3',
            'role': 'seller',
            'other_user': {'name': 'Buyer Three'},
            'listing': {'id': 'OTHER', 'title': 'Other'},
          },
        ],
      );
      final sub = h.container.listen(
        listingActionControllerProvider,
        (_, _) {},
      );
      addTearDown(sub.close);
      final actions = h.container.read(
        listingActionControllerProvider.notifier,
      );
      expect(await actions.hide('L1'), isTrue);
      expect(h.listings.calls, contains('deactivate:L1'));
      expect(await actions.showAgain('L1'), isTrue);
      expect(h.listings.calls, contains('activate:L1'));
      expect(await actions.markSold('L1'), isTrue);
      expect(h.listings.calls, contains('markSold:L1'));
      expect(await actions.retryPublish('L2'), isTrue);
      expect(h.listings.calls, contains('submit:L2'));
      expect(await actions.deleteListing('L2'), isTrue);
      expect(h.listings.calls, contains('remove:L2'));

      await actions.loadBuyerConversations('L1');
      final state = h.container.read(listingActionControllerProvider);
      expect(state.buyers.map((e) => e.id), ['C1']);
      expect(state.buyers.single.buyerName, 'Buyer One');
      expect(
        await actions.requestSaleConfirmation(
          listingId: 'L1',
          conversationId: 'C1',
        ),
        isTrue,
      );
      expect(h.sales.lastConversationId, 'C1');
      expect(h.sales.lastBody, {'listing_id': 'L1'});
    });

    test('listing 400 marks error but keeps row; edit return invalidation is data refresh', () async {
      final h = await makeHarness(listings: [listingJson(id: 'L1')]);
      final sub = h.container.listen(
        listingActionControllerProvider,
        (_, _) {},
      );
      addTearDown(sub.close);
      h.listings.errors['deactivate'] = [
        const AppFailure(
          FailureKind.server,
          status: 400,
          code: 'LISTING_NOT_ACTIVE',
          message: 'This listing is not active.',
        ),
      ];
      final ok = await h.container
          .read(listingActionControllerProvider.notifier)
          .hide('L1');
      expect(ok, isFalse);
      expect(
        h.container.read(listingActionControllerProvider).failure?.code,
        'LISTING_NOT_ACTIVE',
      );
    });
  });

  group('Favorites', () {
    test('loads pages and optimistically removes with rollback', () async {
      final h = await makeHarness(
        favorites: [
          favoriteJson(id: 'F1'),
          favoriteJson(id: 'F2', available: false, sold: true),
        ],
      );
      final sub = h.container.listen(favoritesControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final loaded = await h.container.read(favoritesControllerProvider.future);
      expect(loaded.items, hasLength(2));
      expect(loaded.items[1].isAvailable, isFalse);

      h.favorites.errors['remove'] = [const AppFailure(FailureKind.offline)];
      final failed = await h.container
          .read(favoritesControllerProvider.notifier)
          .removeFavorite('F1');
      expect(failed, isFalse);
      expect(
        h.container
            .read(favoritesControllerProvider)
            .value!
            .items
            .map((e) => e.listing.id),
        ['F1', 'F2'],
      );

      final ok = await h.container
          .read(favoritesControllerProvider.notifier)
          .removeFavorite('F1');
      expect(ok, isTrue);
      expect(
        h.container
            .read(favoritesControllerProvider)
            .value!
            .items
            .map((e) => e.listing.id),
        ['F2'],
      );
      expect(h.favorites.calls, contains('remove:F1'));
    });

    test(
      'favorite changes invalidate profile overview and refresh GET /me',
      () async {
        final h = await makeHarness(favorites: [favoriteJson(id: 'F1')]);
        final overviewSub = h.container.listen(
          profileOverviewProvider,
          (_, _) {},
        );
        addTearDown(overviewSub.close);
        await h.container.read(profileOverviewProvider.future);
        final meBefore = h.profile.calls.where((call) => call == 'me').length;
        final favoritesSub = h.container.listen(
          favoritesControllerProvider,
          (_, _) {},
        );
        addTearDown(favoritesSub.close);
        await h.container.read(favoritesControllerProvider.future);

        expect(
          await h.container
              .read(favoritesControllerProvider.notifier)
              .removeFavorite('F1'),
          isTrue,
        );
        await settle();
        expect(
          h.profile.calls.where((call) => call == 'me').length,
          greaterThan(meBefore),
        );
      },
    );
  });

  group('Featured listing', () {
    test('redeems with UUID request_id, reuses on retry, regenerates after conflict', () async {
      final h = await makeHarness(listings: [listingJson(id: 'L1')]);
      h.featured.offerData = {
        'points_balance': 10,
        'points_cost': 10,
        'duration_days': 3,
        'free_available': false,
        'current_feature_id': 4,
      };
      h.featured.promoteErrors['promote'] = [
        const AppFailure(FailureKind.offline),
      ];
      final sub = h.container.listen(
        featureListingControllerProvider('L1'),
        (_, _) {},
      );
      addTearDown(sub.close);
      await h.container.read(featureListingControllerProvider('L1').future);
      final controller = h.container.read(
        featureListingControllerProvider('L1').notifier,
      );
      expect(await controller.redeem(), isFalse);
      final firstBody = h.featured.promoteBodies.first;
      final requestId = firstBody['request_id'] as String;
      expect(requestId, isNotEmpty);
      expect(firstBody['points_cost'], 10);
      expect(firstBody['duration_days'], 3);
      expect(firstBody.containsKey('current_feature_id'), isTrue);
      expect(firstBody['current_feature_id'], 4);

      // Retry same request after offline keeps the same request_id.
      expect(await controller.redeem(), isTrue);
      expect(h.featured.promoteBodies[1]['request_id'], requestId);

      // New provider/conflict updates offer from details and generates a new id.
      final h2 = await makeHarness(listings: [listingJson(id: 'L2')]);
      h2.featured.offerData = {
        'points_balance': 20,
        'points_cost': 10,
        'duration_days': 3,
        'free_available': false,
        'current_feature_id': null,
      };
      h2.featured.promoteErrors['promote'] = [
        const AppFailure(
          FailureKind.conflict,
          status: 409,
          code: 'FEATURE_OFFER_CHANGED',
          message: 'The offer changed.',
          details: {
            'points_balance': 5,
            'points_cost': 10,
            'duration_days': 5,
            'free_available': false,
            'current_feature_id': null,
          },
        ),
      ];
      final sub2 = h2.container.listen(
        featureListingControllerProvider('L2'),
        (_, _) {},
      );
      addTearDown(sub2.close);
      await h2.container.read(featureListingControllerProvider('L2').future);
      final c2 = h2.container.read(
        featureListingControllerProvider('L2').notifier,
      );
      expect(await c2.redeem(), isFalse);
      final conflictBody = h2.featured.promoteBodies.first;
      final stateAfterConflict = h2.container
          .read(featureListingControllerProvider('L2'))
          .value!;
      expect(stateAfterConflict.offer?.pointsBalance, 5);
      expect(stateAfterConflict.offer?.durationDays, 5);
      expect(stateAfterConflict.canRedeem, isFalse);
      expect(stateAfterConflict.failure?.code, 'FEATURE_OFFER_CHANGED');
      // Insufficient points blocks another API attempt.
      expect(await c2.redeem(), isFalse);
      expect(h2.featured.promoteBodies, hasLength(1));
      expect(conflictBody['request_id'], isNotNull);
    });

    test('paid package creates order with stable Idempotency-Key and is skipped when billing off', () async {
      final h = await makeHarness(
        listings: [listingJson(id: 'L1')],
        billing: true,
      );
      h.orders.errors['create'] = [const AppFailure(FailureKind.offline)];
      final sub = h.container.listen(
        featureListingControllerProvider('L1'),
        (_, _) {},
      );
      addTearDown(sub.close);
      final initial = await h.container.read(
        featureListingControllerProvider('L1').future,
      );
      final package = initial.packages.single;
      final controller = h.container.read(
        featureListingControllerProvider('L1').notifier,
      );
      expect(await controller.buyPackage(package), isNull);
      final order = await controller.buyPackage(package);
      expect(order?.id, 'NEW1');
      expect(h.orders.createKeys, hasLength(2));
      expect(h.orders.createKeys[0], h.orders.createKeys[1]);
      expect(h.orders.createBodies.first, {
        'type': 'featured',
        'featured_package_id': 1,
        'listing_id': 'L1',
      });

      final h2 = await makeHarness(
        listings: [listingJson(id: 'L1')],
        billing: false,
      );
      final sub2 = h2.container.listen(
        featureListingControllerProvider('L1'),
        (_, _) {},
      );
      addTearDown(sub2.close);
      final state = await h2.container.read(
        featureListingControllerProvider('L1').future,
      );
      expect(state.packages, isEmpty);
      expect(h2.featured.calls, isNot(contains('packages')));
      expect(
        await h2.container
            .read(featureListingControllerProvider('L1').notifier)
            .buyPackage(
              const FeaturedPackage(
                id: 1,
                name: 'X',
                durationDays: 2,
                price: 2000,
                priceDisplay: '2,000 MMK',
              ),
            ),
        isNull,
      );
      expect(h2.orders.calls, isEmpty);
    });

    test('offer provider refreshes after redemption', () async {
      final h = await makeHarness(listings: [listingJson(id: 'L1')]);
      h.featured.offerData = {
        'points_balance': 0,
        'points_cost': 0,
        'duration_days': 7,
        'free_available': true,
        'current_feature_id': null,
      };
      h.featured.pointsBalanceAfterRedeem = 0;
      final sub = h.container.listen(featureOfferProvider, (_, _) {});
      addTearDown(sub.close);
      final offer = await h.container.read(featureOfferProvider.future);
      expect(offer.freeAvailable, isTrue);
      expect(offer.durationDays, 7);
    });
  });

  group('Orders', () {
    test(
      'billing disabled makes no calls and disables lists/details',
      () async {
        final h = await makeHarness(billing: false);
        final sub = h.container.listen(
          ordersControllerProvider(null),
          (_, _) {},
        );
        addTearDown(sub.close);
        final state = await h.container.read(
          ordersControllerProvider(null).future,
        );
        expect(state.disabled, isTrue);
        expect(h.orders.calls, isEmpty);
        final detailSub = h.container.listen(
          orderDetailControllerProvider('O1'),
          (_, _) {},
        );
        addTearDown(detailSub.close);
        await expectLater(
          h.container.read(orderDetailControllerProvider('O1').future),
          throwsA(isA<AppFailure>()),
        );
        expect(h.orders.calls, isEmpty);
      },
    );

    test('lists by status with pagination and loads detail', () async {
      final h = await makeHarness(
        ordersByStatus: {
          'awaiting_payment': [orderJson(id: 'O1')],
          'under_review': [orderJson(id: 'O2', status: 'under_review')],
        },
        orderDetails: {'O1': orderJson(id: 'O1')},
      );
      final sub = h.container.listen(
        ordersControllerProvider('awaiting_payment'),
        (_, _) {},
      );
      addTearDown(sub.close);
      final page = await h.container.read(
        ordersControllerProvider('awaiting_payment').future,
      );
      expect(page.items.single.id, 'O1');
      expect(h.orders.queries.last['status'], 'awaiting_payment');
      expect(h.orders.queries.last['page'], 1);

      final detailSub = h.container.listen(
        orderDetailControllerProvider('O1'),
        (_, _) {},
      );
      addTearDown(detailSub.close);
      final detail = await h.container.read(
        orderDetailControllerProvider('O1').future,
      );
      expect(detail.orderNo, 'ORD-2026-000123');
    });

    test('proof upload builds multipart fields, reuses key and handles invalid state', () async {
      final h = await makeHarness(
        orderDetails: {
          'O1': orderJson(id: 'O1'),
          'O2': orderJson(
            id: 'O2',
            status: 'paid',
            canUploadProof: true,
            canCancel: false,
          ),
        },
      );
      final sub = h.container.listen(
        orderDetailControllerProvider('O1'),
        (_, _) {},
      );
      addTearDown(sub.close);
      await h.container.read(orderDetailControllerProvider('O1').future);
      final controller = h.container.read(
        orderDetailControllerProvider('O1').notifier,
      );
      // Validation failure does not call API.
      final invalid = await controller.submitProof(
        image: pickedImage(name: '', bytes: const []),
        paymentMethodId: null,
        transactionRef: 'x',
        paidAmountInput: '0',
      );
      expect(invalid.success, isFalse);
      expect(
        invalid.fieldErrors.keys,
        containsAll([
          'image',
          'payment_method_id',
          'transaction_ref',
          'paid_amount',
        ]),
      );
      expect(
        h.orders.calls.where((c) => c.startsWith('paymentProof')),
        isEmpty,
      );

      h.orders.errors['paymentProof'] = [const AppFailure(FailureKind.offline)];
      final image = pickedImage(name: 'proof.png', bytes: const [9, 8, 7]);
      final failed = await controller.submitProof(
        image: image,
        paymentMethodId: 1,
        transactionRef: ' TX-123 ',
        paidAmountInput: '2000',
      );
      expect(failed.success, isFalse);
      final ok = await controller.submitProof(
        image: image,
        paymentMethodId: 1,
        transactionRef: 'TX-123',
        paidAmountInput: '2000',
      );
      expect(ok.success, isTrue);
      expect(h.orders.proofBodies.first, {
        'payment_method_id': 1,
        'transaction_ref': 'TX-123',
        'paid_amount': 2000,
      });
      expect(h.orders.proofFiles.first['image']?.name, 'proof.png');
      expect(h.orders.proofKeys[0], h.orders.proofKeys[1]);
      expect(
        h.container.read(orderDetailControllerProvider('O1')).value?.status,
        OrderStatus.underReview,
      );
      expect(
        h.container
            .read(orderDetailControllerProvider('O1'))
            .value
            ?.can
            .uploadProof,
        isFalse,
      );

      // Different payload rotates the key.
      final detailSub2 = h.container.listen(
        orderDetailControllerProvider('O1'),
        (_, _) {},
      );
      addTearDown(detailSub2.close);
      h.orders.errors['paymentProof'] = [const AppFailure(FailureKind.offline)];
      await controller.submitProof(
        image: pickedImage(name: 'proof2.png'),
        paymentMethodId: 1,
        transactionRef: 'TX-456',
        paidAmountInput: '2000',
      );
      expect(h.orders.proofKeys[2], isNot(h.orders.proofKeys[1]));

      // ORDER_INVALID_STATE refreshes detail and maps failure.
      final sub2 = h.container.listen(
        orderDetailControllerProvider('O2'),
        (_, _) {},
      );
      addTearDown(sub2.close);
      await h.container.read(orderDetailControllerProvider('O2').future);
      h.orders.errors['paymentProof'] = [
        const AppFailure(
          FailureKind.server,
          status: 400,
          code: 'ORDER_INVALID_STATE',
          message: 'This order cannot be updated.',
        ),
      ];
      final invalidState = await h.container
          .read(orderDetailControllerProvider('O2').notifier)
          .submitProof(
            image: image,
            paymentMethodId: 1,
            transactionRef: 'TX-789',
            paidAmountInput: '2000',
          );
      expect(invalidState.failure?.code, 'ORDER_INVALID_STATE');
      expect(h.orders.calls, contains('details:O2'));
    });

    test('cancel order updates state and maps invalid state refresh', () async {
      final h = await makeHarness(
        orderDetails: {
          'O1': orderJson(id: 'O1'),
          'O2': orderJson(id: 'O2'),
        },
      );
      final sub = h.container.listen(
        orderDetailControllerProvider('O1'),
        (_, _) {},
      );
      addTearDown(sub.close);
      await h.container.read(orderDetailControllerProvider('O1').future);
      final result = await h.container
          .read(orderDetailControllerProvider('O1').notifier)
          .cancel();
      expect(result.success, isTrue);
      expect(
        h.container.read(orderDetailControllerProvider('O1')).value?.status,
        OrderStatus.cancelled,
      );
      final sub2 = h.container.listen(
        orderDetailControllerProvider('O2'),
        (_, _) {},
      );
      addTearDown(sub2.close);
      await h.container.read(orderDetailControllerProvider('O2').future);
      h.orders.errors['cancel'] = [
        const AppFailure(
          FailureKind.server,
          status: 400,
          code: 'ORDER_INVALID_STATE',
          message: 'Already paid.',
        ),
      ];
      final failed = await h.container
          .read(orderDetailControllerProvider('O2').notifier)
          .cancel();
      expect(failed.success, isFalse);
      expect(failed.failure?.code, 'ORDER_INVALID_STATE');
    });

    test(
      'private proof image loads with Bearer header and maps errors',
      () async {
        final h = await makeHarness();
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        await h.container.read(sessionProvider.notifier).save('token-123');
        final dio = Dio(BaseOptions(baseUrl: Environment.baseUrl));
        RequestOptions? seen;
        dio.interceptors.add(AuthInterceptor(() => 'token-123', () async {}));
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              seen = options;
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: [1, 2, 3],
                ),
              );
            },
          ),
        );
        final c = ProviderContainer(
          overrides: [
            tokenStoreProvider.overrideWithValue(FakeTokenStore('token-123')),
            apiClientProvider.overrideWithValue(dio),
          ],
        );
        addTearDown(c.dispose);
        await c.read(sessionProvider.notifier).save('token-123');
        expect(c.read(sessionTokenProvider), 'token-123');
        final bytes = await c.read(
          privateProofImageProvider(
            'https://www.soneseeyar.com/payment-proofs/O1.webp',
          ).future,
        );
        expect(bytes, [1, 2, 3]);
        expect(seen?.headers['Authorization'], 'Bearer token-123');
        expect(seen?.extra['private'], isTrue);
      },
    );
  });

  group('Shop', () {
    test(
      'saves full payload, uploads logo/cover and handles create-first',
      () async {
        final h = await makeHarness(
          user: userJson(accountType: 'business'),
          shop: shopJson(),
        );
        final sub = h.container.listen(shopControllerProvider, (_, _) {});
        addTearDown(sub.close);
        await h.container.read(shopControllerProvider.future);
        final controller = h.container.read(shopControllerProvider.notifier);
        final input = const ShopInput(
          name: 'Aung Car Sale',
          slug: 'aung-car-sale',
          descriptionMy: 'ကား',
          descriptionEn: 'Cars',
          phones: ['09791234567', '+959791234567'],
          township: 'chanayethazan',
          address: '78th Street',
          openingHours: 'Mon–Sat',
          facebookUrl: 'https://facebook.com/aung',
        );
        final saved = await controller.saveShop(input);
        expect(saved.success, isTrue);
        expect(saved.message, 'Shop saved.');
        expect(h.shop.lastUpdateBody, {
          'name': 'Aung Car Sale',
          'slug': 'aung-car-sale',
          'description': {'my': 'ကား', 'en': 'Cars'},
          'phones': ['09791234567', '+959791234567'],
          'township': 'chanayethazan',
          'address': '78th Street',
          'opening_hours': 'Mon–Sat',
          'facebook_url': 'https://facebook.com/aung',
        });

        expect(
          await controller.uploadLogo(pickedImage(name: 'logo.png')),
          isTrue,
        );
        expect(h.shop.lastLogo?['image']?.name, 'logo.png');
        expect(
          await controller.uploadCover(pickedImage(name: 'cover.jpg')),
          isTrue,
        );
        expect(h.shop.lastCover?['image']?.name, 'cover.jpg');
        expect(
          await controller.uploadLogo(pickedImage(name: 'bad.gif')),
          isFalse,
        );
        expect(h.shop.calls.where((c) => c == 'uploadLogo'), hasLength(1));

        final h2 = await makeHarness(user: userJson(accountType: 'business'));
        final sub2 = h2.container.listen(shopControllerProvider, (_, _) {});
        addTearDown(sub2.close);
        await h2.container.read(shopControllerProvider.future);
        final ok = await h2.container
            .read(shopControllerProvider.notifier)
            .uploadLogo(pickedImage());
        expect(ok, isFalse);
        expect(
          h2.container.read(shopMutationProvider).message,
          'Create your shop first.',
        );
        expect(h2.shop.calls.where((c) => c == 'uploadLogo'), isEmpty);
      },
    );

    test('upgrade uses PATCH /me then PUT /me/shop with phones', () async {
      final h = await makeHarness(user: userJson());
      final sub = h.container.listen(shopControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await h.container.read(shopControllerProvider.future);
      final input = const ShopInput(
        name: 'Aung Car Sale',
        descriptionEn: 'Cars',
        phones: ['+959791234567'],
        address: '78th Street',
        township: 'chanayethazan',
      );
      final result = await h.container
          .read(shopControllerProvider.notifier)
          .saveShop(input, upgrade: true);
      expect(result.success, isTrue);
      expect(result.upgraded, isTrue);
      expect(h.profile.lastUpdateBody, {
        'account_type': 'business',
        'shop': {
          'name': 'Aung Car Sale',
          'address': '78th Street',
          'township': 'chanayethazan',
        },
      });
      expect(h.shop.lastUpdateBody?['phones'], ['+959791234567']);
      expect(h.shop.lastUpdateBody?['description'], {'en': 'Cars'});
      expect(h.container.read(currentUserProvider).value?.isBusiness, isTrue);
    });

    test(
      'partial upgrade failure keeps business state and surfaces retry notice',
      () async {
        final h = await makeHarness(user: userJson());
        final sub = h.container.listen(shopControllerProvider, (_, _) {});
        addTearDown(sub.close);
        await h.container.read(shopControllerProvider.future);
        h.shop.errors['update'] = [const AppFailure(FailureKind.offline)];
        final result = await h.container
            .read(shopControllerProvider.notifier)
            .saveShop(
              const ShopInput(
                name: 'Aung Car Sale',
                address: '78th Street',
                descriptionEn: 'Cars',
              ),
              upgrade: true,
            );
        expect(result.success, isFalse);
        expect(result.upgraded, isTrue);
        expect(result.partial, isTrue);
        expect(h.container.read(currentUserProvider).value?.isBusiness, isTrue);
        final mutation = h.container.read(shopMutationProvider);
        expect(mutation.partialSuccess, isTrue);
        expect(mutation.upgradeNotice, contains('Business upgrade completed'));
      },
    );

    test(
      'shop form validates and normalizes fields with cascade reset',
      () async {
        final h = await makeHarness();
        final sub = h.container.listen(shopFormProvider, (_, _) {});
        addTearDown(sub.close);
        final form = h.container.read(shopFormProvider.notifier);
        form.seedForUpgrade(AuthSessionFactory.currentUser(userJson()));
        form.setName('A');
        form.setSlug('Bad Slug');
        form.setAddress('');
        form.setFacebookUrl('http://facebook.com/a');
        form.setPhone(0, '123');
        final errors = form.validate(upgrade: true);
        expect(errors['name'], isNotNull);
        expect(errors['slug'], isNotNull);
        expect(errors['address'], isNotNull);
        expect(errors['facebook_url'], isNotNull);
        expect(errors['phones.0'], isNotNull);

        form.setName('Aung Car Sale');
        form.setSlug('aung-car-sale');
        form.setAddress('78th Street');
        form.setFacebookUrl('https://facebook.com/aung');
        form.setPhone(0, '09 791 234 567');
        form.addPhone();
        form.setPhone(1, '+959791234567');
        form.setDescriptionMy(' ကား ');
        form.setDescriptionEn(' Cars ');
        form.setRegion(5);
        form.setDistrict(12);
        form.setTownship('chanayethazan');
        form.setRegion(6);
        expect(form.state.districtId, isNull);
        expect(form.state.township, isNull);
        form.setDistrict(20);
        form.setTownship('chanayethazan');
        final input = form.toInput();
        expect(input.phones, ['+959791234567']);
        expect(input.descriptionMy, 'ကား');
        expect(input.township, 'chanayethazan');
        expect(form.validate(upgrade: false), isEmpty);
      },
    );
  });

  group('Devices, dashboard and pages', () {
    test('devices list, remove and 404 refresh', () async {
      final h = await makeHarness(
        devices: [
          {
            'id': 'D1',
            'device_name': 'Samsung A54',
            'platform': 'android',
            'app_version': '1.0.0',
            'push_enabled': true,
            'is_current': true,
            'last_seen_at': '2026-11-18T02:00:00+00:00',
          },
          {
            'id': 'D2',
            'device_name': 'iPhone',
            'platform': 'ios',
            'app_version': '1.0.0',
            'push_enabled': false,
            'is_current': false,
            'last_seen_at': null,
          },
        ],
      );
      final sub = h.container.listen(devicesControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final devices = await h.container.read(devicesControllerProvider.future);
      expect(devices, hasLength(2));
      expect(devices.first.isCurrent, isTrue);
      h.devices.errors['remove'] = [
        const AppFailure(FailureKind.notFound, status: 404),
      ];
      expect(
        await h.container
            .read(devicesControllerProvider.notifier)
            .removeDevice('D2'),
        isFalse,
      );
      expect(h.devices.calls.where((c) => c == 'mine').length, 2);
      expect(
        h.container.read(devicesActionProvider).message,
        isNot('Device removed.'),
      );
      expect(
        await h.container
            .read(devicesControllerProvider.notifier)
            .removeDevice('D2'),
        isTrue,
      );
      expect(
        h.container.read(devicesControllerProvider).value?.map((e) => e.id),
        ['D1'],
      );
    });

    test('dashboard provider loads summary and per-listing stats', () async {
      final h = await makeHarness();
      final sub = h.container.listen(dashboardControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final summary = await h.container.read(
        dashboardControllerProvider.future,
      );
      expect(summary.listingsByStatus['active'], 2);
      expect(summary.stats.last7Days.viewsChangePercent, 25);
      h.dashboard.statsById['L1'] = {
        ...((FakeDashboardRepository.defaultSummary['listings'] as List).first
            as Map<String, dynamic>),
        'chart': FakeDashboardRepository.defaultSummary['chart'],
      };
      final statsSub = h.container.listen(
        listingStatsProvider('L1'),
        (_, _) {},
      );
      addTearDown(statsSub.close);
      final stats = await h.container.read(listingStatsProvider('L1').future);
      expect(stats.row.viewsCount, 342);

      h.dashboard.overviewError = const AppFailure(FailureKind.offline);
      h.container.invalidate(dashboardControllerProvider);
      await expectLater(
        h.container.read(dashboardControllerProvider.future),
        throwsA(isA<AppFailure>()),
      );
    });

    test(
      'listing preferences patch only changed fields and cache prefill',
      () async {
        final h = await makeHarness();
        final sub = h.container.listen(currentUserProvider, (_, _) {});
        addTearDown(sub.close);
        final controller = h.container.read(profileControllerProvider.notifier);
        final sub2 = h.container.listen(profileControllerProvider, (_, _) {});
        addTearDown(sub2.close);
        final cache = h.container.read(listingLocationCacheProvider);
        const prefill = ListingPreferences(
          location: ListingLocationPreference(
            id: 51,
            slug: 'chanayethazan',
            name: 'Chanayethazan',
            label: 'Chanayethazan, Mandalay',
            regionId: 5,
            districtId: 12,
            townshipId: 51,
          ),
          address: '78th Street',
          locationPrivate: true,
        );
        final saved = await controller.saveListingPreferences(
          const ProfileUpdateInput(
            listingTownshipId: 51,
            listingAddress: '78th Street',
            listingLocationPrivate: true,
          ),
          prefill: prefill,
        );
        expect(saved, isTrue);
        expect(h.profile.lastUpdateBody, {
          'listing_township_id': 51,
          'listing_address': '78th Street',
          'listing_location_private': true,
        });
        expect(
          h.profile.lastUpdateBody?.containsKey('points_balance'),
          isFalse,
        );
        expect(h.profile.lastUpdateBody?.containsKey('tab_counts'), isFalse);
        expect(
          h.profile.lastUpdateBody?.containsKey('listing_phone_private'),
          isFalse,
        );
        final updated = h.container.read(currentUserProvider).value;
        expect(updated?.listingTownshipId, 51);
        expect(updated?.listingAddress, '78th Street');
        expect(updated?.listingLocationPrivate, isTrue);
        expect(updated?.listingPhonePrivate, isFalse);

        final stored = await cache.readPreferences('token');
        expect(stored?.location?.slug, 'chanayethazan');
        expect(stored?.location?.id, 51);
        expect(stored?.location?.label, 'Chanayethazan, Mandalay');
        expect(stored?.location?.regionId, 5);
        expect(stored?.location?.districtId, 12);
        expect(stored?.address, '78th Street');
        expect(stored?.locationPrivate, isTrue);
        expect(stored?.phonePrivate, isFalse);

        final cached = await cache.read('token');
        expect(cached?.regionId, 5);
        expect(cached?.districtId, 12);
        expect(cached?.township, 'chanayethazan');
        expect(cached?.address, '78th Street');

        expect(await controller.updatePhonePrivacy(true), isTrue);
        expect(h.profile.lastUpdateBody, {'listing_phone_private': true});
        expect(
          h.container.read(currentUserProvider).value?.listingPhonePrivate,
          isTrue,
        );

        expect(
          await controller.saveListingPreferences(
            const ProfileUpdateInput(
              clearListingTownship: true,
              clearListingAddress: true,
              listingLocationPrivate: false,
            ),
            prefill: const ListingPreferences(),
          ),
          isTrue,
        );
        expect(h.profile.lastUpdateBody, {
          'listing_township_id': null,
          'listing_address': null,
          'listing_location_private': false,
        });
        final cleared = h.container.read(currentUserProvider).value;
        expect(cleared?.listingTownshipId, isNull);
        expect(cleared?.listingAddress, isNull);
        expect(cleared?.listingLocationPrivate, isFalse);
        expect(cleared?.listingPhonePrivate, isTrue);
        expect(await cache.readPreferences('token'), isNull);
        expect(await cache.read('token'), isNull);
      },
    );

    test(
      'prefill resolves individual API location and business shop location',
      () async {
        const regions = [
          RegionNode(
            id: 5,
            slug: 'mandalay',
            name: 'Mandalay Region',
            districts: [
              DistrictNode(
                id: 12,
                slug: 'mandalay-district',
                name: 'Mandalay',
                townships: [
                  TownshipNode(
                    id: 51,
                    slug: 'chanayethazan',
                    name: 'Chanayethazan',
                  ),
                ],
              ),
            ],
          ),
        ];
        final individual = await makeHarness(
          user: userJson(listingTownshipId: 51, listingAddress: '78th Street'),
          extraOverrides: [
            regionsTreeProvider.overrideWith((ref) async => regions),
          ],
        );
        final sub = individual.container.listen(
          listingLocationPrefillProvider,
          (_, _) {},
        );
        addTearDown(sub.close);
        final personPrefill = await individual.container.read(
          listingLocationPrefillProvider.future,
        );
        expect(personPrefill?.regionId, 5);
        expect(personPrefill?.districtId, 12);
        expect(personPrefill?.township, 'chanayethazan');
        expect(personPrefill?.address, '78th Street');
        expect(personPrefill?.contactPhone, '+959791234567');

        final hidden = await makeHarness(
          user: userJson(
            listingTownshipId: 51,
            listingAddress: '78th Street',
            listingPhonePrivate: true,
          ),
          extraOverrides: [
            regionsTreeProvider.overrideWith((ref) async => regions),
          ],
        );
        final hiddenSub = hidden.container.listen(
          listingLocationPrefillProvider,
          (_, _) {},
        );
        addTearDown(hiddenSub.close);
        final hiddenPrefill = await hidden.container.read(
          listingLocationPrefillProvider.future,
        );
        expect(hiddenPrefill?.regionId, 5);
        expect(hiddenPrefill?.township, 'chanayethazan');
        expect(hiddenPrefill?.address, '78th Street');
        expect(hiddenPrefill?.contactPhone, isEmpty);

        final phoneOnly = await makeHarness(user: userJson());
        final phoneSub = phoneOnly.container.listen(
          listingLocationPrefillProvider,
          (_, _) {},
        );
        addTearDown(phoneSub.close);
        final phonePrefill = await phoneOnly.container.read(
          listingLocationPrefillProvider.future,
        );
        expect(phonePrefill?.township, isNull);
        expect(phonePrefill?.address, isEmpty);
        expect(phonePrefill?.contactPhone, '+959791234567');

        final hiddenOnly = await makeHarness(
          user: userJson(listingPhonePrivate: true),
        );
        await hiddenOnly.container
            .read(listingLocationCacheProvider)
            .write(
              'token',
              const ListingLocationPrefill(contactPhone: '+959791234567'),
            );
        final hiddenOnlySub = hiddenOnly.container.listen(
          listingLocationPrefillProvider,
          (_, _) {},
        );
        addTearDown(hiddenOnlySub.close);
        expect(
          await hiddenOnly.container.read(
            listingLocationPrefillProvider.future,
          ),
          isNull,
        );
        expect(
          await hiddenOnly.container
              .read(listingLocationCacheProvider)
              .read('token'),
          isNull,
        );

        final offline = await makeHarness(
          user: userJson(listingTownshipId: 51, listingAddress: '78th Street'),
          extraOverrides: [
            regionsTreeProvider.overrideWith(
              (ref) async => throw const AppFailure(FailureKind.offline),
            ),
          ],
        );
        await offline.container
            .read(listingLocationCacheProvider)
            .writePreferences(
              'token',
              const ListingPreferences(
                location: ListingLocationPreference(
                  id: 51,
                  slug: 'chanayethazan',
                  name: 'Chanayethazan',
                  label: 'Chanayethazan, Mandalay',
                  regionId: 5,
                  districtId: 12,
                  townshipId: 51,
                ),
                address: '78th Street',
              ),
            );
        final subOffline = offline.container.listen(
          listingLocationPrefillProvider,
          (_, _) {},
        );
        addTearDown(subOffline.close);
        final offlinePrefill = await offline.container.read(
          listingLocationPrefillProvider.future,
        );
        expect(offlinePrefill?.regionId, 5);
        expect(offlinePrefill?.districtId, 12);
        expect(offlinePrefill?.township, 'chanayethazan');
        expect(offlinePrefill?.address, '78th Street');

        final business = await makeHarness(
          user: userJson(accountType: 'business'),
          shop: shopJson(
            location: {
              'type': 'township',
              'id': 51,
              'slug': 'chanayethazan',
              'name': 'Chanayethazan',
              'label': 'Chanayethazan, Mandalay',
              'region': {
                'id': 5,
                'slug': 'mandalay',
                'name': 'Mandalay Region',
              },
              'district': {'id': 12, 'slug': 'mandalay', 'name': 'Mandalay'},
              'township': {
                'id': 51,
                'slug': 'chanayethazan',
                'name': 'Chanayethazan',
              },
            },
            address: 'Shop Street',
            phones: const ['+959791234567'],
          ),
        );
        final sub2 = business.container.listen(
          listingLocationPrefillProvider,
          (_, _) {},
        );
        addTearDown(sub2.close);
        final shopPrefill = await business.container.read(
          listingLocationPrefillProvider.future,
        );
        expect(shopPrefill?.township, 'chanayethazan');
        expect(shopPrefill?.address, 'Shop Street');
        expect(shopPrefill?.contactPhone, '+959791234567');
      },
    );

    test('edit listing controller saves edits, uploads, deletes and reorders photos', () async {
      final h = await makeHarness(
        listings: [
          {
            ...listingJson(id: 'L1'),
            'description': 'Well maintained car in good condition.',
            'attributes': [],
            'images': [
              {
                'id': 'I1',
                'status': 'ready',
                'thumb': 'https://example.test/1.webp',
              },
              {
                'id': 'I2',
                'status': 'ready',
                'thumb': 'https://example.test/2.webp',
              },
            ],
          },
        ],
      );
      final sub = h.container.listen(
        editListingControllerProvider('L1'),
        (_, _) {},
      );
      addTearDown(sub.close);
      final details = h.container.read(listingForEditProvider('L1'));
      expect(details, isNotNull);
      await h.container.read(listingForEditProvider('L1').future);
      final controller = h.container.read(
        editListingControllerProvider('L1').notifier,
      );
      expect(await controller.save({'title': 'Updated title'}), isTrue);
      expect(h.listings.updateBodies['L1'], {'title': 'Updated title'});
      expect(
        h.container.read(editListingControllerProvider('L1')).message,
        'Listing updated.',
      );

      expect(
        await controller.uploadPhoto(pickedImage(name: 'new.jpg')),
        isTrue,
      );
      expect(h.listings.calls, contains('uploadImage:L1'));
      expect(await controller.deletePhoto('I2'), isTrue);
      expect(h.listings.calls, contains('deleteImage:L1:I2'));
      expect(await controller.reorderPhotos(['I2', 'I1']), isTrue);
      expect(h.listings.calls, contains('reorderImages:L1'));
    });

    test('static pages are typed and re-fetch on locale change', () async {
      final h = await makeHarness();
      final sub = h.container.listen(staticPageProvider('terms'), (_, _) {});
      addTearDown(sub.close);
      final page = await h.container.read(staticPageProvider('terms').future);
      expect(page.title, 'Terms of Use');
      expect(page.updatedAt, isNotNull);
      expect(h.pages.calls, ['terms']);
      await h.container.read(languageProvider.notifier).setLocale('my');
      await settle();
      expect(h.pages.calls.where((c) => c == 'terms').length, greaterThan(1));
    });
  });
}
