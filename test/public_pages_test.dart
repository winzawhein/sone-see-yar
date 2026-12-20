import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/app/app.dart';
import 'package:sone_see_yar/app/router/app_router.dart';
import 'package:sone_see_yar/core/network/api_client.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import 'session_test.dart' show MemoryStore;

class _Cache extends Snapshots {
  final records = <String, String>{};

  @override
  Future<String?> read(String key, bool private) async => records[key];

  @override
  Future<void> write(String key, bool private, String data) async {
    records[key] = data;
  }
}

Response<Object?> _ok(RequestOptions options, Object? data, {Fields? meta}) =>
    Response(
      requestOptions: options,
      statusCode: 200,
      data: {'success': true, 'data': data, 'meta': ?meta},
    );

Response<Object?> _notFound(RequestOptions options) => Response(
  requestOptions: options,
  statusCode: 404,
  data: {
    'success': false,
    'message': 'The requested item was not found.',
    'error': {'code': 'NOT_FOUND', 'details': <String, dynamic>{}},
  },
);

class _FakeServer {
  _FakeServer() {
    dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1/'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          final path = options.path;
          if (path == 'config') {
            handler.resolve(
              _ok(options, {
                'app': {
                  'name': 'Sone See Yar',
                  'min_supported_app_version': '1.0.0',
                  'latest_app_version': '1.0.0',
                  'update_url': null,
                  'force_update_message': '',
                },
                'maintenance': {'enabled': false, 'message': ''},
                'locales': {
                  'supported': ['my', 'en'],
                  'default': 'en',
                  'current': 'en',
                },
                'features': {
                  'chat_enabled': true,
                  'require_login_to_call': true,
                  'billing_enabled': false,
                },
                'uploads': {
                  'max_listing_images': 4,
                  'max_image_size_kb': 10240,
                  'allowed_image_types': ['jpg', 'png'],
                },
              }),
            );
            return;
          }
          if (path == 'shops/aung-car-sale') {
            if (shopMissing) {
              handler.resolve(_notFound(options));
              return;
            }
            handler.resolve(_ok(options, _shop));
            return;
          }
          if (path == 'shops/aung-car-sale/listings') {
            final page =
                int.tryParse('${options.queryParameters['page']}') ?? 1;
            handler.resolve(
              _ok(
                options,
                page == 1
                    ? [_listing('L1', 'Toyota Belta 2008')]
                    : [_listing('L2', 'Honda Fit')],
                meta: {
                  'current_page': page,
                  'per_page': 20,
                  'total': 2,
                  'last_page': 2,
                },
              ),
            );
            return;
          }
          if (path == 'listings/9') {
            if (listingMissing) {
              handler.resolve(_notFound(options));
              return;
            }
            handler.resolve(
              _ok(options, {
                'id': '9',
                'title': 'Live item',
                'price_display': '12,000,000 MMK',
                'category': {'name': 'Vehicles API'},
                'seller': {
                  'id': 'u9',
                  'name': 'Owner',
                  'member_since': '2026-01-01T00:00:00+00:00',
                },
                'views_count': 42,
                'description': 'Vehicle details',
                'attributes': [
                  {'name': 'Brand', 'display_value': 'Honda'},
                ],
                'images': const [],
              }),
            );
            return;
          }
          if (path == 'listings/9/similar') {
            handler.resolve(_ok(options, const []));
            return;
          }
          handler.resolve(_ok(options, const []));
        },
      ),
    );
  }

  late final Dio dio;
  final requests = <RequestOptions>[];
  bool shopMissing = false;
  bool listingMissing = false;

  final Fields _shop = {
    'slug': 'aung-car-sale',
    'name': 'Aung Car Sale',
    'logo': null,
    'cover': null,
    'description': 'Used cars in Mandalay.',
    'phones': null,
    'location': {
      'type': 'township',
      'id': 51,
      'slug': 'chanayethazan',
      'name': 'Chanayethazan',
      'label': 'Chanayethazan, Mandalay',
      'region': {'id': 5, 'slug': 'mandalay', 'name': 'Mandalay Region'},
      'district': {'id': 12, 'slug': 'mandalay-district', 'name': 'Mandalay'},
      'township': {'id': 51, 'slug': 'chanayethazan', 'name': 'Chanayethazan'},
    },
    'address': '78th Street',
    'opening_hours': 'Mon–Sat 9:00–18:00',
    'facebook_url': null,
    'is_verified': true,
    'seller': {
      'id': 'u1',
      'name': 'Ko Aung',
      'member_since': '2026-11-17T08:30:00+00:00',
    },
    'active_listings_count': 2,
    'updated_at': '2026-11-19T05:00:00+00:00',
  };

  Fields _listing(String id, String title) => {
    'id': id,
    'title': title,
    'price_display': '45,000,000 MMK',
    'cover_image': null,
    'location': {'label': 'Chanayethazan, Mandalay'},
  };
}

ProviderContainer _container(_FakeServer server, {required String initial}) {
  final container = ProviderContainer(
    overrides: [
      initialLocationProvider.overrideWithValue(initial),
      apiClientProvider.overrideWithValue(server.dio),
      snapshotsProvider.overrideWithValue(_Cache()),
      tokenStoreProvider.overrideWithValue(MemoryStore()),
      onlineProvider.overrideWith((ref) => Stream.value(true)),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _pump(WidgetTester tester, ProviderContainer container) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await container.read(sessionProvider.notifier).clear();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const SoneSeeYarApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _finish(WidgetTester tester, _FakeServer server, ProviderContainer container) async {
  await tester.pumpWidget(const SizedBox.shrink());
  // Release retained providers before the widget binding checks pending timers.
  container.dispose();
  await tester.pump(const Duration(milliseconds: 50));
  server.dio.close(force: true);
}

Future<void> _scrollDown(WidgetTester tester, double delta) async {
  await tester.drag(find.byType(CustomScrollView), Offset(0, -delta));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('listings route renders the real listing detail screen', (
    tester,
  ) async {
    final server = _FakeServer();
    final container = _container(server, initial: '/listings/9');
    await _pump(tester, container);

    expect(find.text('This screen is coming soon.'), findsNothing);
    expect(find.text('Vehicles API'), findsOneWidget);
    expect(find.text('Live item'), findsOneWidget);
    expect(find.text('Vehicle details'), findsOneWidget);
    expect(find.text('Owner · 2026'), findsOneWidget);
    expect(find.text('Brand · Honda'), findsOneWidget);
    expect(server.requests.any((r) => r.path == 'listings/9'), isTrue);
    await _finish(tester, server, container);
  });

  testWidgets('missing listing route shows a not-found state', (tester) async {
    final server = _FakeServer()..listingMissing = true;
    final container = _container(server, initial: '/listings/9');
    await _pump(tester, container);

    expect(find.text('This screen is coming soon.'), findsNothing);
    expect(find.text('Listing not found'), findsOneWidget);
    expect(find.text('This listing is no longer available.'), findsOneWidget);
    await _finish(tester, server, container);
  });

  testWidgets('public shop route shows shop profile and paginated listings', (
    tester,
  ) async {
    final server = _FakeServer();
    final container = _container(server, initial: '/shops/aung-car-sale');
    await _pump(tester, container);

    expect(find.text('This screen is coming soon.'), findsNothing);
    expect(find.text('Aung Car Sale'), findsOneWidget);
    expect(find.text('Used cars in Mandalay.'), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);
    expect(find.text('Ko Aung'), findsOneWidget);
    expect(find.text('Chanayethazan, Mandalay'), findsWidgets);
    expect(find.text('78th Street'), findsOneWidget);
    expect(find.text('Mon–Sat 9:00–18:00'), findsOneWidget);
    expect(find.text('Log in to see phone numbers.'), findsOneWidget);
    expect(server.requests.any((r) => r.path == 'shops/aung-car-sale'), isTrue);

    await _scrollDown(tester, 650);
    expect(find.text('Toyota Belta 2008'), findsOneWidget);
    await _scrollDown(tester, 500);
    expect(
      server.requests.any(
        (r) =>
            r.path == 'shops/aung-car-sale/listings' &&
            '${r.queryParameters['page']}' == '2',
      ),
      isTrue,
    );
    expect(find.text('Honda Fit'), findsOneWidget);
    await _finish(tester, server, container);
  });

  testWidgets('missing public shop route shows not found', (tester) async {
    final server = _FakeServer()..shopMissing = true;
    final container = _container(server, initial: '/shops/aung-car-sale');
    await _pump(tester, container);

    expect(find.text('This screen is coming soon.'), findsNothing);
    expect(find.text('Shop not found'), findsOneWidget);
    expect(
      find.text('This shop is not available or is no longer public.'),
      findsOneWidget,
    );
    await _finish(tester, server, container);
  });
}
