import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/utils/date_format.dart';
import 'package:sone_see_yar/core/validators/validators.dart';
import 'package:sone_see_yar/features/auth/data/models/auth_dtos.dart';
import 'package:sone_see_yar/features/dashboard/domain/entities/dashboard.dart';
import 'package:sone_see_yar/features/devices/domain/entities/device.dart';
import 'package:sone_see_yar/features/featured/domain/entities/featured.dart';
import 'package:sone_see_yar/features/my_listings/domain/entities/my_listing.dart';
import 'package:sone_see_yar/features/orders/domain/entities/order.dart';
import 'package:sone_see_yar/features/pages/domain/entities/static_page.dart';
import 'package:sone_see_yar/features/shop/domain/entities/shop.dart';
import 'package:sone_see_yar/shared/providers/theme.dart';
import 'package:uuid/uuid.dart';

Map<String, dynamic> _myListingJson({
  String? status = 'active',
  Map<String, dynamic>? publishing,
  Map<String, dynamic>? can,
  Map<String, dynamic>? statusReason,
}) => {
  'id': '01JE5A1B2C3D4E5F6G7H8J9K0M',
  'slug': 'toyota-belta-2008',
  'title': 'Toyota Belta 2008',
  'price': 45000000,
  'price_display': '45,000,000 MMK',
  'price_type': 'fixed',
  'price_type_label': 'Fixed price',
  'status': status,
  'status_label': status == null ? null : 'Active',
  'status_reason': statusReason,
  'publishing': publishing,
  'category': {'id': 2, 'slug': 'vehicles', 'name': 'Vehicles'},
  'location': {
    'type': 'township',
    'label': 'Chanayethazan, Mandalay',
    'township': {'name': 'Chanayethazan'},
  },
  'images': [
    {
      'id': 'img1',
      'status': 'ready',
      'thumb': 'https://example.test/thumb.webp',
    },
  ],
  'cover_image': {
    'id': 'img1',
    'status': 'ready',
    'thumb': 'https://example.test/thumb.webp',
  },
  'views_count': 3,
  'inquiries_count': 2,
  'favorites_count': 1,
  'is_featured': true,
  'featured_until': '2026-12-19T10:00:00+00:00',
  'sold_at': null,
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

Map<String, dynamic> _orderJson({
  String? status = 'awaiting_payment',
  Map<String, dynamic>? can,
}) => {
  'id': '01JE5M2Z9A3D4E5F6G7H8J9K0M',
  'order_no': 'ORD-2026-000123',
  'type': 'featured',
  'type_label': 'Featured listing',
  'item_name': 'Featured – 2 days',
  'duration_days': 2,
  'listing': {'id': 'L1', 'title': 'Toyota Belta 2008'},
  'amount': 2000,
  'amount_display': '2,000 MMK',
  'status': status,
  'status_label': 'Awaiting payment',
  'payment_method': {
    'id': 1,
    'name': 'KBZPay',
    'type': 'manual',
    'account_name': 'Aung',
    'account_number': '09123456789',
  },
  'payment_methods': [
    {
      'id': 1,
      'name': 'KBZPay',
      'type': 'manual',
      'account_name': 'Aung',
      'account_number': '09123456789',
      'instructions': 'Transfer and upload proof.',
    },
  ],
  'transaction_ref': null,
  'paid_amount': null,
  'proof_image_url': null,
  'pay_before': '2026-12-21T10:00:00+00:00',
  'created_at': '2026-12-18T10:00:00+00:00',
  'can': can ?? {'upload_proof': true, 'cancel': true},
};

Map<String, dynamic> _dashboardJson() => {
  'features': {'stats': true, 'charts': true},
  'listings_by_status': {
    'active': 2,
    'expired': 1,
    'sold': 1,
    'inactive': 3,
    'removed': 0,
  },
  'chat': {'conversations': 8, 'unread_messages': 2},
  'pending_orders': {'awaiting_payment': 1, 'under_review': 2},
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DTO parsing', () {
    test('parses Shop owner resource with translations and location', () {
      final shop = Shop.fromJson({
        'slug': 'aung-car-sale',
        'name': 'Aung Car Sale',
        'logo': {'thumb': 't', 'medium': 'm'},
        'cover': {'medium': 'cm', 'large': 'cl'},
        'description': 'Used cars',
        'description_translations': {'my': 'ကား', 'en': 'Used cars'},
        'phones': ['+959791234567'],
        'location': {
          'type': 'township',
          'id': 51,
          'slug': 'chanayethazan',
          'name': 'Chanayethazan',
          'label': 'Chanayethazan, Mandalay',
          'region': {'id': 5, 'slug': 'mandalay', 'name': 'Mandalay Region'},
          'district': {
            'id': 12,
            'slug': 'mandalay-district',
            'name': 'Mandalay',
          },
          'township': {
            'id': 51,
            'slug': 'chanayethazan',
            'name': 'Chanayethazan',
          },
        },
        'address': '78th Street',
        'opening_hours': 'Mon–Sat',
        'is_verified': true,
        'is_public': true,
        'updated_at': '2026-11-19T05:00:00+00:00',
      })!;
      expect(shop.slug, 'aung-car-sale');
      expect(shop.descriptionFor('my'), 'ကား');
      expect(shop.location?.regionId, 5);
      expect(shop.location?.districtId, 12);
      expect(shop.location?.townshipSlug, 'chanayethazan');
      expect(shop.isPublic, isTrue);
      expect(shop.phones.single, '+959791234567');
      expect(Shop.fromJson(null), isNull);
      expect(() => Shop.fromJson({'slug': 'only'}), throwsA(isA<AppFailure>()));
    });

    test('parses profile location, privacy, points and tab counts', () {
      final user = AuthDtos.currentUser({
        'id': 'u1',
        'name': 'Ko Aung',
        'phone': '+959791234567',
        'account_type': 'individual',
        'account_type_label': 'Individual',
        'locale': 'en',
        'status': 'active',
        'status_label': 'Active',
        'is_verified': false,
        'unread_notifications': 0,
        'member_since': '2026-11-17T08:30:00+00:00',
        'listing_township_id': 51,
        'listing_address': '78th Street',
        'listing_location_private': true,
        'listing_phone_private': false,
        'points_balance': 35,
        'tab_counts': {
          'public': 3,
          'favorites': 2,
          'purchased': 1,
          'private': 1,
          'sold': 2,
          'reject': 0,
        },
      });
      expect(user.listingTownshipId, 51);
      expect(user.listingAddress, '78th Street');
      expect(user.listingLocationPrivate, isTrue);
      expect(user.listingPhonePrivate, isFalse);
      expect(user.pointsBalance, 35);
      expect(user.tabCounts?.publicCount, 3);
      expect(user.tabCounts?.favoritesCount, 2);
      expect(user.tabCounts?.purchasedCount, 1);
      expect(user.tabCounts?.privateCount, 1);
      expect(user.tabCounts?.soldCount, 2);
      expect(user.tabCounts?.rejectCount, 0);

      final withoutFields = AuthDtos.currentUser({
        'id': 'u2',
        'name': 'Ko Aung',
        'phone': '+959791234567',
        'account_type': 'business',
        'account_type_label': 'Business',
        'locale': 'en',
        'status': 'active',
        'status_label': 'Active',
        'is_verified': false,
        'unread_notifications': 0,
        'member_since': '2026-11-17T08:30:00+00:00',
      });
      expect(withoutFields.listingTownshipId, isNull);
      expect(withoutFields.listingAddress, isNull);
      expect(withoutFields.listingLocationPrivate, isFalse);
      expect(withoutFields.listingPhonePrivate, isFalse);
      expect(withoutFields.pointsBalance, isNull);
      expect(withoutFields.tabCounts, isNull);
    });

    test('parses MyListing statuses, publishing states and can flags', () {
      final active = MyListing.fromJson(_myListingJson());
      expect(active.status, MyListingStatus.active);
      expect(active.coverThumb, 'https://example.test/thumb.webp');
      expect(active.can.feature, isTrue);
      expect(active.isFeatured, isTrue);
      expect(active.locationLine, 'Vehicles · Chanayethazan');
      expect(active.statusLabel, 'Active');

      final processing = MyListing.fromJson(
        _myListingJson(
          status: null,
          publishing: {
            'state': 'processing',
            'photos_ready': 1,
            'photos_total': 2,
            'error_code': null,
            'message': 'Processing photos',
          },
        ),
      );
      expect(processing.status, MyListingStatus.unknown);
      expect(processing.isPublishing, isTrue);
      expect(processing.publishing?.photosReady, 1);

      final failed = MyListing.fromJson(
        _myListingJson(
          status: null,
          publishing: {
            'state': 'failed',
            'photos_ready': 0,
            'photos_total': 1,
            'error_code': 'photo_failed',
            'message': 'Photo failed',
          },
        ),
      );
      expect(failed.isPublishFailed, isTrue);
      expect(failed.publishing?.errorCode, 'photo_failed');

      final removed = MyListing.fromJson(
        _myListingJson(
          status: 'removed',
          statusReason: {'reason': 'Policy violation'},
          can: {'delete': true},
        ),
      );
      expect(removed.status, MyListingStatus.removed);
      expect(removed.statusReason, 'Policy violation');
      expect(removed.can.edit, isFalse);

      expect(MyListingStatus.parse('future_status'), MyListingStatus.unknown);
      expect(() => MyListing.fromJson({'id': 'x'}), throwsA(isA<AppFailure>()));
    });

    test('parses favorites available and unavailable', () {
      final listing = {
        'id': 'L1',
        'title': 'Toyota Belta 2008',
        'price_display': '45,000,000 MMK',
        'is_sold': true,
        'is_favorited': true,
        'category': {'name': 'Vehicles'},
        'location': {'label': 'Location private'},
        'cover_image': {'thumb': 't'},
      };
      final available = FavoriteItem.fromJson({
        'favorited_at': '2026-12-01T05:00:00+00:00',
        'is_available': true,
        'listing': listing,
      });
      expect(available.isAvailable, isTrue);
      expect(available.listing.isSold, isTrue);
      expect(available.listing.locationLabel, 'Location private');
      final unavailable = FavoriteItem.fromJson({
        'favorited_at': '2026-12-01T05:00:00+00:00',
        'is_available': false,
        'listing': listing,
      });
      expect(unavailable.isAvailable, isFalse);
      expect(
        () => FavoriteItem.fromJson({'is_available': true}),
        throwsA(isA<AppFailure>()),
      );
    });

    test('parses purchased listing cards', () {
      final purchased = PurchasedListing.fromJson({
        'id': 'P1',
        'slug': 'toyota-belta-2008',
        'title': 'Toyota Belta 2008',
        'price': 45000000,
        'price_display': '45,000,000 MMK',
        'price_type_label': 'Fixed price',
        'is_sold': true,
        'is_favorited': false,
        'category': {'name': 'Vehicles'},
        'location': {'label': 'Chanayethazan, Mandalay'},
        'cover_image': {'thumb': 't'},
        'is_featured': false,
        'posted_at': '2026-12-01T10:01:00+00:00',
      });
      expect(purchased.id, 'P1');
      expect(purchased.title, 'Toyota Belta 2008');
      expect(purchased.isSold, isTrue);
      expect(purchased.priceText, '45,000,000 MMK');
      expect(purchased.metaLine, 'Vehicles · Chanayethazan, Mandalay');
      expect(purchased.coverThumb, 't');
      expect(
        () => PurchasedListing.fromJson({'id': 'x'}),
        throwsA(isA<AppFailure>()),
      );
    });

    test('parses featured offer, package and redeem result', () {
      final offer = FeaturedOffer.fromJson({
        'points_balance': 10,
        'points_cost': 10,
        'duration_days': 3,
        'free_available': false,
        'current_feature_id': 12,
      });
      expect(offer.hasEnoughPoints, isTrue);
      expect(offer.currentFeatureId, 12);
      final free = FeaturedOffer.fromJson({
        'points_balance': 0,
        'points_cost': 0,
        'duration_days': 7,
        'free_available': true,
        'current_feature_id': null,
      });
      expect(free.hasEnoughPoints, isTrue);
      expect(
        FeaturedOffer.tryFromDetails({
          'points_balance': 4,
          'points_cost': 10,
          'duration_days': 3,
          'free_available': false,
          'current_feature_id': null,
        })?.hasEnoughPoints,
        isFalse,
      );
      expect(FeaturedOffer.tryFromDetails({'points_balance': 4}), isNull);

      final package = FeaturedPackage.fromJson({
        'id': 1,
        'name': 'Featured – 2 days',
        'duration_days': 2,
        'price': 2000,
        'price_display': '2,000 MMK',
      });
      expect(package.priceDisplay, '2,000 MMK');
      final result = FeaturedRedeemResult.fromJson({
        'feature': {
          'id': 12,
          'listing': {'id': 'L1', 'title': 'Toyota', 'status': 'active'},
          'source': 'free',
          'source_label': 'Free first feature',
          'points_spent': 0,
          'starts_at': '2026-12-12T10:00:00+00:00',
          'ends_at': '2026-12-19T10:00:00+00:00',
          'is_running': true,
          'ended_early': false,
        },
        'points_balance': 10,
      });
      expect(result.pointsBalance, 10);
      expect(result.feature.listingId, 'L1');
    });

    test('parses Order with methods and unknown status fallback', () {
      final order = Order.fromJson(_orderJson());
      expect(order.status, OrderStatus.awaitingPayment);
      expect(order.can.uploadProof, isTrue);
      expect(order.paymentMethods.single.name, 'KBZPay');
      expect(order.listing?.title, 'Toyota Belta 2008');
      expect(order.amountDisplay, '2,000 MMK');
      final unknown = Order.fromJson(_orderJson(status: 'mystery'));
      expect(unknown.status, OrderStatus.unknown);
      expect(() => Order.fromJson({'id': 'x'}), throwsA(isA<AppFailure>()));
    });

    test('parses Dashboard summary and listing stats', () {
      final summary = DashboardSummary.fromJson(_dashboardJson());
      expect(summary.listingsByStatus['active'], 2);
      expect(summary.pendingOrdersTotal, 3);
      expect(summary.stats.last7Days.viewsChangePercent, 25.0);
      expect(summary.stats.last30Days.inquiriesChangePercent, isNull);
      expect(summary.chart, hasLength(2));
      expect(summary.chart.first.date, DateTime(2026, 10, 21));
      expect(summary.listings.single.favoritesCount, 12);
      final stats = ListingStats.fromJson({
        ..._dashboardJson()['listings']!.first as Map<String, dynamic>,
        'chart': _dashboardJson()['chart'],
      });
      expect(stats.row.id, 'L1');
      expect(stats.chart, hasLength(2));
    });

    test('parses Device, StaticPage and AppConfig', () {
      final device = Device.fromJson({
        'id': 'd1',
        'device_name': 'Samsung A54',
        'platform': 'android',
        'app_version': '1.0.0',
        'push_enabled': true,
        'is_current': true,
        'last_seen_at': '2026-11-18T02:00:00+00:00',
        'created_at': '2026-11-17T08:30:00+00:00',
      });
      expect(device.isCurrent, isTrue);
      expect(device.lastSeenAt, isNotNull);

      final page = StaticPage.fromJson({
        'slug': 'terms',
        'title': 'Terms of Use',
        'content': 'Line 1\nLine 2',
        'meta_description': null,
        'updated_at': '2026-12-11T00:00:00+00:00',
      });
      expect(page.title, 'Terms of Use');
      expect(page.updatedAt, isNotNull);

      final config = AppConfig.fromJson({
        'app': {'name': 'Sone See Yar'},
        'features': {
          'chat_enabled': false,
          'billing_enabled': true,
          'require_login_to_call': true,
        },
        'authentication': {
          'phone_enabled': true,
          'email_enabled': true,
          'google_enabled': true,
        },
        'support': {'email': 'support@example.com'},
        'links': {'terms_url': 'https://example.com/terms'},
        'uploads': {
          'max_listing_images': 4,
          'max_image_size_kb': 5120,
          'allowed_image_types': ['jpg', 'png'],
        },
      });
      expect(config.features.billingEnabled, isTrue);
      expect(config.features.chatEnabled, isFalse);
      expect(config.authentication.phoneEnabled, isTrue);
      expect(config.authentication.emailEnabled, isTrue);
      expect(config.authentication.googleEnabled, isTrue);
      expect(config.uploads.allowedImageTypes, ['jpg', 'png']);
      expect(config.support.email, 'support@example.com');
      final defaults = AppConfig.fromJson(const <String, dynamic>{});
      expect(defaults.authentication.phoneEnabled, isFalse);
      expect(defaults.authentication.emailEnabled, isTrue);
      expect(defaults.authentication.googleEnabled, isFalse);
    });
  });

  group('Validators and helpers', () {
    test('profile, password and shop validation rules', () {
      expect(validateProfileName('Ko Aung'), isNull);
      expect(validateProfileName('A'), 'name');
      expect(validateProfileEmail(null), isNull);
      expect(validateProfileEmail(''), isNull);
      expect(validateProfileEmail('bad'), 'email');
      expect(validateProfileEmail('a@b.co'), isNull);
      expect(validateCurrentPassword(''), 'current_password_required');
      expect(
        validatePasswordChange(
          currentPassword: 'secret-pass',
          newPassword: 'secret-pass',
          confirmation: 'secret-pass',
        ),
        'password_same',
      );
      expect(
        validatePasswordChange(
          currentPassword: 'secret-pass',
          newPassword: 'short',
          confirmation: 'short',
        ),
        'password_min',
      );
      expect(
        validatePasswordChange(
          currentPassword: 'secret-pass',
          newPassword: 'new-secret-pass',
          confirmation: 'other-pass',
        ),
        'password_mismatch',
      );
      expect(validateShopSlug('aung-car-sale'), isNull);
      expect(validateShopSlug('Bad Slug'), 'shop_slug');
      expect(validateFacebookUrl('https://facebook.com/aung'), isNull);
      expect(validateFacebookUrl('http://facebook.com/aung'), 'facebook_url');
      expect(
        validateShopPhones(['09791234567', '+959791234567', '09612345678']),
        isNull,
      );
      expect(
        validateShopPhones([
          '09791234567',
          '09791234567',
          '09791234567',
          '09791234567',
        ]),
        'phones_max',
      );
      expect(validateShopPhones(['123']), 'phone');
      expect(validateTransactionRef('TX123'), isNull);
      expect(validateTransactionRef('12'), 'transaction_ref');
      expect(validatePaidAmount('2000'), isNull);
      expect(validatePaidAmount('0'), 'paid_amount');
      expect(validatePaymentMethodId(null), 'payment_method');
    });

    test('Asia/Yangon date, count, percent and UUID formatting', () {
      final date = DateTime.utc(2026, 11, 17, 8, 30);
      expect(formatYangon(date, pattern: 'd MMM yyyy'), '17 Nov 2026');
      expect(
        formatYangon(date, pattern: 'd MMM yyyy, HH:mm'),
        '17 Nov 2026, 15:00',
      );
      expect(formatYangon(null), '');
      expect(formatCount(1234567), '1,234,567');
      expect(formatCount(-1200), '-1,200');
      expect(formatPercent(null), '–');
      expect(formatPercent(25), '+25.0%');
      expect(formatPercent(-10.5), '-10.5%');
      expect(formatPercent(0), '0.0%');
      expect(parseDateOnly('2026-10-21'), DateTime(2026, 10, 21));
      final uuid = const Uuid().v4();
      expect(
        uuid,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(const Uuid().v4(), isNot(uuid));
    });

    test(
      'theme provider persists theme_mode and restores legacy key',
      () async {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.withData({'theme_mode': 'dark'});
        final container = ProviderContainer();
        addTearDown(container.dispose);
        await container.read(themeModeProvider.notifier).restore();
        expect(container.read(themeModeProvider), ThemeMode.dark);
        expect(container.read(isDarkModeProvider), isTrue);
        await container.read(themeModeProvider.notifier).setDark(false);
        expect(container.read(themeModeProvider), ThemeMode.light);
        expect(await SharedPreferencesAsync().getString('theme_mode'), 'light');

        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.withData({'dark_mode': true});
        final legacy = ProviderContainer();
        addTearDown(legacy.dispose);
        await legacy.read(themeModeProvider.notifier).restore();
        expect(legacy.read(themeModeProvider), ThemeMode.dark);
      },
    );
  });
}
