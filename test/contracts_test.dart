import 'package:sone_see_yar/features/auth/data/repositories/auth_repository_impl.dart';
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
import 'package:sone_see_yar/features/orders/data/repositories/orders_repository_impl.dart';
import 'package:sone_see_yar/features/pages/data/repositories/pages_repository_impl.dart';
import 'package:sone_see_yar/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:sone_see_yar/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:sone_see_yar/features/search/data/repositories/search_repository_impl.dart';
import 'package:sone_see_yar/features/sellers/data/repositories/sellers_repository_impl.dart';
import 'package:sone_see_yar/features/settings/data/repositories/settings_repository_impl.dart';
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
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'success': true,
                'data': {'access_token': 'test'},
              },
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
    await AuthRepositoryImpl(source).sendRegistrationOtp();
    verifyRequest('POST', 'auth/register/send-otp', false, false, false);
    await AuthRepositoryImpl(source).verifyRegistrationOtp();
    verifyRequest('POST', 'auth/register/verify-otp', false, false, false);
    await AuthRepositoryImpl(source).register();
    verifyRequest('POST', 'auth/register', false, false, false);
    await AuthRepositoryImpl(source)
        .login((phone: '09', password: 'demo', device: 'test'));
    verifyRequest('POST', 'auth/login', false, false, false);
    await AuthRepositoryImpl(source).sendResetOtp();
    verifyRequest('POST', 'auth/password/send-otp', false, false, false);
    await AuthRepositoryImpl(source).verifyResetOtp();
    verifyRequest('POST', 'auth/password/verify-otp', false, false, false);
    await AuthRepositoryImpl(source).resetPassword();
    verifyRequest('POST', 'auth/password/reset', false, false, false);
    await AuthRepositoryImpl(source).logout();
    verifyRequest('POST', 'auth/logout', true, false, false);
    await AuthRepositoryImpl(source).logoutAll();
    verifyRequest('POST', 'auth/logout-all', true, false, false);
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

    expect(seen, hasLength(88));
    expect(ApiEndpoint.values, hasLength(seen.length));
  });
}
