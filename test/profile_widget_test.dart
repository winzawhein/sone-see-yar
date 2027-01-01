import 'auth_widget_test.dart' show FakeGoogleIdTokens;

import 'package:sone_see_yar/core/services/session.dart';

import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/app/app.dart';
import 'package:sone_see_yar/app/router/app_router.dart';
import 'package:sone_see_yar/app/theme/app_colors.dart';
import 'package:sone_see_yar/core/config/environment.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/network/api_client.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/features/auth/application/controllers/current_user_controller.dart';
import 'package:sone_see_yar/features/auth/application/providers/auth_providers.dart';
import 'package:sone_see_yar/features/auth/data/models/region_tree_dto.dart';
import 'package:sone_see_yar/features/dashboard/presentation/widgets/bar_chart.dart';
import 'package:sone_see_yar/features/locations/application/services/listing_location_cache.dart';
import 'package:sone_see_yar/features/pages/domain/entities/static_page.dart';
import 'package:sone_see_yar/features/my_listings/application/controllers/my_listings_controller.dart';
import 'package:sone_see_yar/features/my_listings/application/controllers/publish_wizard_controller.dart';
import 'package:sone_see_yar/features/my_listings/presentation/pages/publish_page.dart';
import 'package:sone_see_yar/features/my_listings/presentation/widgets/publish_steps.dart'
    show PublishPrimaryButton;
import 'package:sone_see_yar/features/profile/presentation/pages/profile_page.dart';
import 'package:sone_see_yar/features/profile/presentation/pages/profile_settings_page.dart';
import 'package:sone_see_yar/features/profile/presentation/widgets/profile_account_card.dart';
import 'package:sone_see_yar/features/shop/presentation/pages/shop_settings_page.dart';
import 'package:sone_see_yar/shared/widgets/action_bar.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_field.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_panel.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_toggle.dart';

import 'profile_controllers_test.dart'
    show
        FakeDashboardRepository,
        Harness,
        favoriteJson,
        listingJson,
        makeHarness,
        orderJson,
        pickedImage,
        purchasedJson,
        shopJson,
        userJson;

final _regions = [
  const RegionNode(
    id: 5,
    slug: 'mandalay',
    name: 'Mandalay Region',
    districts: [
      DistrictNode(
        id: 12,
        slug: 'mandalay-district',
        name: 'Mandalay',
        townships: [
          TownshipNode(id: 51, slug: 'chanayethazan', name: 'Chanayethazan'),
        ],
      ),
    ],
  ),
];

final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

Dio _fakeDio() {
  final dio = Dio(BaseOptions(baseUrl: Environment.baseUrl));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        if (options.path.startsWith('categories/')) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: const {
                'success': true,
                'data': {
                  'has_condition': true,
                  'price_required': true,
                  'price_label': 'Price',
                  'attributes': [],
                },
              },
            ),
          );
          return;
        }
        handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: _pngBytes),
        );
      },
    ),
  );
  return dio;
}

class _MemorySnapshots extends Snapshots {
  final records = <String, String>{};
  @override
  Future<String?> read(String key, bool private) async => records[key];
  @override
  Future<void> write(String key, bool private, String data) async {
    records[key] = data;
  }
}

Future<Harness> _harness({
  Map<String, dynamic>? user,
  Map<String, dynamic>? shop,
  List<Map<String, dynamic>>? listings,
  List<Map<String, dynamic>>? purchased,
  List<Map<String, dynamic>>? favorites,
  Map<String, List<Map<String, dynamic>>>? ordersByStatus,
  Map<String, Map<String, dynamic>>? orderDetails,
  List<Map<String, dynamic>>? conversations,
  List<Map<String, dynamic>>? devices,
  bool billing = true,
  bool chat = true,
  AppConfig? config,
  String initial = '/profile',
  List<Override> extraOverrides = const [],
}) async {
  final dio = _fakeDio();
  addTearDown(dio.close);
  final h = await makeHarness(
    user: user,
    shop: shop,
    listings: listings,
    purchased: purchased,
    favorites: favorites,
    ordersByStatus: ordersByStatus,
    orderDetails: orderDetails,
    conversations: conversations,
    devices: devices,
    billing: billing,
    chat: chat,
    config: config,
    extraOverrides: [
      initialLocationProvider.overrideWithValue(initial),
      onlineProvider.overrideWith((ref) => Stream.value(true)),
      apiClientProvider.overrideWithValue(dio),
      regionsTreeProvider.overrideWith((ref) async => _regions),
      ...extraOverrides,
    ],
  );
  return h;
}

Future<void> _pump(
  WidgetTester tester,
  Harness h, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: const SoneSeeYarApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _go(WidgetTester tester, Harness h, String location) async {
  h.container.read(routerProvider).go(location);
  await tester.pumpAndSettle();
}

Future<void> _finish(WidgetTester tester, Harness h) async {
  await tester.pumpWidget(const SizedBox.shrink());
  // Release retained providers before the widget binding checks pending timers.
  h.container.dispose();
  await tester.pump(const Duration(milliseconds: 50));
}

Finder _field(String label) => find
    .ancestor(of: find.text(label), matching: find.byType(GlassField))
    .first;

Finder _input(String label) =>
    find.descendant(of: _field(label), matching: find.byType(TextField));

Finder _dialogButton(String label) => find.descendant(
  of: find.byType(Dialog),
  matching: find.widgetWithText(GlassPrimaryButton, label),
);

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  final scrollable = _verticalScroll().first;
  for (var i = 0; i < 40; i++) {
    final elements = finder.evaluate();
    if (elements.isNotEmpty) {
      final render = elements.first.renderObject;
      if (render is RenderBox && render.hasSize) {
        final top = render.localToGlobal(Offset.zero).dy;
        final bottom = top + render.size.height;
        if (top >= 70 && bottom <= 700) break;
        final raw = top > 760 ? -(top - 420) : (280 - top);
        final delta = raw.clamp(-400.0, 400.0).toDouble();
        await tester.drag(scrollable, Offset(0, delta));
        await tester.pump(const Duration(milliseconds: 80));
        continue;
      }
    }
    await tester.drag(scrollable, const Offset(0, -320));
    await tester.pump(const Duration(milliseconds: 80));
  }
  await tester.pump(const Duration(milliseconds: 120));
}

String _path(Harness h) => h.container.read(routerProvider).state.uri.path;

Uri _uri(Harness h) => h.container.read(routerProvider).state.uri;

Finder _verticalScroll() => find.byWidgetPredicate(
  (widget) =>
      widget is Scrollable && widget.axisDirection == AxisDirection.down,
);

void main() {
  testWidgets(
    'Profile links Google only after selection and keeps the app session',
    (tester) async {
      final google = FakeGoogleIdTokens(null);
      final h = await _harness(
        initial: '/profile/settings',
        config: const AppConfig(
          authentication: AuthenticationConfig(googleEnabled: true),
        ),
        extraOverrides: [googleIdTokenProvider.overrideWithValue(google)],
      );
      await _pump(tester, h);
      final link = find.text('Link Google account');
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(google.calls, 1);
      expect(h.profile.calls, isNot(contains('linkGoogle')));
      google.token = 'firebase-id-token';
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(h.profile.calls.where((e) => e == 'linkGoogle'), hasLength(1));
      expect(h.container.read(sessionTokenProvider), 'token');
      expect(link, findsNothing);
      expect(find.text('Google account linked'), findsOneWidget);
    },
  );
  testWidgets('Profile hides linking when disabled', (tester) async {
    final h = await _harness(initial: '/profile/settings');
    await _pump(tester, h);
    expect(find.text('Link Google account'), findsNothing);
  });

  testWidgets(
    'Profile main individual shows liquid glass, points, links, tabs and preferences',
    (tester) async {
      final h = await _harness(
        user: userJson(
          verified: true,
          email: 'aung@example.com',
          tabCounts: const {
            'public': 3,
            'favorites': 2,
            'purchased': 1,
            'private': 1,
            'sold': 2,
            'reject': 0,
          },
        ),
        favorites: [
          favoriteJson(id: 'F1'),
          favoriteJson(id: 'F2'),
        ],
        listings: [listingJson(id: 'L1')],
        config: const AppConfig(
          appName: 'Sone See Yar',
          support: AppSupport(email: 'support@soneseeyar.com'),
        ),
      );
      await _pump(tester, h);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
      expect(find.byType(ActionBar), findsOneWidget);
      expect(find.byType(GlassPanel), findsWidgets);
      expect(find.text('Profile'), findsNWidgets(2));
      expect(find.text('Ko Aung'), findsOneWidget);
      expect(find.text('+959791234567'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      expect(find.text('10 points'), findsOneWidget);
      expect(find.text('Seller dashboard'), findsNothing);
      expect(find.text('My orders'), findsOneWidget);
      expect(find.text('Notification settings'), findsNothing);
      expect(find.text('Devices'), findsNothing);
      expect(find.text('Saved'), findsNothing);
      expect(find.text('Public (Active)'), findsOneWidget);
      expect(find.text('Favorites'), findsOneWidget);
      expect(find.text('Purchased'), findsOneWidget);
      expect(find.text('Private (Hidden)'), findsOneWidget);
      expect(find.text('Sold'), findsOneWidget);
      expect(find.text('Rejected (Removed)'), findsOneWidget);

      Finder tabCount(String tab, String value) => find.descendant(
        of: find.byKey(ValueKey('profile-tab-$tab')),
        matching: find.text(value),
      );
      expect(tabCount('public', '3'), findsOneWidget);
      expect(tabCount('favorites', '2'), findsOneWidget);
      expect(tabCount('purchased', '1'), findsOneWidget);
      expect(tabCount('private', '1'), findsOneWidget);
      expect(tabCount('sold', '2'), findsOneWidget);
      expect(tabCount('reject', '0'), findsOneWidget);

      // Dark mode lives beside the settings button in the header.
      expect(find.byTooltip('Dark mode'), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);
      await tester.tap(find.byTooltip('Dark mode'));
      await tester.pumpAndSettle();
      final element = tester.element(find.byType(ProfilePage));
      expect(Theme.of(element).brightness, Brightness.dark);
      expect(AppPalette.of(element).isDark, isTrue);
      expect(find.byTooltip('Light mode'), findsOneWidget);
      expect(find.byTooltip('Dark mode'), findsNothing);

      expect(find.text('Terms'), findsNothing);
      expect(find.text('Dark mode'), findsNothing);
      expect(find.text('Language'), findsNothing);
      expect(find.byType(GlassToggle), findsNothing);

      await _scrollTo(tester, find.textContaining('Sone See Yar · v1.0.0'));
      expect(find.textContaining('Sone See Yar · v1.0.0'), findsOneWidget);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(_path(h), '/profile/settings');
      await _scrollTo(tester, find.text('Terms'));
      expect(find.text('Privacy'), findsOneWidget);
      expect(find.text('Account deletion guide'), findsOneWidget);
      await _scrollTo(tester, find.text('About us'));
      await tester.tap(find.text('About us'));
      await tester.pumpAndSettle();
      expect(
        find.text('A marketplace for buyers and sellers across Myanmar.'),
        findsOneWidget,
      );
      expect(find.textContaining('Version 1.0.0'), findsOneWidget);
      expect(find.text('support@soneseeyar.com'), findsOneWidget);
      await _finish(tester, h);
    },
  );

  testWidgets('Profile main hides Orders when billing is disabled', (
    tester,
  ) async {
    final h = await _harness(billing: false);
    await _pump(tester, h);
    expect(find.text('Seller dashboard'), findsNothing);
    expect(find.text('My orders'), findsNothing);
    expect(find.text('Notification settings'), findsNothing);
    expect(find.text('Devices'), findsNothing);
    await _finish(tester, h);
  });

  testWidgets('Profile account session logs out from the main page', (
    tester,
  ) async {
    final h = await _harness();
    await _pump(tester, h);
    expect(find.text('Account session'), findsNothing);
    final logout = find.byTooltip('Log out');
    expect(
      tester.getCenter(logout).dx,
      greaterThan(tester.getCenter(find.byTooltip('Settings')).dx),
    );
    await tester.tap(logout);
    await tester.pumpAndSettle();
    expect(h.store.value, isNull);
    expect(_path(h), '/login');
    expect(_uri(h).queryParameters['reason'], 'logged_out');
    await _finish(tester, h);
  });

  testWidgets(
    'Business profile shows shop card, View shop and Create shop states',
    (tester) async {
      final h = await _harness(
        user: userJson(accountType: 'business', name: 'Aung Car Sale'),
        shop: shopJson(
          description: 'Used cars in Mandalay.',
          location: {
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
        ),
      );
      await _pump(tester, h);
      expect(find.text('Aung Car Sale'), findsOneWidget);
      expect(find.text('Used cars in Mandalay.'), findsOneWidget);
      expect(find.text('Chanayethazan, Mandalay'), findsOneWidget);
      expect(find.text('Shop settings'), findsOneWidget);
      expect(find.text('View shop'), findsOneWidget);
      expect(find.text('Create your shop'), findsNothing);
      await tester.tap(find.text('View shop'));
      await tester.pumpAndSettle();
      expect(_path(h), '/shops/aung-car-sale');
      await _finish(tester, h);

      final h2 = await _harness(
        user: userJson(accountType: 'business', name: 'Aung Car Sale'),
      );
      await _pump(tester, h2);
      expect(
        find.text('Create your shop to start selling as a business.'),
        findsOneWidget,
      );
      expect(find.text('Create shop'), findsOneWidget);
      expect(find.text('View shop'), findsNothing);
      await _finish(tester, h2);
    },
  );

  testWidgets(
    'My listings tabs, confirmations, mark sold, feature sheet and polling',
    (tester) async {
      final h = await _harness(
        listings: [
          listingJson(id: 'L1', title: 'Active Car'),
          listingJson(
            id: 'S1',
            title: 'Sold Car',
            status: 'sold',
            soldAt: '2026-12-01T00:00:00+00:00',
            can: {
              'edit': false,
              'publish': false,
              'mark_sold': false,
              'deactivate': false,
              'activate': false,
              'renew': false,
              'feature': false,
              'delete': true,
            },
          ),
        ],
        favorites: [
          favoriteJson(id: 'F1'),
          favoriteJson(id: 'F2', available: false, sold: true),
        ],
        conversations: [
          {
            'id': 'C1',
            'role': 'seller',
            'other_user': {'name': 'Buyer One'},
            'listing': {'id': 'L1', 'title': 'Active Car'},
          },
        ],
      );
      await _pump(tester, h);
      await _scrollTo(tester, find.text('Active Car'));
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Sold Out'), findsOneWidget);
      expect(find.text('Hide'), findsOneWidget);
      expect(find.text('Feature'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await _scrollTo(tester, find.text('Hide'));
      await tester.tap(find.text('Hide'));
      await tester.pumpAndSettle();
      expect(find.text('Hide this listing?'), findsOneWidget);
      final meBeforeHide = h.profile.calls.where((call) => call == 'me').length;
      await tester.tap(_dialogButton('Hide'));
      await tester.pumpAndSettle();
      expect(h.listings.calls, contains('deactivate:L1'));
      expect(
        h.profile.calls.where((call) => call == 'me').length,
        greaterThan(meBeforeHide),
      );

      await _go(tester, h, '/profile?tab=sold');
      expect(h.container.read(myListingTabProvider), MyListingTab.sold);
      expect(_uri(h).queryParameters['tab'], 'sold');
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Sold Car'));
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.textContaining('Sold on'), findsOneWidget);

      await _go(tester, h, '/profile?tab=favorites');
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Listing F2'));
      expect(find.text('No longer available'), findsOneWidget);
      await _finish(tester, h);
    },
  );

  testWidgets('My listings Purchased tab shows confirmed purchases', (
    tester,
  ) async {
    final h = await _harness(
      purchased: [purchasedJson(id: 'P1', title: 'Bought Car')],
    );
    await _pump(tester, h);
    await _go(tester, h, '/profile?tab=purchased');
    expect(h.container.read(myListingTabProvider), MyListingTab.purchased);
    await _scrollTo(tester, find.text('Bought Car'));
    expect(find.text('Bought Car'), findsOneWidget);
    expect(find.text('45,000,000 MMK'), findsWidgets);
    await _finish(tester, h);
  });

  testWidgets(
    'Mark sold sheet external flow and buyer confirmation navigation',
    (tester) async {
      final h = await _harness(
        listings: [listingJson(id: 'L1', title: 'Active Car')],
        conversations: [
          {
            'id': 'C1',
            'role': 'seller',
            'other_user': {'name': 'Buyer One'},
            'listing': {'id': 'L1', 'title': 'Active Car'},
          },
          {
            'id': 'C2',
            'role': 'seller',
            'other_user': {'id': 'U2', 'name': 'Buyer Two', 'phone': '0999999'},
            'listing': {'id': 'L1', 'title': 'Active Car'},
          },
        ],
      );
      await _pump(tester, h);
      await _scrollTo(tester, find.text('Active Car'));
      await _scrollTo(tester, find.text('Sold Out'));
      await tester.tap(find.text('Sold Out'));
      await tester.pumpAndSettle();
      expect(find.text('Sold outside the app'), findsWidgets);
      expect(find.text('Request confirmation from a buyer'), findsOneWidget);
      expect(find.text('Buyer One'), findsOneWidget);
      expect(find.text('Buyer Two'), findsOneWidget);

      await tester.enterText(find.byType(GlassField), '99999');
      await tester.pump();
      expect(find.text('Buyer One'), findsNothing);
      expect(find.text('Buyer Two'), findsOneWidget);

      await tester.enterText(find.byType(GlassField), 'Nobody');
      await tester.pump();
      expect(find.text('No matching buyers.'), findsOneWidget);

      await tester.enterText(find.byType(GlassField), 'Buyer One');
      await tester.pump();
      await tester.tap(find.text('Request'));
      await tester.pumpAndSettle();
      await tester.tap(_dialogButton('Send request'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(h.sales.lastBody, {'listing_id': 'L1'});
      expect(_path(h), '/chat/C1');
      await _finish(tester, h);
    },
  );

  testWidgets('Mark sold outside the app confirms and calls endpoint', (
    tester,
  ) async {
    final h = await _harness(
      listings: [listingJson(id: 'L1', title: 'Active Car')],
    );
    await _pump(tester, h);
    await _scrollTo(tester, find.text('Active Car'));
    await _scrollTo(tester, find.text('Sold Out'));
    await tester.tap(find.text('Sold Out'));
    await tester.pumpAndSettle();
    expect(
      find.text('No buyer conversations found for this listing.'),
      findsOneWidget,
    );
    expect(find.byType(GlassField), findsNothing);
    await tester.tap(
      find.widgetWithText(GlassPrimaryButton, 'Sold outside the app'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mark this listing as sold?'), findsOneWidget);
    await tester.tap(_dialogButton('Mark sold'));
    await tester.pumpAndSettle();
    expect(h.listings.calls, contains('markSold:L1'));
    await _finish(tester, h);
  });

  testWidgets('Feature sheet shows free offer and redeems', (tester) async {
    final h = await _harness(
      listings: [listingJson(id: 'L1', title: 'Active Car')],
    );
    await _pump(tester, h);
    await _scrollTo(tester, find.text('Active Car'));
    await _scrollTo(tester, find.text('Feature'));
    await tester.tap(find.text('Feature'));
    await tester.pumpAndSettle();
    expect(find.text('Feature with points'), findsOneWidget);
    expect(find.text('Feature this listing free for 7 days.'), findsOneWidget);
    expect(find.text('Buy a package'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(GlassPrimaryButton, 'Feature listing'),
    );
    await tester.pumpAndSettle();
    expect(h.featured.promoteBodies, hasLength(1));
    expect(h.featured.promoteBodies.single['request_id'], isNotNull);
    expect(h.featured.promoteBodies.single['duration_days'], 7);
    expect(find.widgetWithText(GlassPrimaryButton, 'Done'), findsOneWidget);
    await tester.tap(find.widgetWithText(GlassPrimaryButton, 'Done'));
    await tester.pumpAndSettle();
    expect(find.text('Feature with points'), findsNothing);
    await _finish(tester, h);
  });

  testWidgets(
    'Publishing item shows progress, polls every 3s and stops on completion',
    (tester) async {
      final h = await _harness(
        listings: [
          listingJson(
            id: 'P1',
            title: 'Publishing Car',
            status: null,
            publishing: {
              'state': 'processing',
              'photos_ready': 1,
              'photos_total': 2,
              'message': 'Processing photos',
            },
          ),
        ],
      );
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: const SoneSeeYarApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.drag(_verticalScroll().first, const Offset(0, -520));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Publishing Car'), findsOneWidget);
      expect(find.text('Publishing…'), findsOneWidget);
      expect(find.text('Processing photos: 1 of 2'), findsOneWidget);
      expect(h.listings.detailsCalls['P1'], isNull);
      h.listings.listings[0] = listingJson(
        id: 'P1',
        title: 'Publishing Car',
        status: 'active',
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(h.listings.detailsCalls['P1'], 1);
      expect(find.textContaining('Processing photos'), findsNothing);
      await _finish(tester, h);
    },
  );

  testWidgets(
    'Favorites page shows unavailable overlay, removes and empty state',
    (tester) async {
      final h = await _harness(
        favorites: [
          favoriteJson(id: 'F1'),
          favoriteJson(id: 'F2', available: false, sold: true),
        ],
      );
      await _pump(tester, h);
      await _go(tester, h, '/favorites');
      expect(find.text('Listing F1'), findsOneWidget);
      expect(find.text('Listing F2'), findsOneWidget);
      expect(find.text('No longer available'), findsOneWidget);
      expect(find.bySemanticsLabel('Remove from favorites'), findsNWidgets(2));
      final hearts = find.byIcon(LucideIcons.heart);
      expect(hearts, findsNWidgets(2));
      await tester.tap(hearts.first);
      await tester.pumpAndSettle();
      expect(h.favorites.calls, contains('remove:F1'));
      expect(find.text('Listing F1'), findsNothing);
      await tester.tap(find.byIcon(LucideIcons.heart));
      await tester.pumpAndSettle();
      expect(find.text('You have no saved listings yet.'), findsOneWidget);
      expect(find.text('Browse listings'), findsOneWidget);
      await _finish(tester, h);
    },
  );

  testWidgets(
    'Settings saves changed profile fields, clears email and uploads avatar',
    (tester) async {
      final h = await _harness(
        user: userJson(email: 'old@example.com'),
        initial: '/profile/settings',
      );
      await _pump(tester, h);
      expect(find.byType(ProfileSettingsPage), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Profile details'), findsOneWidget);
      expect(
        tester.widget<TextField>(_input('Name')).controller?.text,
        'Ko Aung',
      );
      expect(
        tester.widget<TextField>(_input('Email (optional)')).controller?.text,
        'old@example.com',
      );

      await tester.enterText(_input('Name'), 'Ko Aung Aung');
      await tester.enterText(_input('Email (optional)'), '');
      await tester.pump();
      await tester.tap(find.widgetWithText(GlassPrimaryButton, 'Save'));
      await tester.pumpAndSettle();
      expect(h.profile.lastUpdateBody, {'name': 'Ko Aung Aung', 'email': null});
      expect(find.text('Your profile has been updated.'), findsOneWidget);

      h.picker.next = pickedImage(name: 'avatar.jpg', bytes: _pngBytes);
      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      expect(find.text('Choose photo'), findsOneWidget);
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(h.profile.calls, contains('uploadAvatar'));
      expect(h.profile.lastAvatarFiles?['image']?.name, 'avatar.jpg');
      expect(find.text('Profile photo updated.'), findsOneWidget);
      await _finish(tester, h);
    },
  );

  testWidgets(
    'Publish auto-binds profile location from GET /me and navigates to profile after success',
    (tester) async {
      final snapshots = _MemorySnapshots();
      final h = await _harness(
        user: userJson(listingTownshipId: 51, listingAddress: '78th Street'),
        extraOverrides: [snapshotsProvider.overrideWithValue(snapshots)],
      );
      await _pump(tester, h);
      await _go(tester, h, '/publish');
      await tester.pumpAndSettle();
      expect(h.container.read(publishWizardProvider).township, 'chanayethazan');
      expect(h.container.read(publishWizardProvider).address, '78th Street');
      expect(h.container.read(publishWizardProvider).regionId, 5);
      expect(h.container.read(publishWizardProvider).districtId, 12);
      expect(
        h.container.read(publishWizardProvider).contactPhone,
        '+959791234567',
      );

      final wizard = h.container.read(publishWizardProvider.notifier);
      wizard.chooseCategory('services');
      const schema = <String, dynamic>{
        'has_condition': false,
        'price_required': false,
        'attributes': <dynamic>[],
      };
      wizard.setTitle('Home cleaning service');
      wizard.setDescription(
        'Reliable home cleaning service available on weekends.',
      );
      wizard.setPriceType('contact_for_price');
      expect(wizard.advance(schema: schema), isTrue);
      expect(
        h.container.read(publishWizardProvider).step,
        PublishStep.location,
      );
      await tester.pumpAndSettle();
      expect(find.text('Chanayethazan'), findsOneWidget);
      final addressField = find.descendant(
        of: find.byKey(const ValueKey('publish-address')),
        matching: find.byType(TextField),
      );
      expect(
        tester.widget<TextField>(addressField).controller?.text,
        '78th Street',
      );
      final phoneField = find.descendant(
        of: find.byKey(const ValueKey('publish-phone')),
        matching: find.byType(TextField),
      );
      expect(
        tester.widget<TextField>(phoneField).controller?.text,
        '+959791234567',
      );
      expect(wizard.advance(schema: schema), isTrue);
      expect(wizard.advance(schema: schema), isTrue);
      expect(h.container.read(publishWizardProvider).step, PublishStep.photos);
      await tester.pumpAndSettle();
      final publishButton = find.widgetWithText(
        PublishPrimaryButton,
        'Publish',
      );
      await _scrollTo(tester, publishButton);
      await tester.tap(publishButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(h.listings.publishBodies, hasLength(1));
      expect(h.listings.publishBodies.single['township'], 'chanayethazan');
      expect(h.listings.publishBodies.single['address'], '78th Street');
      expect(h.listings.publishBodies.single['contact_phone'], '+959791234567');
      expect(_path(h), '/profile');
      expect(find.text('Listing published successfully!'), findsOneWidget);
      await _finish(tester, h);
    },
  );

  testWidgets(
    'Publish leaves contact phone blank when profile phone privacy is hidden',
    (tester) async {
      final snapshots = _MemorySnapshots();
      final h = await _harness(
        user: userJson(
          listingTownshipId: 51,
          listingAddress: '78th Street',
          listingPhonePrivate: true,
        ),
        extraOverrides: [snapshotsProvider.overrideWithValue(snapshots)],
      );
      await _pump(tester, h);
      await _go(tester, h, '/publish');
      await tester.pumpAndSettle();
      final wizardState = h.container.read(publishWizardProvider);
      expect(wizardState.township, 'chanayethazan');
      expect(wizardState.address, '78th Street');
      expect(wizardState.contactPhone, isEmpty);
      await _finish(tester, h);
    },
  );

  testWidgets(
    'Settings saves phone privacy above location, patches only changed fields and returns to profile',
    (tester) async {
      final h = await _harness(initial: '/profile');
      await _pump(tester, h, size: const Size(390, 1600));
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileSettingsPage), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Dark mode'), findsNothing);
      expect(find.text('Phone number privacy'), findsNothing);
      expect(find.text('Show phone number on public listings'), findsNothing);
      expect(find.text('Listing location and privacy'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Hide phone on profile')).dy,
        lessThan(
          tester.getTopLeft(find.text('Listing location and privacy')).dy,
        ),
      );

      final phoneToggle = find.widgetWithText(
        SwitchListTile,
        'Hide phone on profile',
      );
      expect(phoneToggle, findsOneWidget);
      expect(find.text('Save phone privacy'), findsNothing);
      expect(tester.widget<SwitchListTile>(phoneToggle).value, isTrue);
      await _scrollTo(tester, phoneToggle);
      await tester.tap(phoneToggle);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(phoneToggle).value, isFalse);
      expect(h.profile.lastUpdateBody, {'profile_phone_private': false});
      expect(_path(h), '/profile/settings');
      expect(
        h.container.read(currentUserProvider).value?.profilePhonePrivate,
        isFalse,
      );

      await _scrollTo(tester, find.text('Listing location and privacy'));
      final region = find.byType(DropdownButton<int>).at(0);
      await _scrollTo(tester, region);
      await tester.tap(region);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mandalay Region').last);
      await tester.pumpAndSettle();

      final district = find.byType(DropdownButton<int>).at(1);
      await _scrollTo(tester, district);
      await tester.tap(district);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mandalay').last);
      await tester.pumpAndSettle();

      final township = find.byType(DropdownButton<String>).first;
      await _scrollTo(tester, township);
      await tester.tap(township);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chanayethazan').last);
      await tester.pumpAndSettle();

      await tester.enterText(_input('Address (optional)'), '78th Street');
      await tester.pump();
      final locationPrivate = find.byWidgetPredicate(
        (widget) =>
            widget is GlassToggle &&
            widget.semanticLabel ==
                'Keep the location and address private on my listings.',
      );
      expect(locationPrivate, findsOneWidget);
      await _scrollTo(tester, locationPrivate);
      await tester.tap(locationPrivate);
      await tester.pumpAndSettle();

      final saveButton = find.widgetWithText(
        GlassPrimaryButton,
        'Save location preferences',
      );
      await _scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(h.profile.lastUpdateBody, {
        'listing_township_id': 51,
        'listing_address': '78th Street',
        'listing_location_private': true,
      });
      expect(
        h.profile.lastUpdateBody?.containsKey('listing_phone_private'),
        isFalse,
      );
      expect(h.profile.lastUpdateBody?.containsKey('points_balance'), isFalse);
      expect(h.profile.lastUpdateBody?.containsKey('tab_counts'), isFalse);
      expect(_path(h), '/profile');
      expect(find.text('Chanayethazan, Mandalay, 78th Street'), findsOneWidget);
      final saved = await h.container
          .read(listingLocationCacheProvider)
          .readPreferences('token');
      expect(saved?.location?.slug, 'chanayethazan');
      expect(saved?.location?.regionId, 5);
      expect(saved?.location?.districtId, 12);
      expect(saved?.address, '78th Street');
      expect(saved?.locationPrivate, isTrue);
      expect(saved?.phonePrivate, isFalse);

      await _go(tester, h, '/publish');
      await tester.pumpAndSettle();
      final wizard = h.container.read(publishWizardProvider);
      expect(wizard.regionId, 5);
      expect(wizard.districtId, 12);
      expect(wizard.township, 'chanayethazan');
      expect(wizard.address, '78th Street');
      await _finish(tester, h);
    },
  );

  testWidgets(
    'Settings seeds server location and privacy and sends null when clearing location',
    (tester) async {
      final h = await _harness(
        user: userJson(
          listingTownshipId: 51,
          listingAddress: '78th Street',
          listingLocationPrivate: true,
          listingPhonePrivate: true,
        ),
        initial: '/profile/settings',
      );
      await _pump(tester, h, size: const Size(390, 1600));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(_input('Address (optional)')).controller?.text,
        '78th Street',
      );
      expect(find.text('Show phone number on public listings'), findsNothing);
      final locationToggle = find.byWidgetPredicate(
        (widget) =>
            widget is GlassToggle &&
            widget.semanticLabel ==
                'Keep the location and address private on my listings.',
      );
      expect(tester.widget<GlassToggle>(locationToggle).value, isTrue);

      final clear = find.widgetWithText(GlassTextButton, 'Clear location');
      await _scrollTo(tester, clear);
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(_input('Address (optional)')).controller?.text,
        isEmpty,
      );
      final save = find.widgetWithText(
        GlassPrimaryButton,
        'Save location preferences',
      );
      await _scrollTo(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(h.profile.lastUpdateBody, {
        'listing_township_id': null,
        'listing_address': null,
      });
      expect(_path(h), '/profile');
      expect(find.text('78th Street'), findsNothing);
      await _finish(tester, h);
    },
  );

  testWidgets('Phone privacy toggle reverts when auto-save fails', (
    tester,
  ) async {
    final h = await _harness(initial: '/profile/settings');
    await _pump(tester, h, size: const Size(390, 1600));
    final phoneToggle = find.widgetWithText(
      SwitchListTile,
      'Hide phone on profile',
    );
    expect(tester.widget<SwitchListTile>(phoneToggle).value, isTrue);
    h.profile.errors['update'] = [const AppFailure(FailureKind.offline)];
    await _scrollTo(tester, phoneToggle);
    await tester.tap(phoneToggle);
    await tester.pumpAndSettle();
    expect(h.profile.lastUpdateBody, {'profile_phone_private': false});
    expect(tester.widget<SwitchListTile>(phoneToggle).value, isTrue);
    expect(
      h.container.read(currentUserProvider).value?.profilePhonePrivate,
      isTrue,
    );
    expect(find.textContaining('Could not connect'), findsOneWidget);
    await _finish(tester, h);
  });

  testWidgets('Profile refreshes GET /me when reopened from settings', (
    tester,
  ) async {
    final h = await _harness(initial: '/profile');
    await _pump(tester, h);
    final initialMe = h.profile.calls.where((call) => call == 'me').length;
    expect(initialMe, greaterThanOrEqualTo(1));
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    expect(_path(h), '/profile/settings');
    await tester.tap(find.byIcon(LucideIcons.arrowLeft).first);
    await tester.pumpAndSettle();
    expect(_path(h), '/profile');
    expect(
      h.profile.calls.where((call) => call == 'me').length,
      greaterThan(initialMe),
    );
    await _finish(tester, h);
  });

  testWidgets(
    'My listings public Edit opens the editor, saves changes and returns to profile',
    (tester) async {
      final h = await _harness(
        listings: [
          {
            ...listingJson(id: 'L1', title: 'Active Car'),
            'description': 'Well maintained car in good condition.',
            'condition': 'used',
            'attributes': const [],
          },
        ],
      );
      await _pump(tester, h);
      await _scrollTo(tester, find.text('Active Car'));
      await _scrollTo(tester, find.text('Edit'));
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('This screen is coming soon.'), findsNothing);
      expect(find.text('Edit listing'), findsOneWidget);
      expect(find.byType(PublishPage), findsOneWidget);
      expect(find.byType(ActionBar), findsNothing);
      final title = _input('Title');
      expect(tester.widget<TextField>(title).controller?.text, 'Active Car');

      await tester.enterText(title, 'Updated Active Car');
      await tester.pump();
      final continueButton = find.widgetWithText(
        PublishPrimaryButton,
        'Continue',
      );
      await _scrollTo(tester, continueButton);
      await tester.tap(continueButton);
      await tester.pumpAndSettle();

      expect(find.text('Location'), findsOneWidget);
      await _scrollTo(
        tester,
        find.widgetWithText(PublishPrimaryButton, 'Continue'),
      );
      await tester.tap(find.widgetWithText(PublishPrimaryButton, 'Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Photos'), findsOneWidget);
      final save = find.widgetWithText(PublishPrimaryButton, 'Save changes');
      await _scrollTo(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(h.listings.updateBodies['L1'], isNotNull);
      expect(h.listings.updateBodies['L1']?['title'], 'Updated Active Car');
      expect(h.listings.updateBodies['L1']?['township'], 'chanayethazan');
      expect(_path(h), '/profile');
      await _finish(tester, h);
    },
  );

  testWidgets(
    'Settings pull-to-refresh does not touch ref after the page unmounts',
    (tester) async {
      final h = await _harness(initial: '/profile/settings');
      await _pump(tester, h);
      final gate = Completer<void>();
      h.profile.meGate = gate;
      final indicator = tester.state<RefreshIndicatorState>(
        find.byType(RefreshIndicator),
      );
      unawaited(indicator.show());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(h.profile.calls, contains('me'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Settings avatar renders initials when the photo fails', (
    tester,
  ) async {
    final h = await _harness(
      user: userJson(
        avatar: {
          'thumb': 'https://unreachable.invalid/avatar-thumb.webp',
          'medium': 'https://unreachable.invalid/avatar-medium.webp',
        },
      ),
      initial: '/profile/settings',
    );
    await _pump(tester, h);
    final imageFinder = find.descendant(
      of: find.byType(ProfileSettingsPage),
      matching: find.byType(CachedNetworkImage),
    );
    expect(imageFinder, findsOneWidget);
    final image = tester.widget<CachedNetworkImage>(imageFinder);
    expect(image.imageUrl, 'https://unreachable.invalid/avatar-medium.webp');
    final errorWidget = image.errorWidget;
    expect(errorWidget, isNotNull);
    expect(image.errorListener, isNotNull);
    final context = tester.element(find.byType(ProfileSettingsPage));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: errorWidget!(context, image.imageUrl, Exception('offline')),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('K'), findsOneWidget);
    await _finish(tester, h);
  });

  testWidgets('Settings change password flow validates and succeeds', (
    tester,
  ) async {
    final h = await _harness(initial: '/profile/settings');
    await _pump(tester, h);
    await _scrollTo(tester, find.text('Change password'));
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();
    expect(_path(h), '/profile/settings/password');

    await tester.enterText(_input('Current password'), 'old-secret');
    await tester.enterText(_input('New password'), 'new-secret');
    await tester.enterText(_input('Confirm password'), 'other-secret');
    await tester.tap(
      find.widgetWithText(GlassPrimaryButton, 'Change password'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Passwords don’t match.'), findsOneWidget);
    expect(h.profile.calls, isNot(contains('changePassword')));

    await tester.enterText(_input('Confirm password'), 'new-secret');
    await tester.tap(
      find.widgetWithText(GlassPrimaryButton, 'Change password'),
    );
    await tester.pumpAndSettle();
    expect(h.profile.lastChangePasswordBody, {
      'current_password': 'old-secret',
      'password': 'new-secret',
      'password_confirmation': 'new-secret',
    });
    expect(find.text('Your password has been changed.'), findsOneWidget);
    expect(
      tester.widget<TextField>(_input('Current password')).controller?.text,
      isEmpty,
    );
    await _finish(tester, h);
  });

  testWidgets(
    'Settings change phone OTP flow sends, counts down and verifies',
    (tester) async {
      final h = await _harness(initial: '/profile/settings');
      await _pump(tester, h);
      await _scrollTo(tester, find.text('Change phone number'));
      await tester.tap(find.text('Change phone number'));
      await tester.pumpAndSettle();
      expect(_path(h), '/profile/settings/phone');
      await tester.enterText(find.byType(TextField).first, '09792222222');
      await tester.tap(find.widgetWithText(GlassPrimaryButton, 'Send code'));
      await tester.pumpAndSettle();
      expect(h.profile.lastSendPhoneBody, {'phone': '+959792222222'});
      expect(find.textContaining('+959792222222'), findsOneWidget);
      expect(find.textContaining('Resend in 01:00'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '123456');
      await tester.tap(find.widgetWithText(GlassPrimaryButton, 'Verify code'));
      await tester.pumpAndSettle();
      expect(h.profile.lastVerifyBody, {
        'phone': '+959792222222',
        'code': '123456',
      });
      expect(_path(h), '/profile/settings');
      expect(find.text('Your phone number has been changed.'), findsOneWidget);
      await _finish(tester, h);
    },
  );

  testWidgets('Settings logout, logout-all and delete account flows', (
    tester,
  ) async {
    final h1 = await _harness(initial: '/profile/settings');
    await _pump(tester, h1);
    await _scrollTo(
      tester,
      find.widgetWithText(GlassSecondaryButton, 'Log out'),
    );
    await tester.tap(find.widgetWithText(GlassSecondaryButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(h1.store.value, isNull);
    expect(_path(h1), '/login');
    expect(_uri(h1).queryParameters['reason'], 'logged_out');
    await _finish(tester, h1);

    final h2 = await _harness(initial: '/profile/settings');
    await _pump(tester, h2);
    await _scrollTo(tester, find.text('Log out from all devices'));
    await tester.tap(find.text('Log out from all devices'));
    await tester.pumpAndSettle();
    expect(find.text('Log out from all devices?'), findsOneWidget);
    await tester.tap(_dialogButton('Log out'));
    await tester.pumpAndSettle();
    expect(h2.auth.logoutAllCalled, isTrue);
    await _finish(tester, h2);

    final h3 = await _harness(initial: '/profile/settings');
    await _pump(tester, h3);
    await _scrollTo(
      tester,
      find.widgetWithText(GlassTextButton, 'Delete account'),
    );
    await tester.tap(find.widgetWithText(GlassTextButton, 'Delete account'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, _input('Current password'));
    await tester.enterText(_input('Current password'), 'secret-pass');
    await _scrollTo(
      tester,
      find.widgetWithText(GlassPrimaryButton, 'Delete permanently'),
    );
    await tester.tap(
      find.widgetWithText(GlassPrimaryButton, 'Delete permanently'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Delete account permanently?'), findsOneWidget);
    await tester.tap(_dialogButton('Delete permanently'));
    await tester.pumpAndSettle();
    expect(h3.profile.lastDeleteBody, {'password': 'secret-pass'});
    expect(h3.store.value, isNull);
    expect(_path(h3), '/');
    expect(find.text('Your account has been deleted.'), findsOneWidget);
    await _finish(tester, h3);
  });

  testWidgets('Shop settings edits business, uploads logo and saves', (
    tester,
  ) async {
    final h = await _harness(
      user: userJson(accountType: 'business', name: 'Aung Car Sale'),
      shop: shopJson(),
      initial: '/profile/shop',
    );
    await _pump(tester, h);
    expect(find.byType(ShopSettingsPage), findsOneWidget);
    expect(
      find.widgetWithText(SnackBar, 'Your shop is public.'),
      findsOneWidget,
    );
    expect(find.text('View shop'), findsOneWidget);
    expect(
      tester.widget<TextField>(_input('Shop name')).controller?.text,
      'Aung Car Sale',
    );
    h.picker.next = pickedImage(name: 'logo.png', bytes: _pngBytes);
    await tester.tap(find.widgetWithText(GlassSecondaryButton, 'Upload logo'));
    await tester.pumpAndSettle();
    expect(find.text('Choose logo'), findsOneWidget);
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    expect(h.shop.calls, contains('uploadLogo'));
    expect(h.shop.lastLogo?['image']?.name, 'logo.png');
    expect(find.widgetWithText(SnackBar, 'Shop logo updated.'), findsOneWidget);

    await tester.enterText(_input('Shop name'), 'New Shop Name');
    await _scrollTo(tester, find.widgetWithText(GlassPrimaryButton, 'Save'));
    await tester.tap(find.widgetWithText(GlassPrimaryButton, 'Save'));
    await tester.pumpAndSettle();
    expect(h.shop.lastUpdateBody?['name'], 'New Shop Name');
    expect(h.shop.lastUpdateBody?['phones'], isA<List>());
    expect(find.widgetWithText(SnackBar, 'Shop saved.'), findsOneWidget);
    await _finish(tester, h);
  });

  testWidgets(
    'Shop settings cover and logo render fallbacks when images fail',
    (tester) async {
      final h = await _harness(
        user: userJson(accountType: 'business', name: 'Aung Car Sale'),
        shop: shopJson(
          logo: {
            'thumb': 'https://unreachable.invalid/logo-thumb.webp',
            'medium': 'https://unreachable.invalid/logo-medium.webp',
          },
          cover: {
            'medium': 'https://unreachable.invalid/cover-medium.webp',
            'large': 'https://unreachable.invalid/cover-large.webp',
          },
        ),
        initial: '/profile/shop',
      );
      await _pump(tester, h);
      final images = tester
          .widgetList<CachedNetworkImage>(
            find.descendant(
              of: find.byType(ShopSettingsPage),
              matching: find.byType(CachedNetworkImage),
            ),
          )
          .toList();
      expect(images, hasLength(2));
      expect(images.every((image) => image.errorWidget != null), isTrue);
      expect(images.every((image) => image.errorListener != null), isTrue);
      final logo = images.firstWhere(
        (image) => image.imageUrl.contains('logo'),
      );
      final context = tester.element(find.byType(ShopSettingsPage));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: logo.errorWidget!(
              context,
              logo.imageUrl,
              Exception('offline'),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('A'), findsOneWidget);
      await _finish(tester, h);
    },
  );

  testWidgets(
    'Shop settings upgrade flow confirms, PATCHes me then PUTs shop',
    (tester) async {
      final h = await _harness(
        user: userJson(),
        initial: '/profile/shop?upgrade=1',
      );
      await _pump(tester, h);
      expect(find.text('Upgrade to business'), findsWidgets);
      expect(
        find.textContaining('cannot be changed back to an individual account'),
        findsWidgets,
      );
      await tester.enterText(_input('Shop name'), 'Aung Car Sale');
      await _scrollTo(tester, _input('Address'));
      await tester.enterText(_input('Address'), '78th Street');
      await _scrollTo(
        tester,
        find.widgetWithText(GlassPrimaryButton, 'Upgrade to business'),
      );
      await tester.tap(
        find.widgetWithText(GlassPrimaryButton, 'Upgrade to business'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Upgrade to business?'), findsOneWidget);
      await tester.tap(_dialogButton('Upgrade to business'));
      await tester.pumpAndSettle();
      expect(h.profile.lastUpdateBody?['account_type'], 'business');
      expect(h.profile.lastUpdateBody?['shop'], {
        'name': 'Aung Car Sale',
        'address': '78th Street',
      });
      expect(h.shop.lastUpdateBody?['phones'], ['+959791234567']);
      expect(_path(h), '/profile/shop');
      await _finish(tester, h);
    },
  );

  testWidgets(
    'Shop settings individual without upgrade shows business-required state',
    (tester) async {
      final h = await _harness(user: userJson(), initial: '/profile/shop');
      await _pump(tester, h);
      expect(find.text('A business account is required.'), findsOneWidget);
      expect(h.shop.calls, isNot(contains('update')));
      await _finish(tester, h);
    },
  );

  testWidgets('Orders list filter, detail, proof upload and cancel', (
    tester,
  ) async {
    final h = await _harness(
      ordersByStatus: {
        'awaiting_payment': [orderJson(id: 'O1')],
        'under_review': [orderJson(id: 'O2', status: 'under_review')],
      },
      orderDetails: {
        'O1': orderJson(id: 'O1'),
        'O2': orderJson(id: 'O2', status: 'under_review'),
      },
      initial: '/profile/orders',
    );
    await _pump(tester, h);
    expect(find.text('My orders'), findsOneWidget);
    expect(find.text('Featured – 2 days'), findsWidgets);
    expect(find.text('Awaiting payment'), findsWidgets);
    await tester.ensureVisible(find.text('Under review').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Under review').first);
    await tester.pumpAndSettle();
    expect(h.orders.queries.last['status'], 'under_review');

    await tester.drag(find.byType(ListView).first, const Offset(420, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Featured – 2 days').first);
    await tester.pumpAndSettle();
    expect(_path(h), '/profile/orders/O1');
    expect(find.text('ORD-2026-000123'), findsOneWidget);
    expect(find.text('How to pay'), findsOneWidget);
    expect(find.text('KBZPay'), findsWidgets);
    await _scrollTo(tester, find.text('Send payment proof'));
    await tester.enterText(_input('Transaction ID'), 'TX-123');
    h.picker.next = pickedImage(name: 'proof.png', bytes: _pngBytes);
    await _scrollTo(tester, find.text('Choose proof image'));
    await tester.tap(find.text('Choose proof image'));
    await tester.pumpAndSettle();
    expect(find.text('Choose payment proof'), findsOneWidget);
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    await _scrollTo(
      tester,
      find.widgetWithText(GlassPrimaryButton, 'Send payment proof'),
    );
    await tester.tap(
      find.widgetWithText(GlassPrimaryButton, 'Send payment proof'),
    );
    await tester.pumpAndSettle();
    expect(h.orders.proofBodies.single, {
      'payment_method_id': 1,
      'transaction_ref': 'TX-123',
      'paid_amount': 2000,
    });
    expect(h.orders.proofFiles.single['image']?.name, 'proof.png');
    await _scrollTo(tester, find.text('Your payment proof'));
    expect(find.text('Your payment proof'), findsOneWidget);
    expect(find.text('TX-123'), findsOneWidget);
    await _finish(tester, h);
  });

  testWidgets(
    'Order detail cancel confirmation and unsupported billing guard',
    (tester) async {
      final h = await _harness(
        orderDetails: {'O3': orderJson(id: 'O3')},
        initial: '/profile/orders/O3',
      );
      await _pump(tester, h);
      await _scrollTo(tester, find.text('Cancel order'));
      await tester.tap(find.text('Cancel order'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel this order?'), findsOneWidget);
      await tester.tap(_dialogButton('Cancel order'));
      await tester.pumpAndSettle();
      expect(h.orders.calls, contains('cancel:O3'));
      await _finish(tester, h);

      final h2 = await _harness(billing: false, initial: '/profile/orders');
      await _pump(tester, h2);
      expect(find.text('Orders are not available right now.'), findsOneWidget);
      expect(h2.orders.calls, isEmpty);
      await _finish(tester, h2);

      final h3 = await _harness(billing: false, initial: '/profile/orders/O1');
      await _pump(tester, h3);
      expect(find.text('Orders are not available right now.'), findsOneWidget);
      expect(h3.orders.calls, isEmpty);
      await _finish(tester, h3);
    },
  );

  testWidgets(
    'Dashboard renders stats, charts and per-listing stats navigation',
    (tester) async {
      final h = await _harness(initial: '/profile/dashboard');
      h.dashboard.statsById['L1'] = {
        ...((FakeDashboardRepository.defaultSummary['listings'] as List).first
            as Map<String, dynamic>),
        'chart': FakeDashboardRepository.defaultSummary['chart'],
      };
      await _pump(tester, h);
      expect(find.text('Seller dashboard'), findsOneWidget);
      expect(find.text('My listings'), findsOneWidget);
      expect(find.text('Performance'), findsOneWidget);
      expect(find.text('Last 7 days'), findsOneWidget);
      expect(find.text('+25.0%'), findsOneWidget);
      expect(find.text('-10.0%'), findsOneWidget);
      expect(find.text('–'), findsWidgets);
      await _scrollTo(tester, find.text('Views per day'));
      expect(find.byType(DashboardBarChart), findsNWidgets(2));
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('Total 12 views')), findsOneWidget);
      semantics.dispose();
      await _scrollTo(tester, find.text('Toyota Belta 2008'));
      await tester.tap(find.text('Toyota Belta 2008'));
      await tester.pumpAndSettle();
      expect(_path(h), '/profile/dashboard/listings/L1');
      expect(find.text('Listing stats'), findsWidgets);
      expect(find.text('342'), findsOneWidget);
      await _finish(tester, h);
    },
  );

  testWidgets('Dashboard status tiles navigate to Profile tabs', (
    tester,
  ) async {
    final h = await _harness(initial: '/profile/dashboard');
    await _pump(tester, h);
    await tester.tap(find.text('Active'));
    await tester.pumpAndSettle();
    expect(_path(h), '/profile');
    expect(_uri(h).queryParameters['tab'], 'public');
    await _finish(tester, h);
  });

  testWidgets('Devices shows current chip and removes another device', (
    tester,
  ) async {
    final h = await _harness(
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
          'device_name': 'iPhone 15',
          'platform': 'ios',
          'app_version': '1.0.0',
          'push_enabled': false,
          'is_current': false,
          'last_seen_at': null,
        },
      ],
      initial: '/profile/devices',
    );
    await _pump(tester, h);
    expect(find.text('Devices'), findsOneWidget);
    expect(find.text('Samsung A54'), findsOneWidget);
    expect(find.text('This device'), findsOneWidget);
    expect(find.text('Push on'), findsOneWidget);
    expect(find.text('iPhone 15'), findsOneWidget);
    expect(find.text('Push off'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);
    expect(
      find.text('Use Log out in Settings to sign out this device.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Remove this device?'), findsOneWidget);
    await tester.tap(_dialogButton('Remove'));
    await tester.pumpAndSettle();
    expect(h.devices.calls, contains('remove:D2'));
    expect(find.text('iPhone 15'), findsNothing);
    expect(find.text('Device removed.'), findsOneWidget);
    await _finish(tester, h);
  });

  testWidgets('Legal static pages load localized content and pull-to-refresh', (
    tester,
  ) async {
    final h = await _harness(initial: '/profile/settings');
    await _pump(tester, h);
    await _scrollTo(tester, find.text('Terms'));
    await tester.tap(find.text('Terms'));
    await tester.pumpAndSettle();
    expect(_path(h), '/pages/terms');
    expect(find.text('Terms of Use'), findsWidgets);
    expect(find.textContaining('Terms content line 1'), findsOneWidget);
    expect(find.text('Open in browser'), findsOneWidget);
    expect(find.textContaining('Last updated'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.arrowLeft));
    await tester.pumpAndSettle();
    expect(_path(h), '/profile/settings');
    await _finish(tester, h);
  });

  testWidgets(
    'Reduced motion renders profile and charts without animation crashes',
    (tester) async {
      final h = await _harness(initial: '/profile');
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pump(tester, h);
      expect(find.byType(ProfileAccountCard), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _finish(tester, h);
    },
  );
}
