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
  ProviderContainer make(bool online) => ProviderContainer(
    overrides: [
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
            'categories' => [
              {'name': 'Cars', 'slug': 'cars'},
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
              {'id': '1', 'title': 'Test car'},
            ],
            'me/conversations' => [
              {
                'id': 'abc',
                'other_user': {'name': 'Alice'},
                'last_message': {'body': 'Hi'},
              },
            ],
            'conversations/abc' => {
              'other_user': {'name': 'Alice'},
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
    expect(find.text('Live item'), findsOneWidget);
    expect(requests.any((r) => r.path == 'home'), isTrue);
    expect(requests.any((r) => r.path == 'listings'), isTrue);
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
