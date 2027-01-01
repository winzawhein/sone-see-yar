import 'package:sone_see_yar/features/search/application/controllers/unified_search.dart';
import 'package:sone_see_yar/features/auth/domain/entities/current_user.dart';
import 'package:sone_see_yar/features/my_listings/application/providers/my_listings_providers.dart';
import 'package:sone_see_yar/features/marketplace/data/models/catalog_dto.dart';
import 'package:sone_see_yar/shared/widgets/action_bar.dart';
import 'package:sone_see_yar/features/my_listings/presentation/pages/publish_page.dart'
    show PublishPage;
import 'package:sone_see_yar/features/my_listings/presentation/widgets/publish_steps.dart'
    show PublishPrimaryButton;
import 'package:sone_see_yar/features/my_listings/application/controllers/publish_wizard_controller.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_field.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/shared/widgets/photo_source.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:sone_see_yar/features/marketplace/presentation/widgets/stage.dart'
    show Promo;
import 'package:sone_see_yar/shared/widgets/glass_skeleton.dart';

import 'dart:convert';

import 'package:sone_see_yar/features/chat/data/chat_socket.dart';
import 'package:sone_see_yar/features/marketplace/application/controllers/storefront.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sone_see_yar/app/app.dart';
import 'package:sone_see_yar/app/theme/app_theme.dart';
import 'package:sone_see_yar/core/network/api_client.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/features/chat/application/controllers/chat_controller.dart';
import 'package:sone_see_yar/features/locations/application/services/listing_location_cache.dart';
import 'package:sone_see_yar/features/my_listings/application/controllers/publish_controller.dart';
import 'package:sone_see_yar/features/marketplace/application/providers.dart';

import 'session_test.dart' show MemoryStore;

class CacheFake extends Snapshots {
  final records = <String, String>{};
  @override
  Future<String?> read(String key, bool private) async => records[key];
  @override
  Future<void> write(String key, bool private, String data) async {
    records[key] = data;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Dio dio;
  late CacheFake store;
  late List<RequestOptions> requests;
  ProviderContainer make(bool online, {Stream<ChatEvent>? events}) =>
      ProviderContainer(
        overrides: [
          if (events != null) chatEventsProvider.overrideWith((ref) => events),
          apiClientProvider.overrideWithValue(dio),
          snapshotsProvider.overrideWithValue(store),
          tokenStoreProvider.overrideWithValue(MemoryStore()),
          onlineProvider.overrideWith((ref) => Stream.value(online)),
        ],
      );
  setUp(() {
    requests = [];
    store = CacheFake();
    dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1/'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          requests.add(o);
          final Object data = switch (o.path) {
            'home' => {
              'featured': [
                {'id': '9', 'title': 'Live item'},
              ],
            },
            'me/listings/pending/submit' => {
              'id': 'pending',
              'status': 'active',
            },
            'me/listings/pending' => {'id': 'pending', 'status': 'active'},
            'listings/9' => {
              'id': '9',
              'title': 'Live item',
              'category': {'name': 'Vehicles API'},
              'seller': {
                'id': 'owner',
                'name': 'Owner',
                'member_since': '2026-01-01',
              },
              'can_call': true,
              'views_count': 42,
              'description': 'Vehicle details',
              'attributes': [
                {'name': 'Brand', 'display_value': 'Honda'},
              ],
              'images': [],
            },
            'listings/9/similar' => [],
            'listings/9/conversations' => {
              'conversation': {'id': 'products'},
            },
            'conversations/products' => {
              'other_user': {'id': 'owner', 'name': 'Owner'},
              'last_shared_listing': {'id': '8', 'title': 'Previous product'},
              'listings': [
                {
                  'listing': {'id': '9', 'title': 'Selected product'},
                },
              ],
              'can_send': true,
            },
            'conversations/products/sale' => {'can_request': false},
            'categories' => [
              {'name': 'Cars', 'slug': 'cars'},
              for (var n = 1; n < 10; n++)
                {'name': 'Group $n', 'slug': 'group-$n'},
            ],
            'categories/cars' => {
              'has_condition': true,
              'price_required': true,
              'price_label': 'Price',
              'attributes': [
                {
                  'key': 'vehicle_type',
                  'name': 'Vehicle type',
                  'type': 'select',
                  'is_required': true,
                  'options': [
                    {'value': 'car', 'label': 'Car'},
                    {'value': 'bike', 'label': 'Bike'},
                  ],
                },
                {
                  'key': 'mileage_km',
                  'name': 'Mileage',
                  'type': 'number',
                  'unit': 'km',
                  'is_required': false,
                  'options': [],
                },
              ],
            },
            'config' => {
              'uploads': {'max_listing_images': 4, 'max_image_size_kb': 10240},
            },
            'regions' => [
              {
                'id': 1,
                'slug': 'east',
                'name': 'East',
                'districts': [
                  {
                    'id': 2,
                    'slug': 'city',
                    'name': 'City',
                    'townships': [
                      {'id': 3, 'slug': 'town', 'name': 'Town'},
                    ],
                  },
                ],
              },
            ],
            'search' => {
              'counts': {'posts': 1},
              'posts': [
                {'id': '9', 'title': 'Test car'},
              ],
              'shops': [
                {'slug': 'store', 'name': 'Store'},
              ],
              'sellers': [
                {'id': 1, 'name': 'Seller'},
              ],
            },
            'listings' => [
              {'id': '9', 'title': 'Test car'},
            ],
            'me/conversations/unread-count' => {'unread_count': 1},
            'me/conversations' => [
              {
                'id': 'abc',
                'other_user': {'id': 'peer', 'name': 'Alice'},
                'listing': {'title': 'Desk'},
                'last_message_at': '2026-12-23T12:00:00Z',
                'last_message': {'body': 'Hi'},
              },
            ],
            'sellers/owner' => {
              'id': 'owner',
              'name': 'Owner',
              'active_listings_count': 0,
            },
            'users/owner/conversations' => {
              'conversation': {'id': 'abc'},
            },
            'sellers/peer' => {
              'id': 'peer',
              'name': 'Alice',
              'shop': {'slug': 'alice', 'name': 'Alice Shop'},
            },
            'sellers/peer/listings' => [
              {'id': '77', 'title': 'Other item'},
            ],
            'conversations/abc' => {
              'other_user': {'id': 'peer', 'name': 'Alice', 'is_online': true},
              'can_send': true,
            },
            'conversations/abc/messages' => [
              {'id': 'm', 'body': 'Welcome', 'is_mine': false},
            ],
            'me/listings/publish' => {'id': 'id', 'status': 'active'},
            _ => [],
          };
          h.resolve(
            Response(
              requestOptions: o,
              statusCode: 200,
              data: {'success': true, 'data': data},
            ),
          );
        },
      ),
    );
  });
  tearDown(() => dio.close());
  test(
    'offline restart restores home and limits inbox to the same session',
    () async {
      final first = make(true);
      await first.read(sessionProvider.notifier).save('user-a');
      first.listen(listingsProvider, (_, _) {});
      first.listen(inboxProvider, (_, _) {});
      expect(
        (await first.read(listingsProvider.future)).value.items.first.title,
        'Test car',
      );
      expect(
        (await first.read(inboxProvider.future)).value.items.first['id'],
        'abc',
      );
      await Future<void>.delayed(Duration.zero);
      first.dispose();
      requests.clear();
      final second = make(false);
      addTearDown(second.dispose);
      second.listen(onlineProvider, (_, _) {});
      await second.read(onlineProvider.future);
      await second.read(sessionProvider.notifier).save('user-a');
      second.listen(listingsProvider, (_, _) {});
      second.listen(inboxProvider, (_, _) {});
      expect((await second.read(listingsProvider.future)).saved, isTrue);
      expect((await second.read(inboxProvider.future)).saved, isTrue);
      await second.read(sessionProvider.notifier).save('user-b');
      await expectLater(
        second.read(inboxProvider.future),
        throwsA(isA<AppFailure>()),
      );
      expect(requests, isEmpty);
    },
  );
  test(
    'online cached inbox silently refreshes then reports a failed refresh',
    () async {
      final c = make(true);
      addTearDown(c.dispose);
      await c.read(sessionProvider.notifier).save('user-a');
      c.listen(inboxProvider, (_, _) {});
      await c.read(inboxProvider.future);
      await Future<void>.delayed(Duration.zero);
      final done = Completer<void>();
      dio.interceptors.insert(
        0,
        InterceptorsWrapper(
          onRequest: (o, h) {
            h.reject(DioException(requestOptions: o));
          },
        ),
      );
      final states = <(bool, bool)>[];
      c.listen(inboxProvider, (_, next) {
        if (next.isLoading || !next.hasValue) return;
        final data = next.requireValue;
        states.add((data.saved, data.refreshing));
        if (!data.refreshing && !done.isCompleted) done.complete();
      });
      c.invalidate(inboxProvider);
      await done.future.timeout(const Duration(seconds: 3));
      expect(states, [(true, true), (true, false)]);
    },
  );
  test('wizard validates details, attributes, location and builds the publish body', () {
    final c = make(true);
    addTearDown(c.dispose);
    final wizard = c.read(publishWizardProvider.notifier);
    const schema = <String, dynamic>{
      'has_condition': true,
      'price_required': true,
      'attributes': [
        {
          'key': 'vehicle_type',
          'name': 'Vehicle type',
          'type': 'select',
          'is_required': true,
          'options': [
            {'value': 'car', 'label': 'Car'},
          ],
        },
        {
          'key': 'mileage_km',
          'name': 'Mileage',
          'type': 'number',
          'is_required': false,
          'options': [],
        },
        {
          'key': 'engine_cc',
          'name': 'Engine',
          'type': 'number',
          'is_required': false,
          'options': [],
        },
        {
          'key': 'features',
          'name': 'Features',
          'type': 'multi_select',
          'is_required': false,
          'options': [
            {'value': 'abs', 'label': 'ABS'},
            {'value': 'airbag', 'label': 'Airbag'},
          ],
        },
        {
          'key': 'year',
          'name': 'Year',
          'type': 'year',
          'is_required': false,
          'options': [],
        },
      ],
    };
    wizard.chooseCategory('vehicles');
    expect(c.read(publishWizardProvider).category, 'vehicles');
    expect(c.read(publishWizardProvider).step, PublishStep.details);
    expect(wizard.advance(schema: schema), isFalse);
    expect(
      c.read(publishWizardProvider).errors.keys,
      containsAll(['title', 'description', 'price', 'condition']),
    );
    wizard.setTitle('A test');
    wizard.setDescription('A longer description for the test.');
    wizard.setPrice('abc');
    wizard.setCondition('used');
    expect(wizard.advance(schema: schema), isFalse);
    expect(c.read(publishWizardProvider).errors['price'], 'price_digits');
    wizard.setPrice('45000000');
    expect(wizard.advance(schema: schema), isTrue);
    expect(c.read(publishWizardProvider).step, PublishStep.fields);
    wizard.setAttribute('vehicle_type', 'bike');
    wizard.setAttribute('mileage_km', 'abc');
    expect(wizard.advance(schema: schema), isFalse);
    expect(
      c.read(publishWizardProvider).errors['attr.vehicle_type'],
      'invalid',
    );
    expect(c.read(publishWizardProvider).errors['attr.mileage_km'], 'number');
    wizard.setAttribute('vehicle_type', 'car');
    wizard.setAttribute('mileage_km', '12345');
    wizard.setAttribute('engine_cc', '1500');
    wizard.setAttribute('features', ['abs', 'airbag']);
    wizard.setAttribute('year', '2020');
    expect(wizard.advance(schema: schema), isTrue);
    expect(c.read(publishWizardProvider).step, PublishStep.location);
    wizard.setTownship('town');
    wizard.setContactPhone('09abc');
    expect(wizard.advance(schema: schema), isFalse);
    expect(
      c.read(publishWizardProvider).errors['contact_phone'],
      'phone_invalid',
    );
    wizard.setContactPhone('09 1234 56789');
    wizard.setAddress('78th Street');
    expect(wizard.advance(schema: schema), isTrue);
    expect(c.read(publishWizardProvider).step, PublishStep.photos);
    final body = wizard.buildBody(schema);
    expect(body['category'], 'vehicles');
    expect(body['title'], 'A test');
    expect(body['description'], 'A longer description for the test.');
    expect(body['price_type'], 'fixed');
    expect(body['price'], '45000000');
    expect(body['condition'], 'used');
    expect(body['township'], 'town');
    expect(body['address'], '78th Street');
    expect(body['contact_phone'], '+959123456789');
    expect(body['attributes'], {
      'vehicle_type': 'car',
      'mileage_km': '12345',
      'engine_cc': '1500',
      'features': ['abs', 'airbag'],
      'year': '2020',
    });
    wizard.selectCategory('vehicles');
    expect(c.read(publishWizardProvider).attributes, isNotEmpty);
    wizard.selectCategory('mobile-electronics');
    expect(c.read(publishWizardProvider).attributes, isEmpty);
    expect(c.read(publishWizardProvider).condition, isNull);
    wizard.selectCategory('vehicles');
    wizard.setPrice('');
    wizard.setPriceType('contact_for_price');
    final contactBody = wizard.buildBody(schema);
    expect(contactBody['price_type'], 'contact_for_price');
    expect(contactBody.containsKey('price'), isFalse);
  });
  test('wizard prefills saved location without overwriting draft and loads edit listing', () {
    final c = make(true);
    addTearDown(c.dispose);
    final sub = c.listen(publishWizardProvider, (_, _) {});
    addTearDown(sub.close);
    final wizard = c.read(publishWizardProvider.notifier);
    wizard.applyPrefill(
      const ListingLocationPrefill(
        regionId: 5,
        districtId: 12,
        township: 'chanayethazan',
        address: '78th Street',
      ),
    );
    var state = c.read(publishWizardProvider);
    expect(state.regionId, 5);
    expect(state.districtId, 12);
    expect(state.township, 'chanayethazan');
    expect(state.address, '78th Street');

    wizard.setTownship('other');
    wizard.applyPrefill(
      const ListingLocationPrefill(
        regionId: 1,
        districtId: 2,
        township: 'yamethin',
        address: 'Changed Street',
        contactPhone: '+959791234567',
      ),
    );
    state = c.read(publishWizardProvider);
    expect(state.township, 'other');
    expect(state.address, '78th Street');
    expect(state.contactPhone, '+959791234567');

    wizard.loadListing({
      'category': {'slug': 'vehicles'},
      'title': 'Toyota Belta 2008',
      'description': 'Well maintained car in good condition.',
      'price': 43000000,
      'price_type': 'fixed',
      'condition': 'used',
      'location': {
        'region': {'id': 5},
        'district': {'id': 12},
        'township': {'slug': 'chanayethazan'},
      },
      'address': '78th Street',
      'contact_phone': '+959791234567',
      'attributes': [
        {'key': 'vehicle_type', 'value': 'car'},
        {
          'key': 'features',
          'value': ['abs'],
        },
        {'key': 'is_used', 'value': true},
      ],
    });
    state = c.read(publishWizardProvider);
    expect(state.step, PublishStep.details);
    expect(state.category, 'vehicles');
    expect(state.price, '43000000');
    expect(state.regionId, 5);
    expect(state.districtId, 12);
    expect(state.township, 'chanayethazan');
    expect(state.attributes['vehicle_type'], 'car');
    expect(state.attributes['features'], ['abs']);
    expect(state.attributes['is_used'], isTrue);

    const schema = <String, dynamic>{
      'has_condition': true,
      'attributes': [
        {'key': 'vehicle_type', 'type': 'select'},
        {'key': 'features', 'type': 'multi_select'},
        {'key': 'is_used', 'type': 'boolean'},
      ],
    };
    var body = wizard.buildUpdateBody(schema);
    expect(body['category'], 'vehicles');
    expect(body['title'], 'Toyota Belta 2008');
    expect(body['price'], 43000000);
    expect(body['condition'], 'used');
    expect(body['township'], 'chanayethazan');
    expect(body['address'], '78th Street');
    expect(body['contact_phone'], '+959791234567');
    expect(body['attributes'], {
      'vehicle_type': 'car',
      'features': ['abs'],
      'is_used': '1',
    });

    wizard.setAddress('');
    wizard.setContactPhone('');
    body = wizard.buildUpdateBody(schema);
    expect(body['address'], isNull);
    expect(body['contact_phone'], isNull);
  });
  test('photo order moves and keeps the first photo as cover', () {
    final c = make(true);
    addTearDown(c.dispose);
    final sub = c.listen(photosProvider, (_, _) {});
    addTearDown(sub.close);
    final photos = c.read(photosProvider.notifier);
    final a = XFile.fromData(Uint8List.fromList([1]), path: 'a.jpg');
    final b = XFile.fromData(Uint8List.fromList([2]), path: 'b.jpg');
    final d = XFile.fromData(Uint8List.fromList([3]), path: 'c.jpg');
    photos.add([a, b, d]);
    expect(c.read(photosProvider).map((f) => f.name), [
      'a.jpg',
      'b.jpg',
      'c.jpg',
    ]);
    photos.cover(2);
    expect(c.read(photosProvider).map((f) => f.name), [
      'c.jpg',
      'a.jpg',
      'b.jpg',
    ]);
    photos.move(0, 2);
    expect(c.read(photosProvider).map((f) => f.name), [
      'a.jpg',
      'b.jpg',
      'c.jpg',
    ]);
    photos.remove(0);
    expect(c.read(photosProvider).map((f) => f.name), ['b.jpg', 'c.jpg']);
  });
  testWidgets('photo source returns camera or gallery and allows cancel', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Pick'))),
    );
    for (final choice in ImageSource.values) {
      final result = choosePhotoSource(tester.element(find.text('Pick')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(
          choice == ImageSource.camera ? 'Take photo' : 'Choose from gallery',
        ),
      );
      await tester.pumpAndSettle();
      expect(await result, choice);
    }
    final result = choosePhotoSource(tester.element(find.text('Pick')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });
  testWidgets('post wizard follows web steps, retries a 422 and publishes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = make(true);
    final published = <RequestOptions>[];
    var attempts = 0;
    dio.interceptors.insert(
      0,
      InterceptorsWrapper(
        onRequest: (o, h) {
          if (o.path == 'me/listings/publish') published.add(o);
          if (o.path == 'me/listings/publish' && attempts++ == 0) {
            o.onSendProgress?.call(100, 100);
            h.resolve(
              Response(
                requestOptions: o,
                statusCode: 422,
                data: {
                  'success': false,
                  'error': {
                    'details': {
                      'contact_phone': ['validation.phone'],
                    },
                  },
                },
              ),
            );
          } else {
            h.next(o);
          }
        },
      ),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: PublishPage()),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tapVisible(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> typeIn(String label, String text) async {
      final field = find
          .ancestor(of: find.text(label), matching: find.byType(GlassField))
          .first;
      final input = find.descendant(
        of: field,
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.enterText(input, text);
      await tester.pump();
    }

    Future<void> continueStep() => tester
        .tap(find.widgetWithText(PublishPrimaryButton, 'Continue'))
        .then((_) => tester.pumpAndSettle());

    // Step 1: category is chosen first in a uniform two-column grid.
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('Choose a category'), findsOneWidget);
    expect(find.widgetWithText(PublishPrimaryButton, 'Continue'), findsNothing);
    final carsTile = find.byKey(const ValueKey('publish-category-cars'));
    final groupTile = find.byKey(const ValueKey('publish-category-group-1'));
    expect(tester.getSize(carsTile), tester.getSize(groupTile));
    expect(tester.getTopLeft(carsTile).dy, tester.getTopLeft(groupTile).dy);
    expect(
      tester.getTopLeft(groupTile).dx - tester.getTopLeft(carsTile).dx,
      closeTo(tester.getSize(carsTile).width + 10, 0.5),
    );
    // Choosing a category opens details directly.
    await tester.tap(find.text('Cars'));
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsOneWidget);

    // Step 2: details and condition. Price type choices share one row.
    expect(find.text('Details'), findsOneWidget);
    final fixedPrice = tester.getCenter(find.text('Fixed'));
    final negotiablePrice = tester.getCenter(find.text('Negotiable'));
    final contactPrice = tester.getCenter(find.text('Contact for price'));
    expect(negotiablePrice.dy, closeTo(fixedPrice.dy, 0.5));
    expect(contactPrice.dy, closeTo(fixedPrice.dy, 0.5));
    expect(contactPrice.dx, greaterThan(negotiablePrice.dx));
    expect(tester.takeException(), isNull);
    await typeIn('Title', 'Toyota Belta 2008');
    await typeIn('Description', 'A reliable family sedan in good condition.');
    await typeIn('Price (MMK)', '45000000');
    await tapVisible(find.text('Used'));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsOneWidget);
    await continueStep();

    // Step 3: dynamic category fields advance only when Continue is pressed.
    expect(find.text('Cars details'), findsOneWidget);
    await tapVisible(find.text('Car'));
    await typeIn('Mileage (km)', '120000');
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(find.text('Cars details'), findsOneWidget);
    await continueStep();

    // Step 4: optional details, cascading location, then Continue.
    expect(find.text('Location'), findsOneWidget);
    await typeIn('Address (optional)', '78th Street');
    await typeIn('Contact phone (optional)', '09123456789');
    final region = find.byType(DropdownButton<int>).at(0);
    await tapVisible(region);
    await tester.tap(find.text('East').last);
    await tester.pumpAndSettle();
    final district = find.byType(DropdownButton<int>).at(1);
    await tapVisible(district);
    await tester.tap(find.text('City').last);
    await tester.pumpAndSettle();
    final township = find.byType(DropdownButton<String>).first;
    await tapVisible(township);
    await tester.tap(find.text('Town').last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(find.text('Location'), findsOneWidget);
    await continueStep();

    // Step 5: photos and publish. Cover is shown apart from the 3-column grid.
    expect(find.text('Photos'), findsOneWidget);
    expect(find.text('Add photos'), findsOneWidget);
    expect(find.byKey(const ValueKey('publish-cover-slot')), findsOneWidget);
    for (var i = 1; i <= 3; i++) {
      expect(find.byKey(ValueKey('publish-photo-slot-$i')), findsOneWidget);
    }
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    c.read(photosProvider.notifier).add([XFile.fromData(png, path: 'car.png')]);
    await tester.pumpAndSettle();
    expect(find.text('Cover'), findsOneWidget);
    await tester.tap(find.widgetWithText(PublishPrimaryButton, 'Publish'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Check the phone number'), findsOneWidget);
    expect(c.read(publishProvider).hasError, isTrue);
    final publishButton = tester.widget<PublishPrimaryButton>(
      find.widgetWithText(PublishPrimaryButton, 'Publish'),
    );
    expect(publishButton.loading, isFalse);

    final form = published.first.data as FormData;
    final fields = {for (final entry in form.fields) entry.key: entry.value};
    expect(fields['category'], 'cars');
    expect(fields['title'], 'Toyota Belta 2008');
    expect(fields['description'], 'A reliable family sedan in good condition.');
    expect(fields['price'], '45000000');
    expect(fields['price_type'], 'fixed');
    expect(fields['condition'], 'used');
    expect(fields['township'], 'town');
    expect(fields['address'], '78th Street');
    expect(fields['contact_phone'], '+959123456789');
    expect(fields['attributes[vehicle_type]'], 'car');
    expect(fields['attributes[mileage_km]'], '120000');
    expect(form.files.single.key, 'images[0]');

    // Go back to location, fix the phone and clear the server failure.
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    await typeIn('Contact phone (optional)', '09123456780');
    expect(c.read(publishProvider).hasError, isFalse);
    await continueStep();
    expect(find.text('Photos'), findsOneWidget);
    await tester.tap(find.widgetWithText(PublishPrimaryButton, 'Publish'));
    final success = find.text('Listing published successfully!');
    for (var i = 0; i < 40 && success.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(success, findsOneWidget);
    final mid = tester.getCenter(success);
    await tester.pumpAndSettle();
    expect(tester.getCenter(success).dy, greaterThan(mid.dy));
    expect(tester.getCenter(success).dy, lessThan(100));
    expect(attempts, 2);
    expect(find.text('My listings'), findsNothing);
    expect(find.byType(PublishPage), findsOneWidget);
    expect(find.text('Choose a category'), findsOneWidget);
    expect(find.text('Create listing'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('09123456780'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(success, findsNothing);

    // Checking last submission must not erase a new draft.
    final wizard = c.read(publishWizardProvider.notifier);
    wizard.selectCategory('cars');
    expect(wizard.advance(), isTrue);
    wizard.setTitle('New draft');
    await tester.pumpAndSettle();
    expect(find.text('New draft'), findsOneWidget);
    await tester.runAsync(
      () => c.read(publishProvider.notifier).resume('pending'),
    );
    await tester.pumpAndSettle();
    expect(success, findsOneWidget);
    expect(find.text('New draft'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pumpAndSettle();
    expect(success, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });
  test(
    'Home favorites and a successful publish refresh Profile counts',
    () async {
      var reads = 0;
      final c = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(dio),
          snapshotsProvider.overrideWithValue(store),
          tokenStoreProvider.overrideWithValue(MemoryStore()),
          myListingsCountsProvider.overrideWith((ref) async {
            reads++;
            return const MyListingsCounts(
              publicCount: 0,
              favoritesCount: 0,
              purchasedCount: 0,
              privateCount: 0,
              soldCount: 0,
              rejectedCount: 0,
              publishingItems: [],
            );
          }),
        ],
      );
      addTearDown(c.dispose);
      await c.read(sessionProvider.notifier).save('user-a');
      c.listen(myListingsCountsProvider, (_, _) {});
      await c.read(myListingsCountsProvider.future);
      final item = <String, dynamic>{'id': '9', 'title': 'Car'}.toListing();
      await c.read(likesProvider.notifier).toggle(item);
      await c.read(myListingsCountsProvider.future);
      expect(reads, 2);
      expect(c.read(likesProvider), contains('9'));
      c.listen(publishProvider, (_, _) {});
      await c
          .read(publishProvider.notifier)
          .submit(
            {'title': 'Car'},
            [
              XFile.fromData(Uint8List.fromList([1]), name: 'car.jpg'),
            ],
          );
      await c.read(myListingsCountsProvider.future);
      expect(reads, 3);
      expect(c.read(publishProvider).value?.status, 'active');
    },
  );
  test(
    'publish streams indexed photos and keeps a key only for identical retries',
    () async {
      final c = make(true);
      addTearDown(c.dispose);
      final sub = c.listen(publishProvider, (_, _) {});
      addTearDown(sub.close);
      final photo = XFile.fromData(
        Uint8List.fromList([1, 2, 3]),
        name: 'test.jpg',
      );
      await c
          .read(publishProvider.notifier)
          .submit({'title': 'A test'}, [photo]);
      expect(c.read(publishProvider).value?.status, 'active');
      final form = requests.first.data as FormData;
      expect(form.files.single.key, 'images[0]');
      expect(
        await form.files.single.value.finalize().expand((e) => e).toList(),
        [1, 2, 3],
      );
      final key = RetryKey();
      final a = key.forRequest({'title': 'a'}, ['p']);
      expect(key.forRequest({'title': 'a'}, ['p']), a);
      expect(key.forRequest({'title': 'b'}, ['p']), isNot(a));
    },
  );
  test(
    'Home keeps remote featured items and only valid HTTPS banner targets',
    () {
      final slides = highlights({
        'featured': [
          {
            'id': '9',
            'title': 'Car',
            'cover_image': {'large': 'big', 'thumb': 'small'},
          },
        ],
        'banners': [
          {
            'image_url': 'https://example.invalid/a',
            'link_url': 'file:///tmp/other',
          },
          {'image_url': 'http://example.invalid/unsafe'},
        ],
      });
      expect(slides.length, 2);
      expect(slides.first.listing?.image, 'big');
      expect(slides.last.link, isNull);
      expect(highlights({}), isEmpty);
    },
  );
  test('Chat reads raw and encoded Reverb payloads', () {
    for (final payload in [
      {'conversation_id': 'c1'},
      jsonEncode({'conversation_id': 'c1'}),
    ]) {
      final event = decodeFrame(
        jsonEncode({'event': 'message.created', 'data': payload}),
      );
      expect(event.event, 'message.created');
      expect(event.data['conversation_id'], 'c1');
    }
  });
  test(
    'Retry resumes an existing listing without creating a duplicate',
    () async {
      final c = make(true);
      addTearDown(c.dispose);
      c.listen(publishProvider, (_, _) {});
      await c.read(publishProvider.notifier).resume('pending', retry: true);
      expect(c.read(publishProvider).value?.status, 'active');
      expect(requests.map((r) => r.path), [
        'me/listings/pending/submit',
        'me/listings/pending',
      ]);
    },
  );
  testWidgets('banner fits below search and above caption on narrow phones', (
    tester,
  ) async {
    final banner = highlights({
      'banners': [
        {
          'image_url': 'https://example.invalid/banner.jpg',
          'title': 'Full banner',
        },
      ],
    }).single;
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 320, height: 388, child: Promo(banner)),
        ),
      ),
    );
    final image = find.byType(CachedNetworkImage);
    final bannerImage = tester.widget<CachedNetworkImage>(image);
    expect(bannerImage.fit, BoxFit.contain);
    expect(bannerImage.fadeOutDuration, Duration.zero);
    final frame = find.descendant(
      of: image,
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.clipBehavior == Clip.antiAlias &&
            (w.decoration as BoxDecoration?)?.borderRadius ==
                BorderRadius.circular(18),
      ),
    );
    expect(frame, findsOneWidget);
    expect(tester.getSize(frame).aspectRatio, closeTo(16 / 9, .01));
    expect(tester.getTopLeft(image).dy, greaterThanOrEqualTo(121));
    expect(
      tester.getBottomLeft(image).dy,
      lessThan(tester.getTopLeft(find.text('Full banner')).dy),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('skeleton respects reduced motion in a scrolling layout', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: SingleChildScrollView(
            child: GlassSkeleton(height: 155, rows: 2, columns: 2),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(GlassSkeleton)).height, 322);
  });
  testWidgets(
    'listing image flies from the selected grid tile and back even when featured',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = make(true);
      await c.read(sessionProvider.notifier).clear();
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const SoneSeeYarApp()),
      );
      await tester.pumpAndSettle();
      final grid = find.byWidgetPredicate(
        (widget) => widget is Hero && widget.tag == (id: '9', origin: 'grid-0'),
      );
      final flight = find.byKey(const ValueKey('listing-flight-grid-0'));
      final start = tester.getRect(grid);
      await tester.tap(grid);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 100));
      expect(flight, findsOneWidget);
      final moving = tester.getRect(flight);
      expect(moving.width, greaterThan(start.width));
      await tester.pumpAndSettle();
      expect(flight, findsNothing);
      expect(tester.getRect(grid).width, greaterThan(moving.width));
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 100));
      expect(flight, findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.getRect(grid), start);
      await tester.pumpWidget(const SizedBox.shrink());
      c.dispose();
    },
  );
  testWidgets('public wall allows browsing but requires login to message', (
    tester,
  ) async {
    final c = make(true);
    await c.read(sessionProvider.notifier).clear();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const SoneSeeYarApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Live item'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Owner · 2026'));
    await tester.tap(find.text('Owner · 2026'));
    await tester.pumpAndSettle();
    expect(find.text('0 listings'), findsOneWidget);
    await tester.tap(find.text('Message'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(
      requests.where((r) => r.path == 'users/owner/conversations'),
      isEmpty,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });

  for (final id in ['owner', 'buyer']) {
    testWidgets('listing contact actions for $id', (tester) async {
      final c = make(true);
      await c
          .read(sessionProvider.notifier)
          .save(
            'token-$id',
            user: CurrentUser(
              id: id,
              name: 'Owner',
              phone: '',
              accountType: 'individual',
              accountTypeLabel: 'Individual',
              locale: 'en',
              status: 'active',
              statusLabel: 'Active',
              isVerified: true,
              unreadNotifications: 0,
            ),
          );
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const SoneSeeYarApp()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Live item'));
      await tester.pumpAndSettle();
      expect(find.text('Owner · 2026'), findsOneWidget);
      final expected = id == 'owner' ? findsNothing : findsOneWidget;
      expect(find.text('Chat with seller'), expected);
      for (final action in ['Sold Out', 'Edit listing']) {
        expect(
          find.text(action),
          id == 'owner' ? findsOneWidget : findsNothing,
        );
      }
      expect(find.text('Call seller'), expected);
      final button = find.text(id == 'owner' ? 'Sold Out' : 'Chat with seller');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      if (id == 'buyer') {
        expect(find.text('Selected product'), findsWidgets);
        expect(find.text('Previous product'), findsNothing);
        expect(
          requests
              .where((r) => r.path == 'conversations/products/sale')
              .last
              .queryParameters['listing_id'],
          '9',
        );
        for (final listing in ['9', '8']) {
          if (listing == '8') {
            await tester.tap(find.text('Choose'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Previous product'));
            await tester.pumpAndSettle();
            expect(find.text('Selected product'), findsNothing);
          }
          await tester.enterText(
            find.byType(TextField).last,
            'Question $listing',
          );
          await tester.tap(find.byIcon(Icons.send_rounded));
          await tester.pumpAndSettle();
          final sent = requests.lastWhere(
            (r) =>
                r.method == 'POST' &&
                r.path == 'conversations/products/messages',
          );
          expect(sent.data['listing_id'], listing);
        }
      } else {
        expect(find.text('Sold outside the app'), findsNWidgets(2));
        expect(requests.any((r) => r.path.endsWith('mark-sold')), isFalse);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Owner · 2026'));
      await tester.tap(find.text('Owner · 2026'));
      await tester.pumpAndSettle();
      expect(find.text('0 listings'), findsOneWidget);
      expect(find.text('Message'), expected);
      if (id == 'buyer') {
        await tester.tap(find.text('Message'));
        await tester.pumpAndSettle();
        expect(find.text('Welcome'), findsOneWidget);
        final direct = requests.singleWhere(
          (r) => r.path == 'users/owner/conversations',
        );
        expect(direct.method, 'POST');
        expect(direct.data, isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Message'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 3));
      c.dispose();
    });
  }

  testWidgets('each Home tile opens its category on the first search request', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = make(true);
    await c.read(sessionProvider.notifier).clear();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const SoneSeeYarApp()),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -160),
    );
    await tester.pumpAndSettle();
    for (var i = 9; i >= 0; i--) {
      final tile = find.byKey(ValueKey('category-$i'));
      final before = tester.getCenter(tile);
      final start = requests.length;
      await tester.tap(tile);
      await tester.pumpAndSettle();
      final slug = i == 0 ? 'cars' : 'group-$i';
      final label = i == 0 ? 'Cars' : 'Group $i';
      final first = requests.skip(start).firstWhere((r) => r.path == 'search');
      expect(first.queryParameters['type'], 'posts');
      expect(first.queryParameters['category'], slug);
      final chip = find.widgetWithText(ChoiceChip, label).hitTestable();
      expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
      expect(c.read(categoryFilterProvider), isNull);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(tester.getCenter(tile), before);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });

  test('search limits filters by result type', () {
    for (final kind in SearchKind.values) {
      final query = searchQuery(
        term: ' bicycle ',
        kind: kind,
        category: 'vehicles',
        filters: {'region': 'north', 'min_price': '500'},
      );
      expect(query, {
        'q': 'bicycle',
        'type': kind.name,
        if (kind != SearchKind.sellers) 'region': 'north',
        if (kind == SearchKind.posts || kind == SearchKind.all) ...{
          'category': 'vehicles',
          'min_price': '500',
        },
      });
      expect(searchQuery(term: ' ', kind: kind, filters: {}), {
        'type': 'posts',
      });
    }
  });
  testWidgets('Home search opens a separate filtered listings grid', (
    tester,
  ) async {
    final c = make(true);
    await c.read(sessionProvider.notifier).clear();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const SoneSeeYarApp()),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Filters'), findsNothing);
    final hint = find.text('Search products and services...');
    final startX = tester.getTopLeft(hint).dx;
    final icon = find.byIcon(LucideIcons.search).first;
    final origin = tester.getCenter(icon);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.getTopLeft(hint.first).dx, lessThan(startX));
    expect(tester.getCenter(icon), origin);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 9));
    expect(hint, findsOneWidget);
    expect(tester.getTopLeft(hint).dx, closeTo(startX, 0.1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.getTopLeft(hint.first).dx, lessThan(startX));
    expect(tester.getCenter(icon), origin);
    await tester.pumpAndSettle();
    expect(hint, findsOneWidget);
    expect(tester.getTopLeft(hint).dx, closeTo(startX, 0.1));
    await tester.tap(hint);
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  Honda  ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Cars'));
    await tester.pumpAndSettle();
    final query = requests.lastWhere((r) => r.path == 'search').queryParameters;
    expect(query['type'], 'all');
    expect(query['q'], 'Honda');
    expect(query['category'], 'cars');
    for (final label in ['Shops', 'Sellers', 'All']) {
      await tester.tap(find.widgetWithText(ChoiceChip, label));
      await tester.pumpAndSettle();
      final actual = requests
          .lastWhere((r) => r.path == 'search')
          .queryParameters;
      expect(actual['type'], label.toLowerCase());
      expect(actual['category'], label == 'All' ? 'cars' : null);
      expect(
        find.byTooltip('Filters'),
        label == 'Sellers' ? findsNothing : findsOneWidget,
      );
    }
    expect(c.read(categoryFilterProvider), isNull);
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('Search products and services...'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });

  testWidgets('listing detail shows server attributes and similar search', (
    tester,
  ) async {
    final c = make(true);
    await c.read(sessionProvider.notifier).clear();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const SoneSeeYarApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Live item'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey('listing-flight-featured-0')),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Vehicles API'), findsOneWidget);
    expect(find.text('Owner · 2026'), findsOneWidget);
    expect(find.text('Chat with seller'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Vehicle details'), findsOneWidget);
    expect(find.text('Brand · Honda'), findsOneWidget);
    expect(requests.any((r) => r.path == 'listings/9/similar'), isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });
  testWidgets(
    'Liquid Glass navigation respects scroll thresholds and stays hidden at rest',
    (tester) async {
      final controller = ScrollController();
      final c = make(true);
      await c.read(sessionProvider.notifier).clear();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            home: Scaffold(
              extendBody: true,
              bottomNavigationBar: const ActionBar(),
              body: ListView(
                controller: controller,
                children: const [SizedBox(height: 2000)],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final nav = find.text('Messages');
      final start = tester.getCenter(nav);
      for (final y in [40.0, 56.0]) {
        controller.jumpTo(y);
        await tester.pumpAndSettle();
        expect(tester.getCenter(nav), start);
      }
      controller.jumpTo(57);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final fade = find
          .descendant(
            of: find.byType(ActionBar),
            matching: find.byType(FadeTransition),
          )
          .first;
      expect(tester.widget<FadeTransition>(fade).opacity.value, 0);
      await tester.pump(const Duration(milliseconds: 60));
      final hidden = tester.getCenter(nav);
      expect(hidden.dy, greaterThan(600));
      controller.jumpTo(48);
      await tester.pumpAndSettle();
      expect(tester.getCenter(nav), hidden);
      controller.jumpTo(47);
      await tester.pumpAndSettle();
      expect(tester.getCenter(nav), start);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      c.dispose();
    },
  );
  testWidgets(
    'Home chat banner opens the thread and silences its next message',
    (tester) async {
      final events = StreamController<ChatEvent>();
      final c = make(true, events: events.stream);
      await c.read(sessionProvider.notifier).save('user-a');
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const SoneSeeYarApp()),
      );
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3),
      );
      void receive(String id) => events.add((
        event: 'message.created',
        data: {
          'conversation_id': 'abc',
          'message': {'id': id, 'body': 'Incoming $id', 'is_mine': false},
        },
      ));
      receive('first');
      await tester.pump();
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3),
      );
      expect(find.text('Incoming first'), findsOneWidget);
      expect(tester.widget<MessageBadge>(find.byType(MessageBadge)).count, 1);
      await tester.tap(find.text('Incoming first'));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3),
      );
      expect(find.text('Welcome'), findsOneWidget);
      final status = find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Online'),
      );
      expect(status, findsOneWidget);
      expect(
        tester.getCenter(status).dy,
        greaterThan(tester.getCenter(find.text('Alice').first).dy),
      );
      events.add((event: 'typing', data: {'conversation_id': 'abc'}));
      await tester.pump();
      await tester.pump();
      expect(find.text('Typing…'), findsOneWidget);
      expect(status, findsNothing);
      receive('second');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3),
      );
      expect(find.text('Incoming second'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      c.dispose();
      unawaited(events.close());
    },
  );

  testWidgets('post wizard fits a narrow Myanmar dark screen', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = make(true);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: appDarkTheme,
          locale: const Locale('my'),
          supportedLocales: const [Locale('en'), Locale('my')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const PublishPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.text('အမျိုးအစား ရွေးပါ'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cars'));
    await tester.pumpAndSettle();
    expect(find.text('အသေးစိတ်'), findsWidgets);
    final continueBtn = find.widgetWithText(PublishPrimaryButton, 'ဆက်သွားရန်');
    expect(continueBtn, findsOneWidget);
    expect(tester.getBottomLeft(continueBtn).dy, greaterThan(600));
    final myFixed = tester.getCenter(find.text('ဈေးသေ'));
    final myNegotiable = tester.getCenter(find.text('ညှိနှိုင်းနိုင်'));
    final myContact = tester.getCenter(find.text('ဈေးမေးရန်'));
    expect(myNegotiable.dy, closeTo(myFixed.dy, 0.5));
    expect(myContact.dy, closeTo(myFixed.dy, 0.5));
    final negotiableChip = find
        .ancestor(
          of: find.text('ညှိနှိုင်းနိုင်'),
          matching: find.byType(PressScale),
        )
        .first;
    expect(myNegotiable.dx, closeTo(tester.getCenter(negotiableChip).dx, 0.5));
    expect(myNegotiable.dy, closeTo(tester.getCenter(negotiableChip).dy, 1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });
  testWidgets(
    'post wizard shows cover and nine photo slots and lets any photo be cover',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(dio),
          snapshotsProvider.overrideWithValue(store),
          tokenStoreProvider.overrideWithValue(MemoryStore()),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
          limitsProvider.overrideWith(
            (ref) async => const <String, dynamic>{
              'max_listing_images': 10,
              'max_image_size_kb': 10240,
            },
          ),
        ],
      );
      final wizardSub = c.listen(publishWizardProvider, (_, _) {});
      final photosSub = c.listen(photosProvider, (_, _) {});
      final wizard = c.read(publishWizardProvider.notifier);
      const schema = <String, dynamic>{
        'has_condition': true,
        'price_required': true,
        'price_label': 'Price',
        'attributes': <dynamic>[],
      };
      wizard.selectCategory('cars');
      expect(wizard.advance(), isTrue);
      wizard.setTitle('Toyota Belta 2008');
      wizard.setDescription('A reliable family sedan in good condition.');
      wizard.setPrice('45000000');
      wizard.setCondition('used');
      expect(wizard.advance(schema: schema), isTrue);
      wizard.setTownship('town');
      expect(wizard.advance(schema: schema), isTrue);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(home: PublishPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Photos'), findsOneWidget);
      expect(find.byKey(const ValueKey('publish-cover-slot')), findsOneWidget);
      for (var i = 1; i <= 9; i++) {
        expect(find.byKey(ValueKey('publish-photo-slot-$i')), findsOneWidget);
      }
      expect(find.text('Add photos'), findsOneWidget);

      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      );
      c.read(photosProvider.notifier).add([
        XFile.fromData(png, path: 'a.jpg'),
        XFile.fromData(png, path: 'b.jpg'),
        XFile.fromData(png, path: 'c.jpg'),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Cover'), findsOneWidget);
      expect(find.byTooltip('Set as cover'), findsNWidgets(2));

      final deleteButton = find.byTooltip('Delete photo').first;
      final deleteIcon = find.descendant(
        of: deleteButton,
        matching: find.byIcon(LucideIcons.x),
      );
      expect(
        tester.getCenter(deleteIcon).dx,
        closeTo(tester.getCenter(deleteButton).dx, 0.5),
      );
      expect(
        tester.getCenter(deleteIcon).dy,
        closeTo(tester.getCenter(deleteButton).dy, 0.5),
      );
      final laterButton = find.byTooltip('Move photo later').first;
      final laterIcon = find.descendant(
        of: laterButton,
        matching: find.byIcon(LucideIcons.chevronRight),
      );
      expect(
        tester.getCenter(laterIcon).dx,
        closeTo(tester.getCenter(laterButton).dx, 0.5),
      );
      expect(
        tester.getCenter(laterIcon).dy,
        closeTo(tester.getCenter(laterButton).dy, 0.5),
      );

      final setCover = find.byTooltip('Set as cover').last;
      await tester.ensureVisible(setCover);
      await tester.pumpAndSettle();
      await tester.tap(setCover);
      await tester.pumpAndSettle();
      expect(c.read(photosProvider).map((file) => file.name), [
        'c.jpg',
        'a.jpg',
        'b.jpg',
      ]);
      expect(find.text('Cover'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      photosSub.close();
      wizardSub.close();
      c.dispose();
    },
  );
  testWidgets('post wizard localizes categories and fields into Chinese', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    dio.interceptors.insert(
      0,
      InterceptorsWrapper(
        onRequest: (o, h) {
          final Object? data = switch (o.path) {
            'categories' => [
              {'slug': 'mobile-electronics', 'name': 'Mobile & Electronics'},
              {'slug': 'vehicles', 'name': 'Vehicles'},
              {'slug': 'home-furniture', 'name': 'Home & Furniture'},
              {
                'slug': 'construction-materials',
                'name': 'Construction Materials',
              },
              {'slug': 'machinery', 'name': 'Machinery'},
              {'slug': 'fashion-accessories', 'name': 'Fashion & Accessories'},
              {'slug': 'general-goods', 'name': 'General Goods'},
              {'slug': 'real-estate', 'name': 'Real Estate'},
              {'slug': 'jobs', 'name': 'Jobs'},
              {'slug': 'services', 'name': 'Services'},
            ],
            'categories/vehicles' => {
              'has_condition': true,
              'price_required': true,
              'price_label': 'Price',
              'attributes': [
                {
                  'key': 'vehicle_type',
                  'name': 'Vehicle type',
                  'type': 'select',
                  'is_required': true,
                  'options': [
                    {'value': 'car', 'label': 'Car'},
                    {'value': 'bike', 'label': 'Motorcycle'},
                  ],
                },
                {
                  'key': 'mileage_km',
                  'name': 'Mileage',
                  'type': 'number',
                  'unit': 'km',
                  'is_required': false,
                  'options': [],
                },
              ],
            },
            _ => null,
          };
          if (data == null) {
            h.next(o);
            return;
          }
          h.resolve(
            Response(
              requestOptions: o,
              statusCode: 200,
              data: {'success': true, 'data': data},
            ),
          );
        },
      ),
    );
    final c = make(true);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('en'), Locale('my'), Locale('zh')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const PublishPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('选择分类'), findsOneWidget);
    expect(find.text('车辆'), findsOneWidget);
    expect(find.text('家居与家具'), findsOneWidget);
    expect(find.text('Vehicles'), findsNothing);
    await tester.tap(find.text('车辆'));
    await tester.pumpAndSettle();
    expect(find.text('价格类型'), findsOneWidget);
    expect(find.text('价格 (缅元)'), findsOneWidget);

    Future<void> typeIn(String label, String text) async {
      final field = find
          .ancestor(of: find.text(label), matching: find.byType(GlassField))
          .first;
      final input = find.descendant(
        of: field,
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.enterText(input, text);
      await tester.pump();
    }

    await typeIn('标题', '丰田 Belta 2008');
    await typeIn('描述', '车况良好的家用轿车，保养到位，适合日常代步与家庭出行。');
    await typeIn('价格 (缅元)', '45000000');
    await tester.tap(find.text('二手'));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(find.text('价格类型'), findsOneWidget);
    await tester.tap(find.widgetWithText(PublishPrimaryButton, '继续'));
    await tester.pumpAndSettle();
    expect(find.text('车辆类型'), findsOneWidget);
    expect(find.text('汽车'), findsOneWidget);
    expect(find.text('摩托车'), findsOneWidget);
    expect(find.text('里程 (公里)'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });
  testWidgets('mobile navigation, haptics, thread and post form', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var hits = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate' &&
            call.arguments == 'HapticFeedbackType.lightImpact') {
          hits++;
        }
        return null;
      },
    );
    final c = make(true);
    await c.read(sessionProvider.notifier).save('user-a');
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const SoneSeeYarApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Alerts'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Live item'), findsNWidgets(2));
    final featured = tester.getCenter(find.text('Featured listings')).dy;
    expect(
      featured,
      greaterThan(
        tester.getCenter(find.byKey(const ValueKey('category-9'))).dy,
      ),
    );
    final first = tester.getCenter(find.byKey(const ValueKey('category-0')));
    expect(find.text('All'), findsNothing);
    expect(find.byKey(const ValueKey('category-10')), findsNothing);
    for (var i = 0; i < 10; i++) {
      final tile = find.byKey(ValueKey('category-$i'));
      final position = tester.getCenter(tile);
      if (i % 5 == 0) expect(position.dx, first.dx);
      if (i > 0) {
        final previous = tester.getCenter(
          find.byKey(ValueKey('category-${i - 1}')),
        );
        expect(
          position.dy,
          i % 5 == 0 ? greaterThan(previous.dy) : equals(previous.dy),
        );
      }
      expect(
        tester.getCenter(
          find.descendant(of: tile, matching: find.byType(Icon)),
        ),
        tester.getCenter(tile),
      );
    }
    expect(requests.any((r) => r.path == 'home'), isTrue);
    expect(requests.any((r) => r.path == 'listings'), isTrue);
    final nav = find.text('Messages');
    final resting = tester.getCenter(nav);
    final horizontal = await tester.startGesture(const Offset(270, 250));
    await horizontal.moveBy(const Offset(-100, 0));
    await horizontal.moveBy(const Offset(-50, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.getCenter(nav), resting);
    await horizontal.up();
    await tester.pumpAndSettle();
    final swipe = await tester.startGesture(const Offset(180, 590));
    await swipe.moveBy(const Offset(0, -40));
    await swipe.moveBy(const Offset(0, -90));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.getCenter(nav).dy, greaterThan(812));
    await swipe.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(nav).dy, greaterThan(812));
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -310),
    );
    await tester.pumpAndSettle();
    expect(find.text('Latest listings'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 80));
    await tester.pumpAndSettle();
    expect(tester.getCenter(nav), resting);
    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();
    expect(hits, 1);
    expect(find.text('Desk'), findsOneWidget);
    expect(find.text('Hi'), findsOneWidget);
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(find.text('Alice Shop'), findsOneWidget);
    expect(find.text('Other item'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alice'));
    await tester.pumpAndSettle();
    expect(find.text('Other item'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Welcome'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Hi there');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(
      requests.any(
        (e) =>
            e.method == 'POST' &&
            e.path.endsWith('/messages') &&
            e.data['body'] == 'Hi there',
      ),
      isTrue,
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Post listing'));
    await tester.pumpAndSettle();
    expect(find.text('Category'), findsOneWidget);
    expect(find.byType(ActionBar), findsNothing);
    expect(hits, 9);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    for (final tab in ['Alerts', 'Profile']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(find.text(tab), findsNWidgets(2));
    }
    expect(hits, 12);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });
}
