import 'package:sone_see_yar/features/auth/data/models/auth_dtos.dart';
import 'package:sone_see_yar/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:sone_see_yar/features/auth/domain/entities/login_input.dart';
import 'package:sone_see_yar/features/auth/domain/entities/register_input.dart';
import 'package:sone_see_yar/features/categories/data/repositories/categories_repository_impl.dart';
import 'package:sone_see_yar/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:sone_see_yar/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:sone_see_yar/features/devices/data/repositories/devices_repository_impl.dart';
import 'package:sone_see_yar/features/favorites/data/repositories/favorites_repository_impl.dart';
import 'package:sone_see_yar/features/featured/data/repositories/featured_repository_impl.dart';
import 'package:sone_see_yar/features/home/data/repositories/home_repository_impl.dart';
import 'package:sone_see_yar/features/listings/data/repositories/listings_repository_impl.dart';
import 'package:sone_see_yar/features/locations/data/repositories/locations_repository_impl.dart';
import 'package:sone_see_yar/features/my_listings/data/repositories/my_listings_repository_impl.dart';
import 'package:sone_see_yar/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sone_see_yar/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:sone_see_yar/features/orders/data/repositories/orders_repository_impl.dart';
import 'package:sone_see_yar/features/pages/data/repositories/pages_repository_impl.dart';
import 'package:sone_see_yar/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:sone_see_yar/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:sone_see_yar/features/search/data/repositories/search_repository_impl.dart';
import 'package:sone_see_yar/features/sellers/data/repositories/sellers_repository_impl.dart';
import 'package:sone_see_yar/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:sone_see_yar/features/settings/domain/repositories/settings_repository.dart';
import 'package:sone_see_yar/features/shop/data/repositories/shop_repository_impl.dart';
import 'package:sone_see_yar/features/system/data/repositories/system_repository_impl.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';

void main() {
  test('All documented operations build the expected requests', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1/'));
    addTearDown(dio.close);
    final source = RemoteSource(dio);
    late RequestOptions request;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          final Object data = switch (options.path) {
            'auth/register/send-otp' || 'auth/password/send-otp' => {
              'phone': '+959791234567',
              'expires_in': 300,
              'resend_after': 60,
            },
            'auth/register/verify-otp' => {
              'registration_token': 'a' * 64,
              'expires_in': 900,
            },
            'auth/password/verify-otp' => {
              'reset_token': 'b' * 64,
              'expires_in': 900,
            },
            'auth/register/email/send-code' ||
            'auth/password/email/send-code' => {
              'expires_in': 600,
              'resend_after': 60,
            },
            'auth/register/email/verify-code' => {
              'registration_token': 'c' * 64,
              'expires_in': 900,
            },
            'auth/password/email/verify-code' => {
              'reset_token': 'd' * 64,
              'expires_in': 900,
            },
            'auth/login' ||
            'auth/register' ||
            'auth/register/email' ||
            'auth/google' => {
              'access_token': 'test-token',
              'token_type': 'Bearer',
              'expires_after_inactive_days': 90,
              'user': {
                'id': '01JD3K8Q2XAB12CD34EF56GH78',
                'name': 'Ko Aung',
                'phone': '+959791234567',
                'phone_verified_at': '2026-11-17T08:30:00+00:00',
                'email': null,
                'account_type': 'individual',
                'account_type_label': 'Individual',
                'locale': 'my',
                'avatar': null,
                'is_verified': false,
                'status': 'active',
                'status_label': 'Active',
                'member_since': '2026-11-17T08:30:00+00:00',
                'last_login_at': '2026-11-18T02:00:00+00:00',
                'unread_notifications': 0,
              },
            },
            'me/devices' => {
              'id': 'device-1',
              'device_name': 'Sone See Yar android',
              'platform': 'android',
              'app_version': '1.0.0',
              'push_enabled': true,
              'is_current': true,
              'last_seen_at': '2026-11-18T02:00:00+00:00',
              'created_at': '2026-11-17T08:30:00+00:00',
            },
            'search' => {'posts': []},
            _ => [],
          };
          handler.resolve(
            Response(
              requestOptions: options,
              data: {'success': true, 'data': data},
              statusCode: 200,
            ),
          );
        },
      ),
    );
    final seen = <String>{};
    void verifyRequest(
      String method,
      String path,
      bool private,
      bool multipart,
      bool keyed,
    ) {
      expect(request.method, method, reason: path);
      expect(request.uri.path, '/api/v1/$path');
      expect(request.extra['private'], private, reason: path);
      expect(request.data is FormData, multipart, reason: path);
      expect(request.headers['Accept'], 'application/json', reason: path);
      if (!multipart) {
        expect(
          request.headers['Content-Type'],
          'application/json',
          reason: path,
        );
      }
      expect(request.headers['Idempotency-Key'], keyed ? 'retry-1' : null);
      seen.add('$method $path');
    }

    await SystemRepositoryImpl(source).configuration();
    verifyRequest('GET', 'config', false, false, false);
    await CategoriesRepositoryImpl(source).all();
    verifyRequest('GET', 'categories', false, false, false);
    await CategoriesRepositoryImpl(source).details('idValue');
    verifyRequest('GET', 'categories/idValue', false, false, false);
    await LocationsRepositoryImpl(source).regions();
    verifyRequest('GET', 'regions', false, false, false);
    await LocationsRepositoryImpl(source).search();
    verifyRequest('GET', 'locations/search', false, false, false);
    await HomeRepositoryImpl(source).feed();
    verifyRequest('GET', 'home', false, false, false);
    await SearchRepositoryImpl(source).find();
    verifyRequest('GET', 'listings', false, false, false);
    await ListingsRepositoryImpl(source).featured();
    verifyRequest('GET', 'listings/featured', false, false, false);
    await ListingsRepositoryImpl(source).details('idValue');
    verifyRequest('GET', 'listings/idValue', false, false, false);
    await ListingsRepositoryImpl(source).similar('listingValue');
    verifyRequest('GET', 'listings/listingValue/similar', false, false, false);
    await ListingsRepositoryImpl(source).contact('listingValue');
    verifyRequest('POST', 'listings/listingValue/contact', true, false, false);
    await SellersRepositoryImpl(source).details('idValue');
    verifyRequest('GET', 'sellers/idValue', false, false, false);
    await SellersRepositoryImpl(source).listings('sellerValue');
    verifyRequest('GET', 'sellers/sellerValue/listings', false, false, false);
    await ShopRepositoryImpl(source).details('idValue');
    verifyRequest('GET', 'shops/idValue', false, false, false);
    await ShopRepositoryImpl(source).listings('shopValue');
    verifyRequest('GET', 'shops/shopValue/listings', false, false, false);
    await FavoritesRepositoryImpl(source).add('listingValue');
    verifyRequest('POST', 'listings/listingValue/favorite', true, false, false);
    await FavoritesRepositoryImpl(source).remove('listingValue');
    verifyRequest(
      'DELETE',
      'listings/listingValue/favorite',
      true,
      false,
      false,
    );
    await FavoritesRepositoryImpl(source).mine();
    verifyRequest('GET', 'me/favorites', true, false, false);
    final authRepo = AuthRepositoryImpl(source);
    final otp = await authRepo.sendRegistrationOtp('+959791234567');
    verifyRequest('POST', 'auth/register/send-otp', false, false, false);
    expect(request.data['phone'], '+959791234567');
    expect(otp.resendAfter, 60);
    final verified = await authRepo.verifyRegistrationOtp(
      phone: '+959791234567',
      code: '123456',
    );
    verifyRequest('POST', 'auth/register/verify-otp', false, false, false);
    expect(request.data['phone'], '+959791234567');
    expect(request.data['code'], '123456');
    expect(verified.expiresIn, 900);
    final registered = await authRepo.register(
      RegisterInput(
        registrationToken: 'a' * 64,
        name: 'Golden Mobile Shop',
        password: 'secret-pass',
        passwordConfirmation: 'secret-pass',
        accountType: AccountTypes.business,
        address: 'No. 12, Yangon',
        township: 'chanayethazan',
        locale: 'my',
        deviceName: 'Sone See Yar android',
        platform: 'android',
        appVersion: '1.0.0',
        openingHours: 'Mon–Sat 9:00–18:00',
        description: 'New and used phones.',
      ),
    );
    verifyRequest('POST', 'auth/register', false, false, false);
    expect(request.data['account_type'], 'business');
    expect(request.data['address'], 'No. 12, Yangon');
    expect(request.data['township'], 'chanayethazan');
    expect(request.data['locale'], 'my');
    expect(request.data['platform'], 'android');
    expect(request.data['app_version'], '1.0.0');
    expect(request.data['device_name'], 'Sone See Yar android');
    expect(request.data.containsKey('description'), isFalse);
    expect(request.data.containsKey('opening_hours'), isFalse);
    expect(registered.user.name, 'Ko Aung');
    final emailOtp = await authRepo.sendEmailRegistrationCode(
      'Aung@Example.com',
    );
    verifyRequest('POST', 'auth/register/email/send-code', false, false, false);
    expect(request.data, {'email': 'aung@example.com'});
    expect(emailOtp.email, 'aung@example.com');
    expect(emailOtp.phone, isNull);
    expect(emailOtp.expiresIn, 600);
    expect(emailOtp.resendAfter, 60);
    final emailVerified = await authRepo.verifyEmailRegistrationCode(
      email: 'Aung@Example.com',
      code: '123456',
    );
    verifyRequest(
      'POST',
      'auth/register/email/verify-code',
      false,
      false,
      false,
    );
    expect(request.data, {'email': 'aung@example.com', 'code': '123456'});
    expect(emailVerified.token, 'c' * 64);
    expect(emailVerified.expiresIn, 900);
    final emailRegistered = await authRepo.registerWithEmail(
      RegisterInput(
        registrationToken: 'c' * 64,
        name: 'Golden Mobile Shop',
        password: 'secret-pass',
        passwordConfirmation: 'secret-pass',
        accountType: AccountTypes.business,
        address: 'No. 12, Yangon',
        township: 'chanayethazan',
        locale: 'my',
        deviceName: 'Sone See Yar android',
        platform: 'android',
        appVersion: '1.0.0',
      ),
    );
    verifyRequest('POST', 'auth/register/email', false, false, false);
    expect(request.data['registration_token'], 'c' * 64);
    expect(request.data['address'], 'No. 12, Yangon');
    expect(request.data['account_type'], 'business');
    expect(request.data['device_name'], 'Sone See Yar android');
    expect(emailRegistered.user.name, 'Ko Aung');
    final loggedIn = await authRepo.login(
      const LoginInput(
        phone: '+959791234567',
        password: 'secret-pass',
        deviceName: 'Sone See Yar ios',
        platform: 'ios',
        appVersion: '1.0.0',
      ),
    );
    verifyRequest('POST', 'auth/login', false, false, false);
    expect(request.data['phone'], '+959791234567');
    expect(request.data.containsKey('email'), isFalse);
    expect(request.data['device_name'], 'Sone See Yar ios');
    expect(request.data['platform'], 'ios');
    expect(request.data['app_version'], '1.0.0');
    expect(loggedIn.accessToken, 'test-token');
    await authRepo.login(
      const LoginInput(
        email: 'AUNG@Example.com',
        password: 'secret-pass',
        deviceName: 'Sone See Yar android',
        platform: 'android',
        appVersion: '1.0.0',
      ),
    );
    verifyRequest('POST', 'auth/login', false, false, false);
    expect(request.data['email'], 'aung@example.com');
    expect(request.data.containsKey('phone'), isFalse);
    await authRepo.loginWithGoogle(
      idToken: 'firebase-id-token',
      deviceName: 'Sone See Yar ios',
      platform: 'ios',
      appVersion: '1.0.0',
    );
    verifyRequest('POST', 'auth/google', false, false, false);
    expect(request.data['id_token'], 'firebase-id-token');
    expect(request.data['device_name'], 'Sone See Yar ios');
    expect(request.data['platform'], 'ios');
    expect(request.data['app_version'], '1.0.0');
    await authRepo.sendResetOtp('+959791234567');
    verifyRequest('POST', 'auth/password/send-otp', false, false, false);
    await authRepo.verifyResetOtp(phone: '+959791234567', code: '123456');
    verifyRequest('POST', 'auth/password/verify-otp', false, false, false);
    final emailReset = await authRepo.sendEmailResetCode('aung@example.com');
    verifyRequest('POST', 'auth/password/email/send-code', false, false, false);
    expect(request.data, {'email': 'aung@example.com'});
    expect(emailReset.expiresIn, 600);
    final emailResetToken = await authRepo.verifyEmailResetCode(
      email: 'aung@example.com',
      code: '123456',
    );
    verifyRequest(
      'POST',
      'auth/password/email/verify-code',
      false,
      false,
      false,
    );
    expect(emailResetToken.token, 'd' * 64);
    await authRepo.resetEmailPassword(
      resetToken: 'd' * 64,
      password: 'new-secret-pass',
    );
    verifyRequest('POST', 'auth/password/email/reset', false, false, false);
    expect(request.data['reset_token'], 'd' * 64);
    expect(request.data['password'], 'new-secret-pass');
    expect(request.data['password_confirmation'], 'new-secret-pass');
    await ShopRepositoryImpl(source).update(
      body: AuthDtos.shopExtrasRequest(
        const ShopExtrasInput(
          name: 'Golden Mobile Shop',
          address: 'No. 12, Yangon',
          township: 'chanayethazan',
          phones: ['+959791234567'],
          descriptionLocale: 'my',
          descriptionText: 'ဖုန်းအရောင်းဆိုင်',
          openingHours: 'Mon–Sat 9:00–18:00',
        ),
      ),
    );
    verifyRequest('PUT', 'me/shop', true, false, false);
    expect(request.data['phones'], ['+959791234567']);
    expect(request.data['township'], 'chanayethazan');
    expect(request.data['description'], {'my': 'ဖုန်းအရောင်းဆိုင်'});
    expect(request.data['opening_hours'], 'Mon–Sat 9:00–18:00');
    await authRepo.resetPassword(
      resetToken: 'b' * 64,
      password: 'new-secret-pass',
    );
    verifyRequest('POST', 'auth/password/reset', false, false, false);
    expect(request.data['reset_token'], 'b' * 64);
    expect(request.data['password_confirmation'], 'new-secret-pass');
    await authRepo.logout();
    verifyRequest('POST', 'auth/logout', true, false, false);
    await authRepo.logoutAll();
    verifyRequest('POST', 'auth/logout-all', true, false, false);
    await ApiDeviceRegistrar(source).registerPushDevice(
      fcmToken: 'fcm-token',
      platform: 'android',
      appVersion: '1.0.0',
    );
    verifyRequest('POST', 'me/devices', true, false, false);
    expect(request.data['fcm_token'], 'fcm-token');
    expect(request.data['platform'], 'android');
    expect(request.data['app_version'], '1.0.0');
    await ProfileRepositoryImpl(source).me();
    verifyRequest('GET', 'me', true, false, false);
    await ProfileRepositoryImpl(source).update();
    verifyRequest('PATCH', 'me', true, false, false);
    await ProfileRepositoryImpl(source).deleteAccount();
    verifyRequest('DELETE', 'me', true, false, false);
    await ProfileRepositoryImpl(source).changePassword();
    verifyRequest('PUT', 'me/password', true, false, false);
    await ProfileRepositoryImpl(source).sendPhoneOtp();
    verifyRequest('POST', 'me/phone/send-otp', true, false, false);
    await ProfileRepositoryImpl(source).verifyPhone();
    verifyRequest('POST', 'me/phone/verify', true, false, false);
    await ProfileRepositoryImpl(source).uploadAvatar(
      files: {
        'image': (name: 'test.png', bytes: [1]),
      },
    );
    verifyRequest('POST', 'me/avatar', true, true, false);
    await DevicesRepositoryImpl(source).mine();
    verifyRequest('GET', 'me/devices', true, false, false);
    await DevicesRepositoryImpl(source).register();
    verifyRequest('POST', 'me/devices', true, false, false);
    await DevicesRepositoryImpl(source).remove('idValue');
    verifyRequest('DELETE', 'me/devices/idValue', true, false, false);
    await MyListingsRepositoryImpl(source).mine();
    verifyRequest('GET', 'me/listings', true, false, false);
    await MyListingsRepositoryImpl(source)
        .purchased(query: {'page': 2, 'per_page': 20});
    verifyRequest('GET', 'me/listings', true, false, false);
    expect(request.queryParameters, {
      'page': 2,
      'per_page': 20,
      'status': 'purchased',
    });
    await MyListingsRepositoryImpl(source).publish(
      files: {
        'image': (name: 'test.png', bytes: [1]),
      },
      idempotencyKey: 'retry-1',
    );
    verifyRequest('POST', 'me/listings/publish', true, true, true);
    await MyListingsRepositoryImpl(source).details('idValue');
    verifyRequest('GET', 'me/listings/idValue', true, false, false);
    await MyListingsRepositoryImpl(source).update('idValue');
    verifyRequest('PATCH', 'me/listings/idValue', true, false, false);
    await MyListingsRepositoryImpl(source).remove('idValue');
    verifyRequest('DELETE', 'me/listings/idValue', true, false, false);
    await MyListingsRepositoryImpl(source).uploadImage(
      'listing_idValue',
      files: {
        'image': (name: 'test.png', bytes: [1]),
      },
    );
    verifyRequest(
      'POST',
      'me/listings/listing_idValue/images',
      true,
      true,
      false,
    );
    await MyListingsRepositoryImpl(source).reorderImages('listingValue');
    verifyRequest(
      'PUT',
      'me/listings/listingValue/images/order',
      true,
      false,
      false,
    );
    await MyListingsRepositoryImpl(source)
        .deleteImage('listing_idValue', 'idValue');
    verifyRequest(
      'DELETE',
      'me/listings/listing_idValue/images/idValue',
      true,
      false,
      false,
    );
    await MyListingsRepositoryImpl(source).submit('listingValue');
    verifyRequest(
      'POST',
      'me/listings/listingValue/submit',
      true,
      false,
      false,
    );
    await MyListingsRepositoryImpl(source).markSold('listingValue');
    verifyRequest(
      'POST',
      'me/listings/listingValue/mark-sold',
      true,
      false,
      false,
    );
    await MyListingsRepositoryImpl(source).deactivate('listingValue');
    verifyRequest(
      'POST',
      'me/listings/listingValue/deactivate',
      true,
      false,
      false,
    );
    await MyListingsRepositoryImpl(source).activate('listingValue');
    verifyRequest(
      'POST',
      'me/listings/listingValue/activate',
      true,
      false,
      false,
    );
    await ChatRepositoryImpl(source).authorize();
    verifyRequest('POST', 'broadcasting/auth', true, false, false);
    await ChatRepositoryImpl(source).conversations();
    verifyRequest('GET', 'me/conversations', true, false, false);
    await ChatRepositoryImpl(source).unreadCount();
    verifyRequest('GET', 'me/conversations/unread-count', true, false, false);
    await ChatRepositoryImpl(source).direct('userValue');
    verifyRequest('POST', 'users/userValue/conversations', true, false, false);
    await ChatRepositoryImpl(source).start('listingValue');
    verifyRequest(
      'POST',
      'listings/listingValue/conversations',
      true,
      false,
      false,
    );
    await ChatRepositoryImpl(source).details('idValue');
    verifyRequest('GET', 'conversations/idValue', true, false, false);
    await ChatRepositoryImpl(source).hide('idValue');
    verifyRequest('DELETE', 'conversations/idValue', true, false, false);
    await ChatRepositoryImpl(source).messages('conversation_idValue');
    verifyRequest(
      'GET',
      'conversations/conversation_idValue/messages',
      true,
      false,
      false,
    );
    await ChatRepositoryImpl(source).sendText('conversation_idValue');
    verifyRequest(
      'POST',
      'conversations/conversation_idValue/messages',
      true,
      false,
      false,
    );
    await ChatRepositoryImpl(source).sendPhoto(
      'conversationValue',
      files: {
        'image': (name: 'test.png', bytes: [1]),
      },
    );
    verifyRequest(
      'POST',
      'conversations/conversationValue/messages/image',
      true,
      true,
      false,
    );
    await ChatRepositoryImpl(source).markRead('conversationValue');
    verifyRequest(
      'POST',
      'conversations/conversationValue/read',
      true,
      false,
      false,
    );
    await ChatRepositoryImpl(source).typing('conversationValue');
    verifyRequest(
      'POST',
      'conversations/conversationValue/typing',
      true,
      false,
      false,
    );
    await ChatRepositoryImpl(source).blocked();
    verifyRequest('GET', 'me/blocked-users', true, false, false);
    await ChatRepositoryImpl(source).block('userValue');
    verifyRequest('POST', 'users/userValue/block', true, false, false);
    await ChatRepositoryImpl(source).unblock('userValue');
    verifyRequest('DELETE', 'users/userValue/block', true, false, false);
    await OrdersRepositoryImpl(source).mine();
    verifyRequest('GET', 'me/orders', true, false, false);
    await OrdersRepositoryImpl(source).details('idValue');
    verifyRequest('GET', 'me/orders/idValue', true, false, false);
    await OrdersRepositoryImpl(source).paymentProof(
      'orderValue',
      files: {
        'image': (name: 'test.png', bytes: [1]),
      },
      idempotencyKey: 'retry-1',
    );
    verifyRequest(
      'POST',
      'me/orders/orderValue/payment-proof',
      true,
      true,
      true,
    );
    await OrdersRepositoryImpl(source).cancel('orderValue');
    verifyRequest('POST', 'me/orders/orderValue/cancel', true, false, false);
    await OrdersRepositoryImpl(source).create(idempotencyKey: 'retry-1');
    verifyRequest('POST', 'orders', true, false, true);
    await DashboardRepositoryImpl(source).stats('listingValue');
    verifyRequest('GET', 'me/listings/listingValue/stats', true, false, false);
    await DashboardRepositoryImpl(source).overview();
    verifyRequest('GET', 'me/dashboard', true, false, false);
    await ShopRepositoryImpl(source).mine();
    verifyRequest('GET', 'me/shop', true, false, false);
    await ShopRepositoryImpl(source).update();
    verifyRequest('PUT', 'me/shop', true, false, false);
    await ShopRepositoryImpl(source).uploadLogo(
      files: {
        'image': (name: 'test.png', bytes: [1]),
      },
    );
    verifyRequest('POST', 'me/shop/logo', true, true, false);
    await ShopRepositoryImpl(source).uploadCover(
      files: {
        'image': (name: 'test.png', bytes: [1]),
      },
    );
    verifyRequest('POST', 'me/shop/cover', true, true, false);
    await NotificationsRepositoryImpl(source).mine();
    verifyRequest('GET', 'me/notifications', true, false, false);
    await NotificationsRepositoryImpl(source).unreadCount();
    verifyRequest('GET', 'me/notifications/unread-count', true, false, false);
    await NotificationsRepositoryImpl(source).readAll();
    verifyRequest('POST', 'me/notifications/read-all', true, false, false);
    await NotificationsRepositoryImpl(source).markRead('notificationValue');
    verifyRequest(
      'POST',
      'me/notifications/notificationValue/read',
      true,
      false,
      false,
    );
    await SettingsRepositoryImpl(source).preferences();
    verifyRequest('GET', 'me/notification-settings', true, false, false);
    await SettingsRepositoryImpl(source).update();
    verifyRequest('PUT', 'me/notification-settings', true, false, false);
    await FeaturedRepositoryImpl(source).packages();
    verifyRequest('GET', 'featured-packages', false, false, false);
    await FeaturedRepositoryImpl(source).promote('listingValue');
    verifyRequest(
      'POST',
      'me/listings/listingValue/feature',
      true,
      false,
      false,
    );
    await FeaturedRepositoryImpl(source).mine();
    verifyRequest('GET', 'me/featured', true, false, false);
    await FeaturedRepositoryImpl(source).offer();
    verifyRequest('GET', 'me/featured/offer', true, false, false);
    await SalesRepositoryImpl(source).status('conversation_idValue');
    verifyRequest(
      'GET',
      'conversations/conversation_idValue/sale',
      true,
      false,
      false,
    );
    await SalesRepositoryImpl(source).request('conversation_idValue');
    verifyRequest(
      'PUT',
      'conversations/conversation_idValue/sale',
      true,
      false,
      false,
    );
    await SalesRepositoryImpl(source).confirm('conversationValue');
    verifyRequest(
      'PUT',
      'conversations/conversationValue/sale/confirm',
      true,
      false,
      false,
    );
    await PagesRepositoryImpl(source).details('slugValue');
    verifyRequest('GET', 'pages/slugValue', false, false, false);

    await SearchRepositoryImpl(source).find(query: {'type': 'posts'});
    verifyRequest('GET', 'search', false, false, false);
    for (final (endpoint, path) in [
      (ApiEndpoint.emailSend, 'me/email/send-code'),
      (ApiEndpoint.emailVerify, 'me/email/verify-code'),
      (ApiEndpoint.deletionSend, 'me/deletion/send-code'),
      (ApiEndpoint.deletionVerify, 'me/deletion/verify-code'),
    ]) {
      final verify = path.contains('verify');
      await source.send(endpoint, body: verify ? {'code': '012345'} : {});
      verifyRequest('POST', path, true, false, false);
      expect(request.data, verify ? {'code': '012345'} : null);
    }
    await ProfileRepositoryImpl(source).linkGoogle('firebase-token');
    verifyRequest('POST', 'me/google', true, false, false);
    expect(request.data, {'id_token': 'firebase-token'});
    expect(seen, hasLength(102));
    expect(ApiEndpoint.values, hasLength(seen.length));
  });

  test(
    'Profile request builders send documented query, body and multipart shapes',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1/'));
      addTearDown(dio.close);
      final source = RemoteSource(dio);
      RequestOptions? last;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            last = options;
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: const {'success': true, 'data': null},
              ),
            );
          },
        ),
      );

      final profile = ProfileRepositoryImpl(source);
      await profile.update(
        body: {
          'listing_township_id': 1,
          'listing_address': 'ရန်ကုန်၊ လှည်းတန်း',
          'listing_location_private': true,
          'listing_phone_private': true,
        },
      );
      expect(last!.method, 'PATCH');
      expect(last!.path, 'me');
      expect(last!.headers['Accept'], 'application/json');
      expect(last!.headers['Content-Type'], 'application/json');
      expect(last!.data, {
        'listing_township_id': 1,
        'listing_address': 'ရန်ကုန်၊ လှည်းတန်း',
        'listing_location_private': true,
        'listing_phone_private': true,
      });
      expect(last!.extra['private'], isTrue);

      await profile.deleteAccount(body: {'password': 'secret-pass'});
      expect(last!.method, 'DELETE');
      expect(last!.path, 'me');
      expect(last!.data, {'password': 'secret-pass'});

      await profile.changePassword(
        body: {
          'current_password': 'old-pass',
          'password': 'new-pass',
          'password_confirmation': 'new-pass',
        },
      );
      expect(last!.method, 'PUT');
      expect(last!.path, 'me/password');

      await profile.sendPhoneOtp(body: {'phone': '+959792222222'});
      expect(last!.path, 'me/phone/send-otp');
      await profile.verifyPhone(
        body: {'phone': '+959792222222', 'code': '123456'},
      );
      expect(last!.path, 'me/phone/verify');

      await profile.uploadAvatar(
        files: {
          'image': (name: 'avatar.png', bytes: [1, 2]),
        },
      );
      expect(last!.path, 'me/avatar');
      final avatarForm = last!.data as FormData;
      expect(avatarForm.files.single.key, 'image');
      expect(avatarForm.files.single.value.filename, 'avatar.png');

      final listings = MyListingsRepositoryImpl(source);
      await listings.mine(
        query: {'status': 'active', 'page': 2, 'per_page': 1},
      );
      expect(last!.path, 'me/listings');
      expect(last!.queryParameters, {
        'status': 'active',
        'page': 2,
        'per_page': 1,
      });
      await listings.deactivate('L1');
      expect('${last!.method} ${last!.path}', 'POST me/listings/L1/deactivate');
      await listings.activate('L1');
      expect('${last!.method} ${last!.path}', 'POST me/listings/L1/activate');
      await listings.markSold('L1');
      expect('${last!.method} ${last!.path}', 'POST me/listings/L1/mark-sold');
      await listings.submit('L1');
      expect('${last!.method} ${last!.path}', 'POST me/listings/L1/submit');
      await listings.remove('L1');
      expect('${last!.method} ${last!.path}', 'DELETE me/listings/L1');

      final favorites = FavoritesRepositoryImpl(source);
      await favorites.mine(query: {'page': 2});
      expect(last!.path, 'me/favorites');
      expect(last!.queryParameters, {'page': 2});
      await favorites.remove('L1');
      expect('${last!.method} ${last!.path}', 'DELETE listings/L1/favorite');

      final orders = OrdersRepositoryImpl(source);
      await orders.mine(query: {'status': 'awaiting_payment', 'page': 2});
      expect(last!.path, 'me/orders');
      expect(last!.queryParameters, {'status': 'awaiting_payment', 'page': 2});
      await orders.create(
        body: {
          'type': 'featured',
          'featured_package_id': 1,
          'listing_id': 'L1',
        },
        idempotencyKey: 'order-key',
      );
      expect(last!.method, 'POST');
      expect(last!.path, 'orders');
      expect(last!.headers['Idempotency-Key'], 'order-key');
      expect(last!.data, {
        'type': 'featured',
        'featured_package_id': 1,
        'listing_id': 'L1',
      });
      await orders.paymentProof(
        'O1',
        body: {
          'payment_method_id': 1,
          'transaction_ref': 'TX-123',
          'paid_amount': 2000,
        },
        files: {
          'image': (name: 'proof.png', bytes: [1, 2]),
        },
        idempotencyKey: 'proof-key',
      );
      expect(last!.path, 'me/orders/O1/payment-proof');
      expect(last!.headers['Idempotency-Key'], 'proof-key');
      final proofForm = last!.data as FormData;
      final fields = {
        for (final field in proofForm.fields) field.key: field.value,
      };
      expect(fields['payment_method_id'], '1');
      expect(fields['transaction_ref'], 'TX-123');
      expect(fields['paid_amount'], '2000');
      expect(proofForm.files.single.key, 'image');
      expect(proofForm.files.single.value.filename, 'proof.png');
      await orders.cancel('O1');
      expect('${last!.method} ${last!.path}', 'POST me/orders/O1/cancel');

      final shop = ShopRepositoryImpl(source);
      await shop.update(
        body: {
          'name': 'Aung Car Sale',
          'slug': 'aung-car-sale',
          'description': {'my': 'ကား', 'en': 'Cars'},
          'phones': ['+959791234567'],
          'township': 'chanayethazan',
          'address': '78th Street',
          'opening_hours': 'Mon–Sat',
          'facebook_url': 'https://facebook.com/aung',
        },
      );
      expect(last!.method, 'PUT');
      expect(last!.path, 'me/shop');
      expect(last!.data['phones'], ['+959791234567']);
      expect(last!.data['township'], 'chanayethazan');
      expect(last!.data['description'], {'my': 'ကား', 'en': 'Cars'});
      await shop.uploadLogo(
        files: {
          'image': (name: 'logo.png', bytes: [1]),
        },
      );
      expect((last!.data as FormData).files.single.key, 'image');
      expect(last!.path, 'me/shop/logo');
      await shop.uploadCover(
        files: {
          'image': (name: 'cover.png', bytes: [1]),
        },
      );
      expect((last!.data as FormData).files.single.key, 'image');
      expect(last!.path, 'me/shop/cover');

      final featured = FeaturedRepositoryImpl(source);
      await featured.promote(
        'L1',
        body: {
          'request_id': '3f0c6c1e-8d0a-4c55-9a4e-0d6a5b8c2f11',
          'points_cost': 0,
          'duration_days': 7,
          'current_feature_id': null,
        },
      );
      expect(last!.method, 'POST');
      expect(last!.path, 'me/listings/L1/feature');
      expect((last!.data as Map).containsKey('current_feature_id'), isTrue);
      expect(last!.data['request_id'], '3f0c6c1e-8d0a-4c55-9a4e-0d6a5b8c2f11');

      final devices = DevicesRepositoryImpl(source);
      await devices.remove('D1');
      expect('${last!.method} ${last!.path}', 'DELETE me/devices/D1');

      final pages = PagesRepositoryImpl(source);
      await pages.details('account-deletion');
      expect('${last!.method} ${last!.path}', 'GET pages/account-deletion');
      expect(last!.extra['private'], isFalse);

      final sales = SalesRepositoryImpl(source);
      await sales.request('C1', body: {'listing_id': 'L1'});
      expect(last!.method, 'PUT');
      expect(last!.path, 'conversations/C1/sale');
      expect(last!.data, {'listing_id': 'L1'});
    },
  );

  test(
    'Alerts typed repositories send documented queries, UUID path and bodies',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1/'));
      addTearDown(dio.close);
      final source = RemoteSource(dio);
      RequestOptions? last;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            last = options;
            final path = options.path;
            Object? data;
            if (path == 'me/notifications') {
              final page = options.queryParameters['page'] as int? ?? 1;
              data = [
                {
                  'id': 'notif-$page',
                  'type': 'listing.removed',
                  'title': 'Listing removed',
                  'body': 'Removed by team',
                  'data': {'id': 'L1', 'url': null},
                  'is_read': false,
                  'read_at': null,
                  'created_at': '2026-11-19T05:00:00+00:00',
                },
              ];
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'success': true,
                    'data': data,
                    'meta': {
                      'current_page': page,
                      'per_page': 20,
                      'total': 21,
                      'last_page': 2,
                    },
                  },
                ),
              );
              return;
            }
            if (path == 'me/notifications/unread-count') {
              data = {'unread': 3};
            } else if (path == 'me/notifications/read-all') {
              data = {'unread': 0};
            } else if (path.endsWith('/read')) {
              data = {
                'id': '9b1e6c1a-4f1e-4a8e-9c47-0b6a1d2e3f40',
                'type': 'listing.removed',
                'title': 'Listing removed',
                'body': 'Removed by team',
                'data': {'id': 'L1', 'url': null},
                'is_read': true,
                'read_at': '2026-11-19T05:10:00+00:00',
                'created_at': '2026-11-19T05:00:00+00:00',
              };
            } else if (path == 'me/notification-settings') {
              data = {
                'marketing': options.method == 'PUT'
                    ? (options.data as Map)['marketing']
                    : true,
              };
            }
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'success': true, 'message': 'ok', 'data': data},
              ),
            );
          },
        ),
      );

      final notifications = NotificationsRepositoryImpl(source);
      final page = await notifications.fetchPage(page: 2);
      expect(last!.method, 'GET');
      expect(last!.path, 'me/notifications');
      expect(last!.queryParameters, {'page': 2});
      expect(last!.extra['private'], isTrue);
      expect(page.items.single.id, 'notif-2');
      expect(page.meta.currentPage, 2);
      expect(page.meta.lastPage, 2);
      expect(page.meta.total, 21);

      expect(await notifications.fetchUnreadCount(), 3);
      expect(
        '${last!.method} ${last!.path}',
        'GET me/notifications/unread-count',
      );
      expect(last!.extra['private'], isTrue);

      final marked = await notifications.markReadItem(
        '9b1e6c1a-4f1e-4a8e-9c47-0b6a1d2e3f40',
      );
      expect(last!.method, 'POST');
      expect(
        last!.path,
        'me/notifications/9b1e6c1a-4f1e-4a8e-9c47-0b6a1d2e3f40/read',
      );
      expect(last!.extra['private'], isTrue);
      expect(marked.isRead, isTrue);
      expect(marked.readAt, isNotNull);

      expect(await notifications.markAllReadItems(), 'ok');
      expect('${last!.method} ${last!.path}', 'POST me/notifications/read-all');

      final settings = SettingsRepositoryImpl(source);
      expect((await settings.fetchAlertSettings()).marketing, isTrue);
      expect('${last!.method} ${last!.path}', 'GET me/notification-settings');
      final saved = await settings.saveAlertSettings(false);
      expect(last!.method, 'PUT');
      expect(last!.path, 'me/notification-settings');
      expect(last!.extra['private'], isTrue);
      expect(last!.data, {'marketing': false});
      expect(saved.settings.marketing, isFalse);

      await DevicesRepositoryImpl(source).register(
        body: {
          'fcm_token': 'fcm-token',
          'platform': 'android',
          'app_version': '1.0.0',
        },
      );
      expect('${last!.method} ${last!.path}', 'POST me/devices');
      expect(last!.extra['private'], isTrue);
      expect(last!.data, {
        'fcm_token': 'fcm-token',
        'platform': 'android',
        'app_version': '1.0.0',
      });
    },
  );
}
