import 'package:sone_see_yar/features/auth/domain/entities/current_user.dart';
import 'package:sone_see_yar/features/my_listings/application/providers/my_listings_providers.dart';
import 'package:sone_see_yar/features/marketplace/data/models/catalog_dto.dart';
import 'package:sone_see_yar/shared/widgets/action_bar.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';
import 'package:sone_see_yar/features/my_listings/presentation/pages/publish_page.dart'
    show AttributeInput, Entry, PublishPage;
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
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sone_see_yar/app/app.dart';
import 'package:sone_see_yar/core/network/api_client.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/features/chat/application/controllers/chat_controller.dart';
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
  ProviderContainer make(bool online, {Stream<ChatEvent>? events}) => ProviderContainer(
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
            'categories' => [
              {'name': 'Cars', 'slug': 'cars'},
              for (var n = 1; n < 10; n++)
                {'name': 'Group $n', 'slug': 'group-$n'},
            ],
            'categories/cars' => {'attributes': [], 'has_condition': true},
            'config' => {
              'uploads': {'max_listing_images': 4},
            },
            'regions' => [
              {
                'name': 'East',
                'districts': [
                  {
                    'name': 'City',
                    'townships': [
                      {'slug': 'town', 'name': 'Town'},
                    ],
                  },
                ],
              },
            ],
            'listings' => [
              {'id': '9', 'title': 'Test car'},
            ],
            'me/conversations/unread-count' => {'unread_count': 1},
            'me/conversations' => [
              {
                'id': 'abc',
                'other_user': {'name': 'Alice'},
                'last_message': {'body': 'Hi'},
              },
            ],
            'conversations/abc' => {
              'other_user': {'name': 'Alice', 'is_online': true},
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
  testWidgets(
    'vehicle numbers and optional phone reject letters and accept corrections',
    (tester) async {
      final key = GlobalKey<FormState>();
      final body = <String, dynamic>{};
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: key,
              child: Column(
                children: [
                  for (final name in ['mileage_km', 'engine_cc'])
                    AttributeInput({
                      'name': name,
                      'type': 'number',
                      'key': name,
                    }, body),
                  Entry(
                    label: 'Phone',
                    phone: true,
                    min: 0,
                    max: 22,
                    save: (v) => body['phone'] = v,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final fields = find.byType(TextFormField);
      for (int i = 0; i < 3; i++) {
        await tester.enterText(fields.at(i), 'abc');
      }
      expect(key.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Enter a number'), findsNWidgets(2));
      await tester.enterText(fields.at(0), '12345');
      await tester.enterText(fields.at(1), '1500');
      await tester.enterText(fields.at(2), '');
      expect(key.currentState!.validate(), isTrue);
      key.currentState!.save();
      expect(body, {
        'attributes[mileage_km]': '12345',
        'attributes[engine_cc]': '1500',
      });
      await tester.enterText(fields.at(2), '09abc 123-456.789');
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).last)
            .controller
            .text,
        '09123456789',
      );
      expect(key.currentState!.validate(), isTrue);
    },
  );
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
  testWidgets(
    '422 after upload clears busy state and allows a corrected retry',
    (tester) async {
      final c = make(true);
      var attempts = 0;
      dio.interceptors.insert(
        0,
        InterceptorsWrapper(
          onRequest: (o, h) {
            if (o.path == 'me/listings/publish' && attempts++ == 0) {
              o.onSendProgress!(100, 100);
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
      final notifier = c.read(publishProvider.notifier);
      final photo = XFile.fromData(Uint8List.fromList([1]), name: 'x.jpg');
      await tester.runAsync(
        () => notifier.submit({'contact_phone': 'bad'}, [photo]),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Check the phone number'), findsOneWidget);
      expect(c.read(publishProvider).hasError, isTrue);
      final button = tester.widget<GlassPrimaryButton>(
        find.widgetWithText(GlassPrimaryButton, 'Publish'),
      );
      expect(button.loading, isFalse);
      await tester.enterText(find.byType(TextFormField).last, '09123456789');
      await tester.pump();
      expect(c.read(publishProvider).hasError, isFalse);
      await tester.runAsync(
        () => notifier.submit({'title': 'Corrected'}, [photo]),
      );
      expect(c.read(publishProvider).value?.status, 'active');
      expect(attempts, 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final success = find.text('Listing published successfully!');
      expect(success, findsOneWidget);
      final mid = tester.getCenter(success);
      await tester.pumpAndSettle();
      expect(tester.getCenter(success).dy, greaterThan(mid.dy));
      expect(tester.getCenter(success).dy, lessThan(100));
      expect(find.text('My listings'), findsNothing);
      expect(find.text('Publish'), findsOneWidget);
      expect(find.byType(PublishPage), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('09123456789'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(success, findsNothing);
      expect(find.text('Create listing'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'New draft');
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
    },
  );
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
    expect(tester.widget<CachedNetworkImage>(image).fit, BoxFit.contain);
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
  for (final id in ['owner', 'buyer']) {
    testWidgets('listing contact actions for $id', (tester) async {
      final c = make(true);
      await c.read(sessionProvider.notifier).save(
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
      expect(find.text('Reveal phone'), expected);
      await tester.pumpWidget(const SizedBox.shrink());
      c.dispose();
    });
  }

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
  testWidgets('Home chat banner opens the thread and silences its next message', (tester) async {
    final events = StreamController<ChatEvent>();
    final c = make(true, events: events.stream);
    await c.read(sessionProvider.notifier).save('user-a');
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const SoneSeeYarApp()),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 50), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    void receive(String id) => events.add((
      event: 'message.created',
      data: {
        'conversation_id': 'abc',
        'message': {'id': id, 'body': 'Incoming $id', 'is_mine': false},
      },
    ));
    receive('first');
    await tester.pump();
    await tester.pumpAndSettle(const Duration(milliseconds: 50), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    expect(find.text('Incoming first'), findsOneWidget);
    expect(tester.widget<MessageBadge>(find.byType(MessageBadge)).count, 1);
    await tester.tap(find.text('Incoming first'));
    await tester.pumpAndSettle(const Duration(milliseconds: 50), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    expect(find.text('Welcome'), findsOneWidget);
    final status = find.descendant(
      of: find.byType(AppBar),
      matching: find.text('Online'),
    );
    expect(status, findsOneWidget);
    expect(tester.getCenter(status).dy, greaterThan(tester.getCenter(find.text('Alice').first).dy));
    events.add((event: 'typing', data: {'conversation_id': 'abc'}));
    await tester.pump();
    await tester.pump();
    expect(find.text('Typing…'), findsOneWidget);
    expect(status, findsNothing);
    receive('second');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle(const Duration(milliseconds: 50), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    expect(find.text('Incoming second'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
    unawaited(events.close());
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
    await tester.tap(find.text('Alice'));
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
    expect(hits, 5);
    for (final tab in ['Alerts', 'Profile']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(find.text(tab), findsNWidgets(2));
    }
    expect(hits, 7);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });
}
